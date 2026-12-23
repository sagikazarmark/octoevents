# Octoevents Cloudflare Worker example

**Verify a GitHub App webhook with [octoevents](../../README.md) and forward it to [Restate](https://restate.dev).**

Start with a signed `ping`. It needs neither a GitHub App nor a Restate
server. Then send an installation event to see where forwarding begins.

[Project](../../README.md) · [Documentation](../../docs/guide.md) · [API reference](https://docs.rs/octoevents)

## Run locally

Use Rust, Node.js and npm. This standalone package uses `worker` 0.8,
so it needs the 0.8 series of `worker-build`. Run these commands from
`examples/worker/`:

```bash
rustup target add wasm32-unknown-unknown
cargo install worker-build --version 0.8.7 --locked
```

Add `GITHUB_WEBHOOK_SECRET=development-secret` to the local `.dev.vars`
file, creating it if needed. Use this example value only for the local
requests below. Start the server:

```bash
npx wrangler dev
```

### Verify a ping

In another Bash terminal with `curl` and OpenSSL, send a signed request.
Use the address printed by Wrangler if your port differs.

```bash
send_event() {
  local signature
  signature=$(printf '%s' "$2" | openssl dgst -sha256 -hmac development-secret | sed 's/^.* //')
  curl -i http://localhost:8787 \
    -H 'content-type: application/json' \
    -H "x-github-event: $1" \
    -H 'x-github-delivery: 72d3162e-cc78-11e3-81ab-4c9367dc0958' \
    -H "x-hub-signature-256: sha256=$signature" \
    --data-binary "$2"
}
send_event ping '{"zen":"Keep it simple."}'
```

Expect **204**. The receiver verifies the signature and answers `ping`
before dispatch, so this check works even when Restate is offline.

### Forward an installation event

In the same terminal, use the function again:

```bash
send_event installation '{"action":"created","installation":{"id":42,"account":{"login":"octocat"}},"sender":{"id":1,"login":"octocat"}}'
```

Without Restate, expect **500** and a forwarding error in the Wrangler
console. For **204**, run a `GitHubInstallation` virtual object whose
`receive` handler accepts the forwarded envelope at the URL below.

## Configuration

| Variable | Required | Description |
|---|---|---|
| `GITHUB_WEBHOOK_SECRET` | All requests | The Worker reads this secret binding on each request. Keep it in `.dev.vars` locally. |
| `RESTATE_OBJECT_URL` | All requests | [wrangler.toml](wrangler.toml) sets `http://localhost:8080/GitHubInstallation`. Only forwarded events need the service running. |

## How it works

1. The [Worker](src/lib.rs) verifies the incoming request and creates an `Envelope`.
2. `Forward` posts the serialized envelope to `{RESTATE_OBJECT_URL}/42/receive` for installation `42`. A missing installation ID or a failed POST stops dispatch.
3. After a successful POST, `InstallationLog` handles the installation event. On failure, the console shows the delivery ID and error chain.

## Troubleshooting

| Problem | Solution |
|---|---|
| `401` | Match the local secret to the one in `send_event`. Sign exactly the bytes you send. |
| `400` | Check the JSON content type, delivery headers and payload. |
| `500` | Check the console for a missing installation ID, unreachable ingress or non-2xx response. A repository webhook forwarded by `gh webhook forward` lacks the required installation ID. |
| The editor reports a `!Send` future | Set `rust-analyzer.cargo.target` to `wasm32-unknown-unknown`. The Worker awaits JavaScript promises. Check with `cargo check --target wasm32-unknown-unknown`. |

## Limitations

The sample sends no destination credentials. Only accept forwarded envelopes
from an authorized Worker. Deserialization does not verify GitHub's signature again.

## Further reading

- [Protect the forwarding hop](../../docs/security.md#trusted-internal-forwarding)
- [Connect a GitHub App and deploy the Worker](../../docs/worker-deployment.md)
