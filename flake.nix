{
  description = "Conduit Development";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    rust-overlay.url = "github:oxalica/rust-overlay";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      rust-overlay,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let

        overlays = [ (import rust-overlay) ];
        pkgs = import nixpkgs {
          inherit system overlays;
          config = {
            allowUnfree = true;
            android_sdk.accept_license = true;
          };
        };

        rustToolchain = pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;

        android = pkgs.androidenv.composeAndroidPackages {
          platformVersions = [ "35" ];
          buildToolsVersions = [ "35.0.0" ];
          includeNDK = true;
          ndkVersion = "29.0.14206865";
          cmakeVersions = [ "4.1.1" ];
        };

        sdk = android.androidsdk;

        android_home = "${sdk}/libexec/android-sdk";
        ndk_root = "${android_home}/ndk-bundle";

        libraries = with pkgs; [ gcc.cc.lib ];
        packages = with pkgs; [
          sdk
          rustToolchain
          pkg-config
          sccache
          mold
          clang
          nil
          nixd
          temurin-bin
        ];
      in
      {
        devShells.default = pkgs.mkShell {
          buildInputs = packages ++ libraries;
          RUST_SRC_PATH = "${rustToolchain}/lib/rustlib/src/rust/library";
          LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath libraries;
          PKG_CONFIG_PATH = pkgs.lib.makeSearchPath "lib/pkgconfig" libraries;

          ANDROID_HOME = "${android_home}";
          ANDROID_NDK_ROOT = "${ndk_root}";
        };
      }
    );
}
