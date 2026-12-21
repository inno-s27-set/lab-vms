{ pkgs, ... }:
let
  bundle = import ./. { inherit pkgs; };
in
{
  systemd.user.services.lab-images = {
    description = "Load the offline lab images into student Docker";
    wantedBy = [ "default.target" ];
    requires = [ "docker.service" ];
    after = [ "docker.service" ];
    unitConfig.ConditionUser = "student";
    path = [ pkgs.docker ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      Environment = "DOCKER_HOST=unix://%t/docker.sock";
      WorkingDirectory = bundle;
      TimeoutStartSec = "10min";
    };
    script = builtins.readFile ./load.sh;
  };
}
