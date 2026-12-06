-- src/shared/remotes/init.luau
-- The ONLY place remotes are defined. Order matters: ids are assigned sequentially,
-- so never define remotes conditionally or anywhere else.
local gt = require("@game/ReplicatedStorage/Packages/gt")
local lib = require("@self/lib")

return {
    assert = lib.assert,

    -- server -> client
    patch = lib.event(gt.anyTable()), -- CharmSync patches

    -- client -> server (intent only)
    ready = lib.event(),
    buyItem = lib.event(gt.string({ bytes = "[1, 32]" })),
    setMusicVolume = lib.event(gt.number({ range = "[0, 1]" })), -- NaN rejected by default
}
