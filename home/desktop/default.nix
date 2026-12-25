{ pkgs, pkgs-unstable, ... }:

{
  imports = [
    ./terminator.nix
    ./vscode.nix
    ./dconf-settings.nix
  ];

  home.packages = with pkgs; [
    aspell
    aspellDicts.de
    baobab
    blender
    chromium
    pkgs-unstable.claude-code
    evince
    exiftool
    # 3d viewer thumbnailer (stl)
    f3d
    firefox
    gedit
    gnome-tweaks
    gnome-screenshot
    # Gnome extensions. Note: These are now present in "extensions" app where
    # they have to be turned on and configured manually
    gnomeExtensions.dash-to-dock
    gnomeExtensions.tailscale-status
    gnupg
    google-chrome
    hunspell
    hunspellDicts.de_DE
    hunspellDicts.en_US
    imagemagick
    inkscape
    keepassxc
    # kicad-small
    libreoffice
    libnotify
    # nautilus-open-any-terminal --> doesn't seem to work so far, more research needed
    nextcloud-client
    ocrmypdf
    openscad
    # Force light theme for orca-slicer
    (symlinkJoin {
      name = "orca-slicer";
      paths = [ orca-slicer ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/orca-slicer --set GTK_THEME Adwaita:light
      '';
    })
    poppler-utils
    python3
    signal-desktop
    thunderbird
    timewarrior
    vlc
    # needed by f3d
    yad
    xclip
    # Fonts
    dejavu_fonts
    ubuntu-classic
    powerline-fonts
  ];

  fonts.fontconfig.enable = true;

  programs.gpg.enable = true;
  services.gpg-agent = {
    enable = true;
    enableZshIntegration = true;
  };

}
