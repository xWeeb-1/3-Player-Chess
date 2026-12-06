---
name: vide
description: How to write Vide components, hooks, reactive state, list/conditional rendering, animation and px scaling in projects built from this template. Use for any client UI, any client behaviour that reacts to state (camera, effects), or any new useX hook.
---

# Vide

**(Almost) all client code goes through Vide**, UI and non-UI behaviour alike (camera control, input).
Every Vide API is fair game: `source`, `derive`, `effect`, `cleanup`, `untrack`, `batch`, `spring`, `create`, `mount`, `indexes`, `values`, `show`, `switch`, contexts, and the rest.
Input and store specifics are in the `input-state` skill.

## Components

- PascalCase function in a PascalCase file under `src/client/components/`, one per file, `return Component`.
- `type Props = { … }` above the function, taking a single `props: Props`.
  - Static or reactive: `T | () -> T`. Pass it straight to `create`.
  - Read-only reactive: `() -> T`. Two-way: `Vide.Source<T>`.
  - Callbacks: `onX: () -> ()`.
- Local state uses `Vide.source(...)` inside the component. Derive values inline as property functions, or with `Vide.derive` when reused.
- Events are properties: `Activated = function() … end`.
- Children are positional entries in the same table; tables of instances are accepted.
- `create "Class" { … }` and `create("Class")({ … })` are both fine. Stay consistent within a file.
- **Known type gap:** Vide's `create` doesn't have typings for every Roblox class (e.g. `InputContext`, `InputAction`, `InputBinding`), so the type checker reports errors on those `create` calls. **These errors are expected and can be ignored.** Never patch `Packages/` (e.g. Vide's `create.luau`) to silence them; a developer may do that locally by hand.
- Lists use `Vide.indexes(source, fn)`; conditionals use `Vide.show(cond, component)` / `Vide.switch(source) { … }`.
- Animation: `Vide.spring(targetFn, period, dampingRatio)`. Compute a target getter once and reuse it across properties; don't copy the same logic per property.
- Hover/press visuals: derive one state getter (e.g. `"idle" | "hover" | "pressed"`) and map properties from it, not ad-hoc flags reset in several handlers.

## px (resolution scaling): `src/client/utils/px.luau`

- `px.usePx()` is called **once**, at the top of the root `App` component.
- **Every offset-based Size/Position/TextSize/Thickness goes through px.** Scale values (`UDim2.fromScale`) don't need it.

| Call | Returns |
|---|---|
| `px(n)` | rounded number getter |
| `px.scale(n)` | unrounded getter, e.g. for stroke thickness |
| `px.offset(x, y)` | UDim2 getter |
| `px.udim2(xs, xo, ys, yo)` | UDim2 getter |
| `px.udim(s, o)` | UDim getter |
| `px.raw(n)` | converts a scaled value back to base pixels |

- px returns **getters**. Pass one directly as a property, or call it inside your own function (`px(40)()`).
- The design base is 1920×1080.

## Mounting

- `Vide.mount` appears only in `src/client/lib/app.client.luau`. The roots are `App` → `PlayerGui` and `Inputs` → `LocalPlayer`.
- New UI goes under `App`'s ScreenGui, not into a new mount.
- Non-UI behaviour that needs cleanup is *called* inside `App` (`CameraController()`), so it lives in App's scope.

## Hooks: `src/shared/hooks/`

- `useX` file/function that returns a getter or nothing.
- `useEventListener(signal, callback)` connects and registers `Vide.cleanup`. Build every signal-based hook on it.
- `usePolled(function(elapsed, dt) return … end)` returns a source updated every Heartbeat.
- Hooks only run **inside a Vide scope** (component body, effect, or a mounted root).
- Inside `effect`, release connections with `Vide.cleanup(conn)`.

## Assets & colours

- `images.key` / `sounds.key.asset` come from `shared/assets/`.
- **New assets are uploaded by the user.** When a component needs an image or sound that isn't registered yet, stop and ask the user to upload it and add the id to `shared/assets/images.luau` / `sounds.luau` themselves. Tell them the key name you'll use. Never invent, guess or reuse an unrelated asset id.
- `shared/utils/colors` provides `lighten`, `darken` and `contrastShift` for derived shades.

## Don'ts

- ❌ `Instance.new` + manual parenting for UI.
- ❌ Raw `:Connect` without cleanup. Use `useEventListener`.
- ❌ Hardcoded offset pixels.
- ❌ `px.usePx()` outside `App`, or extra mount roots for UI.
- ❌ Hooks at module top level.
- ❌ Raw or invented `rbxassetid://` values in components.
- ❌ Module-level mutable state for UI/behaviour. Put it in a store or the component scope.
- ❌ Hand-rolled loops that rebuild instance lists. Use `indexes`/`values`.

## Examples

- `examples/Toggle.luau`: state, spring, events, a single derived visual state
- `examples/ItemList.luau`: `indexes` + `show` + px
- `examples/useAttribute.luau`: hook built on `useEventListener`
