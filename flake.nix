{
  description = "Nix flake for the Mere Linux package manager";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
          lib = pkgs.lib;
          zigTarball = {
            x86_64-linux = {
              url = "https://ziglang.org/builds/zig-x86_64-linux-0.16.0-dev.2984+cb7d2b056.tar.xz";
              hash = "sha256-bB50qVFX0LV5C5duKsR+7blLqQ8cWfntd9gf4mYfNvE=";
            };
            aarch64-linux = {
              url = "https://ziglang.org/builds/zig-aarch64-linux-0.16.0-dev.2984+cb7d2b056.tar.xz";
              hash = "sha256-AR0CCCKNdbevw3tMFT1aiLceNqXff7zbYn+U11i44hA=";
            };
          }.${system};
          zigTarget = {
            x86_64-linux = "x86_64-linux-gnu";
            aarch64-linux = "aarch64-linux-gnu";
          }.${system};
          zigToolchain = pkgs.runCommand "zig-0.16.0-dev.2984+cb7d2b056" {
            src = pkgs.fetchurl zigTarball;
          } ''
            mkdir -p "$out"
            tar -xJf "$src" --strip-components=1 -C "$out"
          '';
          vendor = {
            zlib = pkgs.fetchurl {
              url = "https://github.com/zlib-ng/zlib-ng/archive/refs/tags/2.2.5.tar.gz";
              hash = "sha256-WzsCJInzztgjhPBtseE7oUjLzjjHlB5CTWy0FEFqzRg=";
            };
            mbedtls = pkgs.fetchurl {
              url = "https://github.com/Mbed-TLS/mbedtls/releases/download/mbedtls-3.6.5/mbedtls-3.6.5.tar.bz2";
              hash = "sha256-ShHxd3u5W/StlnIcrJRaJuBL8Z9X2QXyQf536+3fRtg=";
            };
            libsodium = pkgs.fetchurl {
              url = "https://download.libsodium.org/libsodium/releases/libsodium-1.0.21.tar.gz";
              hash = "sha256-nkKFx6QZ6C3tsL5jpy7qNX1pQ7w+KOZzW/YA3UiD/q8=";
            };
            zstd = pkgs.fetchurl {
              url = "https://github.com/facebook/zstd/releases/download/v1.5.7/zstd-1.5.7.tar.gz";
              hash = "sha256-6zPlH0mhXgI5UM14Jcp0pKK0Pbg1SCWsJPwbfuCeb6M=";
            };
            lzma = pkgs.fetchurl {
              url = "https://github.com/tukaani-project/xz/releases/download/v5.8.2/xz-5.8.2.tar.xz";
              hash = "sha256-iQlm7D9dXMFRB3h54VfAWTUApSL0E6xQuibSKpoUUhQ=";
            };
            bzip2 = pkgs.fetchurl {
              url = "https://sourceware.org/pub/bzip2/bzip2-1.0.8.tar.gz";
              hash = "sha256-q1oDF27hBtPw+pDjgdpHjdrkBZGBU8yiSOaCzQxKImk=";
            };
            libarchive = pkgs.fetchurl {
              url = "https://github.com/libarchive/libarchive/releases/download/v3.8.2/libarchive-3.8.2.tar.xz";
              hash = "sha256-2w3ukVYcvZV2iQNqOnEoHv79Ex010dmOu8MnIOTaWOI=";
            };
            curl = pkgs.fetchurl {
              url = "https://curl.se/download/curl-8.19.0.tar.xz";
              hash = "sha256-TrQUiXkNGeGQ16x+GOgoV83Wivj05mspLO1WLTM/Ed8=";
            };
            sqlite = pkgs.fetchurl {
              url = "https://www.sqlite.org/2026/sqlite-autoconf-3510300.tar.gz";
              hash = "sha256-gfW+OXBJsMrhsWfyIlr3ZG/A+C5KmzxIyeo6Uz4h13o=";
            };
            ckdl = pkgs.fetchurl {
              url = "https://github.com/tjol/ckdl/archive/refs/tags/1.0.tar.gz";
              hash = "sha256-C/On2B1mHq/M+/gsaCeNOMk5sLcymtRZn5W78vTKbcg=";
            };
          };
        in
        {
          default = pkgs.stdenv.mkDerivation (finalAttrs: {
            pname = "mere";
            version = "0.9.0";
            src = ./.;

            strictDeps = true;

            nativeBuildInputs = with pkgs; [
              autoPatchelfHook
              cmake
              curl
              gnumake
              pkg-config
            ];

            buildInputs = with pkgs; [
              stdenv.cc.cc.lib
            ];

            MERE_VENDOR_ZLIB = "${vendor.zlib}";
            MERE_VENDOR_MBEDTLS = "${vendor.mbedtls}";
            MERE_VENDOR_LIBSODIUM = "${vendor.libsodium}";
            MERE_VENDOR_ZSTD = "${vendor.zstd}";
            MERE_VENDOR_LZMA = "${vendor.lzma}";
            MERE_VENDOR_BZIP2 = "${vendor.bzip2}";
            MERE_VENDOR_LIBARCHIVE = "${vendor.libarchive}";
            MERE_VENDOR_CURL = "${vendor.curl}";
            MERE_VENDOR_SQLITE = "${vendor.sqlite}";
            MERE_VENDOR_CKDL = "${vendor.ckdl}";

            preBuild = ''
              export HOME="$TMPDIR"
              export ZIG_GLOBAL_CACHE_DIR="$TMPDIR/zig-global-cache"
              export ZIG_LOCAL_CACHE_DIR="$TMPDIR/zig-local-cache"
              export PATH="${zigToolchain}:$PATH"
            '';

            dontConfigure = true;

            buildPhase = ''
              runHook preBuild
              "${zigToolchain}/zig" build install -Doptimize=ReleaseFast -Dtarget=${zigTarget} --prefix "$out"
              runHook postBuild
            '';

            installPhase = "true";

            doCheck = false;

            meta = with lib; {
              description = "Package manager and system-management tool for Mere Linux";
              homepage = "https://codeberg.org/merelinux/mere";
              license = licenses.mit;
              mainProgram = "mere";
              platforms = platforms.linux;
            };
          });
        });

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/mere";
        };
      });

      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              zigToolchain
              cmake
              curl
              gnumake
              pkg-config
            ];
          };
        });

      formatter = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        pkgs.nixfmt-rfc-style);
    };
}
