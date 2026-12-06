-- src/client/stores/appStore.luau
-- Client mirror of server game state (Charm). Patched by CharmSync; read inside Vide
-- via VideCharm's useSignalState. Sync keys must match the server's syncService exactly.
local Players = game:GetService("Players")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local types = require("@game/ReplicatedStorage/Shared/types")

local getRound, setRound = Charm.signal(nil :: types.Round?)
local getFisher, setFisher = Charm.signal(nil :: types.Fisher?)

local isCatching = Charm.computed(function()
    local fisher = getFisher()
    return fisher ~= nil and fisher.status ~= "idle"
end)

local isReeling = Charm.computed(function()
    local fisher = getFisher()
    return fisher ~= nil and fisher.status == "reeling"
end)

-- key -> setter, passed to CharmSync.client.addSignals in app.client.luau
local syncSetters = {
    round = setRound,
    [`fisher/{Players.LocalPlayer.UserId}`] = setFisher,
}

return {
    getRound = getRound,
    getFisher = getFisher,
    isCatching = isCatching,
    isReeling = isReeling,
    syncSetters = syncSetters,
}
