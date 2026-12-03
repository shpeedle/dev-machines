# PaperWM straight from its GitHub release. nixpkgs packages extensions from
# extensions.gnome.org, where PaperWM's GNOME 51 release (v51.0.0) isn't
# published yet, so the nixpkgs copy only supports GNOME 49-50. Once
# `pkgs.gnomeExtensions.paperwm` supports GNOME 51, use that instead.
{ lib, stdenvNoCC, fetchFromGitHub, glib }:

stdenvNoCC.mkDerivation rec {
  pname = "gnome-shell-extension-paperwm";
  version = "51.0.0";

  src = fetchFromGitHub {
    owner = "paperwm";
    repo = "PaperWM";
    rev = "v${version}";
    hash = "sha256-m01roFOC/iGHWlKer6X/Qn+MWDl6NJ1YG0KPz3IiqH4=";
  };

  nativeBuildInputs = [ glib ];

  installPhase = ''
    runHook preInstall
    dir=$out/share/gnome-shell/extensions/${passthru.extensionUuid}
    mkdir -p $dir
    cp -r . $dir
    rm -rf $dir/.git* $dir/media
    glib-compile-schemas $dir/schemas
    runHook postInstall
  '';

  passthru.extensionUuid = "paperwm@paperwm.github.com";

  meta = {
    description = "Tiled scrollable window management for GNOME Shell";
    homepage = "https://github.com/paperwm/PaperWM";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
