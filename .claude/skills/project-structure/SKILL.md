---
name: project-structure
description: Folder layout, naming, requires, entry points, config/types placement, tooling and delivery rules for Rojo + Wally + Vide Roblox projects built from this template. Use before adding any new file, module, system, package, or entry point.
---

# Project structure

## Layout

| Filesystem | DataModel | Holds |
|---|---|---|
| `Packages/` | `ReplicatedStorage.Packages` | Wally deps (generated, never hand-edit) |
| `src/shared/` | `ReplicatedStorage.Shared` | Code used, or reasonably expected to be used, by both sides |
| `src/server/` | `ServerScriptService.Server` | Server-only code |
| `src/client/` | `StarterPlayer.StarterPlayerScripts.Client` | Client-only code |
| `assets/` | *(not synced)* | Source art for uploaded assets |
| `tests/` | *(not synced)* | `*.spec.luau` tests for pure modules, run with the standalone `luau` CLI |

- `src/server/lib/main.server.luau` and `src/client/lib/app.client.luau` are **the only entry points**. Systems are modules started from them, in order.
- `src/server/services/`: server systems (`xService.luau`) exposing `start()` plus `removePlayer` etc., started from `main.server.luau`. The template ships `dataService` (profile loading + migrations) and `syncService` (CharmSync).
- `src/server/stores/`: server-authoritative Charm state. The template ships `gameStore`, whose `syncGetters(player)` lists what `syncService` sends (see `networking`).
- `src/client/components/`: Vide components, UI and non-UI behaviour.
- `src/client/stores/`: client reactive state (`inputStore`, `appStore`; see `input-state`).
- `src/client/utils/`: client helpers (`px`).
- `src/client/stories/`: `*.story.luau`, **only when asked**.
- `src/shared/hooks/`: Vide hooks (`useEventListener`, `usePolled`, `useData`…).
- `src/shared/utils/`: pure helpers (`objects`, `colors`, `observers`).
- `src/shared/assets/`: asset-id registries (`images`, `sounds`).
- `src/shared/remotes/`: typed remote definitions (see `networking` skill).
- `src/shared/data/`: profile template/types (see `data-layer` skill).
- `src/shared/config.luau`: gameplay tuning numbers. Create it when first needed.
- `src/shared/types.luau`: types other features or the other side need.

## Rules

1. **Nothing secret outside `src/server/`.** Shared and client code is readable by exploiters, and that includes `config.luau`.
2. **Reuse existing infrastructure.** Before adding a signal lib, remote wrapper, store or data layer, use or extend what exists.
3. **Config:** ≤3 tunables per system. If rules are ambiguous, ask 1–2 questions and put the rest in `shared/config.luau`.
4. **Strict Luau everywhere.** `.luaurc` sets strict project-wide, so files need no `--!strict` header.
5. **String requires.** For anything in ReplicatedStorage, prefer `@game/ReplicatedStorage/...` (`require("@game/ReplicatedStorage/Packages/Vide")`). Within the same tree, relative is fine (`require("../stores/inputStore")`). In `init.luau`, children are `@self/...`. This isn't strict, but never use instance-path requires.
6. **Module shape:**
   - Single-purpose → `return TheFunction`.
   - Multi-export → locals, then one `return { a = a, b = b }` at the bottom.
   - Alias library members at the top (`local create = Vide.create`).
   - Constants are `UPPER_SNAKE`.
7. **Naming:** components PascalCase (file and function); everything else camelCase, including `config.luau` and `types.luau`. Prefix unused or private locals with `_`.
8. **Assets:** feature code uses registry keys (`images.buttonBg`), never a raw `rbxassetid://`. **New assets are uploaded by the user.** When a component needs an image or sound that isn't registered yet, stop and ask the user to upload it and add the id to `shared/assets/images.luau` / `sounds.luau` themselves. Tell them the key name you'll use. Never invent, guess or reuse an unrelated asset id.
9. **Format/lint:**
   - StyLua: 4 spaces, 100 cols, double quotes, sorted requires.
   - selene: `std = "roblox"`.

## Tooling

Rokit pins rojo, wally, selene, StyLua and wally-package-types. After changing `wally.toml`, run **all three, in order**:

```bash
wally install
rojo sourcemap default.project.json --output sourcemap.json
wally-package-types --sourcemap sourcemap.json Packages/
```

- Skipping the sourcemap step makes new link files fail with "Linker node … not found in sourcemap".
- Running the type step twice without `wally install` exits non-zero with "Malformed link file … 'REQUIRED_MODULE' is not a function call". Those files are already typed, so the errors are harmless.

If you believe an additional library is needed, ask first, then install it with Wally.

Current deps: Vide, Charm, CharmSync, VideCharm, DataServiceTyped, gt (greentea).

## Tests

Pure-logic modules (no Roblox APIs, like `src/shared/chess/`) get tests in `tests/<feature>.spec.luau`, run with `luau tests/<feature>.spec.luau` (the CLI from github.com/luau-lang/luau releases). For these to run outside Roblox, the module under test and everything it requires must use relative requires (`./rules`, `../types`), not `@game/...`. Each spec prints a pass/fail count and errors if anything failed.

## Delivery

1. Deliver **complete files**, not fragments.
2. After any new system, summarise **what the server validates, what an exploiter could try, and why it fails**.
3. **Flag scope cuts** explicitly.

## Don'ts

- ❌ Instance-path requires (`game:GetService("ReplicatedStorage").Shared.X`).
- ❌ `Packages` nested in `Shared`.
- ❌ `const`. Use `local`.
- ❌ Scripts/LocalScripts outside `lib/`, or extra entry points per side.
- ❌ Server logic, keys or anti-cheat thresholds in `shared/` or `client/`.
- ❌ Hand-editing `Packages/`.
- ❌ Leftover `print` debugging.
- ❌ Storybooks nobody asked for.
- ❌ Invented or placeholder asset ids.

## Examples

- `examples/config.luau`
- `examples/types.luau`
- `examples/main.server.luau`
