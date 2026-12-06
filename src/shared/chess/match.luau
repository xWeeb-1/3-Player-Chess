-- A three player match on one standard chess board. Seats 1, 2 and 3 take one ply each in
-- rotation while the colours alternate as normal, so every seat plays white and black in turn:
--     ply 1: seat 1 white, ply 2: seat 2 black, ply 3: seat 3 white,
--     ply 4: seat 1 black, ply 5: seat 2 white, ply 6: seat 3 black, ...
-- The seat whose move delivers checkmate wins. Stalemate, insufficient material, the fifty
-- move rule and threefold repetition end the match with no winner.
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

export type PlayError = "finished" | "notYourTurn" | "illegalMove"

local function newMatch(): Match
    local position = rules.newPosition()
    return {
        position = position,
        ply = 1,
        repetitions = { [rules.positionKey(position)] = 1 },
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
    return seatForPly(match.ply)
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
        result = makeResult(reason, if reason == "checkmate" then seatForPly(match.ply) else nil)
    end

    return {
        position = position,
        ply = match.ply + 1,
        repetitions = repetitions,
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

return {
    SEATS = SEATS,
    newMatch = newMatch,
    seatForPly = seatForPly,
    colorForPly = colorForPly,
    nextPlyForSeat = nextPlyForSeat,
    currentSeat = currentSeat,
    play = play,
}
