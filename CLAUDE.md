# CLAUDE.md

Two developers work on this repo, each with their own Claude Code session. These rules keep
the sessions from colliding. Code conventions live in `README.md` (rules + expected output)
and `.claude/skills/`. Read the relevant skill before writing code.

## Before starting work

1. Make sure there is a GitHub issue for the task, assigned to the current user. Check what's
   already claimed: `gh issue list --state open`.
   - If an open issue held by the other developer covers the same system, **stop and ask**
     instead of building a parallel version.
   - If no issue exists, offer to create one (feature template) before writing code.
2. Work on a branch named `<issue-number>-<short-name>` (e.g. `12-shop-ui`), cut from an
   up-to-date `main`. Never commit directly to `main`.
3. Search the code for an existing implementation first (`grep` the feature's nouns).
   Extend what exists rather than adding a second version (README rule 6).

## Core files: not changed in feature branches

These files are shared infrastructure. A feature branch must not modify them:

- `src/shared/remotes/lib.luau`
- `src/server/services/dataService.luau`, `src/server/services/syncService.luau`
- `src/client/utils/px.luau`
- `src/shared/utils/*`, `src/shared/hooks/useEventListener.luau`, `usePolled.luau`, `useData.luau`
- Existing fields in `src/shared/data/template.luau` (adding new fields is fine)
- `default.project.json`, `wally.toml`, tooling configs

If a feature needs a core change, stop and tell the user. The change gets its own issue
(labelled `core`) and its own PR, reviewed by the other developer.

## Shared files: stay in your own section

Every feature appends to these files, so they are where merge conflicts happen:

- `src/shared/remotes/init.luau`, `src/shared/config.luau`, `src/shared/types.luau`
- `src/shared/data/template.luau`, `src/shared/assets/images.luau`, `sounds.luau`
- `src/server/stores/gameStore.luau` (`syncGetters`) and `src/client/stores/appStore.luau` (`syncSetters`)
- `src/client/components/App.luau`, `Inputs.luau`, `src/server/lib/main.server.luau`

Rules:
- Group a feature's entries under a comment header with the feature name (`-- shop`) and
  only add or edit lines inside your own feature's group.
- Don't reorder, reformat or "tidy" other features' entries.
- Sync keys in `syncGetters` / `syncSetters` are added in pairs, in the same PR.

## Before opening a PR

1. Merge the latest `main` into the branch and resolve conflicts locally.
2. Run `stylua src` and `selene src`.
3. If the change introduces or changes a convention, update the relevant skill in
   `.claude/skills/` in the same PR. Decisions live in the repo, not in Claude memory:
   the other developer's session can't see your memory.
4. Include the README "Expected output" items in the PR description: security summary for
   networked systems, and any scope cuts.

## Commits

- Commit only when the user asks. Small commits, present-tense messages
  (`Add shop purchase remote`).
- Never commit `Packages/`, `sourcemap.json` or place files. They're gitignored, so keep them that way.
