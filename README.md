# Read Me

This is a template project that roughly follows the Roblox game architecture I want to achieve
by using Vide. Networking goes through a typed RemoteEvent wrapper (`shared/remotes`, validated with greentea), persistent player data through DataServiceTyped, and server game state is synced to clients with Charm + CharmSync. The server side is otherwise largely the same as any other roblox project.

Detailed conventions for each layer live in `.claude/skills/` (project-structure, vide, input-state, networking, data-layer).

Using Vide allows to create UI quickly using components, and keeps UI reactive to changing game state. Vide is also applicable outside of just UI, in this example it is used to implement a player input system as well, but the possibilities are endless.

## General rules to follow

1. Every(most) client side implementations work through Vide
2. You may (and it is recommended to) write additional hooks based on the useEventListener hook if needed
3. Entry points (client or server side) go into the respective lib/ directories. These are the only entry points. Majority of time you will want to have one server and one client entry (Script and LocalScript) to control execution order and avoid duplicated service lookups.
4. Never place server only code in Shared or Client directories (If anything must be kept secret, it should never leave Server as anything outside of Server is readable to clients)
5. It is advised to put gameplay configuration numbers in shared/config.luau, but it must be done keeping rule 4 in mind
6. Before creating new systems/features read the existing structure and match existing conventions (if there is already an existing RemoteEvent wrapper, a signal library or a data layer use the existing architecture rather than inventing parallel ones)
7. If the system's rules are ambiguous ask one or two questions to clear up, rest of the configuration should be dropped into shared/config.luau
8. Try to keep configuration variables to a minimum, having more than 3 configurable variables per system gets messy fast.
9. Shared types should go into shared/types.luau (this is any types that the client or other features may need)
10. Follow Roblox Luau strict typing rules.
11. When a component needs a new image or sound, ask the user to upload it and set the asset id themselves in shared/assets/. Never invent or guess asset ids.

## Expected output

1. For anything new deliver complete files and not fragments
2. After generating a new system summarize what the server validates, what the exploiter could try to bypass and why that would fail
3. Flag any piece you've intentionally left simple so scope cuts are visible

## Getting started

```bash
rokit install
wally install
rojo sourcemap default.project.json --output sourcemap.json
wally-package-types --sourcemap sourcemap.json Packages/
rojo serve
```

Re-run the three middle commands whenever `wally.toml` changes.
