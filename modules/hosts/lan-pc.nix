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
  };
  networking.interfaces.enp34s0.wakeOnLan.enable = true;

  environment.systemPackages = let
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
