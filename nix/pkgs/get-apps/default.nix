# Get Apps (dev-machines-apps.py): desktop apps as checkboxes, GTK 4 +
# libadwaita. Installs through dm-apply (nix/pkgs/settings-app).
{
  python3Packages,
  wrapGAppsHook4,
  gobject-introspection,
  gtk4,
  libadwaita,
  adwaita-icon-theme,
  makeDesktopItem,
  copyDesktopItems,
}:
python3Packages.buildPythonApplication {
  pname = "dev-machines-apps";
  version = "0.1";
  pyproject = false;
  src = ./.;

  nativeBuildInputs = [ wrapGAppsHook4 gobject-introspection copyDesktopItems ];
  buildInputs = [ gtk4 libadwaita adwaita-icon-theme ];
  dependencies = [ python3Packages.pygobject3 ];

  dontBuild = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 dev-machines-apps.py $out/bin/dev-machines-apps
    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "io.github.shpeedle.DevMachinesApps";
      desktopName = "Get Apps";
      comment = "Install apps like Chrome, VS Code, Slack and Steam";
      exec = "dev-machines-apps";
      icon = "org.gnome.Software"; # GNOME Software's (installed with the desktop)
      categories = [ "System" "PackageManager" ];
      keywords = [ "apps" "install" "software" "programs" ];
      startupNotify = true;
    })
  ];

  # One wrapper (Python's) with the GTK paths and the catalog
  dontWrapGApps = true;
  preFixup = ''
    makeWrapperArgs+=(
      "''${gappsWrapperArgs[@]}"
      --prefix XDG_DATA_DIRS : ${adwaita-icon-theme}/share
      --set DM_TOOLS ${../../modules/tools.json}
    )
  '';

  meta.mainProgram = "dev-machines-apps";
}
