{
  description = "Ugoos AM6B+ kernel-porting host tools";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    in
    {
      devShells = nixpkgs.lib.genAttrs supportedSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          # Meson's dtc install omits metadata required by dtschema's dependency check.
          libfdt = pkgs.python3Packages.libfdt.overrideAttrs (old: {
            postInstall = (old.postInstall or "") + ''
              metadata="$out/${pkgs.python3.sitePackages}/pylibfdt-${old.version}.dist-info"
              mkdir -p "$metadata"
              printf 'Metadata-Version: 2.1\nName: pylibfdt\nVersion: ${old.version}\n' > "$metadata/METADATA"
            '';
          });
          dtschema = pkgs.python3Packages.dtschema.override { inherit libfdt; };
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [ git ripgrep ];
          };
        } // nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          kernel = pkgs.mkShell {
            hardeningDisable = [ "all" ];
            packages = with pkgs; [
              gcc binutils gnumake bash bc bison flex perl python3
              openssl elfutils pkg-config pahole dtc dtschema yamllint which
              git coreutils diffutils findutils gawk gnugrep gnused gnutar
              xz zstd cpio rsync kmod file
            ];
          };
        });
    };
}
