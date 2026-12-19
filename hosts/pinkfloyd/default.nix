{ pkgs, ... }:

{
  hardware.sane.enable = true;
  # Remote desktop.
  networking.firewall.allowedTCPPorts = [ 3389 ];

  services = {
    desktopManager.plasma6.enable = true;
    openssh.settings.PasswordAuthentication = true;

    displayManager.autoLogin = {
      enable = true;
      user = "michel";
    };

    ipp-usb.enable = true;
    printing.drivers = with pkgs; [ samsung-unified-linux-driver ];
  };

  users.users.michel = {
    description = "Michel";

    extraGroups = [
      "audio"
      "lp"
      "networkmanager"
      "pipewire"
      "scanner"
      "wheel"
    ];

    isNormalUser = true;

    packages = with pkgs; [
      freecad
      hydrogen
      metronome
      musescore
      qgis
      qpwgraph
    ];
  };

  system.stateVersion = "25.05";
}
