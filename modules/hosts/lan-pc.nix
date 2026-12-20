{ pkgs, ... }:
{
  networking.networkmanager.ensureProfiles.profiles."pc-laptop" = {
    connection = {
      id = "pc-laptop";
      type = "ethernet";
      interface-name = "enp34s0";
      autoconnect = "true";
    };
    ipv4 = {
      method = "shared";
    };
    ipv6 = {
      method = "disabled";
    };
    ethernet = {
      wake-on-lan = 32768;
    };
  };

  systemd.services.wol-enp34s0 = {
    description = "Keep Wake-on-LAN (magic) enabled on enp34s0";
    after = [ "network.target" "NetworkManager.service" ];
    wantedBy = [ "multi-user.target" "halt.target" "poweroff.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.ethtool}/bin/ethtool -s enp34s0 wol g";
      ExecStop = "${pkgs.ethtool}/bin/ethtool -s enp34s0 wol g";
    };
  };

  environment.systemPackages =
  let
    wake-laptop = pkgs.writeShellApplication {
      name = "wake-laptop";
      runtimeInputs = with pkgs; [
        wakeonlan
      ];
      text = "wakeonlan -i 10.42.0.255 3c:97:0e:a6:4e:91";
    };

  in [
    wake-laptop
  ];
}
