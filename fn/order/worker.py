"""Order worker: consumes order events from the stream, validates them,
computes totals, classifies risk, and prepares the store document.

Transport-agnostic core: `process_event` is pure and unit-tested without
Fn/Streaming/ADB clients. The Fn entrypoint (`handler`) adapts it to the
fdk runtime when present, and to stdin/stdout otherwise.
"""
import json
import sys
import time

REQUIRED_FIELDS = ("order_id", "customer_id", "items", "currency")
SUPPORTED_CURRENCIES = ("INR", "USD", "EUR", "GBP", "AED", "SGD")
MAX_ITEMS = 100
MAX_TOTAL_MINOR = 10_000_000_00  # 10 million units in minor currency
HIGH_VALUE_MINOR = 500_000_00    # flag orders above 500k for review


class OrderError(ValueError):
    """Validation failure; the event is rejected, not retried."""


class TransientError(RuntimeError):
    """Retryable failure (store/network); Events routes it to retry."""


def validate(event):
    if not isinstance(event, dict):
        raise OrderError("event must be a JSON object")
    for field in REQUIRED_FIELDS:
        if field not in event:
            raise OrderError("missing field: %s" % field)
    if not isinstance(event["order_id"], str) or not event["order_id"].strip():
        raise OrderError("order_id must be a non-empty string")
    if not isinstance(event["customer_id"], str) or not event["customer_id"].strip():
        raise OrderError("customer_id must be a non-empty string")
    items = event["items"]
    if not isinstance(items, list) or not items:
        raise OrderError("items must be a non-empty list")
    if len(items) > MAX_ITEMS:
        raise OrderError("order has %d items, over the %d limit" % (len(items), MAX_ITEMS))
    if event["currency"] not in SUPPORTED_CURRENCIES:
        raise OrderError("unsupported currency: %r" % event["currency"])
    for i, item in enumerate(items):
        if not isinstance(item, dict):
            raise OrderError("item %d must be an object" % i)
        for f in ("sku", "quantity", "unit_price_minor"):
            if f not in item:
                raise OrderError("item %d missing %s" % (i, f))
        if not isinstance(item["quantity"], int) or isinstance(item["quantity"], bool) \
                or item["quantity"] < 1:
            raise OrderError("item %d quantity must be a positive integer" % i)
        if not isinstance(item["unit_price_minor"], int) \
                or isinstance(item["unit_price_minor"], bool) \
                or item["unit_price_minor"] < 0:
            raise OrderError("item %d unit_price_minor must be a non-negative integer" % i)


def compute_total_minor(items):
    return sum(i["quantity"] * i["unit_price_minor"] for i in items)


def classify_risk(event, total_minor):
    flags = []
    if total_minor > HIGH_VALUE_MINOR:
        flags.append("high-value")
    if event.get("is_guest_checkout"):
        flags.append("guest")
    return flags


def process_event(event, now=None):
    """Validate and enrich one order event into a store document."""
    validate(event)
    total = compute_total_minor(event["items"])
    if total > MAX_TOTAL_MINOR:
        raise OrderError("order total %d exceeds the maximum" % total)
    now = int(now if now is not None else time.time())
    return {
        "order_id": event["order_id"],
        "customer_id": event["customer_id"],
        "currency": event["currency"],
        "item_count": len(event["items"]),
        "total_minor": total,
        "risk_flags": classify_risk(event, total),
        "processed_at": now,
        "schema_version": 1,
    }


def process_batch(events, now=None):
    """Process a stream batch; returns (documents, rejected). A bad event
    never sinks the batch: it lands in `rejected` with its reason."""
    docs, rejected = [], []
    for i, event in enumerate(events):
        try:
            docs.append(process_event(event, now=now))
        except OrderError as exc:
            rejected.append({"index": i, "reason": str(exc)})
    return docs, rejected


def handler(ctx, data=None):
    """Fn entrypoint. With fdk present this is the real function; in tests it
    is called directly. Raises TransientError for retryable failures."""
    try:
        events = json.loads(data.getvalue() if hasattr(data, "getvalue") else data)
    except (json.JSONDecodeError, TypeError) as exc:
        raise OrderError("batch body is not valid JSON: %s" % exc)
    if not isinstance(events, list):
        raise OrderError("batch body must be a JSON array of events")
    docs, rejected = process_batch(events)
    return json.dumps({"stored": len(docs), "rejected": rejected,
                       "documents": docs})


def _main():
    batch = json.load(sys.stdin)
    docs, rejected = process_batch(batch)
    json.dump({"stored": len(docs), "rejected": rejected, "documents": docs},
              sys.stdout, indent=2, sort_keys=True)
    sys.stdout.write("\n")


if __name__ == "__main__":
    _main()
