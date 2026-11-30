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
  studentHome = config.users.users.student.home;
in
{
  assertions = [
    {
      assertion = channel == "stable" && builtins.match "[0-9a-f]{40}" commit != null;
      message = "The classroom VS Code preload requires a stable channel and a full desktop commit.";
    }
  ];

  systemd.services.classroom-vscode-preload = {
    description = "Seed the student VS Code Server and course extensions";
    wantedBy = [ "sshd.service" ];
    before = [ "sshd.service" ];
    unitConfig.RequiresMountsFor = studentHome;
    environment = {
      inherit (config.environment.sessionVariables) NIX_LD NIX_LD_LIBRARY_PATH;
    };
    path = [
      pkgs.bash
      pkgs.coreutils
      pkgs.gnutar
      pkgs.gzip
      pkgs.jq
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = "student";
      UMask = "0077";
      TimeoutStartSec = "5min";
    };
    script = ''
      set -eu
      agent="$HOME/.vscode-server"
      if [ -e "$agent" ] || [ -L "$agent" ]; then
        echo "Keeping existing VS Code data at $agent."
        exit 0
      fi

      staged=$(mktemp -d "$HOME/.classroom-vscode.XXXXXX")
      trap 'rm -rf -- "$staged"' EXIT
      server="$staged/cli/servers/Stable-${commit}/server"
      bootstrap="$staged/code-${commit}"
      mkdir -p "$server"
      tar -xzf ${serverArchive} --strip-components=1 -C "$server"
      tar -xOzf ${bootstrapArchive} code > "$bootstrap"
      chmod 0700 "$bootstrap"

      jq -e --arg version ${lib.escapeShellArg version} \
        --arg commit ${lib.escapeShellArg commit} --arg channel ${lib.escapeShellArg channel} \
        '.version == $version and .commit == $commit and .quality == $channel' \
        "$server/product.json" > /dev/null
      test "$("$bootstrap" --version)" = ${lib.escapeShellArg "code ${version} (commit ${commit})"}
      VSCODE_AGENT_FOLDER="$staged" ${config.system.path}/bin/lab-install-extensions "$server/bin/code-server"

      # Both paths are in the student's home, so publishing the completed profile is atomic.
      if mv -T --update=none-fail -- "$staged" "$agent"; then
        trap - EXIT
        echo "Preloaded VS Code ${version} and the course extensions."
      elif [ -e "$agent" ] || [ -L "$agent" ]; then
        echo "Keeping VS Code data created at $agent during provisioning."
      else
        exit 1
      fi
    '';
  };
}
