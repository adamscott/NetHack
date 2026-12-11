{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:

{
  # https://devenv.sh/basics/
  env.GREET = "devenv";

  # https://devenv.sh/packages/
  packages = with pkgs; [
    nix
    bear
    git
    jq
  ];

  # https://devenv.sh/languages/
  # languages.rust.enable = true;

  # https://devenv.sh/processes/
  # processes.dev.exec = "${lib.getExe pkgs.watchexec} -n -- ls -la";

  # https://devenv.sh/services/
  # services.postgres.enable = true;

  # https://devenv.sh/scripts/
  scripts.compile_commands.exec =
    let
      jqFilter = lib.strings.escapeShellArg ''
        .
        | .[].directory |= (
          .
          | sub("/nix/var/nix/builds/nix-\\d+-\\d+/[a-z0-9]+-source"; ''$DEVENV_ROOT)
        )
      '';
    in
    ''
      alias bear=${pkgs.bear}/bin/bear
      alias jq=${pkgs.jq}/bin/jq

      nix build .#nethack $@
      nix log .#nethack | bear parse-sh > ''$DEVENV_ROOT/compile_commands.json
      result=$(cat ''$DEVENV_ROOT/compile_commands.json | jq ${jqFilter} --arg DEVENV_ROOT ''$DEVENV_ROOT --compact-output)
      echo $result | jq > ''$DEVENV_ROOT/compile_commands.json
    '';

  # https://devenv.sh/basics/
  enterShell = "";

  # https://devenv.sh/tasks/
  # tasks = {
  #   "myproj:setup".exec = "mytool build";
  #   "devenv:enterShell".after = [ "myproj:setup" ];
  # };

  # https://devenv.sh/tests/
  enterTest = "";

  # https://devenv.sh/git-hooks/
  # git-hooks.hooks.shellcheck.enable = true;

  # See full reference at https://devenv.sh/reference/options/
}
