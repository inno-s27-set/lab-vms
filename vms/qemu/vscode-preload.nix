{
  version,
  commit,
  channel,
  serverSha256,
  bootstrapSha256,
}:
{
  config,
  lib,
  modulesPath,
  pkgs,
  ...
}:
let
  fetchArchive =
    artifact: hash:
    pkgs.fetchurl {
      name = "${artifact}.tar.gz";
      url = "https://update.code.visualstudio.com/commit:${commit}/${artifact}/${channel}";
      sha256 = hash;
    };
  serverArchive = fetchArchive "server-linux-x64" serverSha256;
  bootstrapArchive = fetchArchive "cli-linux-x64" bootstrapSha256;
  student = config.users.users.student;
  agent = "${student.home}/.vscode-server";
  loader = pkgs.stdenv.cc.bintools.dynamicLinker;
  runtimeLibraries = lib.makeLibraryPath config.programs.nix-ld.libraries;
  profile =
    pkgs.runCommand "classroom-vscode-profile-${version}"
      {
        nativeBuildInputs = [
          pkgs.jq
          pkgs.patchelf
        ];
      }
      ''
        umask 077
        export HOME="$TMPDIR/home"
        export VSCODE_AGENT_FOLDER="$HOME/.vscode-server"
        server="$VSCODE_AGENT_FOLDER/cli/servers/Stable-${commit}/server"
        bootstrap="$VSCODE_AGENT_FOLDER/code-${commit}"
        mkdir -p "$server"
        tar -xzf ${serverArchive} --strip-components=1 -C "$server"
        tar -xOzf ${bootstrapArchive} code > "$bootstrap"
        chmod 0700 "$bootstrap"

        jq -e --arg version ${lib.escapeShellArg version} \
          --arg commit ${lib.escapeShellArg commit} --arg channel ${lib.escapeShellArg channel} \
          '.version == $version and .commit == $commit and .quality == $channel' \
          "$server/product.json" > /dev/null
        test "$( ${loader} --library-path ${runtimeLibraries} "$bootstrap" --version )" = \
          ${lib.escapeShellArg "code ${version} (commit ${commit})"}

        # Adapt the CLI to the build sandbox, then restore the upstream files for the guest.
        cp -p "$server/node" "$TMPDIR/node.original"
        cp -p "$server/bin/code-server" "$TMPDIR/code-server.original"
        patchShebangs --build "$server/bin/code-server"
        patchelf --set-interpreter ${loader} "$server/node"
        LD_LIBRARY_PATH=${runtimeLibraries} ${config.system.path}/bin/lab-install-extensions "$server/bin/code-server"
        mv "$TMPDIR/node.original" "$server/node"
        mv "$TMPDIR/code-server.original" "$server/bin/code-server"

        # Only ship install artifacts. Point the extension registry at the guest home.
        registry="$VSCODE_AGENT_FOLDER/extensions/extensions.json"
        jq --arg extensions ${lib.escapeShellArg "${agent}/extensions"} \
          'map(.location.path = ($extensions + "/" + .relativeLocation))' \
          "$registry" > "$registry.tmp"
        mv "$registry.tmp" "$registry"
        mkdir -p "$out"
        mv "$VSCODE_AGENT_FOLDER"/{cli,extensions,code-${commit}} "$out/"
      '';
in
{
  assertions = [
    {
      assertion = channel == "stable" && builtins.match "[0-9a-f]{40}" commit != null;
      message = "The classroom VS Code preload requires a stable channel and a full desktop commit.";
    }
  ];

  image.modules.qemu-efi =
    { config, pkgs, ... }:
    {
      # The pinned qemu-efi module does not expose the image builder's contents argument.
      system.build.image = lib.mkForce (
        import (modulesPath + "/../lib/make-disk-image.nix") {
          inherit lib config pkgs;
          inherit (config.virtualisation) diskSize;
          inherit (config.image) baseName format;
          partitionTableType = if config.image.efiSupport then "efi" else "legacy";
          contents = [
            {
              source = profile;
              target = agent;
              user = toString student.uid;
              group = toString config.users.groups.${student.group}.gid;
              # Restore owner write access after copying from the Nix store.
              mode = "Du=rwx,Dgo=,Fu=rwX,Fgo=";
            }
          ];
        }
      );
    };
}
