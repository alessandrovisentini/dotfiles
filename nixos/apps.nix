{
  lib,
  pkgs,
  settings,
  ...
}: let
  unstable = import (fetchTarball "https://github.com/NixOS/nixpkgs/archive/nixos-unstable.tar.gz") {
    config.allowUnfree = true;
  };

  # Camera effects go black: the voice module opens its model files "rb+",
  # which fails in the read-only store. Make that mode "rb".
  discord-fixed = unstable.discord.override {
    unwrappedDiscord = unstable.discord.unwrappedDiscord.overrideAttrs (old: {
      postInstall =
        old.postInstall
        + ''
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
