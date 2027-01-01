import { bindings, defineConfig } from "cf/config";

export default defineConfig({
  worker: {
    name: "octoevents-worker-example",
    compatibilityDate: "2026-08-26",
    entrypoint: "build/index.js",
    env: {
      GITHUB_WEBHOOK_SECRET: bindings.secret(),
      RESTATE_OBJECT_URL: bindings.text(
        process.env.RESTATE_OBJECT_URL ?? "http://localhost:8080/GitHubInstallation",
      ),
    },
  },
});
