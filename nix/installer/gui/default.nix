# The graphical installer (dev-machines-installer.py): GTK 4 + libadwaita,
# wrapped with the tools it calls (dm-install, nmcli, curl).
{
  lib,
  python3Packages,
  wrapGAppsHook4,
  gobject-introspection,
  gtk4,
  libadwaita,
  adwaita-icon-theme,
  networkmanager,
  curl,
  systemd,
  dm-install,
}:
python3Packages.buildPythonApplication {
  pname = "dev-machines-installer";
  version = "0.1";
  pyproject = false;
  src = ./.;

  nativeBuildInputs = [ wrapGAppsHook4 gobject-introspection ];
  buildInputs = [ gtk4 libadwaita adwaita-icon-theme ];
  dependencies = [ python3Packages.pygobject3 ];

  dontBuild = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 dev-machines-installer.py $out/bin/dev-machines-installer
    runHook postInstall
  '';

  # One wrapper (Python's) with the GTK paths and the tools added
  dontWrapGApps = true;
  preFixup = ''
    makeWrapperArgs+=(
      "''${gappsWrapperArgs[@]}"
      --prefix PATH : ${lib.makeBinPath [ dm-install networkmanager curl systemd ]}
      --prefix XDG_DATA_DIRS : ${adwaita-icon-theme}/share
      --set DM_TOOLS ${../../modules/tools.json}
    )
  '';

  meta.mainProgram = "dev-machines-installer";
}
