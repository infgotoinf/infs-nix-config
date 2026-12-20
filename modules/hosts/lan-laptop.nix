{ pkgs, ... }:
{
  networking.networkmanager.ensureProfiles.profiles."laptop-pc" = {
    connection = {
      id = "laptop-pc";
      type = "ethernet";
      interface-name = "enp0s25";
      autoconnect = "true";
    };
    ipv4 = {
      method = "auto";
    };
    ipv6 = {
      method = "disabled";
    };
    ethernet = {
      wake-on-lan = 32768;
    };
  };
  networking.interfaces.enp0s25.wakeOnLan.enable = true;

  systemd.services.wol-enp0s25 = {
    description = "Enable Wake-on-LAN (magic) on enp0s25";
    after = [ "network.target" "NetworkManager.service" ];
    wantedBy = [ "multi-user.target" "halt.target" "poweroff.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.ethtool}/bin/ethtool -s enp0s25 wol g";
      ExecStop = "${pkgs.ethtool}/bin/ethtool -s enp0s25 wol g";
    };
  };

  environment.systemPackages = let
    wake-pc = pkgs.writeShellApplication {
      name = "wake-pc";
      runtimeInputs = with pkgs; [
        wakeonlan
      ];
      text = "wakeonlan -i 10.42.0.255 d8:43:ae:42:89:48";
    };

  in [
    wake-pc
  ];
}
