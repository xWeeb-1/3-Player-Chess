-- Sends server Charm state (../stores) to clients through remotes.patch (CharmSync).
local CharmSync = require("@game/ReplicatedStorage/Packages/CharmSync")
local gameStore = require("../stores/gameStore")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")

local function start()
    -- `ready` has no args and re-subscribing is a no-op, so spamming it is harmless
    remotes.ready.OnServerEvent:Connect(function(player)
        CharmSync.server.addSignalsToClient(player, gameStore.syncGetters(player))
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
