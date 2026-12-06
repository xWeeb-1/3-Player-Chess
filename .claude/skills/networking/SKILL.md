---
name: networking
description: Client↔server communication through the typed RemoteEvent wrapper in src/shared/remotes (greentea-validated), server→client Charm state sync with CharmSync over remotes.patch, and server-authority/validation rules. Use when a feature needs client→server requests, server→client state, or the required security summary.
---

# Networking

## The remotes wrapper (`src/shared/remotes/`)

- `lib.luau` is a thin RemoteEvent/RemoteFunction wrapper typed and validated with **greentea** (`gt`). Don't modify it per feature.
- `init.luau` is **the single file where every remote is defined**:
  ```lua
  return {
      assert = lib.assert,
      patch = lib.event(gt.anyTable()),           -- CharmSync patches, server -> client
      ready = lib.event(),                        -- client -> server: start syncing me
      buyItem = lib.event(gt.string({ bytes = "[1, 32]" })),
  }
  ```
- `lib.event(...gtTypes)` returns `Event<Args...>`, with Luau types inferred from the gt types. Use `gt.any() :: SomeType` (or a richer gt type) when the static type should be narrower than the runtime check.
- **Remotes are matched by creation order** (sequential ids). Define them only in `remotes/init.luau`, never conditionally or lazily.
- The API mirrors Roblox: `:FireServer`, `:FireClient(player, …)`, `:FireAllClients`, `.OnServerEvent`, `.OnClientEvent`.
- **RemoteEvents only.** No server→client invokes, and avoid `lib.callback` too: request/response is two events, which are easier to validate and can't yield the server.

## greentea quick reference (`gt`)

Docs: https://corecii.github.io/GreenTea/api/GreenTea

| Kind | Calls |
|---|---|
| Primitives | `gt.number({ range?, integer?, nan? })` (rejects NaN by default), `gt.string({ pattern?, bytes?, graphemes? })`, `gt.boolean()`, `gt.literal(v)`, `gt.none()` |
| Instances | `gt.isA.Part()` / `gt.isA("Part")`, `gt.Instance()` |
| Composition | `gt.optional(T)`, `gt.union(A, B)`, `gt.intersection(A, B)` |
| Tables | `gt.table({ key = T })` (extra keys allowed; add `[gt.any()] = gt.never()` for strict), `gt.array(T, { count? })`, `gt.dictionary(K, V)`, `gt.anyTable()` |
| Misc | `gt.any()`, `gt.unknown()`, `gt.custom(fn, name)`, `gt.withCustom(T, fn, name)` |

**Ranges** (`range`, `bytes`, `graphemes`, `count`): a string `"[min, max]"` / `"(min, max)"` / mixed brackets, with either side left empty for no limit (`"[0, ]"`); a number meaning an inclusive max; or a table `{ min = 0, max = 1, minExclusive? = bool, maxExclusive? = bool }` (both `min` and `max` required). `{ 1, 32 }` is **invalid**.

`gt.build(...)` makes a checker with `:assert(...)` (errors) and `:matches(...)` (returns `ok, cause`). The wrapper does this for you.

## Server handlers

1. **Shape:** `local itemId = remotes.assert(remotes.buyItem, ...)` errors on a mismatch, which drops the request.
2. **Meaning:** check existence, ownership, game state, cost and rate. gt only checks shape and basic limits.
3. **Act:** mutate server state or `Data[player]` (see `data-layer`). Results reach the client via DataServiceTyped replication, CharmSync, or a dedicated event.

## Server → client state (Charm + CharmSync)

Non-persistent game state (rounds, match timers, other players' visible status…) lives in **server Charm stores** (`src/server/stores/`) and syncs to client stores through `remotes.patch`. Profile data does **not**; it replicates through DataServiceTyped.

**Server** (the template's `services/syncService.luau`, started from `main.server.luau`):
- To sync new state, add it to `gameStore.syncGetters(player)` (or another server store) and the matching setter to the client's `appStore.syncSetters`. Don't touch `syncService` itself.
- `CharmSync.server.addSignalsToClient(player, { key = getter | atom | computed })` subscribes the player. It can be called again to add keys. Each key gets a full `init` on the next sync, then delta `patch`es.
- `CharmSync.server.connect(function(player, payloads) remotes.patch:FireClient(player, payloads) end)` starts a Heartbeat loop that sends at `CharmSync.config.interval` (default `0` = every frame).
- `CharmSync.server.removeClient(player)` on leave; `removeSignalsFromClient(player, ...keys)` to drop specific keys.
- `CharmSync.server.flush()` forces an immediate send.
- Keys are global: one key must always mean the same state for every player (a warning fires otherwise). For per-player state, use a unique key (`` [`fisher/{player.UserId}`] ``).
- Set config fields (`interval`, `preserveHistory`, `fixArrays`, `validatePatches`) by assigning to `CharmSync.config` before `connect`. Keep `fixArrays = true`, since the wrapper sends plain Roblox remote arguments.

**Client** (in `app.client.luau`), **in this order**:
1. `CharmSync.client.addSignals({ key = setter | atom })` registers the setters under the same keys. Patches for unregistered keys only warn and are dropped.
2. `remotes.patch.OnClientEvent:Connect(CharmSync.client.patch)`.
3. `remotes.ready:FireServer()`.

**Payloads:** `{ CharmSync.SyncPayload }`, i.e. an array of `{ type = "init" | "patch", data = { [key]: value } }`.
- `init` calls the setter with the full value; `patch` calls it with an update function.
- Deleted values travel as `{ __none = "__none" }` (`CharmSync.isNone`). The client applies them as `nil`.
- Synced values must survive plain remote arguments: no sparse arrays or mixed tables. Encode them instead, as chess does by syncing the board as a FEN string (`rules.toFen`, rebuilt with `rules.fromFen`) rather than the `{ [cell]: piece }` map.

**`ready` handling:** this is the only client input in the sync flow. It takes no arguments and must be idempotent: re-subscribing existing keys does nothing.

## Rules

- **The server is authoritative.** Clients send *intent* ("buy item X"), never outcomes ("I now have 500 coins").
- Every client argument is attacker-controlled, so validate even "harmless" remotes.
- **Timers are server-side.** Store a deadline as `workspace:GetServerTimeNow() + seconds`, check it on the server (a `Heartbeat` loop in the service), and sync the deadline itself; clients count down to it with `usePolled` + `GetServerTimeNow()`. Never sync a ticking "seconds left" value, and never let the client report that time ran out (see chess `turnEndsAt`).
- Validation thresholds and catalog prices live in `src/server/`. Remote definitions are shared.
- One networking layer: no ad-hoc RemoteEvents, no second wrapper.
- After a networked system, deliver the security summary (`examples/SECURITY_SUMMARY.md`).

## Don'ts

- ❌ Trusting client-sent positions, amounts, prices, cooldowns or "success" flags.
- ❌ Defining remotes outside `remotes/init.luau`, or creating them by hand.
- ❌ Skipping `remotes.assert`.
- ❌ Server→client invokes, or RemoteFunctions in general.
- ❌ Syncing profile data through CharmSync.
- ❌ Reusing one sync key for different per-player data.
- ❌ Firing `ready` before the client has registered its signals.

## Examples

- `examples/remotes.luau`: definitions file
- `examples/shopService.luau`: validated handler writing to player data
- `examples/syncService.luau`: CharmSync server wiring
- `examples/SECURITY_SUMMARY.md`: post-feature summary template + filled-in example
