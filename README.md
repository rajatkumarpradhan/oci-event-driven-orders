# oci-event-driven-orders

**Event-driven order intake and processing stack on Oracle Cloud
Infrastructure: API Gateway intake, OCI Streaming fan-out, an Events rule
pair, a Python order-worker Function, and an Autonomous JSON Database
store, all expressed as tested Terraform modules plus unit-tested function
code.**

## Deployment status (read this first)

**Nothing in this repo has been applied to a live OCI tenancy.** What has
actually run, in CI and locally:

- `terraform fmt -check`, `terraform init -backend=false`, `terraform validate`
  against the real OCI provider schema
- 7 `terraform test` runs (23 assertions) against a **mocked** OCI provider:
  private tiers, private-endpoint store, stream settings, event routing
  (created -> stream, failed -> function), function bounds, gateway routes,
  cross-module wiring
- 23 Python unit tests for the order worker (validation, totals, risk
  flags, batch semantics, handler) plus Terraform hygiene tests
- A batch demo piping a mixed good/bad batch through the worker CLI

Deploying for real needs a tenancy, an OCIR image build/push of the worker,
and operator review of every paid resource. That step has NOT happened yet.

## Flow

```
POST /v1/orders               (API Gateway, public intake; ingestion fn wired at deploy time)
        |  order.created.v1
        v                     (Events rule)
[ OCI Stream: orders ]  --poll-->  [ order-worker Function ]  --write-->  [ Autonomous JSON DB ]
        |  order.failed.v1                          ^
        +------------------ (Events rule) --invoke--+
```

The worker validates every event (schema, currency, integer quantities and
minor-unit prices), computes totals, flags high-value/guest orders, and
returns store documents. A malformed event never sinks a batch: it lands in
the `rejected` list with its reason.

## Modules

| Module | What it builds |
| --- | --- |
| `network` | VCN, public subnet (gateway), private function/db subnets, gateways, NSGs |
| `streaming` | Stream pool + orders stream (1 partition, 24h retention) |
| `events` | order-created -> stream (OSS), order-failed -> retry function (FAAS) |
| `functions` | Fn application (private subnet) + order-worker function (256MB, 120s) |
| `api_gateway` | Public gateway + /v1 deployment (POST /orders, GET /health) |
| `store` | Autonomous JSON Database, private endpoint, mTLS required |

## Run the checks

```
python -m unittest discover -s tests -v
terraform -chdir=terraform/environments/dev init -backend=false
terraform -chdir=terraform/environments/dev validate
terraform -chdir=terraform/environments/dev test
```

## Honest limits

- The API gateway deployment declares a stock-response backend for POST
  /orders; a live deployment swaps in the ingestion function reference.
  The README says so because that is the truth of the current state.
- The worker's Fn container image and OCIR push are CI follow-ups; the
  function code here is the exact code that would be packaged.
- Prices are integer minor units (paise/cents) by design; no floats touch
  money anywhere in the worker.
- The mocked `terraform test` runs prove wiring and settings, not real
  provisioning. First real `plan` output lands here when a tenancy run happens.
