{
  stdenv,
  fetchurl,
  unzip,
  makeWrapper,
  buildFHSEnv,
  git,
  openssh,
  xdg-utils,
  coreutils,
  cacert,
  lib,
  bun,
  ...
}:

let
  arch = if stdenv.hostPlatform.system == "x86_64-linux" then "x86_64" else "aarch64";

  kiro-unwrapped = stdenv.mkDerivation {
    pname = "kiro-cli-unwrapped";
    version = "latest";

    src = fetchurl {
      url = "https://desktop-release.q.us-east-1.amazonaws.com/latest/kirocli-${arch}-linux-musl.zip";
      hash = "sha256-R4G1eRWKyq6vexAsrb/BkmAje+3+VSQmL+wJLpNizxk=";
    };

    nativeBuildInputs = [ unzip makeWrapper ];
    unpackPhase = "true";

    installPhase = ''
      mkdir -p $out/bin
      unzip $src -d temp

      BIN_DIR=$(find temp -type f -name "kiro-cli" -exec dirname {} \; | head -n 1)
      cp -r "$BIN_DIR"/* $out/bin/
      chmod +x $out/bin/*

      for bin in $out/bin/*; do
        if [ -x "$bin" ]; then
          wrapProgram "$bin" \
            --prefix PATH : ${lib.makeBinPath [ git openssh xdg-utils coreutils ]} \
            --set SSL_CERT_FILE "${cacert}/etc/ssl/certs/ca-bundle.crt" \
            --run "mkdir -p ~/.local/share/kiro-cli && ln -sf ${bun}/bin/bun ~/.local/share/kiro-cli/bun"
        fi
      done

      if [ ! -f "$out/bin/kiro" ]; then ln -s $out/bin/kiro-cli $out/bin/kiro; fi
      rm -rf temp
    '';
  };
in
buildFHSEnv {
  pname = "kiro-cli";
  version = kiro-unwrapped.version;

  targetPkgs = pkgs: with pkgs; [
    stdenv.cc.cc.lib
    zlib
    openssl
    icu
    bun
  ];

  runScript = "${kiro-unwrapped}/bin/kiro";

  extraInstallCommands = ''
    ln -s $out/bin/kiro-cli $out/bin/kiro
  '';
}
