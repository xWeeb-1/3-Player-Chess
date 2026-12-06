-- src/server/lib/main.server.luau
-- The ONE server entry point. Systems are plain modules required and started
-- here so execution order is explicit.
-- observers (shared/utils): observePlayers / observeCharacter call the factory per
-- player/character and run the returned cleanup when it goes away.

local observers = require("@game/ReplicatedStorage/Shared/utils/observers")
local shopService = require("../services/shopService")
local syncService = require("../services/syncService")

shopService.start()
syncService.start() -- CharmSync: server stores -> client appStore

observers.observePlayers(function(player)
    local stopCharacter = observers.observeCharacter(player, function(character)
        local _hrp = character:WaitForChild("HumanoidRootPart")

        -- runs on CharacterRemoving / PlayerRemoving
        return function() end
    end)

    -- runs on PlayerRemoving
    return function()
        stopCharacter()
        shopService.removePlayer(player)
        syncService.removePlayer(player)
    end
end)
