-- Three player chess on the server. Players join a queue; every three queued players are
-- seated in a new room in join order (seat 1, 2, 3). Clients only send intent (join, leave,
-- from/to cells); shared/chess/match decides whose turn it is and whether a move is legal.
-- State reaches clients through chessStore.getLobbyView and CharmSync.
local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local chessMatch = require("@game/ReplicatedStorage/Shared/chess/match")
local chessStore = require("../stores/chessStore")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")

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

local function removeFromQueue(player: Player)
    local queue = chessStore.getQueue()
    local index = table.find(queue, player)
    if index then
        local copy = table.clone(queue)
        table.remove(copy, index)
        chessStore.setQueue(copy)
    end
end

local function onJoinQueue(player: Player, ...: unknown)
    remotes.assert(remotes.joinChessQueue, ...)
    if table.find(chessStore.getQueue(), player) or isPlaying(player) then
        return
    end
    batch(function()
        unseat(player) -- leaves a finished match, if any
        local queue = table.clone(chessStore.getQueue())
        table.insert(queue, player)
        if #queue >= chessMatch.SEATS then
            startRoom(queue)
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
    local seat = table.find(room.players, player)
    if not seat then
        return
    end
    -- play() rejects finished matches, the wrong seat and illegal moves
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
