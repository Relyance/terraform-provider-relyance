---
page_title: "relyance Provider"
description: |-
  Manages Relyance tenant configuration. v1 covers integration connections (the integrations-api surface). Authenticates as a tenant OAuth client via client_credentials with either a client secret or a private_key_jwt assertion.
---

# Relyance Provider

Manage your [Relyance AI](https://www.relyance.ai) integration connections as code:
connect data sources — AWS, Google Cloud, SaaS vendors, or your own APIs — to Relyance,
configure their credentials and scan capabilities, and keep every connection reviewable,
repeatable, and rotated on your schedule.

- **Secrets never touch Terraform state.** Credential fields use Terraform's
  [write-only arguments](https://developer.hashicorp.com/terraform/language/resources/ephemeral#write-only-arguments):
  they are sent to Relyance and stored in its secret store, never in state or plan files.
- **The catalog is your schema.** The
  [`relyance_integration_vendor`](https://registry.terraform.io/providers/Relyance/relyance/latest/docs/data-sources/integration_vendor)
  data source tells you each vendor's auth methods and fields — including which fields are
  secret — so you never guess field names.
- **Validation at plan time.** Credential configuration is checked against Relyance's
  side-effect-free validation endpoint during `terraform plan` (on by default), so mistakes
  surface before an apply.

Requires Terraform **>= 1.11** (write-only arguments).

## Quick start

```terraform
terraform {
  required_providers {
    relyance = {
      source  = "relyance/relyance"
      version = "~> 1.0"
    }
  }
}

provider "relyance" {
  client_id     = var.relyance_client_id
  client_secret = var.relyance_client_secret
}

# Read the vendor's auth methods and field schema from the live catalog —
# each field reports whether it is secret.
data "relyance_integration_vendor" "s3" {
  vendor = "aws_s3"
}

resource "relyance_integration_connection" "s3" {
  vendor = "aws_s3"
  name   = "Production data lake"

  auth = {
    method = "iam-role-s3-inventory"
    params = {
      account_id = "123456789012"
      role_name  = "RelyanceS3InventoryRole"
      region     = "us-east-1"
    }
    # Secret fields are write-only: sent to Relyance, never stored in state.
    secrets_wo         = { external_id = var.s3_external_id }
    secrets_wo_version = 1
  }

  scans = {
    "data-inspection" = { enabled = true }
  }
}
```

For per-vendor walkthroughs — AWS (account/organization scans, S3, RDS, DynamoDB), Google
Cloud (organization scan, Cloud Storage, BigQuery, Bigtable), Snowflake, Salesforce
machine-to-machine OAuth, and API-key vendors — see the
[Setting up integrations by type](https://registry.terraform.io/providers/Relyance/relyance/latest/docs/guides/integration-setup)
guide.

## Authentication

The provider authenticates as a **tenant OAuth client** using the OAuth 2.0
`client_credentials` grant. Create a client in the Relyance application (an admin can
generate one from the OAuth credentials screen) and pick a role:

- **Integration Configuration Management** — full connection management; use this for
  `terraform apply`.
- **Integration Configuration Viewer** — read-only; suited to audit tooling and plan-only
  CI credentials.

Two client authentication methods are supported (configure exactly one):

- `client_secret` — the client secret issued alongside the client id.
- `jwk_json` — a private JWK for `private_key_jwt` client assertions (RFC 7523), for
  organizations that prefer asymmetric keys over shared secrets.

```terraform
provider "relyance" {
  # The default is https://api.relyance.ai (US). For EU workspaces, set
  # endpoint = "https://api.eu1.relyance.ai" or use RELYANCE_ENDPOINT.
  client_id = var.relyance_client_id

  # One of client_secret / jwk_json (private_key_jwt):
  client_secret = var.relyance_client_secret
}
```

All provider arguments can also come from the environment, which keeps credentials out of
configuration entirely:

| Argument        | Environment variable       |
|-----------------|----------------------------|
| `endpoint`      | `RELYANCE_ENDPOINT`        |
| `client_id`     | `RELYANCE_CLIENT_ID`       |
| `client_secret` | `RELYANCE_CLIENT_SECRET`   |
| `jwk_json`      | `RELYANCE_JWK_JSON`        |
| `audience`      | `RELYANCE_AUDIENCE`        |

## How secrets are handled

Non-secret auth fields go in `auth.params` (stored in state, fully diffable). Secret fields
go in `auth.secrets_wo`, which is **write-only**: values are sent to Relyance and persisted
in its secret store, and are never written to Terraform state or plan files. Because
write-only values cannot be diffed, rotating a secret is explicit — change the value **and
bump `auth.secrets_wo_version`** to have Terraform re-send it. The server-computed
`auth.credentials_fingerprint` attribute changes whenever stored credentials change, giving
you drift visibility without exposing material.

## What's available

- [`relyance_integration_connection` (resource)](https://registry.terraform.io/providers/Relyance/relyance/latest/docs/resources/integration_connection)
  — a vendor connection: naming, auth, scan capabilities, business-node mapping, lifecycle,
  and import (`<vendor>/<connection_id>`).
- [`relyance_integration_vendor` (data source)](https://registry.terraform.io/providers/Relyance/relyance/latest/docs/data-sources/integration_vendor)
  — a vendor's auth methods and field schemas, including which fields are secret.
- [`relyance_integration_connection` (data source)](https://registry.terraform.io/providers/Relyance/relyance/latest/docs/data-sources/integration_connection)
  — read a connection Terraform doesn't own (e.g. a browser-authorized OAuth vendor) and
  gate on its live status.
- [`relyance_business_nodes` (data source)](https://registry.terraform.io/providers/Relyance/relyance/latest/docs/data-sources/business_nodes)
  — look up business nodes by name instead of record id.

<!-- schema generated by tfplugindocs -->
## Schema

### Optional

- `audience` (String) Token audience. Default api://identity — the edge gateway exchanges per-route; override only for testing. Env: RELYANCE_AUDIENCE
- `client_id` (String) Tenant OAuth client id. Env: RELYANCE_CLIENT_ID
- `client_secret` (String, Sensitive) OAuth client secret (client_secret_post). Conflicts with jwk_json. Env: RELYANCE_CLIENT_SECRET
- `endpoint` (String) Relyance API host. Defaults to https://api.relyance.ai (US). For EU workspaces, use https://api.eu1.relyance.ai. Env: RELYANCE_ENDPOINT
- `jwk_json` (String, Sensitive) Private JWK (JSON) for private_key_jwt client authentication. Conflicts with client_secret. Env: RELYANCE_JWK_JSON
- `retry_max` (Number) Max retries for 429/5xx (default 3). Env: RELYANCE_RETRY_MAX
- `retry_wait_max_seconds` (Number) Maximum retry backoff (default 30).
- `retry_wait_min_seconds` (Number) Minimum retry backoff (default 1).
- `scopes` (List of String) Scope slugs to request on the token. Usually unnecessary: authorization is permission-based server-side.
- `timeout_seconds` (Number) HTTP client timeout in seconds (default 60). A non-positive value is clamped to the default — the timeout cannot be disabled. Env: RELYANCE_TIMEOUT_SECONDS
- `user_agent_suffix` (String) Appended to the User-Agent header.
- `validate_on_plan` (Boolean) Call the side-effect-free server validation endpoint during plan when auth values are fully known (default true). Validation errors then surface at plan time instead of apply time.
