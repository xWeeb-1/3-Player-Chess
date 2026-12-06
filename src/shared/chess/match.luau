-- A three player match on one standard chess board. Seats 1, 2 and 3 take one ply each in
-- rotation while the colours alternate as normal, so every seat plays white and black in turn:
--     ply 1: seat 1 white, ply 2: seat 2 black, ply 3: seat 3 white,
--     ply 4: seat 1 black, ply 5: seat 2 white, ply 6: seat 3 black, ...
-- The seat whose move delivers checkmate wins. Stalemate, insufficient material, the fifty
-- move rule and threefold repetition end the match with no winner.
--
-- A seat that resigns, runs out of time or leaves is knocked out: its turns are skipped and
-- the others keep taking turns in seat order (the colours still alternate every ply). With
-- two seats left that is ordinary chess. The last seat left wins.
--
-- Pure Luau. The server owns the match and maps seats to players; clients only ever ask
-- to play a from/to cell and the server checks it with play().
local rules = require("./rules")
local types = require("../types")

type Cell = types.ChessCell
type Color = types.ChessColor
type Match = types.ChessMatch
type Move = types.ChessMove
type PieceKind = types.ChessPieceKind
type Seat = types.ChessSeat
type SeatStatus = types.ChessSeatStatus

local SEATS = 3

-- Position statuses that end the match.
local END_REASONS: { [types.ChessStatus]: types.ChessResultReason } = {
    checkmate = "checkmate",
    stalemate = "stalemate",
    insufficientMaterial = "insufficientMaterial",
    fiftyMoves = "fiftyMoves",
}

local function makeResult(reason: types.ChessResultReason, winner: Seat?): types.ChessResult
    return { reason = reason, winner = winner }
end

-- How a knocked out seat left, and the result reason when that leaves one seat standing.
local KNOCK_OUT_REASONS: { [SeatStatus]: types.ChessResultReason } = {
    resigned = "resigned",
    timeout = "timeout",
    left = "abandoned",
}

export type PlayError = "finished" | "notYourTurn" | "illegalMove"
export type KnockOutError = "finished" | "alreadyOut"

local function newMatch(): Match
    local position = rules.newPosition()
    return {
        position = position,
        ply = 1,
        repetitions = { [rules.positionKey(position)] = 1 },
        seat = 1,
        seatStates = table.create(SEATS, "playing"),
        result = nil,
    }
end

local function seatForPly(ply: number): Seat
    return (ply - 1) % SEATS + 1
end

local function colorForPly(ply: number): Color
    return if ply % 2 == 1 then "white" else "black"
end

-- The first ply at or after `ply` that `seat` plays. colorForPly of it is the colour that
-- seat plays next (the client turns the board to face it).
local function nextPlyForSeat(ply: number, seat: Seat): number
    return ply + (seat - seatForPly(ply)) % SEATS
end

-- The seat that moves next.
local function currentSeat(match: Match): Seat
    return match.seat
end

-- The next seat after `seat`, in rotation, that is still playing. Returns `seat` itself when
-- no other seat is.
local function nextActiveSeat(seatStates: { SeatStatus }, seat: Seat): Seat
    for step = 1, SEATS do
        local candidate = (seat - 1 + step) % SEATS + 1
        if seatStates[candidate] == "playing" then
            return candidate
        end
    end
    return seat
end

-- The colour `seat` plays on its next turn, given the colour and seat to move now; nil for a
-- seat that is knocked out. Works on a ChessMatchView too (turn comes from its FEN).
local function nextColorForSeat(
    turn: Color,
    turnSeat: Seat,
    seatStates: { SeatStatus },
    seat: Seat
): Color?
    if seatStates[seat] ~= "playing" then
        return nil
    end
    local steps, at = 0, turnSeat
    while at ~= seat and steps < SEATS do
        at = nextActiveSeat(seatStates, at)
        steps += 1
    end
    if steps % 2 == 0 then
        return turn
    end
    return if turn == "white" then "black" else "white"
end

-- Plays `move` (already known to be legal) and works out whether the match ended.
local function applyMove(match: Match, move: Move): Match
    local position = rules.applyMove(match.position, move)
    local key = rules.positionKey(position)
    local repetitions = table.clone(match.repetitions)
    repetitions[key] = (repetitions[key] or 0) + 1

    local reason: types.ChessResultReason? = END_REASONS[rules.getStatus(position)]
    if not reason and repetitions[key] >= 3 then
        reason = "repetition" :: types.ChessResultReason
    end
    local result: types.ChessResult? = nil
    if reason then
        -- the seat that just moved delivered the mate
        result = makeResult(reason, if reason == "checkmate" then match.seat else nil)
    end

    return {
        position = position,
        ply = match.ply + 1,
        repetitions = repetitions,
        seat = nextActiveSeat(match.seatStates, match.seat),
        seatStates = match.seatStates,
        result = result,
    }
end

-- Validates and plays a move requested by `seat`. Returns the new match, or nil and why not.
local function play(
    match: Match,
    seat: Seat,
    from: Cell,
    to: Cell,
    promotion: PieceKind?
): (Match?, PlayError?)
    if match.result then
        return nil, "finished"
    elseif seat ~= currentSeat(match) then
        return nil, "notYourTurn"
    end
    local move = rules.findMove(match.position, from, to, promotion)
    if not move then
        return nil, "illegalMove"
    end
    return applyMove(match, move), nil
end

-- Knocks `seat` out of the match for `status` (resigned, timeout or left). If it was that
-- seat's turn, the next seat still playing moves the same colour. If only one seat is left,
-- it wins. Returns the new match, or nil and why not.
local function knockOut(match: Match, seat: Seat, status: SeatStatus): (Match?, KnockOutError?)
    assert(status ~= "playing", "knockOut needs a reason")
    if match.result then
        return nil, "finished"
    elseif match.seatStates[seat] ~= "playing" then
        return nil, "alreadyOut"
    end
    local seatStates = table.clone(match.seatStates)
    seatStates[seat] = status

    local remaining: Seat? = nil
    local count = 0
    for index, state in seatStates do
        if state == "playing" then
            count += 1
            remaining = index
        end
    end

    local nextMatch = table.clone(match)
    nextMatch.seatStates = seatStates
    if match.seat == seat then
        nextMatch.seat = nextActiveSeat(seatStates, seat)
    end
    if count <= 1 then
        nextMatch.result = makeResult(KNOCK_OUT_REASONS[status], remaining)
    end
    return nextMatch, nil
end

return {
    SEATS = SEATS,
    newMatch = newMatch,
    seatForPly = seatForPly,
    colorForPly = colorForPly,
    nextPlyForSeat = nextPlyForSeat,
    currentSeat = currentSeat,
    nextActiveSeat = nextActiveSeat,
    nextColorForSeat = nextColorForSeat,
    play = play,
    knockOut = knockOut,
}
