# Inspect the file Pi consumes without running Pi or resolving its API key.
{
  inputs,
  lib,
  pkgs,
  system,
  ...
}: let
  username = "pi-provider-check";
  homeDirectory =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "/Users/${username}"
    else "/home/${username}";
  home = inputs.self.lib.system.mkHome {
    inherit system username;
    hostname = "pi-provider-check";
    extraSpecialArgs.osConfig.aytordev.security.sops.enable = true;
    modules = [
      {
        aytordev.user = {
          enable = true;
          name = username;
          email = "pi-provider@example.test";
          fullName = "Pi Provider Check";
          home = homeDirectory;
        };
        aytordev.programs.terminal.tools.pi.enable = true;
        home.stateVersion = "25.11";
      }
    ];
  };
  rendered = builtins.fromJSON home.config.home.file.".pi/agent/models.json".text;
  provider = rendered.providers.nan;
  inherit (provider) models;
  idsWhere = predicate: lib.sort builtins.lessThan (map (m: m.id) (builtins.filter predicate models));
  contexts = {
    "deepseek-v4-flash" = 1048576;
    "deepseek-v4-pro" = 1048576;
    "gemma4" = 262144;
    "glm5.3" = 1048576;
    "glm5.3-flash" = 1048576;
    "glm5.4" = 1048576;
    "hy4" = 1000000;
    "hy4-flash" = 1000000;
    "kimi-k3.1-pro" = 1048576;
    "mimo-v2.6-flash" = 1050000;
    "qwen3.6" = 262144;
    "qwen3.8-flash" = 1000000;
    "qwen3.8-max" = 1000000;
    "qwen4-35b-a3b" = 262144;
    "qwen4-max" = 1000000;
  };
  standardOnly = ["deepseek-v4-pro" "glm5.3" "kimi-k3.1-pro" "qwen3.8-max"];
  hasExpectedLimits = model: let
    budget =
      if model.id == "qwen3.6"
      then 65536
      else 32768;
  in
    model.contextWindow == (contexts.${model.id} or null) && model.maxTokens == budget;
  expectedInput = id:
    if lib.elem id ["glm5.3" "deepseek-v4-pro"]
    then ["text"]
    else ["text" "image"];
  checks = {
    uniqueCatalog = idsWhere (_: true) == builtins.attrNames contexts;
    limits = lib.all hasExpectedLimits models;
    modalities = lib.all (m: m.input == expectedInput m.id) models;
    reasoning = lib.all (m: m.reasoning && m.name != "") models;
    extendedLevels = lib.all (level:
      idsWhere (m: (m.thinkingLevelMap.${level} or null) == level)
      == lib.subtractLists standardOnly (builtins.attrNames contexts)) ["xhigh" "max"];
    alwaysReasons = idsWhere (m: (m.thinkingLevelMap.off or "default") == null) == ["glm5.3" "glm5.3-flash" "glm5.4"];
    canDisableReasoning =
      idsWhere (m: (m.thinkingLevelMap.off or null) == "none")
      == [
        "deepseek-v4-flash"
        "gemma4"
        "hy4-flash"
        "mimo-v2.6-flash"
        "qwen3.6"
        "qwen3.8-flash"
        "qwen4-35b-a3b"
        "qwen4-max"
      ];
  };
  failures = builtins.attrNames (lib.filterAttrs (_: passed: !passed) checks);
in
  if failures != []
  then throw "Pi NaN catalog failures: ${lib.concatStringsSep ", " failures}"
  else
    pkgs.runCommand "pi-provider-check" {} ''
      touch "$out"
    ''
