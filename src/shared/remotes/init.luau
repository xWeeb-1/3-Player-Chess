-- The ONLY place remotes are defined. Remotes are matched by creation order, so never
-- define them conditionally or anywhere else. Clients send intent; the server validates
-- every argument with remotes.assert(remote, ...) before acting.
local CharmSync = require("@game/ReplicatedStorage/Packages/CharmSync")
local gt = require("@game/ReplicatedStorage/Packages/gt")
local lib = require("@self/lib")

return {
    assert = lib.assert,

    -- server -> client
    patch = lib.event(gt.anyTable() :: { CharmSync.SyncPayload }), -- CharmSync state patches

    -- client -> server
    ready = lib.event(), -- client registered its sync setters; start syncing
    -- buyItem = lib.event(gt.string({ bytes = "[1, 32]" })),
}
