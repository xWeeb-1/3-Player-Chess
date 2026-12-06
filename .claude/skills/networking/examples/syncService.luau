-- src/server/services/syncService.luau
-- Sends server Charm state to clients through remotes.patch.
-- Server stores (src/server/stores/*) are plain Charm modules, e.g.:
--   local getRound, setRound = Charm.signal({ state = "lobby", endsAt = 0 } :: types.Round)
--   fisherStore.getFisher(player) returns a getter (computed) for that player's Fisher
local CharmSync = require("@game/ReplicatedStorage/Packages/CharmSync")
local fisherStore = require("../stores/fisherStore")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")
local roundStore = require("../stores/roundStore")

local function start()
    CharmSync.config.interval = 0 -- every frame; raise to throttle

    -- `ready` has no args and re-subscribing is a no-op, so spam is harmless
    remotes.ready.OnServerEvent:Connect(function(player)
        CharmSync.server.addSignalsToClient(player, {
            round = roundStore.getRound, -- same state for everyone: shared key
            [`fisher/{player.UserId}`] = fisherStore.getFisher(player), -- per-player: unique key
        })
    end)

    CharmSync.server.connect(function(player, payloads)
        remotes.patch:FireClient(player, payloads)
    end)
end

local function removePlayer(player: Player)
    CharmSync.server.removeClient(player)
end

return {
    start = start,
    removePlayer = removePlayer,
}
