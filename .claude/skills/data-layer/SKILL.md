---
name: data-layer
description: Persistent player data with leifstout's DataServiceTyped (ProfileStore underneath) — template, server reads/writes, client mirror, and bridging data into Vide. Use when a feature needs saved player data, a new profile field, or UI that shows profile values.
---

# Data layer (DataServiceTyped)

Docs: https://leifstout.github.io/dataServiceTyped/docs/intro, API: https://leifstout.github.io/dataServiceTyped/api/DataServiceServer

## Setup

- `src/shared/data/template.luau`: default profile.
- `src/shared/data/init.luau`: `return DataServiceTyped({ template = template, … })`. Shared, because both sides require it:
  ```lua
  local Data = require("@game/ReplicatedStorage/Shared/data").server -- server
  local Data = require("@game/ReplicatedStorage/Shared/data").client -- client
  ```
  This is fine under the "nothing secret in shared" rule: the module holds only the template and options, while `Data.Service` and all writes are server-only.
- Options:
  - `template` (required)
  - `profileStoreIndex` (default `"Default"`)
  - `useMock`, `dontSave`, `resetData`: dev/testing only
  - `viewedUserId` / `overridenUserId`: inspect or play another save (the spelling is the library's)
- Requires Luau's **new type solver** for the typed API.

## Server

- `Data[player].coins()` reads; `Data[player].coins(50)` writes; `Data[player].coins(function(old) return old + 5 end)` updates. Writes save **and replicate to that player**. Pass `false` as the 2nd argument to skip replication.
- Arrays: `.Insert(v)`, `.Remove(i?)`, `.OnInsert`, `.OnRemove`. String-key dictionaries behave like nested data; `nil` removes a key (`.OnKeyAdded` / `.OnKeyRemoved`).
- `Data.Service` (server-only):
  - `:waitForData(player)` yields until loaded; prefer `Data[player]` once loaded.
  - `:onPlayerInit(player, data)`: override; edit the **raw** table before replication.
  - `:addPlayerRemovingCallback(fn)` returns a disconnect function. Keep it brief.
  - `:getProfile`, `:asyncGetProfile` (may return nil), `:resetData`.
  - `:sendGlobalMessage(key, userId, data)` / `:addGlobalCallback(key, cb)` for cross-server messages to a player's profile (gifts etc).

## Client

- `Data.coins()` reads the local mirror. `Data.coins.Changed(fn)` subscribes and returns a disconnect function; `fn(new, old)`.
- Bridge into Vide with a hook (`examples/useData.luau`) so UI reads a source.

## Rules

1. **The template is the source of truth.** New keys reconcile into existing saves on join, so every field needs a default.
2. **JSON-safe values only**: numbers, strings, booleans, arrays, string-key dictionaries, nil. Convert Vector3/CFrame/Instances before storing.
3. **Only the server writes.** Clients ask through `remotes`; the server validates, then writes (see `networking`).
4. Profile data replicates through DataServiceTyped itself. Don't mirror it through CharmSync or `remotes.patch`, which carry non-persistent game state.
5. Profile types come from the template (`export type Profile = typeof(template)`). Cross-feature types go in `shared/types.luau`.
6. **`profileStoreIndex`:**
   - Development uses `"devVersion0"` with `useMock = true`. Bump the number (`"devVersion1"`) only if dev data breaks badly.
   - Published games use `"production"` (or omit it for `"Default"`). Never change the production index, because that strands every player's save.
7. **Schema changes are migrated in `onPlayerInit`, not by changing the index.** New template keys are reconciled automatically. Renamed or removed keys are fixed by editing the raw table before it replicates:
   ```lua
   -- server: src/server/services/dataService.luau (ships with the template, inside start())
   local Data = require("@game/ReplicatedStorage/Shared/data").server

   function Data.Service:onPlayerInit(player, data)
       local raw = data :: any -- old keys aren't in the template type
       -- renamed: gold -> coins
       if raw.gold ~= nil then
           data.coins += raw.gold
           raw.gold = nil
       end
       -- removed field
       raw.legacyQuestState = nil
   end
   ```
   Keep migrations idempotent, because they run on every join. Keep them indefinitely: a player who hasn't joined since the change still has the old shape.

## Don'ts

- ❌ `DataStoreService` or a custom profile wrapper.
- ❌ Client-side writes (`Data.coins(…)` on the client). They're local-only and get overwritten.
- ❌ Fields without a template default, or non-JSON values.
- ❌ Shipping with `useMock`, `dontSave` or `resetData` set.
- ❌ Changing `profileStoreIndex` to work around a schema change. Migrate in `onPlayerInit`.
- ❌ `waitForData` in hot paths.

## Examples

- `examples/template.luau`
- `examples/init.luau`
- `examples/useData.luau`: client hook for Vide
