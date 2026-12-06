-- Three player chess on the server. Players queue for seats 1, 2 and 3 (picked in the lobby,
-- or any free seat); once every seat is held, the holders are seated in a new room. In Studio
-- (or with config.chess.multiSeatOutsideStudio) one player may hold several seats for testing.
-- Clients only send intent (join, leave, from/to cells); a move is accepted only from the
-- player holding the seat whose turn it is, and shared/chess/match checks it is legal.
-- State reaches clients through chessStore.getLobbyView and CharmSync.
local RunService = game:GetService("RunService")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local chessMatch = require("@game/ReplicatedStorage/Shared/chess/match")
local chessStore = require("../stores/chessStore")
local config = require("@game/ReplicatedStorage/Shared/config")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")

type Room = chessStore.Room

local batch = Charm.batch

local ALLOW_MULTI_SEAT = RunService:IsStudio() or config.chess.multiSeatOutsideStudio

local nextRoomId = 0

-- Immutable update helpers: Charm state is never mutated in place.
local function withKey<K, V>(map: { [K]: V }, key: K, value: V?): { [K]: V }
    local copy = table.clone(map)
    copy[key] = value :: any
    return copy
end

local function getRoom(player: Player): Room?
    local roomId = chessStore.getSeated()[player]
    return if roomId then chessStore.getRooms()[roomId] else nil
end

local function isPlaying(player: Player): boolean
    local room = getRoom(player)
    return room ~= nil and room.match.result == nil
end

local function replaceRoom(room: Room)
    chessStore.setRooms(function(rooms)
        return withKey(rooms, room.id, room)
    end)
end

-- Takes a player out of their room. A room nobody is seated in any more is dropped.
local function unseat(player: Player)
    local roomId = chessStore.getSeated()[player]
    if not roomId then
        return
    end
    chessStore.setSeated(function(seated)
        return withKey(seated, player, nil)
    end)
    for _, id in chessStore.getSeated() do
        if id == roomId then
            return
        end
    end
    chessStore.setRooms(function(rooms)
        return withKey(rooms, roomId, nil)
    end)
end

local function startRoom(players: { Player })
    nextRoomId += 1
    local userIds = {}
    for seat, player in players do
        userIds[seat] = player.UserId
    end
    local room: Room = {
        id = nextRoomId,
        players = players,
        userIds = userIds,
        match = chessMatch.newMatch(),
        lastMove = nil,
    }
    replaceRoom(room)
    chessStore.setSeated(function(seated)
        local copy = table.clone(seated)
        for _, player in players do
            copy[player] = room.id
        end
        return copy
    end)
end

local function isQueued(player: Player): boolean
    for _, holder in chessStore.getQueue() do
        if holder == player then
            return true
        end
    end
    return false
end

local function removeFromQueue(player: Player)
    local queue = chessStore.getQueue()
    local copy = table.clone(queue)
    for seat, holder in queue do
        if holder == player then
            copy[seat] = nil
        end
    end
    chessStore.setQueue(copy)
end

-- The seats a join request may take, or nil when it asks for a taken seat or (outside
-- Studio) for more than one. No seats picked means the first free one.
local function seatsToTake(queue: { [number]: Player }, picked: { number }): { number }?
    local seats = {}
    for _, seat in picked do
        if queue[seat] then
            return nil
        elseif not table.find(seats, seat) then
            table.insert(seats, seat)
        end
    end
    if #seats > 1 and not ALLOW_MULTI_SEAT then
        return nil
    end
    if #seats == 0 then
        for seat = 1, chessMatch.SEATS do
            if not queue[seat] then
                return { seat }
            end
        end
        return nil
    end
    return seats
end

local function onJoinQueue(player: Player, ...: unknown)
    local picked = remotes.assert(remotes.joinChessQueue, ...)
    if isQueued(player) or isPlaying(player) then
        return
    end
    local seats = seatsToTake(chessStore.getQueue(), picked)
    if not seats then
        return
    end
    batch(function()
        unseat(player) -- leaves a finished match, if any
        local queue = table.clone(chessStore.getQueue())
        for _, seat in seats do
            queue[seat] = player
        end
        local players: { Player } = {}
        for seat = 1, chessMatch.SEATS do
            local holder = queue[seat]
            if not holder then
                break
            end
            players[seat] = holder
        end
        if #players == chessMatch.SEATS then
            startRoom(players)
            queue = {}
        end
        chessStore.setQueue(queue)
    end)
end

local function onLeaveQueue(player: Player, ...: unknown)
    remotes.assert(remotes.leaveChessQueue, ...)
    removeFromQueue(player)
end

local function onPlayMove(player: Player, ...: unknown)
    local from, to, promotion = remotes.assert(remotes.playChessMove, ...)
    local room = getRoom(player)
    if not room then
        return
    end
    -- only the player holding the seat to move may move; with several seats held, the
    -- current one is the one being played
    local seat = chessMatch.currentSeat(room.match)
    if room.players[seat] ~= player then
        return
    end
    -- play() rejects finished matches and illegal moves
    local nextMatch = chessMatch.play(room.match, seat, from, to, promotion)
    if not nextMatch then
        return
    end
    replaceRoom({
        id = room.id,
        players = room.players,
        userIds = room.userIds,
        match = nextMatch,
        lastMove = { from = from, to = to, promotion = promotion },
    })
end

local function start()
    remotes.joinChessQueue.OnServerEvent:Connect(onJoinQueue)
    remotes.leaveChessQueue.OnServerEvent:Connect(onLeaveQueue)
    remotes.playChessMove.OnServerEvent:Connect(onPlayMove)
end

-- A player leaving mid-match ends it with no winner; the others keep seeing the result.
local function removePlayer(player: Player)
    batch(function()
        removeFromQueue(player)
        local room = getRoom(player)
        if room and room.match.result == nil then
            local match = table.clone(room.match)
            match.result = { reason = "abandoned", winner = nil }
            local ended = table.clone(room)
            ended.match = match
            replaceRoom(ended)
        end
        unseat(player)
    end)
    chessStore.removePlayer(player)
end

return {
    start = start,
    removePlayer = removePlayer,
}
