{ lib
, stdenv
, fetchurl
, dpkg
, autoPatchelfHook
, makeWrapper
, alsa-lib
, at-spi2-atk
, at-spi2-core
, cairo
, cups
, dbus
, expat
, glib
, gtk3
, libdrm
, libgbm
, libGL
, libappindicator-gtk3
, libnotify
, libsecret
, libuuid
, libx11
, libxcb
, libxcomposite
, libxdamage
, libxext
, libxfixes
, libxkbcommon
, libxrandr
, libxscrnsaver
, libxtst
, nspr
, nss
, pango
, systemd
, vulkan-loader
, openssh
, which
, xdg-utils
, xdg-terminal-exec
}:

let
  sources = lib.importJSON ./sources.json;
  src = sources.${stdenv.hostPlatform.system}
    or (throw "nvidia-sync: unsupported system ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation {
  pname = "nvidia-sync";
  inherit (sources) version;

  src = fetchurl { inherit (src) url sha256; };

  nativeBuildInputs = [ dpkg autoPatchelfHook makeWrapper ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libdrm
    libgbm
    libnotify
    libsecret
    libuuid
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    libxscrnsaver
    libxtst
    nspr
    nss
    pango
    stdenv.cc.cc.lib
  ];

  # dlopen'd by Chromium (udev, GL, Vulkan) and Electron's tray (appindicator).
  runtimeDependencies = [ (lib.getLib systemd) libGL vulkan-loader libappindicator-gtk3 ];

  # The arm64 job binary is copied to the Spark and checked against its .sha256.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/opt $out/bin
    cp -r "opt/NVIDIA Sync" $out/opt/nvidia-sync
    cp -r usr/share $out/share
    rm -rf $out/share/doc

    # Upstream's launcher script forces XWayland; keep that, but run the ELF directly.
    makeWrapper $out/opt/nvidia-sync/nvidia-sync.bin $out/bin/nvidia-sync \
      --add-flags "--ozone-platform=x11" \
      --suffix PATH : ${lib.makeBinPath [ openssh which xdg-utils xdg-terminal-exec ]}

    substituteInPlace $out/share/applications/nvidia-sync.desktop \
      --replace-fail '"/opt/NVIDIA Sync/nvidia-sync" --ozone-platform=x11' nvidia-sync

    runHook postInstall
  '';

  passthru.updateScript = ./update.nu;

  meta = {
    description = "NVIDIA Sync: SSH tunneling and app launcher for DGX Spark";
    homepage = "https://build.nvidia.com/spark/connect-to-your-spark/sync";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames (removeAttrs sources [ "version" ]);
    mainProgram = "nvidia-sync";
  };
}
