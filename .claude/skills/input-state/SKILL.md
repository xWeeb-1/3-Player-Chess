---
name: input-state
description: Player input (Roblox InputContext/InputAction/InputBinding declared through Vide) and client state stores (Vide sources for input; Charm + CharmSync + VideCharm for server-driven game state). Use when adding a keybind/gamepad action, a store or store value, input gating, or code that reacts to input or game state.
---

# Input & state layer

The flow is: **InputAction → `action` writes a store → consumers derive or effect from the store.**
Input callbacks hold no gameplay logic, and consumers never listen to devices directly.

## Input: `src/client/components/Inputs.luau`

- **One** `Inputs` component returns `create("InputContext")` (`Name = "GameplayContext"`). It's mounted on `Players.LocalPlayer` from the client entry.
- Each `Enum.InputActionType` gets a small typed helper (`BoolInputAction`, `Direction1DInputAction`, `Direction2DInputAction`, `ViewportPositionInputAction`…). Each helper maps props to `create("InputAction")` with `StateChanged`, `Name`, `Type`, `Enabled` and the bindings. Writing new helpers is a normal part of the workflow: when a feature needs a type that has no helper yet (e.g. `BoolInputAction`, `Direction3DInputAction`), copy an existing one and change `Type` and the `action` value type. Reuse an existing props type when the shape is identical (`ViewportPositionInputAction` reuses the Direction2D props because both carry a `Vector2`).
- `mapInputs(inputs)` turns each entry into a `create("InputBinding")`. Entries are:
  - `{ key = Enum.KeyCode.X }`
  - `{ directional = { up, down, left, right } }`
  - `{ button = () -> GuiButton }`
- Action props:
  - `name`: PascalCase action name.
  - `enabled: () -> boolean`: reactive gate. Gating comes from `appStore`, bridged through `useSignalState` (see Stores).
  - `action`: wired to `StateChanged`; writes to a store.
  - `inputs`: one entry per device, keyboard and gamepad side by side, each commented with its device.
- **Direction1D only accepts `up`/`down`**, even for horizontal axes (A→up, D→down).
- **Known type gap:** Vide's `create` doesn't have typings for every Roblox class (e.g. `InputContext`, `InputAction`, `InputBinding`), so the type checker reports errors on those `create` calls. **These errors are expected and can be ignored.** Never patch `Packages/` (e.g. Vide's `create.luau`) to silence them; a developer may do that locally by hand.

## Stores: `src/client/stores/`

- File `xStore.luau`, returning a plain table.
- **`inputStore`** holds raw input only, as module-level `Vide.source`s named as plain nouns (`mousePos`). Read `inputStore.mousePos()`; write `inputStore.mousePos(v)`.
- **`appStore`** is the client mirror of server game state, as **Charm 0.11** signals (`examples/appStore.luau`):
  - `local getRound, setRound = Charm.signal(initial)`, `Charm.computed(fn)`; `Charm.atom(initial)` also works (a single get/set function).
  - Export getters and `isX` computed predicates for gating (`isCatching`, `isReeling`). Keep setters private, collected in a `syncSetters` table keyed exactly like the server's sync keys (per-player keys include `Players.LocalPlayer.UserId`).
  - It is written only by CharmSync. The client never sets synced state itself, because the next patch overwrites it.
- **Client sync wiring** lives in `app.client.luau`, in this order (otherwise early patches warn and are dropped):
  ```lua
  CharmSync.client.addSignals(appStore.syncSetters)
  remotes.patch.OnClientEvent:Connect(CharmSync.client.patch)
  remotes.ready:FireServer()
  ```
- Charm deep-freezes tables passed to signals in Studio (`frozen` flag) and errors on yields inside effects/computed (`strict`). Treat signal values as immutable.
- **Charm getters are not Vide sources.** Inside Vide, bridge them with **VideCharm**: `useSignalState(getter)` (alias `useAtom`) returns a Vide source and must be called in a Vide scope.
  - Wrong: `enabled = function() return appStore.isCatching() end` reads the value once and never updates.
  - Right: `local isCatching = useSignalState(appStore.isCatching)` in the component, then `enabled = function() return not isCatching() end`.
- **Profile data** (coins, inventory, settings) doesn't go in stores. Read it with `useData(Data.x)` (see `data-layer`).
- Table-valued state is updated immutably with `shared/utils/objects`. `set`, `update`, `join` and `delete` clone only on change; `map`, `filter` and `keys` are also available.

## Don'ts

- ❌ `UserInputService` / `ContextActionService` handlers. Use the InputAction tree.
- ❌ Gameplay logic or `print` inside `action` callbacks.
- ❌ Multiple `InputContext`s, or input pieces mounted from other files.
- ❌ Non-input values in `inputStore`.
- ❌ Reading Charm getters directly in Vide properties, gates or effects. Use `useSignalState`.
- ❌ Client writes to synced Charm signals. The next server patch overwrites them.
- ❌ Exporting synced setters from `appStore`, or registering sync keys that differ from the server's.
- ❌ Mutating a table held in a source or signal.
- ❌ A second store/signal system next to these.

## Examples

- `examples/inputStore.luau`
- `examples/Inputs.luau`: Bool + Direction1D actions, gated by `appStore` via VideCharm
- `examples/appStore.luau`: Charm mirror + predicates + `syncSetters`
