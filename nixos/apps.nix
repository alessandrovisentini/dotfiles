{
  lib,
  pkgs,
  settings,
  ...
}: let
  unstable = import (fetchTarball "https://github.com/NixOS/nixpkgs/archive/nixos-unstable.tar.gz") {
    config.allowUnfree = true;
  };

  # Temporary: nixos-unstable's discord 1.0.171 can't find its modules. Same fix as nixpkgs
  # commit 6199c76f81d2; switch to plain unstable.discord once the channel includes it.
  discord-fixed = unstable.discord.override {
    unwrappedDiscord = unstable.discord.unwrappedDiscord.overrideAttrs (old: {
      nativeBuildInputs = old.nativeBuildInputs ++ [unstable.jq];
      postInstall =
        old.postInstall
        + ''
          jq --arg root "$out/opt/Discord/modules" '. + {disableUpdater: true, localModulesRoot: $root}' \
            "$out/opt/Discord/resources/build_info.json" > build_info.json
          install -m444 build_info.json "$out/opt/Discord/resources/build_info.json"

          # Camera effects go black: the voice module opens its model files "rb+",
          # which fails in the read-only store. Make that mode "rb".
          LC_ALL=C sed -i 's/wb+\x00rb+\x00/wb+\x00rb\x00\x00/' \
            "$out/opt/Discord/modules/discord_voice/discord_voice.node"
        '';
    });
  };
in {
  environment.systemPackages = with pkgs; [
    # CLI utilities
    nano
    wget
    htop
    fastfetch
    wl-screenrec
    wl-clipboard
    gcc
    dig
    traceroute
    ripgrep
    fzf
    ffmpeg
    unzip
    zip

    # Development
    nodejs
    cargo
    go
    python314
    docker-compose
    delta
    jq
    gnumake
    tree-sitter
    markdownlint-cli
    alejandra
    gh
  ];

  virtualisation.docker.enable = true;
  virtualisation.podman.enable = true;

  programs.nix-ld.enable = true; # run normal linux binaries
  services.fwupd.enable = true;

  programs.gnupg.agent.enable = true;

  users.users.${settings.username}.packages = with pkgs; [
    alacritty
    brave-origin

    baobab # disk analyzer
    gnome-calculator
    gnome-calendar
    gnome-text-editor
    gnome-font-viewer
    file-roller # archives, also used by thunar-archive-plugin
    deja-dup # backups
    newsflash

    pdftk
    pdfarranger
    papers
    simple-scan
    libreoffice
    calibre
    xorriso

    geary # Emails
    protonmail-bridge
    protonmail-bridge-gui
    proton-pass

    imv
    mpv

    gimp
    inkscape-with-extensions

    tor-browser
    yt-dlp

    nethack
    lutris

    telegram-desktop
    discord-fixed
    obsidian
    unstable.claude-code
  ];

  # Browsers
  programs.firefox.enable = true;

  programs.git.enable = true;
  programs.git.lfs.enable = true;

  programs.tmux.enable = true;

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    package = unstable.neovim-unwrapped;
  };

  programs.tcpdump.enable = true;

  programs.lazygit.enable = true;

  programs.gnome-disks.enable = true;

  programs.seahorse.enable = true;

  services.deluge.enable = true;
  systemd.services.deluged.wantedBy = lib.mkForce []; # Not started at boot

  programs.localsend = {
    enable = true;
    openFirewall = true;
  };

  # AppImages
  programs.appimage.enable = true;
  programs.appimage.binfmt = true;
}
