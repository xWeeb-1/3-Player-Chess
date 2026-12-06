-- Client mirror of server game state (Charm), written only by CharmSync.
-- Read it inside Vide through VideCharm's useSignalState(getter).
--
-- Example:
--   local Charm = require("@game/ReplicatedStorage/Packages/Charm")
--   local getRound, setRound = Charm.signal(nil :: types.Round?)
--   local isPlaying = Charm.computed(function()
--       local round = getRound()
--       return round ~= nil and round.state == "playing"
--   end)

local Players = game:GetService("Players")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local types = require("@game/ReplicatedStorage/Shared/types")

-- chess
local getChess, setChess = Charm.signal(nil :: types.ChessLobbyView?)
local isChessQueued = Charm.computed(function(): boolean
    local chess = getChess()
    return chess ~= nil and chess.queued
end)
local getChessSeats = Charm.computed(function(): { types.ChessSeatState }
    local chess = getChess()
    return if chess and chess.seats then chess.seats else { "open", "open", "open" }
end)
local isChessMultiSeat = Charm.computed(function(): boolean
    local chess = getChess()
    return chess ~= nil and chess.multiSeat == true
end)
local getChessMatch = Charm.computed(function(): types.ChessMatchView?
    local chess = getChess()
    return if chess then chess.match else nil
end)

-- Sync key -> setter. Keys must match the server's gameStore.syncGetters exactly.
local syncSetters: { [string]: ((any) -> any) | {} } = {
    -- round = setRound,

    -- chess
    [`chess/{Players.LocalPlayer.UserId}`] = setChess,
}

return {
    -- chess
    getChess = getChess,
    isChessQueued = isChessQueued,
    getChessSeats = getChessSeats,
    isChessMultiSeat = isChessMultiSeat,
    getChessMatch = getChessMatch,

    syncSetters = syncSetters,
}
