# Deploy the GitHub App webhook Worker

Start with the [local Worker example](../examples/worker/README.md).
For real deliveries, use a GitHub App webhook. A repository webhook
does not provide the installation ID used to select a Restate object.

## Prepare the destination

Choose a Restate ingress the Worker can reach. The local `localhost` default
in [wrangler.toml](../examples/worker/wrangler.toml) only works in development.
The `GitHubInstallation` virtual object's `receive` handler must accept the
serialized `Envelope` as JSON at `/{installation_id}/receive` under that
object's URL and return a 2xx response on success.

Before exposing the ingress, configure it to authenticate and authorize
the Worker. Add the matching request credentials to the
[forwarding code](../examples/worker/src/lib.rs). The example sends none.
An envelope is trusted internal data; decoding it does not verify the
original signature. See [trusted internal forwarding](security.md#trusted-internal-forwarding).

## Configure the Worker

From `examples/worker/`, sign in to your Cloudflare account. At the secret
prompt, enter the webhook secret configured for your GitHub App.

```bash
npx wrangler login
npx wrangler secret put GITHUB_WEBHOOK_SECRET
```

Replace the example hostname with your ingress before deploying:

```bash
npx wrangler deploy --var RESTATE_OBJECT_URL:https://restate.example.com/GitHubInstallation
```

Alternatively, put `RESTATE_OBJECT_URL` in `[env.<name>.vars]` in
`wrangler.toml` and use the same `--env <name>` for both the secret and
deployment commands. Keep `GITHUB_WEBHOOK_SECRET` out of the config file.

## Check delivery

Set the GitHub App's webhook URL to the deployed Worker URL. To try a
local Worker instead, point the App at a tunnel to `wrangler dev`.

The initial `ping` should return **204**. To verify the entire path,
check a delivery with an installation ID and confirm that Restate received
it. Run `npx wrangler tail` to match failures to GitHub delivery IDs.
An event without an installation ID, such as `github_app_authorization`,
cannot be forwarded by this example.
