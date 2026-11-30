import json
import unittest

from fn.order.worker import (OrderError, compute_total_minor, process_batch,
                             process_event, validate, handler)


def good_order(**over):
    base = {
        "order_id": "ord-1001",
        "customer_id": "cust-7",
        "currency": "INR",
        "items": [
            {"sku": "a1", "quantity": 2, "unit_price_minor": 15000},
            {"sku": "b2", "quantity": 1, "unit_price_minor": 5000},
        ],
    }
    base.update(over)
    return base


class TestValidate(unittest.TestCase):
    def test_good_order_passes(self):
        validate(good_order())

    def test_missing_field_rejected(self):
        bad = good_order()
        del bad["customer_id"]
        with self.assertRaises(OrderError) as ctx:
            validate(bad)
        self.assertIn("customer_id", str(ctx.exception))

    def test_empty_items_rejected(self):
        with self.assertRaises(OrderError):
            validate(good_order(items=[]))

    def test_bad_currency_rejected(self):
        with self.assertRaises(OrderError):
            validate(good_order(currency="BTC"))

    def test_zero_quantity_rejected(self):
        with self.assertRaises(OrderError):
            validate(good_order(items=[{"sku": "x", "quantity": 0,
                                        "unit_price_minor": 1}]))

    def test_negative_price_rejected(self):
        with self.assertRaises(OrderError):
            validate(good_order(items=[{"sku": "x", "quantity": 1,
                                        "unit_price_minor": -5}]))

    def test_bool_quantity_rejected(self):
        with self.assertRaises(OrderError):
            validate(good_order(items=[{"sku": "x", "quantity": True,
                                        "unit_price_minor": 1}]))

    def test_too_many_items_rejected(self):
        items = [{"sku": "x%d" % i, "quantity": 1, "unit_price_minor": 1}
                 for i in range(101)]
        with self.assertRaises(OrderError):
            validate(good_order(items=items))

    def test_blank_order_id_rejected(self):
        with self.assertRaises(OrderError):
            validate(good_order(order_id="  "))


class TestProcessing(unittest.TestCase):
    def test_total_computed(self):
        self.assertEqual(compute_total_minor(good_order()["items"]), 35000)

    def test_document_shape(self):
        doc = process_event(good_order(), now=1700000000)
        self.assertEqual(doc["total_minor"], 35000)
        self.assertEqual(doc["item_count"], 2)
        self.assertEqual(doc["risk_flags"], [])
        self.assertEqual(doc["processed_at"], 1700000000)
        self.assertEqual(doc["schema_version"], 1)

    def test_high_value_flag(self):
        doc = process_event(good_order(
            items=[{"sku": "big", "quantity": 1, "unit_price_minor": 60000000}]))
        self.assertIn("high-value", doc["risk_flags"])

    def test_guest_flag(self):
        doc = process_event(good_order(is_guest_checkout=True))
        self.assertIn("guest", doc["risk_flags"])

    def test_over_max_total_rejected(self):
        with self.assertRaises(OrderError):
            process_event(good_order(
                items=[{"sku": "huge", "quantity": 1,
                        "unit_price_minor": 10_000_000_01}]))


class TestBatch(unittest.TestCase):
    def test_mixed_batch(self):
        docs, rejected = process_batch([good_order(), {"bad": True},
                                        good_order(order_id="ord-1002")])
        self.assertEqual(len(docs), 2)
        self.assertEqual(len(rejected), 1)
        self.assertEqual(rejected[0]["index"], 1)
        self.assertIn("reason", rejected[0])

    def test_bad_event_never_sinks_batch(self):
        docs, rejected = process_batch([{"nope": 1}, good_order()])
        self.assertEqual(len(docs), 1)
        self.assertEqual(len(rejected), 1)

    def test_empty_batch(self):
        docs, rejected = process_batch([])
        self.assertEqual((docs, rejected), ([], []))


class TestHandler(unittest.TestCase):
    def test_handler_json_roundtrip(self):
        out = json.loads(handler(None, json.dumps([good_order()])))
        self.assertEqual(out["stored"], 1)
        self.assertEqual(out["rejected"], [])

    def test_handler_bad_json(self):
        with self.assertRaises(OrderError):
            handler(None, "not json")

    def test_handler_non_array(self):
        with self.assertRaises(OrderError):
            handler(None, '{"a": 1}')


if __name__ == "__main__":
    unittest.main()
