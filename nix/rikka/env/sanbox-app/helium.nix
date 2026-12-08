{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,

  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  freetype,
  glib,
  gtk3,
  libdrm,
  libgbm,
  libGL,
  libxkbcommon,
  nspr,
  nss,
  pango,
  wayland,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxrandr,
 
  libnotify,
  libpulseaudio,
  libva,
  pipewire,
  vulkan-loader,
  
  udev ? null,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "helium";
  version = "0.22.5.1";

  src = fetchurl {
    url = "https://github.com/imputnet/helium-linux/releases/download/${finalAttrs.version}/helium-${finalAttrs.version}-x86_64_linux.tar.xz";
    hash = "sha256-LVuh4DxNoGHemt8rcUuWerVbewF7N82TCA/bl8ADiIY=";
  };

  nativeBuildInputs = [
    makeWrapper
    autoPatchelfHook
    copyDesktopItems
  ];

  buildInputs = [
    stdenv.cc.cc.lib # libstdc++ / libgcc_s
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    glib
    gtk3
    libdrm
    libgbm
    libGL
    libxkbcommon
    nspr
    nss
    pango
    wayland
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
  ];

  runtimeDependencies = [
    libGL
    libnotify
    libpulseaudio
    libva
    pipewire
    vulkan-loader
    wayland
  ]
  ++ lib.optional (udev != null) (lib.getLib udev);

  autoPatchelfIgnoreMissingDeps = [
    "libQt5Core.so.5"
    "libQt5Gui.so.5"
    "libQt5Widgets.so.5"
    "libQt6Core.so.6"
    "libQt6Gui.so.6"
    "libQt6Widgets.so.6"
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "helium";
      desktopName = "Helium";
      genericName = "Web Browser";
      comment = "Private, fast, and honest web browser";
      exec = "helium %U";
      icon = "helium";
      terminal = false;
      categories = [
        "Network"
        "WebBrowser"
      ];
      mimeTypes = [
        "text/html"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
      ];
    })
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/opt/helium $out/bin
    cp -r . $out/opt/helium

    install -Dm644 product_logo_256.png \
      $out/share/icons/hicolor/256x256/apps/helium.png || true

    makeWrapper $out/opt/helium/helium-wrapper $out/bin/helium \
      --add-flags "--ozone-platform-hint=auto" \
      --add-flags "--enable-features=WaylandWindowDecorations,WebRTCPipeWireCapturer" \
      --add-flags "--enable-wayland-ime=true"

    runHook postInstall
  '';

  meta = {
    description = "Private, fast, and honest web browser (Chromium-based)";
    homepage = "https://helium.computer/";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "helium";
  };
})
