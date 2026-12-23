# Copilot instructions — CCSystem

## Purpose

CCSystem is the **development workspace** for personal/shared GitHub Copilot
tooling: skills, custom agents, and MCP servers. Everything here should be
treated as **in-development** — iterate freely, and only promote items to the
marketplace (see below) once they are stable and the user explicitly asks
for that.

## Repository roles

This workspace contains repositories with distinct roles. Keep work in the
repo that matches its purpose:

1. **CCSystem** (this repo) — where all new/WIP Copilot skills, agents, and
   MCP servers are authored and iterated on. This is the source of truth
   while something is under development.
2. **`copilot-marketplace`** (separate repository) — the **published product**.
   It is structured as a Copilot CLI plugin marketplace consumed by other
   repos. Only finished, stable items get promoted here as plugin packages,
   and **only when the user explicitly requests the promotion**. Do not do
   exploratory/WIP development directly in that repository, and do not
   promote items on your own initiative.
3. **`ec_accurev_git`** (git submodule) — the **work repo** for actual
   firmware/validation engineering tasks (EC, BMC, SharedModules, TPM,
   ValidationCommon, etc.). It is unrelated to Copilot-tooling development;
   follow its own `AGENTS.md` when working there. Don't develop Copilot
   tooling inside it.
4. **`build_src`** (git submodule) — Tavor Veloce build sources.

## Repo layout

```
.github/skills/   Copilot skills, including bundled MCP servers:
                    gitlab-mcp/   outlook-mcp/   teams-mcp/   teb-mcp/
                    shared-module-convert-test-and-parm/
                    weekly-mail/  (weekly WW status mail drafter)
                    hebrew-pdf-text-edit/  (edit text inside Hebrew PDFs)
                    local-building-bmc-modules/  (bounded BMC builds and incremental-cache recovery)
                    local-running-bmc-module-test/  (clean, build, list tests, run one test by index)
                    local-nuvo-win2-bmc-test/  (same as above, on nuvo-win2 over SSH)
                    _group-template/  (template for bundling many skills into
                                       one plugin; see its README)
                    tavor_veloce/
                      AGENTS.md  (checkpoint rule for current/future skills)
                      local_tavor_veloce_xwave-on/  (manual Xwave/Visualizer reminder)
                      local_tavor_veloce_connect-to-veloce-machine/  (SSH to cm5/cm6)
                      local_tavor_veloce_active-emulation/  (choose build and emu_* directory)
                      local_tavor_veloce_source-environment/  (prepare a persistent tmux/CSH shell)
                      local_tavor_veloce_run-emulation/  (choose straps; launch once to VSIM CLI)
                    local-clearing-bmc-module-artifacts/  (clean one BMC module without rebuilding)
                    shared-skill-*/  local-skill-marketplace-update/
                                     (SSH, pdftomd RAG, spec grounding, skill/rule
                                      authoring, marketplace sync; ex-plugins)
                    superpowers/  (local copy of obra/superpowers v7.0.1, MIT;
                                   brainstorming, TDD, debugging, plans, reviews)
.github/hooks/    Repo hooks; superpowers.json injects using-superpowers at
                  session start (replaces the superpowers plugin hook)
.github/agents/   Custom agent definitions, including the ilabu21 RAG
                  operator (must live under .github/ for the Copilot CLI
                  to recognize them)
ec_accurev_git/       Submodule → firmware/validation work repo
build_src/           Submodule → Tavor Veloce build sources
```

Keep this section in sync with `README.md`'s layout description if either
changes.

## Workflow rules

- **Checkout paths:** Follow [checkout path settings](.github/instructions/checkout-paths.md).
  Resolve the current clone with `HOME_REPO` and `HOME_EC_ACCUREV_GIT_REPO`;
  use `NUVO_WIN2_EC_ACCUREV_GIT_REPO` only for `nuvo-win2`. These are path
  patterns, not directories to pass directly to commands.
- **No installed plugins:** this machine uses local skills only. Edit skills in
  `.github\skills\` directly; do not `copilot plugin install` them back. The
  marketplace stays a publish target only when the user asks for promotion.
- **Adding a new skill / agent / MCP server**: build and iterate under
  `.github/skills/` or `.github/agents/` in CCSystem first. Don't add new,
  unproven items directly to `copilot-marketplace`.
- **Grouping skills**: use `.github\skills\<group>\<skill>\SKILL.md` as described
  in `.github\skills\_group-template\README.md`. Nested discovery was verified
  with Copilot CLI 1.0.105. `group.json` is local bookkeeping, not a Copilot
  manifest or an automated promotion mechanism.
- **Tavor Veloce state**: every skill under `.github\skills\tavor_veloce\`
  must follow that group's `AGENTS.md` and use the single ignored per-session
  `.copilot\state\tavor_veloce\<session-id>\progress.json`. All skills' progress/
  status lives under `skills["<skill-name>"]`; never create per-skill files.
  Save each user selection immediately, preserving other entries and applying
  dependent invalidations in one atomic save. Apply this to future skills too.
  Keep the file after each session for user review. Saved choices
  do not prove a live SSH connection or successful emulator action.
  `local_tavor_veloce_source-environment` follows `local_tavor_veloce_active-emulation`, leaves a verified tmux/CSH
  shell for future commands, and does not launch Veloce. Its entry records
  readiness; environment changes live in the remote pane, not in the JSON.
  `local_tavor_veloce_run-emulation` follows verified source readiness in that exact pane and
  records straps, guarded dispatch and a fresh numbered VSIM CLI prompt in
  its entry in that same file. Inspect existing attempts read-only before
  any source skill/CSH probe. Host/build/emulation/source invalidation clears
  launch readiness but retains old terminal/attempt identity in
  `skills["local_tavor_veloce_run-emulation"].verification.retired_attempts`; it never authorizes
  interruption, re-source, cleanup or a duplicate launch. CLI ready is not
  boot complete.
- **Promoting something to the marketplace**: only do this when the user
  explicitly requests it. Use a separate marketplace checkout; it is not a
  CCSystem submodule. When requested:
  1. Package it under `copilot-marketplace/plugins/<name>/`, with a
     `plugin.json` pointing at its `skills/` and/or `agents/` folder(s).
  2. Register the plugin in
     `copilot-marketplace/.github/plugin/marketplace.json`.
  3. Update the internal registries:
     `copilot-marketplace/marketplace/skills_catalog.json` and
     `copilot-marketplace/marketplace/agent-catalog.json`.
  4. Follow `copilot-marketplace`'s own `.github/copilot-instructions.md`
     for marketplace-specific conventions in that checkout.
- **Work tasks** (firmware/validation, not Copilot tooling): do these in
  `ec_accurev_git`, following its own `AGENTS.md`. Keep CCSystem focused on
  Copilot tooling development only.
- **Firmware branch switches:** Use the `ec_accurev_git` checkout under the
  current CCSystem workspace root. Before switching, verify the repository root and run
  `git status --porcelain --untracked-files=normal` in that checkout.
  If the check fails or shows changes, stop. Report the current branch,
  requested branch, and blocker. Wait for explicit direction.
  Do not switch branches, stash, commit, discard, or move the existing
  changes, or create or reuse another worktree, branch, or clone as a workaround.
  Before editing or committing firmware, verify that this exact checkout is
  on the requested branch. A matching branch elsewhere is not sufficient.

## Submodules

Declared in `.gitmodules`:

| Path                 | Remote |
|----------------------|--------|
| `ec_accurev_git`      | `git@gitlab2.nuvoton.co.il:validation/ec_accurev_git.git` |
| `build_src`           | `git@gitlab2.nuvoton.co.il:tavor/veloce/build_src.git` |

Common commands:

```bash
# Clone with submodules
git clone --recurse-submodules <CCSystem-url>

# Initialize/update submodules after a plain clone or pull
git submodule update --init --recursive

# Pull the latest from a submodule's own remote (e.g. after upstream changes)
git submodule update --remote ec_accurev_git

# After updating a submodule's contents, commit the new pointer in CCSystem
git add ec_accurev_git
git commit -m "Bump <submodule> to latest"
```

## Security

- **Never commit private keys or secrets.** `id_rsa`, `*.pem`, `*.key`, `.env`
  are git-ignored. Keep SSH keys in `~/.ssh`.
- MCP code and configs reference internal hostnames and project paths; keep
  this repository private unless those references are removed.

## Additional instruction files (read on demand)

These live in `.github\instructions\`. Read the file before acting when its
condition applies:

| File | Read when |
|---|---|
| `.github\instructions\manual_mode.instructions.md` | The user's message contains "manual mode": teach one command-line step at a time instead of executing. |
| `.github\instructions\ec_accurev_git.instructions.md` | Working on anything under `ec_accurev_git/`. |
| `.github\instructions\BMC_booter_sync_how_to_use.instructions.md` | Running or integrating a `nuvoton_tests` UART/run-all scenario with `--booter_sync`. |
| [Coding standards](.github/instructions/coding_standarts.instructions.md) | Before any code change. Includes general change rules, the function-design workflow, and C/C++ placement and style rules. |
| [Bash coding standards](.github/instructions/bash_coding_standards.instructions.md) | When writing or editing Bash, or changing C++ that launches Bash for the BMC host. |
