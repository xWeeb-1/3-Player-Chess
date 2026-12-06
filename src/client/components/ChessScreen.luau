-- Root of the chess UI: the lobby (queue) when the player has no match, otherwise the match.
local ChessLobby = require("./ChessLobby")
local ChessMatch = require("./ChessMatch")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local VideCharm = require("@game/ReplicatedStorage/Packages/VideCharm")
local appStore = require("../stores/appStore")

local create = Vide.create
local show = Vide.show

local useSignalState = VideCharm.useSignalState

local function ChessScreen()
    local isQueued = useSignalState(appStore.isChessQueued)
    local seats = useSignalState(appStore.getChessSeats)
    local multiSeat = useSignalState(appStore.isChessMultiSeat)
    local match = useSignalState(appStore.getChessMatch)

    local inMatch = function()
        return match() ~= nil
    end

    return create "Frame" {
        Name = "Chess",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,

        show(function()
            return not inMatch()
        end, function()
            return ChessLobby {
                queued = isQueued,
                seats = seats,
                multiSeat = multiSeat,
            }
        end),

        show(inMatch, function()
            return ChessMatch {
                match = match,
            }
        end),
    }
end

return ChessScreen
