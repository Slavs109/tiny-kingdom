# Resource review
Consulted shared free-game-tools and resource catalog. Keep native Java and Canvas for this small existing game; Godot migration would add complexity and risk save compatibility. No new runtime dependencies or external assets adopted. Existing AGP and JUnit versions require CI verification; no paid services.

## Superpowers (developer tooling only)
Claude Code plugin from https://github.com/obra/superpowers, MIT, enabled in `.claude/settings.json` and pinned to tag v7.1.0 (commit 522986dabe61efd8bee711a6ffe30df679cf6195 when reviewed). Provides planning, TDD, debugging and review skills. Not part of the app or APK. Its SessionStart hook only loads the using-superpowers skill text. The optional brainstorming browser companion loads a logo from primeradiant.com; set `SUPERPOWERS_DISABLE_TELEMETRY=1` to turn that off. AGENTS.md takes precedence over its skills. Review upstream changes before moving the pin.
