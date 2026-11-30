# Claude Code Assistant Instructions — bashcuts

## AI Context & Project Overview

You are assisting with **bashcuts**, a personal collection of **bash aliases / functions** and **PowerShell functions** that get sourced into the user's interactive shell (`.bashrc` / `$profile`). The point is to turn long, frequently-used CLI invocations (sfdx, gh, git, az, cci, jira, etc.) into tab-tab-completable `verb-noun` shortcuts.

There is **no compiler, no test runner, and no lint step**. Quality gates are: bash parses cleanly, PowerShell parses cleanly, files are wired into the entry points, and the user verifies behavior in a fresh terminal.

### Key Project Files

- `.bcut_home` — bash entry point; `source`-s every file under `bashcuts_by_cli/`. The user wires this into their `.bashrc` once
- `powcuts_home.ps1` — PowerShell entry point; dot-sources every file under `powcuts_by_cli/`. The user wires this into their `$profile` once
- `bashcuts_by_cli/.<cli>_bashcuts` — one file per CLI/tool, contains `alias` and function definitions
- `powcuts_by_cli/<cli>.ps1` — PowerShell counterparts; contains `function Verb-Noun { … }` definitions
- `vscode_snippets/*.code-snippets` — VS Code snippet JSON files synced via VS Code Settings Sync
- `README.md` — end-user setup and usage guide

## Primary Objectives

1. **Maintain bash + PowerShell parity** — when you add a shortcut for a CLI to one shell, add the equivalent to the other unless the user explicitly says shell-specific
2. **`verb-noun` naming** — every alias/function is `verb-noun` (lowercase in bash, PascalCase in PowerShell) so users can tab-tab to discover them by prefix
3. **Wire new files into the entry points** — a brand-new `bashcuts_by_cli/.foo_bashcuts` is dead weight unless `.bcut_home` sources it; same for `.ps1` ↔ `powcuts_home.ps1`
4. **Match the surrounding style** — read the file you're editing first; bashcuts content varies in formatting and prompt patterns, follow what's already there

## Quick Command Reference

```bash
# Verify a bash file parses (no syntax errors)
bash -n bashcuts_by_cli/.<file>

# Verify a PowerShell file parses (if pwsh is on PATH)
pwsh -NoProfile -Command "[System.Management.Automation.Language.Parser]::ParseFile('powcuts_by_cli/<file>.ps1', [ref]$null, [ref]$null) | Out-Null"

# Confirm a new bash file is sourced from .bcut_home
grep "<filename>" .bcut_home

# Confirm a new .ps1 is dot-sourced from powcuts_home.ps1
grep "<filename>" powcuts_home.ps1

# Reload bash shortcuts in the current shell (after editing)
reinit   # if defined in the user's environment, otherwise open a new shell

# Open the file containing aliases for a given CLI (uses the o- "open" prefix)
o-sfdx   o-git   o-gh   o-az   o-cci
```

## CRITICAL RULES — NO EXCEPTIONS

### After Every Code Change

1. **Bash parse** — `bash -n` every changed file under `bashcuts_by_cli/` and `.bcut_home`. Zero errors. A syntax error here breaks every user's shell on next source.
2. **PowerShell parse** — parse every changed file under `powcuts_by_cli/` and `powcuts_home.ps1` (skip if `pwsh` is unavailable). Zero errors.
3. **Sourcing wire-up** — for any newly-added shell file, confirm it's sourced from the matching entry point.
4. **Side-effect audit** — anything outside an `alias` or `function` body runs at source time, on every shell startup. Don't add `echo`s, network calls, or sleeps without a deliberate reason.
5. **Verification plan** — describe what to type in a fresh bash and/or PowerShell terminal to confirm the change works (the user will run this; you cannot).

### Naming Mandates

- **Bash:** `lowercase-verb-noun` (`deploy-source`, `open-jira`, `o-sfdx`). Prefer the prefix already used in the target file (`o-` for opens, `g-` if a file uses it).
- **PowerShell:** `Verb-Noun` PascalCase, with **approved verbs** (`Get-Verb`). Common acceptable verbs: `Get`, `Set`, `New`, `Open`, `Start`, `Stop`, `Invoke`, `Test`, `Show`, `Find`, `Add`, `Remove`, `Build`, `Deploy`, `Publish`, `Push`, `Pull`, `Sync`, `Connect`, `Watch`. Non-approved verbs trigger a warning every time the user dot-sources their profile.
- **Mirror across shells:** bash `deploy-source` ↔ PowerShell `Deploy-Source`. Same words.

### Code Style Mandates

- **alias vs function (bash)** — use `alias` only for fixed substitutions. The moment you need `$1`, `$2`, `$@`, `read`, conditionals, or anything multi-line, use a function. Aliases don't expand positional parameters the way callers expect.
- **No `Write-Host` for data (PowerShell)** — `Write-Host` cannot be captured or piped. Use it only for user-facing status messages. For values the caller might want to consume, use `Write-Output`, plain expressions, or `return`.
- **No in-script aliases (PowerShell)** — inside committed `.ps1` files prefer full cmdlet names (`Where-Object` over `?`, `ForEach-Object` over `%`, `Get-ChildItem` over `ls`/`gci`).
- **Never re-wrap a typed collection in `@()` (PowerShell)** — once you've built a `[System.Collections.Generic.List[object]]` (or any typed collection), do **not** pass its result through the `@()` array-subexpression. `@()` forces the list into a **fixed-size `[object[]]`**, and the next `.Add()` on that result throws `Collection was of a fixed size` / `does not contain a method named 'Add'` at runtime — a footgun that keeps getting reintroduced. The `List` already exposes `.Count` and enumerates (and PowerShell unrolls it on output exactly like an array), so return it as-is. Only cast `[object[]]$records` when a downstream `[object[]]`-typed parameter genuinely needs an array — and even then the parameter binder usually coerces a `List` for you, so prefer passing the `List` directly. **Bad:**
  ```powershell
  $records = New-Object System.Collections.Generic.List[object]
  # ... $records.Add(...) ...
  $roster = @($records)          # now a fixed-size object[]; a later .Add() blows up
  Save-AzDevOpsTeamCache -Members $roster
  return $roster
  ```
  **Good:**
  ```powershell
  $records = New-Object System.Collections.Generic.List[object]
  # ... $records.Add(...) ...
  Save-AzDevOpsTeamCache -Members $records   # [object[]] param coerces the List
  return $records
  ```
  Reserve `@(...)` for the cases it's actually meant for: normalizing an *unknown* return (scalar / `$null` / array) to an array so `.Count` and `foreach` are safe (`$roster = @(Get-AzDevOpsTeam)`), or producing an empty array (`return @()`). It is not a no-op finisher to slap on a `List` you already control.
- **Quote variable expansions (bash)** — paths with spaces (`C:\Program Files`, `~/Library/Application Support`) break unquoted `$var`. The README explicitly warns about path-with-spaces; new code must respect that.
- **macOS `start`** — `.bcut_home` aliases `start` to `open` on Darwin. Code that uses `start` to open files/URLs is fine; **don't redefine `start` and don't pass platform-specific flags** (e.g. Windows `start /B`, mac `open -a "App"`) without an OS conditional.
- **No comments for self-evident code** — only comment where the logic is genuinely non-obvious.
- **Breathing room** — keep code visually scannable. Two blank lines between top-level function definitions in a `.ps1` or `.<cli>_bashcuts` file. One blank line between logical groups inside a function body (e.g. before a `foreach`, before a final `return`, between a setup block and the work that uses it). A wall of code without spacing makes review and edits harder; don't be stingy with vertical whitespace.
- **Extract repeated branches into private helpers** — if the same `if ($IsWindows -or ...)` / `elseif ($IsMacOS -or $IsLinux)` (or any other repeating decision) appears in two or more functions, lift it into a small private helper (e.g. `Get-AzDevOpsPlatform` returning `'Windows'`/`'Posix'`, or `Get-AzDevOpsCronLine` building the cron string). Same rule for bash: if two functions repeat the same `case "$OSTYPE"` block, extract it into `_bashcut_os` in `.bash_commons` or the file's local helper. Private helpers can use unapproved verbs since they aren't user-facing — readability of the public surface is what matters. Apply this proactively when implementing parallel `Register-/Unregister-` style pairs.
- **Never `return` a function call directly** — capture the call's result in a named local variable on its own line, then `return $thatVariable`. This applies to both PowerShell and bash. **Bad:** `return Get-Something -Param $x` / `return Read-AzDevOpsJsonCache -Path $p ...`. **Good:**
  ```powershell
  $result = Get-Something -Param $x
  return $result
  ```
  Reasons: a named local makes the value inspectable in a debugger / `Set-PSBreakpoint`, surfaces the type at the assignment site, gives a single explicit exit point, and makes refactoring (logging, transforming, validating before return) a one-line edit instead of restructuring the return statement. Applies to pipeline expressions too — assign `$rows = $raw | ForEach-Object { … }` then `return $rows`. Allowed exceptions: trivial value literals (`return $null`, `return $true`, `return ''`), and explicit `return` of an already-named variable.
- **Multi-line `if`/`elseif`/`else` blocks always — no inline shorthand** — every branch body lives on its own line with the body indented; never collapse a conditional to `if ($cond) { x } else { y }` on a single line. The `} else {` / `} elseif (...) {` joiners stay on the same line (existing project K&R style). Applies even when the conditional is the right-hand side of an assignment or a hashtable property value. **Bad:**
  ```powershell
  $key  = if ($null -ne $item.Parent) { $item.Parent } else { 0 }
  Id    = if ($f.'System.Id') { [int]$f.'System.Id' } else { [int]$Raw.id }
  ```
  **Good:**
  ```powershell
  $key = if ($null -ne $item.Parent) {
      $item.Parent
  } else {
      0
  }

  Id = if ($f.'System.Id') {
      [int]$f.'System.Id'
  } else {
      [int]$Raw.id
  }
  ```
  Reasons: each branch gets its own breakpoint line, adding a second statement to one branch is a one-line diff instead of restructuring, and the visual weight of the conditional matches its semantic weight. Same rule for bash — never compress `if condition; then x; else y; fi` to a single line; expand each branch to its own line.
- **Name your magic strings, codepoints, and literal values** — never inline `[char]0x1F4E6`, raw escape sequences, or string literals whose intent isn't obvious at the call site. Hoist them into named locals (or `$script:`-scoped constants when reused across functions) whose names describe purpose. **Bad:**
  ```powershell
  switch ($Type) {
      'Epic'       { return "$([char]0x1F4E6)" }
      'Feature'    { return "$([char]0x1F3AF)" }
      'User Story' { return "$([char]0x1F4DD)" }
  }
  ```
  **Good:**
  ```powershell
  $iconEpic    = "$([char]0x1F4E6)"   # package
  $iconFeature = "$([char]0x1F3AF)"   # bullseye
  $iconStory   = "$([char]0x1F4DD)"   # memo

  switch ($Type) {
      'Epic' {
          return $iconEpic
      }
      ...
  }
  ```
  Reasons: a `0x1F4E6` literal tells the reader nothing; `$iconEpic` tells them everything. The named local is also the single point of change if the glyph needs swapping. Same rule for bash — define `local icon_epic=$'\xf0\x9f\x93\xa6'` (or assign once at the top of the function) rather than scattering raw bytes through a `case` statement. The em-dash `[char]0x2014` and the four-space tree indent `'    '` are likewise candidates for naming when they appear in two or more places.
- **Switch branches expand across multiple lines, with breathing room between them** — no `'Epic' { return $x }` one-liners. Each `case` opens on its own line, the body is indented on the next line, the closing `}` lives on its own line, and a blank line separates branches. Same rationale as the multi-line `if`/`else` rule: per-branch breakpoints, one-line diff to add a second statement, and visual weight that matches the branch's semantic weight. **Bad:**
  ```powershell
  switch ($Type) {
      'Epic'    { return $iconEpic }
      'Feature' { return $iconFeature }
      default   { return '*' }
  }
  ```
  **Good:**
  ```powershell
  switch ($Type) {
      'Epic' {
          return $iconEpic
      }

      'Feature' {
          return $iconFeature
      }

      default {
          return $iconUnknown
      }
  }
  ```
  Same rule for bash `case ... esac` — never compress a case arm to `pattern) cmd ;;` on one line; expand to a multi-line block with a blank line between arms.

## Project Structure

```
.
├── .bcut_home                          # Bash entry point — sources every file under bashcuts_by_cli/
├── powcuts_home.ps1                    # PowerShell entry point — dot-sources every file under powcuts_by_cli/
├── README.md                           # End-user setup + usage guide
├── bashcuts_by_cli/                    # Bash shortcut files, one per CLI/tool
│   ├── .bash_commons                   # Shared helpers used by other files
│   ├── .sfdxcli_bashcuts                # Salesforce sfdx
│   ├── .gitcli_bashcuts                # git
│   ├── .ghcli_bashcuts                 # GitHub CLI (gh)
│   ├── .ccicli_bashcuts                # CumulusCI (cci)
│   ├── .az_bashcuts                    # Azure CLI
│   ├── .open_bashcuts                  # "o-" open shortcuts (open files / URLs)
│   ├── .robot_bashcuts                 # Robot Framework helpers
│   └── .support_bashcuts               # Misc support
├── powcuts_by_cli/                     # PowerShell counterparts
│   ├── pow_common.ps1                  # Shared helpers
│   ├── pow_open.ps1                    # "Open-" shortcuts
│   ├── pow_timer.ps1                   # Pomodoro / timer helpers
│   ├── sfdx_cli.ps1
│   ├── git_common.ps1
│   ├── azdevops_db.ps1                 # Azure DevOps `az boards` data-plane wrappers
│   ├── azdevops_auth.ps1               # Setup + diagnostics + az-Connect-AzDevOps (entry point)
│   ├── azdevops_paths.ps1              # Filesystem layout + WIQL defaults (plumbing)
│   ├── azdevops_sync.ps1               # Cache sync engine + scheduled refresh
│   ├── azdevops_views.ps1              # Assigned / mentions / tree / board / features views
│   ├── azdevops_find.ps1               # az-Find-AzDevOpsWorkItem drill-down
│   ├── azdevops_classification.ps1     # Areas + iterations (show/get/find)
│   ├── azdevops_create_pickers.ps1     # Field prompts + create-flow pickers
│   ├── azdevops_create.ps1             # az-New-AzDevOps{UserStory,Feature,FeatureStories}
│   ├── azdevops_draft.ps1              # Deferred "brain-dump" draft: build a hierarchy locally, publish once
│   ├── azdevops_schema.ps1             # Field-schema cache (per-org)
│   ├── azdevops_openers.ps1            # az-Open-* file/folder openers
│   ├── azdevops_projects.ps1           # Multi-project map + active-project switcher
│   ├── azdevops_help.ps1               # az-help — guided walkthrough of az-AzDevOps* surface
│   ├── localhost_viewer.ps1            # Shared 127.0.0.1 viewer plumbing (listener, CSP headers, static assets, tile cache)
│   ├── daily_viewer.ps1                # Daily viewer backend — tiles + routes on top of localhost_viewer.ps1
│   ├── azresources_data.ps1            # Azure / Entra footprint fetchers + tenant-keyed tile cache, az-Sync-AzResources
│   ├── azresources_views.ps1           # az-Show-Az{RoleAssignments,GroupMemberships,AppRegistrations,ManagedIdentities,ExpiringCredentials} cache views
│   ├── azresources_viewer.ps1          # az-Start-AzResourceViewer — localhost server for azure-viewer/ (port 8771)
│   ├── pester.ps1                      # Pester test helpers
│   └── jira_automations.ps1
├── vscode_snippets/                    # VS Code snippets synced via VS Code Settings Sync
│   ├── Apex.code-snippets
│   ├── azure-cli.code-snippets
│   ├── lwc.code-snippets
│   └── powershell.code-snippets
├── azure-viewer/                       # Azure Resource Viewer — localhost HTML app over the az-Sync-AzResources cache
│   ├── index.html                      # Four-tile dashboard: roles, groups, apps, managed identities
│   ├── styles.css                      # Same token set as daily-viewer/styles.css
│   ├── app.js                          # Render-from-API, per-tile refresh, filter, theme
│   └── favicon.svg
└── daily-viewer/                       # Azure DevOps daily viewer — localhost HTML app (front-end surface)
    ├── index.html                      # Cache-backed 2x2 tile dashboard (mock → live)
    └── wpf/                            # WPF prototype of the same viewer (reference; the HTML path is primary)
        ├── DailyViewer.xaml
        ├── Start-DailyViewer.ps1
        └── README.md
```

Note the asymmetric naming: bash files use a `.<cli>_bashcuts` dotfile pattern, PowerShell uses `<cli>.ps1`. Some bash files have no dedicated PowerShell counterpart and vice-versa (e.g. `.bash_commons` ↔ `pow_common.ps1`, `.support_bashcuts` has no pwsh equivalent). That's intentional — only enforce parity when the issue calls for it or when adding a new CLI wrapper.

## Front-End Conventions (`daily-viewer/`, `azure-viewer/`)

`daily-viewer/` and `azure-viewer/` are the browser-facing surfaces in this repo: HTML dashboards that render from a **local cache** — the Azure DevOps daily agenda, and your Azure / Entra footprint (role assignments, groups, app registrations, managed identities) respectively — served on `127.0.0.1` by a PowerShell backend built on the shared `localhost_viewer.ps1` plumbing (`daily_viewer.ps1`, `azresources_viewer.ps1`). Both are **operated, not read** — treat it as information design, and hold it to the rules below. `/senior-frontend-engineer` (part of `/code-review`) enforces them.

The shell rules elsewhere in this file still apply in spirit — **match the surrounding style**, **breathing room**, **name your magic values**, **no self-evident comments**, **no premature abstraction**. These add to them for HTML/CSS/JS.

### Security — the browser is untrusted (NO EXCEPTIONS)

- **Escape untrusted data — never build markup from it.** Azure DevOps titles, discussion text, display names, and area/iteration paths are user-entered; so are Entra group / app / identity display names, role names, and ARM scope paths in `azure-viewer/`. Inject them with `textContent` / `createElement` / `setAttribute`, or a templater that escapes by default. **Never** `innerHTML = "…" + item.title` or `innerHTML` a template string with interpolated cached fields — that is the XSS hole this project is most likely to grow. Static literal markup (no interpolation) is fine.
- **Secrets stay server-side.** No Azure DevOps PAT, `az` token, connection string, or org secret in HTML/JS/config shipped to the page. The token lives in the backend process only.
- **Bind the local server to `127.0.0.1`/`localhost` only** — never `0.0.0.0`. The browser talks to a same-origin local endpoint; the endpoint holds the credentials.

### Structure & accessibility

- **Semantic first.** Collapsibles are `<details>/<summary>` (native keyboard + `aria-expanded`, works with JS off), not `<div onclick>`. Interactive things are `<button>`. Wrap the page in `<main>` and each tile in a `<section aria-labelledby>`; the toolbar is a `<header>`/`<nav>`. Repeated item rows are `<ul><li>`, not sibling `<div>`s. Meeting times are `<time datetime="…">`.
- **Label the non-text.** Icon-only buttons get `aria-label`; decorative SVGs get `aria-hidden="true"`.
- **Announce async change.** A refresh that flips "cached 5m ago" → "cached just now" updates an `aria-live="polite"` region so it isn't silent to a screen reader.
- **Focus & motion.** Every interactive element has a visible `:focus-visible` state; all animation sits under `@media (prefers-reduced-motion: reduce)`.

### CSS

- **Design tokens via custom properties.** Colors, spacing, and type sizes go through `var(--…)`. Keep a spacing scale (`--space-1…`) — don't scatter ad-hoc `px` paddings.
- **Theme by redefining tokens only.** Light/dark live in `:root`, `@media (prefers-color-scheme: dark)`, and `:root[data-theme="dark"|"light"]`, and they redefine **only the tokens**. A component that hardcodes a color inside a theme block breaks the other theme. Style both themes with equal care.
- **`rem` for type and spacing** (scales with the user's font-size); `px` only for borders/hairlines.
- **Low specificity.** Single classes or `data-*` attributes. No `#id` selectors for styling, no `!important`, no long descendant chains.

### Structure of the code (MVC / separation of concerns)

- **The view is a function of data.** Render tiles from a JS data model (a render function or `<template>` + `.map()`), not hand-authored per-item markup. A count/badge is derived (`items.length`), never a second literal that can drift from the list it summarizes.
- **Model / View / Controller stay separate.** Model = the cached JSON (+ staleness rules); View = the render layer; Controller = event handlers + the thin local API. Keep the **cheap cache-read** path distinct from the **expensive per-tile refresh** (the `az`/Outlook call) — that split is the whole point of the cache.
- **CSP-friendly in the served app.** No inline `onclick=`/`style=` (use `addEventListener`), no CDN scripts or webfont links — self-contained / same-origin so the page runs under a strict CSP with no `unsafe-inline`. **Exception:** the single-file mock (`index.html`) and any Artifact preview keep inline `<style>`/`<script>` — that's required by the Artifact CSP and is the established pattern for the mock phase.
- **Vanilla JS, no framework.** At this scale (a handful of tiles) a render function plus one small state object beats React/Vue and keeps the "opens instantly, no build step" property. Don't add a framework, client router, or state store unless an issue explicitly calls for it — that's premature abstraction.
- **Progressive enhancement.** Core content and collapse degrade gracefully (the `<details>` tiles already work with JS disabled — don't replace them with a JS-only toggle).

### Externalize when it goes live

The mock is one self-contained `index.html` (fine, and required for Artifact preview). When it becomes a served app, split linked `styles.css` + `app.js` (browser caching, strict CSP, separately testable render functions). Backend `.ps1` serving either viewer (`daily_viewer.ps1`, `azresources_viewer.ps1`, `localhost_viewer.ps1`, and anything under `daily-viewer/`) follows the PowerShell rules above and is reviewed by both `/senior-powershell-engineer` and `/senior-frontend-engineer`.

## Architecture Patterns

### Shell Load Flow

```
User opens a terminal
  → ~/.bashrc sources $PATH_TO_BASHCUTS/bashcuts/.bcut_home
    → .bcut_home runs an `if [ -f … ]; then source …` block per file under bashcuts_by_cli/
      → each .<cli>_bashcuts defines aliases + functions in the user's interactive shell

User opens a PowerShell terminal
  → $profile dot-sources $path_to_bashcuts\powcuts_home.ps1
    → powcuts_home.ps1 dot-sources each .ps1 under powcuts_by_cli/
      → each <cli>.ps1 defines functions in the user's session
```

### Key Design Decisions

- **Sourced into the interactive shell, not run as a script.** Top-level code runs on every shell startup. Anything that isn't an `alias`/`function` definition is a side effect. The existing entry points already do `echo "bashrc loaded"` and `Write-Host "powershell starting"` — that's the established pattern, but new unconditional output is noise.
- **Path-with-spaces is unsupported by design.** The README tells users to clone bashcuts into a path without spaces. `.bcut_home` uses unquoted `$PATH_TO_BASHCUTS/bashcuts/...` because of this. When adding new code, still quote your own variables — but don't try to "fix" the entry-point path handling unless the user asks.
- **`reinit` reloads in the current shell** — modifying a file requires re-sourcing or opening a new shell. The README points users at this. Tell users which one they need to do after a change.
- **`o-` is the open prefix** — `o-sfdx`, `o-git`, etc. open the underlying shortcut file in the editor (commonly VS Code) so the user can browse/edit shortcuts without leaving the terminal. Honor that prefix when adding open shortcuts.

### Tab-Completion Convention

Tab-tab on `verb-` shows every alias/function with that verb. This is why naming must be `verb-noun` — it's the discovery mechanism. Examples: `o-` → opens, `deploy-` → deployments, `get-` → gets. A new shortcut should slot into an existing verb prefix when it makes sense; only invent a new verb when none of the existing ones fit.

## Implementation Checklist

When implementing a new feature or fixing a bug:

- [ ] Read the target file(s) before making changes — match the existing style
- [ ] If adding a CLI wrapper, implement in **both** `bashcuts_by_cli/` (bash) and `powcuts_by_cli/` (PowerShell) — unless the issue says shell-specific
- [ ] If you create a new file under `bashcuts_by_cli/`, add a sourcing block to `.bcut_home`
- [ ] If you create a new file under `powcuts_by_cli/`, add a dot-sourcing block to `powcuts_home.ps1`
- [ ] `bash -n` every changed bash file — zero syntax errors
- [ ] Parse every changed `.ps1` (or note pwsh unavailable)
- [ ] Update README if you added a new CLI section, new prerequisite tool, or changed the setup snippets
- [ ] Provide a verification plan: what to type in a fresh bash terminal and/or PowerShell terminal to confirm the new shortcut works

## Common Tasks

### Adding a New CLI Shortcut to an Existing File

1. Identify the target file (`bashcuts_by_cli/.<cli>_bashcuts` and `powcuts_by_cli/<cli>.ps1`)
2. Choose a `verb-noun` name; check for collisions: `grep "alias <verb-noun>=" bashcuts_by_cli/*` and `grep "function <Verb-Noun>" powcuts_by_cli/*`
3. Add the alias/function in both files, matching the established style of neighboring entries
4. `bash -n` and `pwsh` parse the changed files
5. Provide the user a verification plan — open a new bash terminal, tab-tab on the verb prefix, run the shortcut

### Adding a Wrapper for a Brand-New CLI

1. Create `bashcuts_by_cli/.<newcli>_bashcuts` and `powcuts_by_cli/<newcli>.ps1`
2. Add a sourcing block to `.bcut_home` (mirror the existing `if [ -f … ]; then source …; else echo "missing …"; fi` pattern)
3. Add a dot-sourcing block to `powcuts_home.ps1` (mirror the existing `Get-Content`/`if`/`. <path>` pattern)
4. Add the new CLI to the README's prerequisites bullet list
5. Add a brief mention under "How to use bashcuts" so `o-<newcli>` discovery makes sense

### Fixing a Bug in an Existing Shortcut

1. Reproduce the failure path mentally (or ask the user for the exact command they typed and the error)
2. Read the function/alias and any helpers it calls (`.bash_commons` for bash, `pow_common.ps1` for PowerShell)
3. Apply the minimum fix — bashcuts grows by accretion; resist refactoring neighboring shortcuts
4. Provide a verification plan that exercises the fixed path

### Adding or Updating a VS Code Snippet

1. Edit the relevant `vscode_snippets/<lang>.code-snippets` JSON file
2. Validate the JSON parses (`python -c "import json,sys; json.load(open(sys.argv[1]))" vscode_snippets/<file>.code-snippets`)
3. Tell the user that their editor will pick the change up via Settings Sync — no shell `reinit` needed

## Slash Commands (`.claude/commands/`)

This repo defines its own Claude Code slash commands:

| Command | What it does |
|---|---|
| `/new-issue` | Interactive product discovery → drafts and creates a GitHub issue |
| `/next-task <N>` | Picks up an issue, creates a feature branch, plans the work |
| `/project-sync` | Aligns issue ↔ PR ↔ branch on GitHub |
| `/criteria-check` | Verifies issue acceptance criteria against the code |
| `/docs-check` | Audits README + sourcing wire-up |
| `/azdevops-diagrams-check` | When AzDO source files change, verifies `docs/azure-devops-diagrams.md` is in sync and proposes targeted mermaid edits |
| `/code-review` | Runs `senior-bash-engineer` + `senior-powershell-engineer` + `/security-review` + `senior-clean-code-engineer` + `senior-frontend-engineer` + `senior-azure-resources-engineer` + `senior-entra-identity-engineer` in parallel |
| `/senior-bash-engineer` | Solo bash review (called by `/code-review`) |
| `/senior-powershell-engineer` | Solo PowerShell review (called by `/code-review`) |
| `/senior-clean-code-engineer` | Solo clean-code review — duplication, function shape, abstraction debt; enforces CLAUDE.md's extract-repeated-branches + breathing-room rules (called by `/code-review`) |
| `/senior-frontend-engineer` | Solo front-end review — semantic HTML + a11y, CSS token/specificity/unit hygiene, data-driven rendering, untrusted-data escaping (XSS); owns the `daily-viewer/` and `azure-viewer/` web surfaces (called by `/code-review`) |
| `/senior-azure-resources-engineer` | Solo Azure resources review — ARM / RBAC correctness, `az` flag + output-shape audit, subscription fan-out cost, Windows `az.cmd` argument safety, read-only guarantee; owns `azresources_*` / `azure-viewer/` (called by `/code-review`) |
| `/senior-entra-identity-engineer` | Solo Entra ID (identity provider / authentication services) review — token + secret exposure, sign-in type coverage, Microsoft Graph correctness, app registration vs service principal semantics, credential metadata (called by `/code-review`) |
| `/pr-body` | Builds / refreshes the PR body table of contents |
| `/pr-flow` | Full pipeline: parse-checks → commit → push → PR → code-review → docs-check → criteria-check → azdevops-diagrams-check → pr-body |

Use them. `/pr-flow` is the standard "ship it" command.

## Remember

- **Both shells** — new CLI wrappers go in `bashcuts_by_cli/` AND `powcuts_by_cli/` unless the issue is shell-specific
- **Wire it up** — a new file in `bashcuts_by_cli/` must be sourced from `.bcut_home`; a new `.ps1` must be dot-sourced from `powcuts_home.ps1`
- **`verb-noun`** — every alias/function name; bash lowercase, PowerShell PascalCase with an approved verb
- **Side effects on source** — anything outside `alias`/`function` runs on every shell startup; don't add noise
- **Mac `start`** — already aliased to `open` on Darwin in `.bcut_home`; don't redefine
- **Path-with-spaces** — clone path is unsupported per README; quote your own variables but don't try to "fix" the entry points
- **No tests / no compiler** — your gates are `bash -n`, `pwsh` parse, sourcing wire-up, and a verification plan the user can run
- **Breathing room + DRY** — two blank lines between top-level functions, one blank line between logical groups within a function; if the same `if`/`case` branch appears in two or more functions, extract a private helper

---

_This document is optimized for Claude Code. Refer to `README.md` for end-user setup and usage._
