{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkPackageOption;
  catalog = import ../../../../../common/languages/catalog.nix {inherit pkgs;};
  cfg = config.aytordev.programs.terminal.tools.gentle-ai;
in {
  options.aytordev.programs.terminal.tools.gentle-ai = {
    enable = mkEnableOption "the official Gentle AI CLI and native installer prerequisites";
    package = mkPackageOption pkgs "gentle-ai" {
      default = ["aytordev" "gentle-ai"];
    };
  };

  config = mkIf cfg.enable {
    # The native installer uses npm; Pi's transitive Node closure is not PATH.
    # Use the runtime the Node language pack already installs: a second,
    # different Node would collide on bin/node in the home profile.
    home.packages = [cfg.package] ++ catalog.node.runtime config.aytordev.languages.node.version;
    home.sessionVariables.GENTLE_AI_NO_SELF_UPDATE = "1";
  };
}
