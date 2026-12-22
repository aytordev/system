{
  config,
  lib,
  osConfig ? {},
  ...
}: let
  cfg = config.aytordev.programs.terminal.tools.pi;
  sopsEnabled = osConfig.aytordev.security.sops.enable or false;
  nanApiKeyPath = "${config.home.homeDirectory}/.config/sops/nan_builders_api_key";

  # Pi reads this static catalog rather than querying NaN at startup. Use
  # https://nan.builders/docs/pi for the provider format and the key-filtered
  # /v1/models response for exact contexts and capabilities (docs/choose-a-model).
  # The output budget is a conservative per-answer limit, not the context size.
  # MiMo accepts audio upstream, but Pi rejects the whole file for input types
  # other than text and image.
  modelDefaults = {
    reasoning = true;
    input = ["text" "image"];
    maxTokens = 32768;
  };

  # Pi only offers xhigh/max when explicitly mapped. Omit unadvertised levels;
  # an explicit null hides the off switch on models that always reason.
  extendedLevels = {
    xhigh = "xhigh";
    max = "max";
  };
  switchableLevels = extendedLevels // {off = "none";};
  glmLevels = extendedLevels // {off = null;};

  # Nix owns only ~/.pi/agent/models.json: Pi reads it, the Gentle AI installer
  # writes settings.json and mcp.json, and Gentle Shell keeps agent routing in
  # ~/.pi/gentle-ai/models.json.
  #
  # The API key uses Pi's `!command` config-value form; the secret stays in the
  # SOPS-managed file and never lands in the Nix store.
  nanProvider = {
    baseUrl = "https://api.nan.builders/v1";
    api = "openai-completions";
    apiKey = "!cat ${nanApiKeyPath}";
    compat = {
      supportsDeveloperRole = true;
    };
    models = map (model: modelDefaults // model) [
      {
        id = "deepseek-v4-flash";
        name = "DeepSeek V4-Flash (4.1-1214 version)";
        contextWindow = 1048576;
        thinkingLevelMap = switchableLevels;
      }
      {
        id = "glm5.3-flash";
        name = "GLM 5.3 Flash";
        contextWindow = 1048576;
        thinkingLevelMap = glmLevels;
      }
      {
        id = "qwen3.8-flash";
        name = "Qwen 3.8 Flash";
        contextWindow = 1000000;
        thinkingLevelMap = switchableLevels;
      }
      {
        id = "mimo-v2.6-flash";
        name = "Xiaomi MiMo V2.6 Flash";
        contextWindow = 1050000;
        thinkingLevelMap = switchableLevels;
      }
      {
        id = "gemma4";
        name = "Gemma 4";
        contextWindow = 262144;
        thinkingLevelMap = switchableLevels;
      }
      {
        id = "qwen3.6";
        name = "Qwen 3.6";
        contextWindow = 262144;
        maxTokens = 65536;
        thinkingLevelMap = switchableLevels;
      }
      {
        id = "glm5.3";
        name = "GLM 5.3";
        input = ["text"];
        contextWindow = 1048576;
        thinkingLevelMap.off = null;
      }
      {
        id = "deepseek-v4-pro";
        name = "DeepSeek V4 Pro";
        input = ["text"];
        contextWindow = 1048576;
      }
      {
        id = "glm5.4";
        name = "GLM 5.4 (external)";
        contextWindow = 1048576;
        thinkingLevelMap = glmLevels;
      }
      {
        id = "kimi-k3.1-pro";
        name = "Kimi K3.1 Pro";
        contextWindow = 1048576;
      }
      {
        id = "qwen4-max";
        name = "Qwen 4 Max";
        contextWindow = 1000000;
        thinkingLevelMap = switchableLevels;
      }
      {
        id = "hy4-flash";
        name = "Hy4 Flash";
        contextWindow = 1000000;
        thinkingLevelMap = switchableLevels;
      }
      {
        id = "hy4";
        name = "Hy4";
        contextWindow = 1000000;
        thinkingLevelMap = extendedLevels;
      }
      {
        id = "qwen4-35b-a3b";
        name = "Qwen 4 35B A3B";
        contextWindow = 262144;
        thinkingLevelMap = switchableLevels;
      }
      {
        id = "qwen3.8-max";
        name = "Qwen 3.8 Max";
        contextWindow = 1000000;
      }
    ];
  };
in {
  options.aytordev.programs.terminal.tools.pi.providers = lib.mkOption {
    type = lib.types.attrs;
    default =
      if sopsEnabled
      then {nan = nanProvider;}
      else {};
    description = ''
      Custom Pi providers written to `~/.pi/agent/models.json` as
      `{providers = {<id> = <config>;};}`. Defaults to the SOPS-backed
      nan.builders provider when SOPS is enabled. This is the only native Pi
      profile file Nix owns; Pi reads it, no upstream component writes it.
    '';
  };

  config = lib.mkIf cfg.enable {
    home.file = lib.mkIf (cfg.providers != {}) {
      ".pi/agent/models.json".text =
        lib.generators.toJSON {} {inherit (cfg) providers;};
    };
  };
}
