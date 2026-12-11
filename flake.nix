{
  description = "NetHack Nix flake";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
  };

  outputs =
    { self, ... }@inputs:
    let
      inherit (inputs.nixpkgs) lib;

      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      forEachSupportedSystem =
        f:
        lib.genAttrs supportedSystems (
          system:
          f {
            inherit system;
            pkgs = import inputs.nixpkgs {
              inherit system;
              config.allowUnfree = true;
            };

            nethackPkgs = inputs.nethack.packages."${system}";
          }
        );
    in
    {
      packages = forEachSupportedSystem (
        {
          pkgs,
          nethackPkgs,
          system,
        }:
        let
          lib = pkgs.lib;
        in
        {
          nethack = pkgs.nethack.overrideAttrs (
            finalAttrs: prevAttrs:
            let
              srcDir = ./.;
            in
            {
              src = srcDir;
              nativeBuildInputs =
                (prevAttrs.nativeBuildInputs or [ ])
                ++ (with pkgs; [
                  which
                ]);
              postUnpack = (prevAttrs.postUnpack or "") + "";
              postPatch = (
                ''
                  for lib in ../NetHack-${finalAttrs.version}/lib/*; do
                    lib_basename=$(basename $lib)
                    mkdir -p lib/$lib_basename
                    cp -r $lib lib
                  done
                ''
                + lib.replaceStrings [ "linux.500" "macOS.500" ] [ "linux.501" "macOS.501" ] (
                  prevAttrs.postPatch or ""
                )
              );
              configurePhase = lib.replaceStrings [ "macos" ".500" ] [ "macOS" ".501" ] prevAttrs.configurePhase;
              postInstall =
                let
                  linesToReplace = ''
                    for i in xlogfile logfile perm record save; do
                      mv $out/games/lib/nethackdir/$i $out/games/lib/nethackuserdir
                    done
                  '';
                  linesToReplaceList = lib.splitString "\n" linesToReplace;
                in
                lib.replaceStrings linesToReplaceList (lib.forEach linesToReplaceList (
                  x: "# ${x}"
                )) prevAttrs.postInstall;
            }
          );
        }
      );
      devShells = forEachSupportedSystem (
        { pkgs, system }:
        {
          default = pkgs.mkShellNoCC {
            packages = with pkgs; [
              self.formatter.${system}

              # Python.
              basedpyright
              python3Packages.ruff
            ];
          };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt);
    };
}
