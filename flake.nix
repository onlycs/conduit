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

        libraries = with pkgs; [
          gcc.cc.lib
          pkg-config
        ];

        packages = with pkgs; [
          sdk
          temurin-bin
          gradle

          rustToolchain
          sccache
          mold
          clang
          protobuf
          protoc-gen-rust
          sqlx-cli

          postgresql

          nil
          nixd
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

          PGDATA = ".postgres";
          PGHOST = "localhost";
          PGPORT = "5432";
          PGUSER = "angad";
          PGDATABASE = "conduit";

          CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER = "${ndk_root}/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android35-clang";

          shellHook = ''
            if [ ! -d "$PGDATA" ]; then
                echo "postgres: Initializing database cluster at $PGDATA"
                initdb --locale=en_US.UTF-8
            fi

            mkdir -p "$PGDATA/run"

            if ! pg_isready -q -h $PGHOST -p $PGPORT; then
                echo "postgres: Starting PostgreSQL server..."
                pg_ctl -D "$PWD/$PGDATA" -o "-p $PGPORT -k $PWD/$PGDATA/run" -w start
            fi

            echo "postgres: Creating user '$PGUSER' if it does not exist..."
            psql -U $USER -v ON_ERROR_STOP=1 postgres <<-EOSQL > /dev/null
                DO \$\$
                BEGIN
                IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = '$PGUSER') THEN
                    CREATE USER $PGUSER WITH PASSWORD '$PGUSER' SUPERUSER;
                END IF;
                END \$\$;
            EOSQL

            echo "postgres: Creating database '$PGDATABASE' if it does not exist..."
            psql -U $USER -v ON_ERROR_STOP=1 postgres <<-EOSQL > /dev/null
                SELECT 'CREATE DATABASE $PGDATABASE OWNER $PGUSER;'
                WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = '$PGDATABASE');
                \gexec
            EOSQL
          '';
        };
      }
    );
}
