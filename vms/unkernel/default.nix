{ nixpkgsPath ? import ./nix/pinned-nixpkgs.nix }:

import ./nix/build-image.nix {
  inherit nixpkgsPath;
  provisionScript = ./guest/provision-ssh.sh;
  readinessCheck = ''
    systemctl is-active --quiet lab-control.service
    runuser -u student -- test -w /home/student
  '';
  modules = [
    {
      # The pinned Node kernel uses this host-only transport for VM commands.
      systemd.services.lab-control = {
        wantedBy = [ "multi-user.target" ];
        after = [ "local-fs.target" ];
        serviceConfig = {
          ExecStart = "/usr/bin/kwbox tty serve";
          Restart = "on-failure";
          Environment = "PATH=/run/current-system/sw/bin:/run/wrappers/bin:/usr/bin:/bin";
        };
      };
    }
  ];
}
