{
  pkgs,
  module,
  files,
}:
let
  source = pkgs.lib.fileset.toSource {
    root = ./.;
    fileset = pkgs.lib.fileset.unions (
      [ ./student-rebuild.nix ./pinned-rebuild.nix ] ++ files
    );
  };
in
pkgs.runCommand "course-nixos-configuration" { } ''
  mkdir -p "$out"
  cp -r ${source}/. "$out/"
  cat > "$out/configuration.nix" <<'EOF'
  { pkgs, ... }:
  {
    imports = [ ./${module} ];

    # Add your packages and NixOS settings here.
    # environment.systemPackages = [ pkgs.hello ];
  }
  EOF
''
