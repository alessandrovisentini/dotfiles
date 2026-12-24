{
  pkgs,
  settings,
  ...
}: {
  # Sound server
  security.rtkit.enable = true;

  # Low latency pipewire (but still usable)
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;

    extraConfig.pipewire.adjust-sample-rate = {
      "context.properties" = {
        "default.clock.rate" = 48000;
        "default.clock.min-quantum" = 256;
        "default.clock.quantum" = 512;
        "default.clock.max-quantum" = 2048;
      };
    };
  };

  users.users.${settings.username}.packages = with pkgs; [
    # Routing + effects
    easyeffects
    qpwgraph

    # Music player
    termusic
  ];
}
