-- Tests for src/shared/chess. Pure Luau, so they run outside Roblox:
--     luau tests/chess.spec.luau
-- Exits non-zero if any test fails.
local match = require("../src/shared/chess/match")
local rules = require("../src/shared/chess/rules")
local types = require("../src/shared/types")

type Position = types.ChessPosition
type Match = types.ChessMatch

local passed, failed = 0, 0

local function test(name: string, body: () -> ())
    local ok, err = pcall(body)
    if ok then
        passed += 1
    else
        failed += 1
        print(`FAIL {name}\n    {err}`)
    end
end

local function expectEqual(actual: any, expected: any, label: string?)
    if actual ~= expected then
        error(`{label or "value"}: expected {tostring(expected)}, got {tostring(actual)}`, 2)
    end
end

local function cell(name: string): number
    local found = rules.cellFromName(name)
    assert(found, `bad cell name {name}`)
    return found
end

local function fen(text: string): Position
    local position = rules.fromFen(text)
    assert(position, `bad FEN {text}`)
    return position
end

local function perft(position: Position, depth: number): number
    local moves = rules.legalMoves(position)
    if depth == 1 then
        return #moves
    end
    local total = 0
    for _, move in moves do
        total += perft(rules.applyMove(position, move), depth - 1)
    end
    return total
end

local function targets(position: Position, from: string): string
    local list = {}
    for _, move in rules.legalMoves(position) do
        if move.from == cell(from) then
            table.insert(list, rules.cellName(move.to))
        end
    end
    table.sort(list)
    return table.concat(list, " ")
end

-- Plays from/to pairs like "e2e4" through the match, asserting each one is accepted.
local function playAll(state: Match, moves: { string }): Match
    for _, text in moves do
        local from, to = string.sub(text, 1, 2), string.sub(text, 3, 4)
        local nextState, err = match.play(state, match.currentSeat(state), cell(from), cell(to))
        assert(nextState, `{text} rejected: {err}`)
        state = nextState
    end
    return state
end

-- Move generation, checked against published perft counts
-- (https://www.chessprogramming.org/Perft_Results). These cover castling, en passant,
-- promotion, pins and checks together, so any rules bug shows up as a wrong count.

test("perft: start position", function()
    local position = rules.newPosition()
    expectEqual(perft(position, 1), 20)
    expectEqual(perft(position, 2), 400)
    expectEqual(perft(position, 3), 8902)
end)

test("perft: kiwipete (castling, en passant, promotion)", function()
    local position = fen("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1")
    expectEqual(perft(position, 1), 48)
    expectEqual(perft(position, 2), 2039)
    expectEqual(perft(position, 3), 97862)
end)

test("perft: position 3 (en passant pins)", function()
    local position = fen("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1")
    expectEqual(perft(position, 1), 14)
    expectEqual(perft(position, 2), 191)
    expectEqual(perft(position, 3), 2812)
    expectEqual(perft(position, 4), 43238)
end)

test("perft: position 4 (promotions, checks)", function()
    local position = fen("r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1")
    expectEqual(perft(position, 1), 6)
    expectEqual(perft(position, 2), 264)
    expectEqual(perft(position, 3), 9467)
end)

test("perft: position 5", function()
    local position = fen("rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8")
    expectEqual(perft(position, 1), 44)
    expectEqual(perft(position, 2), 1486)
end)

-- Individual rules

test("castling moves the rook and ends both rights", function()
    local position = fen("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
    local move = assert(rules.findMove(position, cell("e1"), cell("g1")), "O-O")
    expectEqual(move.castle, "king")
    local after = rules.applyMove(position, move)
    expectEqual(after.board[cell("f1")].kind, "rook")
    expectEqual(after.board[cell("h1")], nil)
    expectEqual(after.castling.white.king, false)
    expectEqual(after.castling.white.queen, false)
    expectEqual(after.castling.black.king, true)
end)

test("no castling through an attacked cell", function()
    local position = fen("4k3/8/8/8/8/8/5r2/R3K2R w KQ - 0 1")
    -- f2 rook covers f1 and rank 2: no O-O, but O-O-O (c1) is fine
    expectEqual(targets(position, "e1"), "c1 d1 f2")
    position = fen("4kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1")
    expectEqual(rules.findMove(position, cell("e1"), cell("g1")), nil, "f1 attacked")
    assert(rules.findMove(position, cell("e1"), cell("c1")), "queen side still fine")
end)

test("capturing a rook at home ends that castling right", function()
    local position = fen("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
    local after =
        rules.applyMove(position, assert(rules.findMove(position, cell("a1"), cell("a8"))))
    expectEqual(after.castling.white.queen, false)
    expectEqual(after.castling.black.queen, false)
    expectEqual(after.castling.black.king, true)
end)

test("en passant only right after the double step", function()
    local position = fen("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
    local move = assert(rules.findMove(position, cell("e5"), cell("d6")), "exd6 e.p.")
    expectEqual(move.enPassant, cell("d5"))
    local after = rules.applyMove(position, move)
    expectEqual(after.board[cell("d5")], nil)

    position = fen("4k3/8/8/3pP3/8/8/8/4K3 w - - 0 1")
    expectEqual(rules.findMove(position, cell("e5"), cell("d6")), nil)
end)

test("promotion offers four pieces", function()
    local position = fen("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
    expectEqual(targets(position, "a7"), "a8 a8 a8 a8")
    local after = rules.applyMove(
        position,
        assert(rules.findMove(position, cell("a7"), cell("a8"), "knight"))
    )
    expectEqual(after.board[cell("a8")].kind, "knight")
    expectEqual(rules.findMove(position, cell("a7"), cell("a8")), nil, "must pick a piece")
end)

test("pinned piece stays on the line", function()
    local position = fen("4r1k1/8/8/8/8/8/4R3/4K3 w - - 0 1")
    expectEqual(targets(position, "e2"), "e3 e4 e5 e6 e7 e8")
end)

test("statuses", function()
    expectEqual(rules.getStatus(rules.newPosition()), "playing")
    expectEqual(rules.getStatus(fen("4k3/8/8/8/8/8/8/4K2R b - - 0 1")), "playing")
    expectEqual(rules.getStatus(fen("4k3/8/8/8/8/8/8/R3K3 b - - 0 1")), "playing")
    expectEqual(rules.getStatus(fen("4k3/8/8/8/8/8/8/4R1K1 b - - 0 1")), "check")
    expectEqual(rules.getStatus(fen("R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1")), "checkmate")
    expectEqual(rules.getStatus(fen("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")), "stalemate")
    expectEqual(rules.getStatus(fen("4k3/8/8/8/8/8/8/2B1K3 w - - 0 1")), "insufficientMaterial")
    expectEqual(rules.getStatus(fen("2b1k3/8/8/8/8/8/8/2B1K3 w - - 0 1")), "playing")
    expectEqual(rules.getStatus(fen("4k3/8/8/8/8/8/8/R3K3 w - - 100 80")), "fiftyMoves")
end)

-- Three seat rotation

test("seats rotate while colours alternate", function()
    local seats, colors = {}, {}
    for ply = 1, 6 do
        table.insert(seats, match.seatForPly(ply))
        table.insert(colors, string.sub(match.colorForPly(ply), 1, 1))
    end
    expectEqual(table.concat(seats), "123123")
    expectEqual(table.concat(colors), "wbwbwb")
end)

test("next ply for each seat", function()
    -- ply 1: seat 1 moves now; seat 2 at ply 2, seat 3 at ply 3
    expectEqual(match.nextPlyForSeat(1, 1), 1)
    expectEqual(match.nextPlyForSeat(1, 2), 2)
    expectEqual(match.nextPlyForSeat(1, 3), 3)
    -- ply 2: seat 1 waits until ply 4, where it plays black
    expectEqual(match.nextPlyForSeat(2, 1), 4)
    expectEqual(match.colorForPly(match.nextPlyForSeat(2, 1)), "black")
    expectEqual(match.nextPlyForSeat(5, 1), 7)
    expectEqual(match.nextPlyForSeat(5, 2), 5)
    expectEqual(match.nextPlyForSeat(5, 3), 6)
end)

test("only the current seat can move", function()
    local state = match.newMatch()
    local _, err = match.play(state, 2, cell("e2"), cell("e4"))
    expectEqual(err, "notYourTurn")
    state = assert(match.play(state, 1, cell("e2"), cell("e4")))
    expectEqual(match.currentSeat(state), 2)
    _, err = match.play(state, 2, cell("e2"), cell("e3"))
    expectEqual(err, "illegalMove", "seat 2 plays black now")
end)

test("the seat that delivers mate wins", function()
    -- Fool's mate: seat 1 plays f3, seat 2 e5, seat 3 g4, then seat 1 (now black) mates.
    local state = playAll(match.newMatch(), { "f2f3", "e7e5", "g2g4", "d8h4" })
    local result = assert(state.result, "match should be over")
    expectEqual(result.reason, "checkmate")
    expectEqual(result.winner, 1)
    local _, err = match.play(state, match.currentSeat(state), cell("a2"), cell("a3"))
    expectEqual(err, "finished")
end)

test("a mate on a later ply goes to that ply's seat", function()
    -- Scholar's mate lands on ply 7: seat 1, as white.
    local state =
        playAll(match.newMatch(), { "e2e4", "e7e5", "f1c4", "b8c6", "d1h5", "g8f6", "h5f7" })
    expectEqual(assert(state.result).winner, 1)
    -- Fool's mate two plies late lands on ply 6: seat 3, as black.
    state = playAll(match.newMatch(), { "a2a3", "a7a6", "f2f3", "e7e5", "g2g4", "d8h4" })
    expectEqual(assert(state.result).winner, 3)
end)

test("threefold repetition is a draw", function()
    local state = playAll(match.newMatch(), {
        "g1f3",
        "g8f6",
        "f3g1",
        "f6g8",
        "g1f3",
        "g8f6",
        "f3g1",
    })
    expectEqual(state.result, nil)
    state = playAll(state, { "f6g8" })
    local result = assert(state.result, "third time the start position appears")
    expectEqual(result.reason, "repetition")
    expectEqual(result.winner, nil)
end)

test("toFen writes the start position", function()
    expectEqual(
        rules.toFen(rules.newPosition()),
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0"
    )
end)

test("toFen round-trips through fromFen", function()
    for _, text in
        {
            "r3k2r/8/8/3pP3/8/8/8/R3K2R w Kq d6 3",
            "8/8/8/8/8/8/8/K6k b - - 49",
            "rnbqkbnr/pp1ppppp/8/2p5/4P3/8/PPPP1PPP/RNBQKBNR w KQkq c6 0",
        }
    do
        expectEqual(rules.toFen(fen(text)), text)
    end
end)

test("toFen follows a played match", function()
    local state = playAll(match.newMatch(), { "e2e4", "e7e5", "g1f3" })
    expectEqual(
        rules.toFen(state.position),
        "rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 1"
    )
end)

-- Knock outs (resign, timeout, leaving)

test("a knocked out seat is skipped and the colours keep alternating", function()
    local state = playAll(match.newMatch(), { "e2e4" }) -- seat 1 white; seat 2 to move black
    state = assert(match.knockOut(state, 3, "resigned"))
    expectEqual(state.result, nil, "result")
    expectEqual(match.currentSeat(state), 2)
    state = playAll(state, { "e7e5" }) -- seat 2 black
    expectEqual(match.currentSeat(state), 1, "seat 3 skipped")
    expectEqual(state.position.turn, "white")
    state = playAll(state, { "g1f3" })
    expectEqual(match.currentSeat(state), 2)
    expectEqual(match.nextColorForSeat("black", 2, state.seatStates, 2), "black")
    expectEqual(match.nextColorForSeat("black", 2, state.seatStates, 1), "white")
    expectEqual(match.nextColorForSeat("black", 2, state.seatStates, 3), nil)
end)

test("knocking out the seat to move passes the same colour on", function()
    local state = match.newMatch()
    state = assert(match.knockOut(state, 1, "timeout"))
    expectEqual(match.currentSeat(state), 2)
    expectEqual(state.position.turn, "white")
    local _, err = match.play(state, 1, cell("e2"), cell("e4"))
    expectEqual(err, "notYourTurn")
    state = playAll(state, { "e2e4" })
    expectEqual(match.currentSeat(state), 3)
end)

test("next colours with everyone playing match the ply rotation", function()
    local state = playAll(match.newMatch(), { "e2e4" })
    for seat = 1, 3 do
        expectEqual(
            match.nextColorForSeat(state.position.turn, state.seat, state.seatStates, seat),
            match.colorForPly(match.nextPlyForSeat(state.ply, seat)),
            `seat {seat}`
        )
    end
end)

test("the last seat left wins", function()
    local state = match.newMatch()
    state = assert(match.knockOut(state, 2, "left"))
    state = assert(match.knockOut(state, 1, "timeout"))
    local result = assert(state.result)
    expectEqual(result.winner, 3)
    expectEqual(result.reason, "timeout")
    local _, err = match.knockOut(state, 3, "resigned")
    expectEqual(err, "finished")
end)

test("a seat can only be knocked out once", function()
    local state = assert(match.knockOut(match.newMatch(), 2, "resigned"))
    local _, err = match.knockOut(state, 2, "left")
    expectEqual(err, "alreadyOut")
end)

test("checkmate after a knock out names the mating seat", function()
    -- seat 2 out: seat 1 and 3 alternate, so seat 3 plays black and mates
    local state = assert(match.knockOut(match.newMatch(), 2, "resigned"))
    state = playAll(state, { "f2f3", "e7e5", "g2g4", "d8h4" })
    local result = assert(state.result)
    expectEqual(result.reason, "checkmate")
    expectEqual(result.winner, 3)
end)

print(`{passed} passed, {failed} failed`)
if failed > 0 then
    error("chess tests failed", 0)
end
