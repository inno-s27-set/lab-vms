{
  config,
  lib,
  pkgs,
  ...
}:
let
  pin = {
    version = "1.148.0";
    commit = "661626d0e72f97806550790a98fb87116c9db825";
    channel = "stable";
    archives = {
      x86_64-linux = {
        artifact = "linux-x64";
        serverSha256 = "4d1e2a075a35c177e583625196c7ce18271fe18a6f138f6bec5ad76b4cb4ec9e";
        bootstrapSha256 = "a3ea5f932f6b4b20e880649e2cdce21eb6025278a95afe8e6cee5ca70a2eba51";
      };
      aarch64-linux = {
        artifact = "linux-arm64";
        serverSha256 = "489b4132a10cf3f2e4ecd5570f0a010b7117bcd9281147a368010b6bb0aa19d7";
        bootstrapSha256 = "6a30aefb0a7a74588d2367e6e3733144deddb62aeb2105c8979b21d6524ce785";
      };
    };
  };
  system = pkgs.stdenv.hostPlatform.system;
  archive = pin.archives.${system} or (throw "The VS Code preload does not support ${system}.");
  fetchArchive =
    name: hash:
    pkgs.fetchurl {
      name = "${name}.tar.gz";
      url = "https://update.code.visualstudio.com/commit:${pin.commit}/${name}/${pin.channel}";
      sha256 = hash;
    };
  serverArchive = fetchArchive "server-${archive.artifact}" archive.serverSha256;
  bootstrapArchive = fetchArchive "cli-${archive.artifact}" archive.bootstrapSha256;
  student = config.users.users.student;
  studentGroup = config.users.groups.${student.group};
  agent = "${student.home}/.vscode-server";
  loader = pkgs.stdenv.cc.bintools.dynamicLinker;
  runtimeLibraries = lib.makeLibraryPath config.programs.nix-ld.libraries;
  profileTree =
    pkgs.runCommand "classroom-vscode-profile-${pin.version}"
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
        server="$VSCODE_AGENT_FOLDER/cli/servers/Stable-${pin.commit}/server"
        bootstrap="$VSCODE_AGENT_FOLDER/code-${pin.commit}"
        mkdir -p "$server"
        tar -xzf ${serverArchive} --strip-components=1 -C "$server"
        tar -xOzf ${bootstrapArchive} code > "$bootstrap"
        chmod 0700 "$bootstrap"

        jq -e --arg version ${lib.escapeShellArg pin.version} \
          --arg commit ${lib.escapeShellArg pin.commit} --arg channel ${lib.escapeShellArg pin.channel} \
          '.version == $version and .commit == $commit and .quality == $channel' \
          "$server/product.json" > /dev/null
        test "$( ${loader} --library-path ${runtimeLibraries} "$bootstrap" --version )" = \
          ${lib.escapeShellArg "code ${pin.version} (commit ${pin.commit})"}

        # Adapt the CLI to the build sandbox, then restore the upstream files for the guest.
        cp -p "$server/node" "$TMPDIR/node.original"
        cp -p "$server/bin/code-server" "$TMPDIR/code-server.original"
        patchShebangs --build "$server/bin/code-server"
        patchelf --set-interpreter ${loader} "$server/node"
        LD_LIBRARY_PATH=${runtimeLibraries} ${config.system.build.labVscodeExtensions}/bin/lab-install-extensions "$server/bin/code-server"
        mv "$TMPDIR/node.original" "$server/node"
        mv "$TMPDIR/code-server.original" "$server/bin/code-server"

        # Only ship install artifacts. Point the extension registry at the guest home.
        registry="$VSCODE_AGENT_FOLDER/extensions/extensions.json"
        jq --arg extensions ${lib.escapeShellArg "${agent}/extensions"} \
          'map(.location.path = ($extensions + "/" + .relativeLocation))' \
          "$registry" > "$registry.tmp"
        mv "$registry.tmp" "$registry"
        mkdir -p "$out"
        mv "$VSCODE_AGENT_FOLDER"/{cli,extensions,code-${pin.commit}} "$out/"
      '';
  seed = pkgs.writeShellApplication {
    name = "lab-seed-vscode";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      target=${lib.escapeShellArg agent}
      if [ -e "$target" ]; then
        exit 0
      fi
      install -d -m 0750 -o ${toString student.uid} -g ${toString studentGroup.gid} \
        ${lib.escapeShellArg student.home}
      install -d -m 0700 -o ${toString student.uid} -g ${toString studentGroup.gid} "$target"
      cp -a --no-preserve=ownership ${profileTree}/. "$target"/
      chown -R ${toString student.uid}:${toString studentGroup.gid} "$target"
      chmod -R u+rwX,go-rwx "$target"
    '';
  };
in
{
  assertions = [
    {
      assertion = builtins.elem system (builtins.attrNames pin.archives);
      message = "The VS Code preload supports x86_64-linux and aarch64-linux guests.";
    }
    {
      assertion = pin.channel == "stable" && builtins.match "[0-9a-f]{40}" pin.commit != null;
      message = "The VS Code preload requires a stable channel and a full desktop commit.";
    }
  ];

  system.build.labVscodePreload = {
    source = profileTree;
    target = agent;
    user = toString student.uid;
    group = toString studentGroup.gid;
    # Restore owner write access after copying from the Nix store.
    mode = "Du=rwx,Dgo=,Fu=rwX,Fgo=";
  };

  # Seed the persistent student home on first boot for guests that cannot bake
  # the profile into the disk image, such as Node Unkernel and department VMs.
  systemd.services.lab-vscode-preload = {
    description = "Seed the preinstalled VS Code Server and course extensions";
    wantedBy = [ "multi-user.target" ];
    before = [ "sshd.service" ];
    after = [ "local-fs.target" ] ++ lib.optional (config.fileSystems ? "/home") "home.mount";
    requires =
      lib.optional (config.fileSystems ? "/home") "home.mount"
      ++ lib.optional (config.systemd.services ? lab-storage) "lab-storage.service";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = "${seed}/bin/lab-seed-vscode";
  };
}
