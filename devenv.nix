{ config, pkgs, ... }:

{
  cachix.pull = [ "sagikazarmark-ci" ];

  packages = with pkgs; [
    just
    actionlint
    jq

    lld
    cargo-audit
    cargo-deny
    cargo-hack
    cargo-nextest
    cargo-release
    cargo-watch
  ];

  worker-build = {
    enable = true;
    cargoLock = ./examples/worker/Cargo.lock;
  };

  tasks."worker:install" = {
    cwd = "${config.git.root}/examples/worker";
    exec = "npm ci --ignore-scripts && just build-worker";
  };

  processes."worker:serve" = {
    cwd = "${config.git.root}/examples/worker";
    after = [ "worker:install" ];
    ports.http.allocate = 8787;
    ports.inspector.allocate = 9229;
    exec = let
      ports = config.processes."worker:serve".ports;
    in ''
      exec ./node_modules/.bin/wrangler dev --experimental-new-config --local \
        --ip 127.0.0.1 --port ${toString ports.http.value} \
        --inspector-port ${toString ports.inspector.value} --show-interactive-dev-session=false
    '';
  };

  languages = {
    javascript = {
      enable = true;
      npm.enable = true;
    };
    rust = {
      enable = true;
      channel = "stable";
      targets = [ "wasm32-unknown-unknown" ];
    };
  };

  outputs.worker = import ./worker.nix { inherit config pkgs; };
}
