-- The ONE server entry point. Systems live in ../services and are started here,
-- in order, so execution order is explicit.
local chessService = require("../services/chessService")
local dataService = require("../services/dataService")
local observers = require("@game/ReplicatedStorage/Shared/utils/observers")
local syncService = require("../services/syncService")

dataService.start()
syncService.start()

-- chess
chessService.start()

observers.observePlayers(function(player)
    local stopCharacter = observers.observeCharacter(player, function(_character)
        -- per-character setup goes here; the returned cleanup runs on CharacterRemoving
        return function() end
    end)

    -- runs on PlayerRemoving
    return function()
        stopCharacter()
        chessService.removePlayer(player)
        syncService.removePlayer(player)
    end
end)
