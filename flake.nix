{
  description = "Tasmota Go library";

  # Inputs are tack pins (.tack/pins.toml); `tack update` moves them. These
  # placeholders exist only so a plain flake can `follows` them.
  inputs = {
    empty = {
      url = "file+https://raw.githubusercontent.com/NixOS/nixpkgs/619c39f6eac5d1ed6b8f073a9414baf7034b2356/nixos/tests/empty-file";
      flake = false;
    };
    nixpkgs.follows = "empty";
    go.follows = "empty";
    flake-utils.follows = "empty";
  };

  outputs =
    { ... }@args:
    let
      inputs = (import ./.tack) {
        overrides = args.tackOverrides or { };
        flakeInputs = args;
      };
      inherit (inputs) nixpkgs flake-utils;
      kn = inputs.kranix.lib;
      callApp = pkgs: kn.callGoApp pkgs inputs.go ./package.nix { };
    in
    {
      overlays.default = final: _: { tasmota = callApp final; };
    }
    # eachDefaultSystem still lists x86_64-darwin, which nixpkgs 26.11 dropped:
    # evaluating any output for it throws.
    // flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ] (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        tasmota = callApp pkgs;
        c = {
          inherit pkgs;
          root = ./.;
          pname = "tasmota-go";
          inherit (tasmota) vendorHash;
          # nixpkgs lags Go releases; kranix builds Go and its tools from this pin.
          goSource = inputs.go;
          package = tasmota;
        };
        tools = kn.goDevTools c;
      in
      {
        devShells.default = pkgs.mkShell {
          packages = [
            tools.go
            tools.golangci-lint
            tools.gopls
            tools.gofumpt
            tools.delve
            pkgs.prek
            pkgs.nixfmt
          ];

          shellHook = ''
            # Never fetch a toolchain. A go.mod ahead of the pinned Go must be a
            # clear error, not a silent download from go.dev outside the store.
            #
            # CGO_ENABLED is deliberately left alone: the CI coverage job runs
            # `go test -race` through `nix develop`, and -race requires cgo.
            export GOTOOLCHAIN=local
          '';
        };

        packages.default = tasmota;

        formatter = kn.formatter c;

        checks = {
          build = tasmota;
          gotest-race = kn.goTest (c // { goRace = true; });
          golangci-lint = kn.goLint c;
          formatting = kn.goFormat c;
        };
      }
    );
}
