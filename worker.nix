{ config, pkgs }:

config.worker-build.import ./examples/worker {
  src = pkgs.lib.fileset.toSource {
    root = ./.;
    fileset = pkgs.lib.fileset.unions [
      ./Cargo.lock
      ./Cargo.toml
      ./README.md
      ./derive
      ./examples/axum.rs
      ./examples/dispatcher.rs
      ./examples/observability.rs
      ./examples/policy_seam.rs
      ./examples/quickstart.rs
      ./examples/worker/Cargo.lock
      ./examples/worker/Cargo.toml
      ./examples/worker/src
      ./src
    ];
  };
  buildAndTestSubdir = "examples/worker";
  cargoRoot = "examples/worker";
}
