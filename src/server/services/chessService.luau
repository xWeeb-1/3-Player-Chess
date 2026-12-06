-- Three player chess on the server. Players queue for seats 1, 2 and 3 (picked in the lobby,
-- or any free seat); once every seat is held, the holders are seated in a new room. In Studio
-- (or with config.chess.multiSeatOutsideStudio) one player may hold several seats for testing.
-- Clients only send intent (join, leave, from/to cells, resign); a move is accepted only from
-- the player holding the seat whose turn it is, and shared/chess/match checks it is legal.
-- Each move has config.chess.moveSeconds; the server's clock is the only one that counts.
-- Resigning, timing out or leaving knocks that seat out and the others play on (see match).
-- State reaches clients through chessStore.getLobbyView and CharmSync.
local RunService = game:GetService("RunService")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local chessMatch = require("@game/ReplicatedStorage/Shared/chess/match")
local chessStore = require("../stores/chessStore")
local config = require("@game/ReplicatedStorage/Shared/config")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")
local types = require("@game/ReplicatedStorage/Shared/types")

type Room = chessStore.Room

local batch = Charm.batch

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

-- The seats `player` holds in `room` that are still in the match.
local function activeSeats(room: Room, player: Player): { types.ChessSeat }
    local seats = {}
    if room.match.result then
        return seats
    end
    for seat, holder in room.players do
        if holder == player and room.match.seatStates[seat] == "playing" then
            table.insert(seats, seat)
        end
    end
    return seats
end

-- Whether the player still has a seat in a running match. A knocked out player can watch
-- the rest of the match or queue again.
local function isPlaying(player: Player): boolean
    local room = getRoom(player)
    return room ~= nil and #activeSeats(room, player) > 0
end

local function moveDeadline(): number
    return workspace:GetServerTimeNow() + config.chess.moveSeconds
end

local function replaceRoom(room: Room)
    chessStore.setRooms(function(rooms)
        return withKey(rooms, room.id, room)
    end)
end

-- Stores a room's next match state. The move timer restarts whenever the turn passes to
-- another seat (or the same one again after a ply) and stops when the match ends.
local function updateMatch(room: Room, match: types.ChessMatch, lastMove: types.ChessMove?): Room
    local turnPassed = match.ply ~= room.match.ply or match.seat ~= room.match.seat
    local nextRoom: Room = {
        id = room.id,
        players = room.players,
        userIds = room.userIds,
        match = match,
        lastMove = lastMove,
        turnEndsAt = if match.result
            then nil
            elseif turnPassed then moveDeadline()
            else room.turnEndsAt,
    }
    replaceRoom(nextRoom)
    return nextRoom
end

local function knockOut(room: Room, seat: types.ChessSeat, status: types.ChessSeatStatus): Room
    local nextMatch = chessMatch.knockOut(room.match, seat, status)
    if not nextMatch then
        return room
    end
    return updateMatch(room, nextMatch, room.lastMove)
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
        turnEndsAt = moveDeadline(),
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
    if #seats > 1 and not chessStore.ALLOW_MULTI_SEAT then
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
        unseat(player) -- leaves a finished match, or one they were knocked out of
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
    updateMatch(room, nextMatch, { from = from, to = to, promotion = promotion })
end

-- Resigns one seat: the seat to move when the player holds it (a Studio tester may hold
-- several), otherwise their lowest seat still playing.
local function onResign(player: Player, ...: unknown)
    remotes.assert(remotes.resignChess, ...)
    local room = getRoom(player)
    if not room then
        return
    end
    local seats = activeSeats(room, player)
    if #seats == 0 then
        return
    end
    local seat = chessMatch.currentSeat(room.match)
    if not table.find(seats, seat) then
        seat = seats[1]
    end
    knockOut(room, seat, "resigned")
end

-- Knocks out the seat to move in every running match whose move timer has run out.
local function checkTimers()
    local now = workspace:GetServerTimeNow()
    for _, room in chessStore.getRooms() do
        if room.match.result == nil and room.turnEndsAt and now >= room.turnEndsAt then
            knockOut(room, chessMatch.currentSeat(room.match), "timeout")
        end
    end
end

local function start()
    remotes.joinChessQueue.OnServerEvent:Connect(onJoinQueue)
    remotes.leaveChessQueue.OnServerEvent:Connect(onLeaveQueue)
    remotes.playChessMove.OnServerEvent:Connect(onPlayMove)
    remotes.resignChess.OnServerEvent:Connect(onResign)
    RunService.Heartbeat:Connect(checkTimers)
end

-- A player leaving mid-match is knocked out of every seat they still hold; the others play
-- on, and the last one left wins.
local function removePlayer(player: Player)
    batch(function()
        removeFromQueue(player)
        local room = getRoom(player)
        if room then
            for _, seat in activeSeats(room, player) do
                room = knockOut(room, seat, "left")
            end
        end
        unseat(player)
    end)
    chessStore.removePlayer(player)
end

return {
    start = start,
    removePlayer = removePlayer,
}
