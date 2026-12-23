# octoevents

[![CI](https://img.shields.io/github/actions/workflow/status/sagikazarmark/octoevents/ci.yaml?style=flat-square&label=CI)](https://github.com/sagikazarmark/octoevents/actions/workflows/ci.yaml)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/sagikazarmark/octoevents/badge?style=flat-square)](https://securityscorecards.dev/viewer/?uri=github.com/sagikazarmark/octoevents)
[![crates.io](https://img.shields.io/crates/v/octoevents?style=flat-square)](https://crates.io/crates/octoevents)
[![docs.rs](https://img.shields.io/docsrs/octoevents?style=flat-square)](https://docs.rs/octoevents)
[![Rust version](https://img.shields.io/crates/msrv/octoevents?style=flat-square)](https://crates.io/crates/octoevents)

**Receive and verify GitHub webhooks in Rust.**

Turn an incoming request into an `Envelope` containing the verified payload
bytes and metadata from the request headers. Handle it directly or use a
`Dispatcher` to route events such as `issues.opened` to your Rust functions.

[Examples](examples/) · [Documentation](#documentation) · [API reference](https://docs.rs/octoevents)

## Features

- 🔏 **Signature verification** — Authenticate the exact request body before decoding it.
- 🧭 **Event routing** — Match an event kind, an action, or a combination of both.
- 🦀 **Typed payloads** — Read just the fields you need with Serde or use octocrab's models.
- 📦 **Portable envelopes** — Save verified deliveries for later processing or forward them to a trusted service.
- 🔎 **Observability** — Trace verification and dispatch without exposing diagnostic details in HTTP responses.

## Crates

| Crate | Description | Version | Documentation |
|---|---|---|---|
| [`octoevents`](src/) | Receive, verify, and dispatch deliveries. Install this crate. | [![crates.io](https://img.shields.io/crates/v/octoevents?style=flat-square)](https://crates.io/crates/octoevents) | [![docs.rs](https://img.shields.io/docsrs/octoevents?style=flat-square)](https://docs.rs/octoevents) |
| [`octoevents-derive`](derive/) | Provides `#[derive(Payload)]`, re-exported by `octoevents` by default. | [![crates.io](https://img.shields.io/crates/v/octoevents-derive?style=flat-square)](https://crates.io/crates/octoevents-derive) | [![docs.rs](https://img.shields.io/docsrs/octoevents-derive?style=flat-square)](https://docs.rs/octoevents-derive) |

## Quick start

Create a local axum server. It verifies the payload signature and prints a
thank-you for an opened issue. It does not post a comment or authorize actions
on GitHub.

```bash
cargo new webhook-demo
cd webhook-demo
cargo add axum
cargo add octoevents --features tower
cargo add tokio --features macros,net,rt-multi-thread
```

Replace `src/main.rs` with:

```rust,no_run
use axum::{Router, routing::post_service};
use octoevents::{
    Action, BoxError, Dispatcher, EventKind, EventMeta, Verifier,
    WebhookReceiverBuilder, WebhookSecret,
};

async fn thank(meta: EventMeta) -> Result<(), BoxError> {
    let sender = meta.sender.map(|s| s.login).unwrap_or_default();
    println!("Thank you for your contribution, @{sender}! :)");
    Ok(())
}

#[tokio::main]
async fn main() -> Result<(), BoxError> {
    let secret = std::env::var("GITHUB_WEBHOOK_SECRET")?;
    let dispatcher = Dispatcher::builder()
        .on((EventKind::Issues, Action::Opened), thank)
        .build();
    let verifier = Verifier::new(WebhookSecret::new(secret));
    let webhook = WebhookReceiverBuilder::new(verifier).build(dispatcher);

    let app = Router::new().route("/webhook", post_service(webhook));
    let listener = tokio::net::TcpListener::bind("127.0.0.1:3000").await?;
    axum::serve(listener, app).await?;
    Ok(())
}
```

Start the server with a local test secret. For a real webhook, supply the
matching secret from your configuration instead.

```bash
GITHUB_WEBHOOK_SECRET=development-secret cargo run
```

The server listens for `POST /webhook` on `127.0.0.1:3000`. For a signed
`issues.opened` delivery from `octocat`, the terminal prints
`Thank you for your contribution, @octocat! :)`.

Successful, unmatched and default `ping` deliveries receive 204.
A handler or input-decode error receives 500; refused requests receive 400, 401 or 413.
Responses have no body.
Enable [observability](docs/observability.md) to see errors and refusals.

**Next:** [forward a real GitHub delivery](docs/guide.md#try-it), or
[test without GitHub](docs/guide.md#testing-without-github).

## Examples

From a checkout, set `GITHUB_WEBHOOK_SECRET` for the HTTP servers. The
observability example runs entirely in memory.

| Example | Description | Run |
|---|---|---|
| [Quick start](examples/quickstart.rs) | Run the server above. | `cargo run --example quickstart --features tower` |
| [Single handler](examples/axum.rs) | Handle an envelope without a dispatcher. | `cargo run --example axum --features tower` |
| [Dispatcher](examples/dispatcher.rs) | Route by kind and action with fallback handlers. | `cargo run --example dispatcher --features tower` |
| [Policy](examples/policy_seam.rs) | Apply application policy around the dispatcher. | `cargo run --example policy_seam --features tower,octocrab` |
| [Observability](examples/observability.rs) | Inspect tracing output without GitHub. | `cargo run --example observability --features tracing` |
| [Cloudflare Worker](examples/worker/README.md) | Verify a ping locally, then forward an installation event to Restate. | [Run with Wrangler](examples/worker/README.md#run-locally) |

## Documentation

| I want to… | Start here |
| --- | --- |
| Understand the types and lifecycle | [API concepts](https://docs.rs/octoevents/latest/octoevents/#concepts), [glossary](docs/glossary.md) |
| Integrate handlers, routing or another transport | [Integration guide](docs/guide.md) |
| Migrate from Probot | [Migration table](docs/guide.md#migrating-from-probot) |
| Diagnose a refused or failed delivery | [Observability](docs/observability.md) |
| Persist, deduplicate and recover work | [Durable receipt and recovery](docs/recovery.md) |
| Review authorization or rotate secrets | [Security](docs/security.md) |
| Run on Cloudflare Workers | [Local example](examples/worker/README.md) · [Deployment guide](docs/worker-deployment.md) |
| Upgrade | [Release notes](https://github.com/sagikazarmark/octoevents/releases) |

## Feature flags

| Feature | Default | Description |
|---|:---:|---|
| `derive` | ✅ | Declare a Serde view's event kind with `#[derive(Payload)]`. |
| `http-body` | ✅ | Receive a streaming `http::Request`. |
| `octocrab` | | Decode octocrab's webhook payload types. |
| `tower` | | Mount the receiver as a Tower service; enables `http-body`. |
| `tracing` | | Emit receive, verify, and dispatch spans and failed-delivery events. |

With defaults disabled, verification, envelopes, dispatch, and `receive_bytes`
remain available. See the [API feature reference](https://docs.rs/octoevents/latest/octoevents/#features)
for the octocrab backend requirements.

## Platform support

The core performs no network I/O. Use a native HTTP server such as axum, or
build for `wasm32-unknown-unknown` with the [Cloudflare Worker example](examples/worker/README.md).
Your transport owns paths, methods, timeouts, and concurrency.

## Compatibility

`octoevents` and its derive macro ship together. Before 1.0, minor releases
can change the public API and [envelope wire format](https://docs.rs/octoevents/latest/octoevents/struct.Envelope.html#wire-format).
Review the [release notes](https://github.com/sagikazarmark/octoevents/releases)
before upgrading. There is no guaranteed long-term support window.

The [manifest](Cargo.toml) declares the minimum Rust version. Dependencies may
require a newer compiler; check your lockfile with the deployment toolchain.
Using [octocrab payloads](docs/guide.md#octocrab-payloads) ties your handlers
to its compatible release line, including pre-1.0 minor versions.

## Security considerations

- Signatures authenticate **payload bytes**, not the delivery ID, event name, or target headers.
  Routing and successful decoding are not authorization.
- Delivery-ID deduplication handles GitHub redelivery, not adversarial replay
  of a captured payload under another ID.
- The default 25 MiB body limit bounds accumulated payload length, not total process memory.
  Configure transport timeouts and concurrency separately.
- GitHub does not automatically redeliver failures. This receiver neither sends
  webhooks nor requests redelivery. Plan for [durable receipt and recovery](docs/recovery.md).

Read the [security and authorization guide](docs/security.md) for trust boundaries,
secret rotation, and trusted internal forwarding.

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <https://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.

### Contribution

Unless you explicitly state otherwise, any contribution intentionally submitted
for inclusion in the work by you, as defined in the Apache-2.0 license, shall be
dual licensed as above, without any additional terms or conditions.
