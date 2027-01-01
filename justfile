# List the recipes.
[private]
default:
    @just --list --unsorted

# Run all CI jobs.
ci: check-workflows fmt check clippy test doc build audit deny worker-check

audit:
    cargo audit

deny:
    cargo deny check

# Stage the Nix-built Worker for local Wrangler and packaging.
build-worker:
    #!/usr/bin/env bash
    set -euo pipefail
    out=$(devenv build --no-tui outputs.worker | jq -er '."outputs.worker"')
    rm -rf examples/worker/build
    cp -R "$out" examples/worker/build
    chmod -R u+w examples/worker/build

worker-check: build-worker
    cargo check --locked --manifest-path examples/worker/Cargo.toml --target wasm32-unknown-unknown

# Build the workspace.
build:
    cargo build --workspace --all-features --features octocrab/jwt-rust-crypto --locked

# Check formatting.
fmt:
    cargo fmt --all --check

# Check the workspace.
check:
    cargo hack check --workspace --feature-powerset --all-targets --locked

# Run clippy.
clippy:
    cargo hack clippy --workspace --each-feature --all-targets --locked -- --deny warnings

# Run tests.
test:
    cargo hack test --workspace --each-feature --locked

# Run rustdoc.
[env("RUSTDOCFLAGS", "--deny warnings")]
doc:
    cargo hack doc --package octoevents --each-feature --features 'octocrab?/jwt-rust-crypto' --no-deps --locked
    cargo hack doc --package octoevents-derive --each-feature --no-deps --locked

# Validate GitHub Actions workflows.
check-workflows:
    actionlint .github/workflows/*.yaml
