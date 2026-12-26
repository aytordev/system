# Package ownership and per-skill file publication; never runs native onboarding.
{
  lib,
  pkgs,
  inputs,
  ...
}: let
  username = "ai-ownership-check";
  homeDirectory =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "/Users/${username}"
    else "/home/${username}";
  mkHomeWith = extraModule: tools:
    (inputs.self.lib.system.mkHome {
      inherit username;
      system = pkgs.stdenv.hostPlatform.system;
      hostname = "ai-ownership-check";
      modules = [
        {
          aytordev.user = {
            enable = true;
            name = username;
            email = "ai-ownership@example.test";
            fullName = "AI Ownership Check";
            home = homeDirectory;
          };
          aytordev.programs.terminal.tools = tools;
          home.stateVersion = "25.11";
        }
        extraModule
      ];
    }).config;
  mkHome = mkHomeWith {};
  enabledTools = {
    pi.enable = true;
    gentle-ai.enable = true;
    # Regression: gga is a first-class Nix-owned tool in the development suite.
    gga.enable = true;
    engram.enable = true;
    ai-skills.enable = true;
  };
  enabled = mkHome enabledTools;
  disabled = mkHome {};
  noSkills = mkHome (enabledTools // {ai-skills.enable = false;});
  noClients = mkHome {ai-skills.enable = true;};
  customHomeDirectory = "${homeDirectory}/custom home";
  custom =
    mkHomeWith {
      aytordev.user.home = lib.mkForce customHomeDirectory;
      xdg.dataHome = "${customHomeDirectory}/Data";
      xdg.configHome = "${customHomeDirectory}/Config";
    }
    enabledTools;
  piOnly = mkHome {
    pi.enable = true;
    ai-skills.enable = true;
  };
  providersTarget = ".pi/agent/models.json";
  themeTarget = ".pi/agent/themes/aytordev.json";
  withProviders = mkHome (enabledTools
    // {
      pi = {
        enable = true;
        providers = {
          example = {
            baseUrl = "https://example.test/v1";
            api = "openai-completions";
            apiKey = "!cat /nonexistent/key";
            models = [];
          };
        };
      };
    });
  selected = pkgs.writeShellScriptBin "selected-ai" "exit 0";
  overrides = mkHome (enabledTools
    // {
      pi = {
        enable = true;
        package = selected;
      };
      gentle-ai = {
        enable = true;
        package = selected;
      };
      engram = {
        enable = true;
        package = selected;
      };
      gga = {
        enable = true;
        package = selected;
      };
    });
  installed = home: package: lib.any (p: p.outPath == package.outPath) home.home.packages;
  nodeCatalog = import ../../modules/common/languages/catalog.nix {inherit pkgs;};
  tools = enabled.aytordev.programs.terminal.tools;
  agentProfiles = tools.pi.agent-profiles;
  agentProfileStore = builtins.fromJSON agentProfiles.rendered.store;
  # The role vocabulary the repository's profiles may route: exactly the agent
  # definitions gentle-pi ships (package `assets/agents/`), the two
  # provider-owned review roles the review relay reads from `models.json`, and
  # the orchestrator key. Anything else is routing for an agent that does not
  # exist, and a missing entry is a shipped agent left unrouted.
  shippedAgents = [
    "gentle-ai-explore"
    "gentle-ai-verify"
    "gentle-ai-worker"
    "jd-fix-agent"
    "jd-judge-a"
    "jd-judge-b"
    "review-readability"
    "review-reliability"
    "review-resilience"
    "review-risk"
  ];
  providerReviewRoles = ["review-refuter" "review-validator"];
  profileRoles = shippedAgents ++ providerReviewRoles ++ ["orchestrator"];
  # The real profiles.json merge, HOME-relative so the test can own the tree.
  # `active = null` exercises the runtime-preserving branch of the merge.
  profilesEnabled = mkHome {
    pi = {
      enable = true;
      agent-profiles = {
        enable = true;
        active = null;
        materialize = false;
      };
    };
  };
  profilesActivation = pkgs.writeText "pi-agent-model-profiles.activation.sh" (
    lib.replaceStrings [profilesEnabled.home.homeDirectory] ["$HOME"]
    profilesEnabled.home.activation.piAgentModelProfiles.data
  );
  declaredProfileNames = builtins.attrNames (builtins.fromJSON profilesEnabled.aytordev.programs.terminal.tools.pi.agent-profiles.rendered.store).profiles;
  subscriptionProfileName = "openai-subscription-complex";
  subscriptionHome = mkHome {
    pi = {
      enable = true;
      agent-profiles.active = subscriptionProfileName;
    };
  };
  hybridProfileName = "hybrid-nan-openai";
  hybridHome = mkHome {
    pi = {
      enable = true;
      agent-profiles.active = hybridProfileName;
    };
  };
  # Independent expectations for the six NaN roles shared by both profiles.
  profileEntry = model: thinking: {inherit model thinking;};
  sharedNanRoles = {
    gentle-ai-explore = profileEntry "nan/deepseek-v4-flash" "low";
    gentle-ai-worker = profileEntry "nan/glm5.4" "high";
    jd-judge-a = profileEntry "nan/kimi-k3.1-pro" "high";
    review-readability = profileEntry "nan/glm5.3-flash" "medium";
    review-resilience = profileEntry "nan/kimi-k3.1-pro" "high";
    review-refuter = profileEntry "nan/deepseek-v4-pro" "high";
  };
  expectedHybridProfile =
    sharedNanRoles
    // {
      orchestrator = profileEntry "openai-codex/gpt-6.2-astra" "high";
      gentle-ai-verify = profileEntry "openai-codex/gpt-6.2-sol" "xhigh";
      jd-fix-agent = profileEntry "openai-codex/gpt-6.2-sol" "high";
      jd-judge-b = profileEntry "openai-codex/gpt-6.2-astra" "high";
      review-reliability = profileEntry "openai-codex/gpt-6.2-sol" "high";
      review-risk = profileEntry "openai-codex/gpt-6.2-astra" "xhigh";
      review-validator = profileEntry "openai-codex/gpt-6.2-sol" "high";
    };
  expectedOpensourceProfile =
    sharedNanRoles
    // {
      orchestrator = profileEntry "nan/kimi-k3.1-pro" "high";
      gentle-ai-verify = profileEntry "nan/kimi-k3.1-pro" "high";
      jd-fix-agent = profileEntry "nan/glm5.4" "high";
      jd-judge-b = profileEntry "nan/deepseek-v4-pro" "high";
      review-reliability = profileEntry "nan/deepseek-v4-flash" "high";
      review-risk = profileEntry "nan/glm5.4" "xhigh";
      review-validator = profileEntry "nan/kimi-k3.1-pro" "high";
    };
  localNames = [
    "aytordev-pen-ops"
    "characterisation-tests"
    "ci-debugging"
    "dotfiles-coder"
    "expectations"
    "mutation-testing"
    "nix"
    "refactoring"
    "skill-creator"
    "skill-registry"
    "tdd"
    "test-design-reviewer"
    "testing"
    "typescript-strict"
    "acceptance-review"
    "double-check"
    "evaluate-existing-solutions"
    "find-gaps"
    "front-end-testing"
    "panel-review"
    "react-testing"
    "codebase-design"
    "finding-seams"
    "folder-structure"
    "graph-engineering"
    "improve-codebase-architecture"
    "reduce-system-complexity"
    "structure-codebase"
    "twelve-factor"
    "api-design"
    "bff-design"
    "bff-entry-points"
    "domain-driven-design"
    "event-sourcing"
    "secure-oauth-oidc"
    "ubiquitous-language"
    "xstate"
    "cli-design"
    "debugging"
    "diagrams"
    "observability"
    "production-parity-skill-builder"
    "teach-me"
    "technical-writing"
    "wtf"
    "find-skills"
    "hexagonal-architecture"
    "planning"
    "react-performance"
    "render-code-shape"
    "specification"
    "stack-pull-requests"
    "story-splitting"
    "storyboard"
  ];
  googleSkills = ["chrome-extensions" "modern-web-guidance"];
  functionalDesignNames = import ../../modules/common/ai-tools/upstream/functional-design/names.nix;
  names = lib.sort builtins.lessThan (localNames ++ ["impeccable"] ++ googleSkills ++ functionalDesignNames);
  functionalDesign = "${pkgs.aytordev.functional-design-skills}/share/functional-design-skills";
  upstream = "${pkgs.aytordev.impeccable-skills}/share/impeccable";
  modernWeb = pkgs.aytordev.modern-web-guidance;
  source = name:
    if name == "impeccable"
    then upstream
    else if lib.elem name googleSkills
    then "${modernWeb}/share/modern-web-guidance/skills/${name}"
    else if lib.elem name functionalDesignNames
    then "${functionalDesign}/${name}"
    else ../../modules/common/ai-tools/skills + "/${name}";
  targets = home: map (file: file.target) (builtins.attrValues home.home.file);
  under = root: home: lib.sort builtins.lessThan (lib.filter (lib.hasPrefix root) (targets home));
  expected = root: map (name: "${root}${name}") names;
  piRoot = ".pi/agent/skills/";
  catalogRoot = ".local/share/aytordev/skills";
  checks = {
    # Regression: the Nix-owned public CLI pin, asserted on the default package
    # only. User overrides stay authoritative; this never rejects custom
    # versions in the module options.
    packageVersion = tools.gentle-ai.package.version == "5.3.1";
    # Regression: the Nix-owned Engram engine pin. Asserted on the underlying
    # derivation, not on the module option: `tools.engram.package` is
    # deliberately the `engram-wrapped` runCommand, which has no `version`
    # attribute, while the wrapper execs `pkgs.aytordev.engram`. The Pi plugin
    # (`gentle-engram`, paired with this core at 0.9.0) validates the engine's
    # advertised capabilities at startup -- it reads
    # `capabilities.isolated_session_registration` from the engine's `/health`
    # response, a gate present in the plugin's 0.7.0 and 0.8.0 trees -- so an
    # unguarded downgrade here must fail this check instead of degrading
    # silently at runtime.
    engramPackageVersion = pkgs.aytordev.engram.version == "3.8.0";
    # Regression: the drift guard for gentle-ai's own `GGAVersion` pin in
    # `internal/versions/versions.go`, which Nix cannot see mechanically.
    ggaPackageVersion = pkgs.aytordev.gga.version == "2.10.1";
    packagesEnabled = lib.all (name: installed enabled tools.${name}.package) ["pi" "gentle-ai" "gga" "engram"];
    packagesDisabled = lib.all (name: !(installed disabled tools.${name}.package)) ["pi" "gentle-ai" "gga" "engram"];
    packageOverrides = lib.all (name: overrides.aytordev.programs.terminal.tools.${name}.package == selected) ["pi" "gentle-ai" "gga" "engram"] && installed overrides selected;
    npmPrerequisite = installed enabled (lib.head (nodeCatalog.node.runtime enabled.aytordev.languages.node.version));
    noSelfUpdate = enabled.home.sessionVariables.GENTLE_AI_NO_SELF_UPDATE == "1";
    engramEnvironment =
      enabled.home.sessionVariables.ENGRAM_BIN
      == lib.getExe tools.engram.package
      && enabled.home.sessionVariables.ENGRAM_DATA_DIR == "${homeDirectory}/.local/share/engram"
      && enabled.home.sessionVariables.ENGRAM_NO_UPDATE_CHECK == "1";
    disabledEnvironment = lib.all (name: !(builtins.hasAttr name disabled.home.sessionVariables)) ["GENTLE_AI_NO_SELF_UPDATE" "ENGRAM_BIN" "ENGRAM_DATA_DIR" "ENGRAM_NO_UPDATE_CHECK"];
    engramOverrideShared =
      overrides.home.sessionVariables.ENGRAM_BIN
      == lib.getExe selected;
    noAdapter = !(tools.gentle-ai ? adapter) && !(lib.any (p: lib.getName p == "aytordev-sdd") enabled.home.packages);
    noLegacyOptions =
      builtins.attrNames tools.pi
      == ["agent-profiles" "enable" "guiEnvironment" "package" "providers" "startup-header"]
      && builtins.attrNames tools.gentle-ai == ["enable" "package"]
      # Regression: gga's option surface stays exactly `enable` + `package`.
      && builtins.attrNames tools.gga == ["enable" "package"];
    # Regression: no profile routes a role gentle-pi does not ship. The profiles
    # declared thirteen retired `sdd-*` roles before this assertion existed.
    # `lib.subtractLists a b` is `b \ a`, so this call tests declared \ allowed.
    agentRoleVocabulary =
      lib.all (profile: lib.subtractLists profileRoles (builtins.attrNames profile) == [])
      (builtins.attrValues agentProfileStore.profiles);
    # Regression: every profile routes every shipped agent, the two provider
    # review roles and the orchestrator. The delegation trio
    # (`gentle-ai-explore`/`-verify`/`-worker`) was missing from all three.
    # This call tests allowed \ declared.
    agentRoleCoverage =
      lib.all (profile: lib.subtractLists (builtins.attrNames profile) profileRoles == [])
      (builtins.attrValues agentProfileStore.profiles);
    # Regression: the default profile stays an all-nan route, which is its point.
    defaultProfileAllNan =
      lib.all (entry: lib.hasPrefix "nan/" entry.model)
      (builtins.attrValues agentProfileStore.profiles.opensource);
    # Regression: the two provider review roles reach `models.json` and never
    # `subagents.json` in the default profile too.
    defaultProviderRolesExcludedFromSubagents = let
      models = builtins.fromJSON agentProfiles.rendered.models;
      subagents = (builtins.fromJSON agentProfiles.rendered.subagents).model_profiles;
    in
      (models ? "review-refuter")
      && (models ? "review-validator")
      && !(subagents ? "review-refuter")
      && !(subagents ? "review-validator");
    subscriptionProfileRegistered = agentProfileStore.profiles ? ${subscriptionProfileName};
    subscriptionProfileRouting =
      agentProfileStore.profiles ? ${subscriptionProfileName}
      && (let
        profile = agentProfileStore.profiles.${subscriptionProfileName};
        rendered = subscriptionHome.aytordev.programs.terminal.tools.pi.agent-profiles.rendered;
        orchestrator = builtins.fromJSON rendered.orchestrator;
        models = builtins.fromJSON rendered.models;
        subagents = (builtins.fromJSON rendered.subagents).model_profiles;
      in
        profile
        != {}
        && lib.all (entry: lib.hasPrefix "openai-codex/" entry.model) (builtins.attrValues profile)
        && (builtins.fromJSON rendered.store).active == subscriptionProfileName
        && orchestrator.defaultProvider == "openai-codex"
        && "${orchestrator.defaultProvider}/${orchestrator.defaultModel}" == profile.orchestrator.model
        && orchestrator.defaultThinkingLevel == profile.orchestrator.thinking
        && models == builtins.removeAttrs profile ["orchestrator"]
        && subagents
        == builtins.mapAttrs (_: entry: {
          inherit (entry) model;
          effort = entry.thinking;
        }) (builtins.removeAttrs profile ["orchestrator" "review-refuter" "review-validator"]));
    # The review relay reads review-refuter from models.json, not subagents.json.
    subscriptionProfileXhigh = let
      rendered = subscriptionHome.aytordev.programs.terminal.tools.pi.agent-profiles.rendered;
      orchestrator = builtins.fromJSON rendered.orchestrator;
      models = builtins.fromJSON rendered.models;
      subagents = (builtins.fromJSON rendered.subagents).model_profiles;
    in
      orchestrator.defaultThinkingLevel
      == "xhigh"
      && builtins.attrNames (lib.filterAttrs (_: entry: entry.thinking == "xhigh") models)
      == ["gentle-ai-verify" "review-refuter" "review-risk"]
      && builtins.attrNames (lib.filterAttrs (_: entry: entry.effort == "xhigh") subagents)
      == ["gentle-ai-verify" "review-risk"];
    hybridProfileRegistered = agentProfileStore.profiles ? ${hybridProfileName};
    hybridProfileRouting =
      agentProfileStore.profiles ? ${hybridProfileName}
      && (let
        profile = agentProfileStore.profiles.${hybridProfileName};
        rendered = hybridHome.aytordev.programs.terminal.tools.pi.agent-profiles.rendered;
        orchestrator = builtins.fromJSON rendered.orchestrator;
      in
        profile
        == expectedHybridProfile
        && (builtins.fromJSON rendered.store).active == hybridProfileName
        && orchestrator
        == {
          defaultProvider = "openai-codex";
          defaultModel = "gpt-6.2-astra";
          defaultThinkingLevel = "high";
        }
        && builtins.fromJSON rendered.models == builtins.removeAttrs expectedHybridProfile ["orchestrator"]
        && (builtins.fromJSON rendered.subagents).model_profiles
        == builtins.mapAttrs (_: entry: {
          inherit (entry) model;
          effort = entry.thinking;
        }) (builtins.removeAttrs expectedHybridProfile ["orchestrator" "review-refuter" "review-validator"]));
    opensourceProfileRouting =
      agentProfileStore.profiles ? "opensource"
      && agentProfileStore.profiles.opensource == expectedOpensourceProfile;
    opensourceRenderedRouting = let
      inherit (agentProfiles) rendered;
      orchestrator = builtins.fromJSON rendered.orchestrator;
      models = builtins.fromJSON rendered.models;
      subagents = (builtins.fromJSON rendered.subagents).model_profiles;
    in
      (builtins.fromJSON rendered.store).active
      == "opensource"
      && orchestrator
      == {
        defaultProvider = "nan";
        defaultModel = "kimi-k3.1-pro";
        defaultThinkingLevel = "high";
      }
      && models == builtins.removeAttrs expectedOpensourceProfile ["orchestrator"]
      && subagents
      == builtins.mapAttrs (_: entry: {
        inherit (entry) model;
        effort = entry.thinking;
      }) (builtins.removeAttrs expectedOpensourceProfile ["orchestrator" "review-refuter" "review-validator"]);
    defaultAgentProfileUnchanged =
      agentProfiles.active
      == "opensource"
      && agentProfileStore.active == "opensource"
      && agentProfileStore.profiles.opensource
      == (builtins.fromJSON (builtins.readFile ../../modules/home/programs/terminal/tools/pi/profiles/opensource.json)).config
      && builtins.fromJSON agentProfiles.rendered.models
      == builtins.removeAttrs agentProfileStore.profiles.opensource ["orchestrator"];
    # Pi owns one generated theme leaf, never the profile/settings/themes root.
    noProfile =
      under ".pi/" noSkills
      == [themeTarget]
      && !(enabled.home.file ? ".pi/agent")
      && !(enabled.home.file ? ".pi/agent/settings.json")
      && !(enabled.home.file ? ".pi/agent/themes")
      && !(enabled.home.sessionVariables ? PI_CODING_AGENT_DIR);
    piPublishedSkills = under ".pi/" enabled == lib.sort builtins.lessThan (expected piRoot ++ [themeTarget]);
    providersDefaultAbsent = !(lib.elem providersTarget (targets enabled)) && !(lib.elem providersTarget (targets noSkills));
    providersPublished = lib.elem providersTarget (targets withProviders);
    providersOnlyExtra =
      under ".pi/" withProviders
      == lib.sort builtins.lessThan (expected piRoot ++ [providersTarget themeTarget]);
    providersContent = let
      file = builtins.getAttr providersTarget withProviders.home.file;
    in
      lib.hasInfix "\"providers\"" file.text && lib.hasInfix "\"example\"" file.text;
    skillsDisabled = under piRoot noSkills == [];
    clientsDisabled = under piRoot noClients == [];
    guidanceCliWithPiSkills =
      installed enabled modernWeb
      && installed piOnly modernWeb
      && !installed noClients modernWeb
      && !installed noSkills modernWeb
      && !installed disabled modernWeb;
    neutralEnabled = enabled.xdg.dataFile ? "aytordev/skills";
    standaloneCollection = under ".local/share/aytordev/" noClients == [catalogRoot];
    neutralDisabled = !(disabled.xdg.dataFile ? "aytordev/skills") && !(noSkills.xdg.dataFile ? "aytordev/skills");
    customHomeAndXdg =
      custom.home.homeDirectory
      == customHomeDirectory
      && under "Data/aytordev/" custom == ["Data/aytordev/skills"]
      && under piRoot custom == expected piRoot;
    clientGates = under piRoot piOnly == expected piRoot;
    noSharedRoot = under ".agents/" enabled == [];
  };
  failed = lib.attrNames (lib.filterAttrs (_: ok: !ok) checks);
in
  if failed != []
  then throw "AI ownership failures: ${lib.concatStringsSep ", " failed}"
  else
    pkgs.runCommand "ai-native-ownership-check" {
      nativeBuildInputs = [pkgs.diffutils pkgs.python3];
    } ''
      # Check the public CLI's installed path before the version probe.
      test -x ${tools.gentle-ai.package}/bin/gentle-ai
      # Run the real pinned binary offline: isolated HOME/XDG and the
      # self-update guard only, expecting the installer's exact version format
      # and no native onboarding profile.
      versionHome="$TMPDIR/gentle-ai-version-home"
      mkdir -p "$versionHome"
      HOME="$versionHome" \
      XDG_CONFIG_HOME="$versionHome/config" \
      XDG_DATA_HOME="$versionHome/data" \
      XDG_CACHE_HOME="$versionHome/cache" \
      GENTLE_AI_NO_SELF_UPDATE=1 \
        ${tools.gentle-ai.package}/bin/gentle-ai version > "$TMPDIR/gentle-ai-version.out" || {
          echo 'gentle-ai version command failed' >&2
          exit 1
        }
      grep -qx 'gentle-ai 5.3.1' "$TMPDIR/gentle-ai-version.out" || {
        echo "unexpected gentle-ai version output: $(cat "$TMPDIR/gentle-ai-version.out")" >&2
        exit 1
      }
      test ! -e "$versionHome/.pi" || {
        echo 'gentle-ai version run created a native onboarding profile' >&2
        exit 1
      }
      # Run the packaged gga hermetically with the same isolated HOME/XDG
      # harness, expecting the tag-derived version line; the trailing ANSI
      # reset is tolerated, not matched. The symlink, not the store path, is
      # the point of the assertion: it reproduces how a profile or
      # `home.packages` invokes the binary through a profile `bin` link.
      ggaHome="$TMPDIR/gga-version-home"
      mkdir -p "$ggaHome" "$TMPDIR/gga-profile-bin"
      ln -s ${pkgs.aytordev.gga}/bin/gga "$TMPDIR/gga-profile-bin/gga"
      HOME="$ggaHome" \
      XDG_CONFIG_HOME="$ggaHome/config" \
      XDG_DATA_HOME="$ggaHome/data" \
      XDG_CACHE_HOME="$ggaHome/cache" \
        "$TMPDIR/gga-profile-bin/gga" --version > "$TMPDIR/gga-version.out" || {
          echo 'gga --version command failed' >&2
          exit 1
        }
      grep -q 'gga v2.10.1' "$TMPDIR/gga-version.out" || {
        echo "unexpected gga version output: $(cat "$TMPDIR/gga-version.out")" >&2
        exit 1
      }
      # Regression: the profiles.json merge must preserve the runtime-owned
      # siblings this repository does not author. gentle-pi stores a per-profile
      # orchestrator mode under `workflow`, beside `profiles` and `active` in the
      # same file, so rebuilding the document from the declared shape would
      # silently reset every profile to the organic mode.
      python - <<'PY'
      import json, os, subprocess, tempfile
      from pathlib import Path

      declared = ${builtins.toJSON declaredProfileNames}
      with tempfile.TemporaryDirectory(prefix="pi-agent-profiles ") as directory:
          home = Path(directory)
          store = home / ".pi/gentle-ai/profiles.json"
          store.parent.mkdir(parents=True)
          runtime_profile = {"orchestrator": {"model": "openai/gpt-5", "thinking": "low"}}
          seeded = {
              "kind": "gentle-pi.agent_model_profiles",
              "version": 1,
              "active": "runtime-only",
              "profiles": {"runtime-only": runtime_profile},
              "workflow": {"runtime-only": {"orchestratorMode": "full-delegation"}},
          }
          store.write_text(json.dumps(seeded))
          store.chmod(0o640)

          def activate():
              result = subprocess.run(
                  ["bash", "-euc", 'source "$1"; printf "continued\\n"', "pi-agent-profiles-test", """${profilesActivation}"""],
                  env=dict(os.environ, HOME=str(home), DRY_RUN_CMD=""),
                  text=True,
                  capture_output=True,
              )
              assert result.returncode == 0, result.stderr
              assert result.stdout == "continued\n", (result.stdout, result.stderr)
              return json.loads(store.read_text())

          merged = activate()
          assert merged["kind"] == "gentle-pi.agent_model_profiles" and merged["version"] == 1, merged
          assert set(declared) <= set(merged["profiles"]), (sorted(merged["profiles"]), declared)
          assert merged["profiles"]["runtime-only"] == runtime_profile, merged["profiles"]
          assert merged.get("active") == "runtime-only", merged.get("active")
          assert merged.get("workflow") == seeded["workflow"], merged.get("workflow")
          assert store.stat().st_mode & 0o777 == 0o640, oct(store.stat().st_mode & 0o777)
          before = (store.read_bytes(), store.stat().st_mtime_ns)
          assert activate() == merged
          assert (store.read_bytes(), store.stat().st_mtime_ns) == before, "re-run must not rewrite the store"
      print("PASS: profiles.json merge preserves runtime profiles, active and workflow")
      PY
      # A live link must be rejected while it is still visible in the source.
      fixture="$TMPDIR/canonical-skill-fixture"
      mkdir -p "$fixture/references"
      printf 'resource\n' > "$TMPDIR/resource.md"
      ln -s "$TMPDIR/resource.md" "$fixture/references/linked.md"
      status=0
      python ${./skill-resources.py} "$fixture" > "$TMPDIR/skill-links.out" 2> "$TMPDIR/skill-links.err" || status=$?
      test "$status" -eq 1
      test ! -s "$TMPDIR/skill-links.out"
      printf 'unexpected symlink in canonical skill: references/linked.md\n' | diff - "$TMPDIR/skill-links.err"
      test -L "$fixture/references/linked.md"
      echo 'PASS canonical skill rejects a live resource symlink'

      # Compare the manifest against the realized package, including its license.
      python -c 'import sys; from pathlib import Path; root = Path(sys.argv[1]); license = root / "LICENSE"; assert license.is_file() and not license.is_symlink(); assert all(p.is_dir() for p in root.iterdir() if p != license); assert sorted(p.name for p in root.iterdir() if p != license) == sys.argv[2:]' \
        ${functionalDesign} ${lib.escapeShellArgs (lib.sort builtins.lessThan functionalDesignNames)}
      ${lib.concatMapStringsSep "\n" (name: ''
          ${lib.optionalString (lib.elem name googleSkills) ''
            python ${./skill-resources.py} ${source name}
          ''}
          test -d ${enabled.home-files}/${piRoot}${name}
          test ! -L ${enabled.home-files}/${piRoot}${name}
          test -L ${enabled.home-files}/${piRoot}${name}/SKILL.md
          test -f ${enabled.home-files}/${piRoot}${name}/SKILL.md
          # The Pi projection and the standalone collection contain the full
          # canonical folder, not just its entry point or a digest.
          for root in ${enabled.home-files}/${catalogRoot} \
            ${enabled.home-files}/${piRoot} \
            ${noClients.home-files}/${catalogRoot} \
            ${custom.home-files}/Data/aytordev/skills; do
            diff -r ${source name} "$root/${name}"
          done
          mkdir "$TMPDIR/isolated-${name}"
          cp -RL ${noClients.home-files}/${catalogRoot}/${name} "$TMPDIR/isolated-${name}/${name}"
          ${lib.optionalString (lib.elem name functionalDesignNames) ''
            diff -r ${source name} "$TMPDIR/isolated-${name}/${name}"
          ''}
          ${lib.optionalString (lib.elem name localNames) ''
            python ${./portable-folder.py} "$TMPDIR/isolated-${name}/${name}"
          ''}
        '')
        names}
      python -c 'import os, sys; assert sorted(os.listdir(sys.argv[1])) == sys.argv[2:]' \
        ${noClients.home-files}/${catalogRoot} ${lib.escapeShellArgs names}
      # Verify copied GoogleChrome skill resources without imposing authored metadata.
      python - <<'PY'
      from pathlib import Path
      import os, re

      for name in ${builtins.toJSON googleSkills}:
          root = Path(os.environ["TMPDIR"]) / f"isolated-{name}" / name
          assert (root / "LICENSE").is_file() and (root / "THIRD_PARTY_NOTICES").is_file()
          entry = (root / "SKILL.md").read_text(encoding="utf-8")
          assert entry.startswith(f"---\nname: {name}\n"), name
          for target in re.findall(r"`(references/[\w/-]+\.md)`", entry):
              assert (root / target).is_file(), target
          if name == "modern-web-guidance":
              assert (root / "guides/ui-components/dialog.md").is_file()
      PY
      # Upstream is exempt from local metadata/rules conventions, not fidelity.
      # Exercise the published launcher and dereferenced copy with no ambient
      # engine, HOME cache, or download fallback. T1 validates the source pin.
      python - <<'PY'
      import os
      from pathlib import Path
      import subprocess

      temporary = Path(os.environ["TMPDIR"])
      home = temporary / "engine-home"
      home.mkdir()
      traps = temporary / "fallback-traps"
      traps.mkdir()
      marker = temporary / "fallback-used"
      for command in ("curl", "wget", "impeccable"):
          trap = traps / command
          trap.write_text(f'#!/bin/sh\necho {command} >> "{marker}"\nexit 97\n')
          trap.chmod(0o755)
      env = {"HOME": str(home), "PATH": f"{traps}:${pkgs.coreutils}/bin"}
      isolated = temporary / "isolated-impeccable/impeccable"
      canonical = Path("${upstream}")
      published = Path("${enabled.home-files}/${piRoot}impeccable")
      manifest = {p.relative_to(canonical) for p in canonical.rglob("*") if p.is_file()}
      assert {p.relative_to(isolated) for p in isolated.rglob("*") if p.is_file()} == manifest
      for path in manifest:
          assert (published / path).is_symlink(), path
          assert (isolated / path).read_bytes() == (canonical / path).read_bytes(), path
      assert all(not p.is_symlink() for p in published.rglob("*") if p.is_dir())
      assert not any(p.is_symlink() for p in isolated.rglob("*"))
      for root in (Path("${enabled.home-files}/${piRoot}"),
                   Path("${noClients.home-files}/${catalogRoot}"),
                   Path("${custom.home-files}/Data/aytordev/skills"),
                   isolated.parent):
          skill = root / "impeccable"
          assert not (skill / "metadata.json").exists()
          assert len(list((skill / "reference").rglob("*.md"))) == 42
          result = subprocess.run([str(skill / "scripts/impeccable"), "engine-probe"],
                                  cwd=temporary, env=env, text=True, capture_output=True, check=True)
          assert result.stdout.strip() == "impeccable-engine 0.1.6", result
      assert not marker.exists(), "launcher attempted fallback"
      assert not list(home.iterdir()), "launcher populated HOME/cache"
      print("PASS upstream publication and isolated offline engine without local metadata")
      PY
      # Running --help uses the copied Nix helper, without invoking Nix builds.
      python "$TMPDIR/isolated-nix/nix/scripts/package-diff-report.py" --help > /dev/null
      # Prove missing support is detected in a completely separate copied folder.
      chmod -R u+w "$TMPDIR/isolated-skill-registry"
      rm "$TMPDIR/isolated-skill-registry/skill-registry/references/skill-resolver.md"
      if python ${./portable-folder.py} "$TMPDIR/isolated-skill-registry/skill-registry"; then
        echo 'Missing portable resolver was not detected' >&2
        exit 1
      fi
      echo 'PASS missing bundled support rejected; neutral and client contents match'
      touch "$out"
    ''
