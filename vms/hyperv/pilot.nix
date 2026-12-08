{
  lib,
  ...
}:
{
  # Static allocation of the department pilot guest. The segment has no
  # DHCPv4 server: a DHCPDISCOVER from the Ubuntu guest on 2026-12-08 Moscow
  # received no offer. The department image used these exact settings, so the
  # installed guest must keep them or SSH access is lost.
  #
  # The guest was re-provisioned at 10.93.26.233 after the 10.93.26.232
  # install locked SSH out through group-writable /etc/classroom modes.
  networking = {
    useDHCP = lib.mkForce false;
    interfaces.eth0.ipv4.addresses = [
      {
        address = "10.93.26.233";
        prefixLength = 22;
      }
    ];
    defaultGateway = "10.93.24.1";
    nameservers = [
      "77.88.8.1"
      "77.88.8.8"
    ];
  };
}
