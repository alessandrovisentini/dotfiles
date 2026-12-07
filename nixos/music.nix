{
  pkgs,
  settings,
  ...
}: {
  # Let Ardour lock memory
  security.pam.loginLimits = [
    {
      domain = "@audio";
      item = "memlock";
      type = "-";
      value = "unlimited";
    }
    {
      domain = "@audio";
      item = "rtprio";
      type = "-";
      value = "95";
    }
  ];

  # Setting LV2_PATH for the audio apps to find the plugins
  environment.sessionVariables.LV2_PATH = [
    "/etc/profiles/per-user/${settings.username}/lib/lv2"
    "/run/current-system/sw/lib/lv2"
  ];

  # Expose soundfonts
  environment.pathsToLink = ["/share/soundfonts"];

  users.users.${settings.username}.packages = with pkgs; [
    # Music
    musescore
    audacity
    transcribe
    tauon

    # CD ripping
    whipper
    cdrdao
    cdparanoia
    flac

    # Soundfonts
    soundfont-fluid
    soundfont-generaluser-gs
    soundfont-ydp-grand
  ];
}
