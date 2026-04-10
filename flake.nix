{
  description = "U-Boot Orange Pi 5 (RK3588S) FHS dev environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in {
      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
          pkgsCross = pkgs.pkgsCross;
          fhsEnv = pkgs.buildFHSEnv {
            name = "u-boot-orangepi5-fhs";
            targetPkgs = p: with p; [
              bashInteractive
              bc
              bison
              cpio
              dtc
              file
              findutils
              flex
              gawk
              (pkgsCross.aarch64-multiplatform.stdenv.cc)
              (pkgsCross.aarch64-multiplatform.binutils)
              git
              gnugrep
              gnumake
              gnused
              ncurses
              openssl
              perl
              pkg-config
              python3
              python3Packages.pyelftools
              python3Packages.pyyaml
              ubootTools
              util-linux
              which
            ];
            profile = ''
              export ARCH="arm"
              if [ -z "''${CROSS_COMPILE:-}" ]; then
                if command -v aarch64-unknown-linux-gnu-gcc >/dev/null 2>&1; then
                  export CROSS_COMPILE="aarch64-unknown-linux-gnu-"
                elif command -v aarch64-linux-gnu-gcc >/dev/null 2>&1; then
                  export CROSS_COMPILE="aarch64-linux-gnu-"
                else
                  export CROSS_COMPILE=""
                fi
              fi
              export BOARD_DEFCONFIG="''${BOARD_DEFCONFIG:-orangepi-5-rk3588s_defconfig}"
              export BUILD_DIR="''${BUILD_DIR:-build-orangepi5-rk3588s}"

              cat <<EOT
[U-Boot Orange Pi 5 FHS shell]
- ARCH=$ARCH
- CROSS_COMPILE=$CROSS_COMPILE
- BOARD_DEFCONFIG=$BOARD_DEFCONFIG
- BUILD_DIR=$BUILD_DIR

Required external firmware blobs (rk3588):
  BL31=<path>/rkbin/bin/rk35/rk3588_bl31_*.elf
  ROCKCHIP_TPL=<path>/rkbin/bin/rk35/rk3588_ddr_*.bin
EOT
            '';
            runScript = "bash";
          };
        in {
          default = pkgs.mkShell {
            packages = [ fhsEnv ];
            shellHook = ''
              echo "Run 'u-boot-orangepi5-fhs' to enter the Linux FHS build environment."
            '';
          };
        });

      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in {
          build-orangepi5-spi-img = pkgs.writeShellApplication {
            name = "build-orangepi5-spi-img";
            runtimeInputs = with pkgs; [ coreutils gnumake ];
            text = ''
              set -euo pipefail

              : "''${BL31:?Please export BL31=<path-to-rk3588_bl31_*.elf>}"
              : "''${ROCKCHIP_TPL:?Please export ROCKCHIP_TPL=<path-to-rk3588_ddr_*.bin>}"

              BOARD_DEFCONFIG="''${BOARD_DEFCONFIG:-orangepi-5-rk3588s_defconfig}"
              BUILD_DIR="''${BUILD_DIR:-build-orangepi5-rk3588s}"

              make O="$BUILD_DIR" "$BOARD_DEFCONFIG"
              make O="$BUILD_DIR" -j"$(nproc)"

              if [ -f "$BUILD_DIR/u-boot-rockchip-spi.bin" ]; then
                cp "$BUILD_DIR/u-boot-rockchip-spi.bin" "$BUILD_DIR/orangepi5-spi-flash.img"
                echo "Generated: $BUILD_DIR/orangepi5-spi-flash.img"
              else
                echo "Expected artifact missing: $BUILD_DIR/u-boot-rockchip-spi.bin" >&2
                exit 1
              fi
            '';
          };
        });
    };
}
