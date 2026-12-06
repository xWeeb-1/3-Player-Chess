-- Server-authoritative chess state: the seat queue, every room and who is seated where.
-- Only chessService writes here. Each player's client receives their own ChessLobbyView
-- through CharmSync (see getLobbyView and gameStore.syncGetters).
local RunService = game:GetService("RunService")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local chessMatch = require("@game/ReplicatedStorage/Shared/chess/match")
local config = require("@game/ReplicatedStorage/Shared/config")
local rules = require("@game/ReplicatedStorage/Shared/chess/rules")
local types = require("@game/ReplicatedStorage/Shared/types")

local computed = Charm.computed
local signal = Charm.signal

-- Whether one player may hold several seats. Decided here only and synced to clients, because
-- a client's own IsStudio() can disagree with the server's: in a Team Test the client runs in
-- Studio but the server does not, and Team Test servers can't be told apart from live ones.
local ALLOW_MULTI_SEAT: boolean = RunService:IsStudio() or config.chess.multiSeatOutsideStudio

-- One three player match and its players. Server only: clients get a ChessMatchView.
export type Room = {
    id: number,
    players: { Player }, -- index = seat; one player may hold several seats (Studio testing)
    userIds: { number }, -- kept so the view still names a player after they leave
    match: types.ChessMatch,
    lastMove: types.ChessMove?,
    turnEndsAt: number?, -- workspace:GetServerTimeNow() when the seat to move times out
}

local getQueue, setQueue = signal({} :: { [types.ChessSeat]: Player }) -- seat -> queued player
local getRooms, setRooms = signal({} :: { [number]: Room })
local getSeated, setSeated = signal({} :: { [Player]: number }) -- player -> room id

-- One view per room state, shared by the three players in it. Rooms are replaced (never
-- mutated) on every move, so a weak cache keyed by the room table stays correct.
local matchViews: { [Room]: types.ChessMatchView } = setmetatable({}, { __mode = "k" }) :: any

local function toMatchView(room: Room): types.ChessMatchView
    local view = matchViews[room]
    if not view then
        view = {
            id = room.id,
            seats = room.userIds,
            fen = rules.toFen(room.match.position),
            ply = room.match.ply,
            turnSeat = room.match.seat,
            seatStates = room.match.seatStates,
            turnEndsAt = room.turnEndsAt,
            lastMove = room.lastMove,
            result = room.match.result,
        }
        matchViews[room] = view
    end
    return view
end

-- Cached so repeated `ready` calls hand CharmSync the same getter for the same key.
local lobbyViews: { [Player]: () -> types.ChessLobbyView } = {}

local function getLobbyView(player: Player): () -> types.ChessLobbyView
    local getter = lobbyViews[player]
    if not getter then
        getter = computed(function(): types.ChessLobbyView
            local roomId = getSeated()[player]
            local room = if roomId then getRooms()[roomId] else nil
            local queue = getQueue()
            local seats: { types.ChessSeatState } = {}
            local queued = false
            for seat = 1, chessMatch.SEATS do
                local holder = queue[seat]
                if holder == player then
                    queued = true
                    seats[seat] = "mine"
                else
                    seats[seat] = if holder then "taken" else "open"
                end
            end
            return {
                queued = queued,
                seats = seats,
                multiSeat = ALLOW_MULTI_SEAT,
                match = if room then toMatchView(room) else nil,
            }
        end)
        lobbyViews[player] = getter
    end
    return getter :: () -> types.ChessLobbyView
end

local function removePlayer(player: Player)
    lobbyViews[player] = nil
end

return {
    ALLOW_MULTI_SEAT = ALLOW_MULTI_SEAT,
    getQueue = getQueue,
    setQueue = setQueue,
    getRooms = getRooms,
    setRooms = setRooms,
    getSeated = getSeated,
    setSeated = setSeated,
    getLobbyView = getLobbyView,
    removePlayer = removePlayer,
}
