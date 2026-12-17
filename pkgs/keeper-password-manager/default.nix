{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeShellWrapper,
  wrapGAppsHook3,
  addDriverRunpath,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  gdk-pixbuf,
  glib,
  gtk3,
  libappindicator,
  libdbusmenu,
  libdrm,
  libgbm,
  libglvnd,
  libnotify,
  libpulseaudio,
  libsecret,
  libva,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  nspr,
  nss,
  pango,
  pciutils,
  pcsclite,
  pipewire,
  systemdLibs,
  wayland,
  xdg-utils,
  zlib,
  commandLineArgs ? "",
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "keeper-password-manager";
  version = "18.6.6";

  src = fetchurl {
    url = "https://www.keepersecurity.com/desktop_electron/Linux/repo/deb/keeperpasswordmanager_${finalAttrs.version}_amd64.deb";
    hash = "sha256-U7hDF7m8bbicMafC7Is0/R7G2GicXELg5kyqAqsY/lw=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    makeShellWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    glib
    gtk3
    libgbm
    libsecret
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
    pcsclite
    (lib.getLib stdenv.cc.cc)
    systemdLibs
    zlib
  ];

  runtimeDependencies = map lib.getLib [
    fontconfig
    libappindicator
    libdbusmenu
    libdrm
    libglvnd
    libnotify
    libpulseaudio
    libsecret
    libva
    pciutils
    pcsclite
    pipewire
    systemdLibs
    wayland
  ];

  appendRunpaths = [
    "${lib.getLib libglvnd}/lib"
    "${addDriverRunpath.driverLink}/lib"
    "${placeholder "out"}/lib/keeperpasswordmanager"
  ];

  strictDeps = true;

  dontConfigure = true;
  dontBuild = true;
  dontPatchELF = true;
  dontStrip = true;
  dontWrapGApps = true;

  # The deb archive contains a setuid chrome-sandbox binary, so extract via tar.
  unpackPhase = ''
    runHook preUnpack
    dpkg-deb --fsys-tarfile "$src" | tar --extract
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    rm -rf usr/share/lintian

    mkdir -p "$out/bin" "$out/lib" "$out/share/icons/hicolor/256x256/apps"
    cp -a usr/lib/keeperpasswordmanager "$out/lib/"
    cp -a usr/share/* "$out/share/"
    cp "$out/share/pixmaps/keeperpasswordmanager.png" \
      "$out/share/icons/hicolor/256x256/apps/keeperpasswordmanager.png"

    chmod -R u-s,go-w "$out"

    runHook postInstall
  '';

  preFixup = ''
    makeShellWrapper "$out/lib/keeperpasswordmanager/keeperpasswordmanager" \
      "$out/bin/keeperpasswordmanager" \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ libdbusmenu ]}" \
      --suffix VK_ADD_DRIVER_FILES : "${addDriverRunpath.driverLink}/share/vulkan/icd.d" \
      --suffix PATH : "${lib.makeBinPath [ xdg-utils glib ]}" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true --wayland-text-input-version=3}}" \
      ${lib.optionalString (commandLineArgs != "") "--add-flags ${lib.escapeShellArg commandLineArgs}"}
  '';

  meta = {
    description = "Password manager and secure digital vault";
    homepage = "https://www.keepersecurity.com";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    license = lib.licenses.unfree;
    maintainers = with lib.maintainers; [ AmamiyaMion ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "keeperpasswordmanager";
  };
})
