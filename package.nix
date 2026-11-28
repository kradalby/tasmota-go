# callPackage-style, so `.override { buildGoModule = …; }` swaps the Go.
{
  lib,
  buildGoModule,
}:
buildGoModule {
  pname = "tasmota";
  version = "0-unstable-2026-12-01";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./go.mod
      ./go.sum
      (lib.fileset.fileFilter (f: f.hasExt "go") ./.)
    ];
  };
  vendorHash = "sha256-qaS2PLxDCttfzJZrnz1d2Mk5oZ4a4uTZnQFjJe2CKek=";
  # "." holds the library tests; buildGoModule's check phase only runs subPackages.
  subPackages = [
    "."
    "cmd/tasmota"
  ];
  env.CGO_ENABLED = "0";
  meta = {
    description = "CLI tool for controlling Tasmota devices";
    homepage = "https://github.com/kradalby/tasmota-go";
    mainProgram = "tasmota";
  };
}
