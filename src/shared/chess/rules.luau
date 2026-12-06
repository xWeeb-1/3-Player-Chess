-- Standard chess rules on an 8x8 board: setup, legal move generation, applying moves and
-- end-of-game detection. Pure Luau with no Roblox APIs, so the client can reuse it for move
-- highlights and the tests run outside Roblox. Who controls which colour is handled in
-- ./match; this module only knows about white and black.
local types = require("../types")

type Cell = types.ChessCell
type Color = types.ChessColor
type Piece = types.ChessPiece
type PieceKind = types.ChessPieceKind
type Move = types.ChessMove
type Position = types.ChessPosition
type Status = types.ChessStatus

local FILE_LETTERS = "abcdefgh"
local BACK_RANK: { PieceKind } =
    { "rook", "knight", "bishop", "queen", "king", "bishop", "knight", "rook" }
local PROMOTIONS: { PieceKind } = { "queen", "rook", "bishop", "knight" }
local FEN_KINDS: { [string]: PieceKind } = {
    p = "pawn",
    n = "knight",
    b = "bishop",
    r = "rook",
    q = "queen",
    k = "king",
}

local ORTHOGONAL = { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }
local DIAGONAL = { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local KNIGHT =
    { { 1, 2 }, { 2, 1 }, { 2, -1 }, { 1, -2 }, { -1, -2 }, { -2, -1 }, { -2, 1 }, { -1, 2 } }

-- Files on the castling colour's back rank.
type CastleRule = {
    side: "king" | "queen",
    rookFrom: number,
    rookTo: number,
    kingTo: number,
    empty: { number },
    safe: { number },
}
local CASTLES: { CastleRule } = {
    { side = "king", rookFrom = 8, rookTo = 6, kingTo = 7, empty = { 6, 7 }, safe = { 5, 6, 7 } },
    {
        side = "queen",
        rookFrom = 1,
        rookTo = 4,
        kingTo = 3,
        empty = { 2, 3, 4 },
        safe = { 5, 4, 3 },
    },
}

local function cellOf(file: number, rank: number): Cell
    return (rank - 1) * 8 + file
end

local function fileOf(cell: Cell): number
    return (cell - 1) % 8 + 1
end

local function rankOf(cell: Cell): number
    return (cell - 1) // 8 + 1
end

local function offset(cell: Cell, df: number, dr: number): Cell?
    local file, rank = fileOf(cell) + df, rankOf(cell) + dr
    if file < 1 or file > 8 or rank < 1 or rank > 8 then
        return nil
    end
    return cellOf(file, rank)
end

local function cellName(cell: Cell): string
    local file = fileOf(cell)
    return `{string.sub(FILE_LETTERS, file, file)}{rankOf(cell)}`
end

local function cellFromName(name: string): Cell?
    local letter, rank = string.match(name, "^([a-h])([1-8])$")
    if not letter or not rank then
        return nil
    end
    return cellOf(string.find(FILE_LETTERS, letter, 1, true) :: number, tonumber(rank) :: number)
end

local function opponent(color: Color): Color
    return if color == "white" then "black" else "white"
end

local function backRank(color: Color): number
    return if color == "white" then 1 else 8
end

local function castlingRights(position: Position, color: Color): types.ChessCastling
    return if color == "white" then position.castling.white else position.castling.black
end

local function pawnDirection(color: Color): number
    return if color == "white" then 1 else -1
end

-- Precomputed movement tables, indexed by cell.
local orthogonalRays: { { { Cell } } } = {}
local diagonalRays: { { { Cell } } } = {}
local knightTargets: { { Cell } } = {}
local kingTargets: { { Cell } } = {}

local function buildRays(cell: Cell, vectors: { { number } }): { { Cell } }
    local list: { { Cell } } = {}
    for _, vector in vectors do
        local ray: { Cell } = {}
        local current = offset(cell, vector[1], vector[2])
        while current do
            table.insert(ray, current)
            current = offset(current, vector[1], vector[2])
        end
        if #ray > 0 then
            table.insert(list, ray)
        end
    end
    return list
end

local function buildSteps(cell: Cell, vectors: { { number } }): { Cell }
    local list: { Cell } = {}
    for _, vector in vectors do
        local target = offset(cell, vector[1], vector[2])
        if target then
            table.insert(list, target)
        end
    end
    return list
end

for cell = 1, 64 do
    orthogonalRays[cell] = buildRays(cell, ORTHOGONAL)
    diagonalRays[cell] = buildRays(cell, DIAGONAL)
    knightTargets[cell] = buildSteps(cell, KNIGHT)
    local king = buildSteps(cell, ORTHOGONAL)
    for _, target in buildSteps(cell, DIAGONAL) do
        table.insert(king, target)
    end
    kingTargets[cell] = king
end

local function newPosition(): Position
    local board: { [Cell]: Piece } = {}
    for file, kind in BACK_RANK do
        board[cellOf(file, 1)] = { kind = kind, color = "white" }
        board[cellOf(file, 2)] = { kind = "pawn", color = "white" }
        board[cellOf(file, 7)] = { kind = "pawn", color = "black" }
        board[cellOf(file, 8)] = { kind = kind, color = "black" }
    end
    return {
        board = board,
        turn = "white",
        castling = {
            white = { king = true, queen = true },
            black = { king = true, queen = true },
        },
        enPassant = nil,
        halfmoveClock = 0,
    }
end

-- Reads the first five FEN fields. Returns nil for malformed input. Used by tests and for
-- setting up puzzle positions.
local function fromFen(fen: string): Position?
    local fields = string.split(fen, " ")
    local placement, side = fields[1], fields[2]
    local castling, passant = fields[3] or "-", fields[4] or "-"
    if not placement or (side ~= "w" and side ~= "b") then
        return nil
    end
    local rows = string.split(placement, "/")
    if #rows ~= 8 then
        return nil
    end
    local board: { [Cell]: Piece } = {}
    for index, row in rows do
        local rank = 9 - index
        local file = 1
        for char in string.gmatch(row, ".") do
            local skip = tonumber(char)
            if skip then
                file += skip
            else
                local kind = FEN_KINDS[string.lower(char)]
                if not kind or file > 8 then
                    return nil
                end
                local color: Color = if char == string.upper(char) then "white" else "black"
                board[cellOf(file, rank)] = { kind = kind, color = color }
                file += 1
            end
        end
        if file ~= 9 then
            return nil
        end
    end
    return {
        board = board,
        turn = if side == "w" then "white" else "black",
        castling = {
            white = {
                king = string.find(castling, "K", 1, true) ~= nil,
                queen = string.find(castling, "Q", 1, true) ~= nil,
            },
            black = {
                king = string.find(castling, "k", 1, true) ~= nil,
                queen = string.find(castling, "q", 1, true) ~= nil,
            },
        },
        enPassant = if passant == "-" then nil else cellFromName(passant),
        halfmoveClock = tonumber(fields[5]) or 0,
    }
end

local function pieceLetter(piece: Piece): string
    local letter = if piece.kind == "knight" then "n" else string.sub(piece.kind, 1, 1)
    return if piece.color == "white" then string.upper(letter) else letter
end

-- Writes the same five FEN fields fromFen reads. The server syncs positions to clients as FEN,
-- because a board keyed by cell number is a sparse array, which remotes can't carry intact.
local function toFen(position: Position): string
    local rows = table.create(8)
    for rank = 8, 1, -1 do
        local row, empty = "", 0
        for file = 1, 8 do
            local piece = position.board[cellOf(file, rank)]
            if piece then
                if empty > 0 then
                    row ..= tostring(empty)
                    empty = 0
                end
                row ..= pieceLetter(piece)
            else
                empty += 1
            end
        end
        if empty > 0 then
            row ..= tostring(empty)
        end
        table.insert(rows, row)
    end
    local rights = position.castling
    local castling = table.concat({
        if rights.white.king then "K" else "",
        if rights.white.queen then "Q" else "",
        if rights.black.king then "k" else "",
        if rights.black.queen then "q" else "",
    })
    return table.concat({
        table.concat(rows, "/"),
        if position.turn == "white" then "w" else "b",
        if castling == "" then "-" else castling,
        if position.enPassant then cellName(position.enPassant) else "-",
        tostring(position.halfmoveClock),
    }, " ")
end

-- Identifies a position for repetition counting: pieces, side to move, castling rights and
-- the en passant cell (only when a capture onto it is actually possible).
local function positionKey(position: Position): string
    local parts = table.create(64, ".")
    for cell, piece in position.board do
        parts[cell] = pieceLetter(piece)
    end
    local passant = "-"
    local target = position.enPassant
    if target then
        local behind = -pawnDirection(position.turn)
        for _, side in { -1, 1 } do
            local from = offset(target, side, behind)
            local piece = if from then position.board[from] else nil
            if piece and piece.kind == "pawn" and piece.color == position.turn then
                passant = cellName(target)
            end
        end
    end
    local rights = position.castling
    return table.concat({
        table.concat(parts),
        position.turn,
        if rights.white.king then "K" else "",
        if rights.white.queen then "Q" else "",
        if rights.black.king then "k" else "",
        if rights.black.queen then "q" else "",
        passant,
    }, " ")
end

local function findKing(position: Position, color: Color): Cell?
    for cell, piece in position.board do
        if piece.kind == "king" and piece.color == color then
            return cell
        end
    end
    return nil
end

local function rayHits(
    position: Position,
    list: { { Cell } },
    by: Color,
    a: PieceKind,
    b: PieceKind
): boolean
    for _, ray in list do
        for _, cell in ray do
            local piece = position.board[cell]
            if piece then
                if piece.color == by and (piece.kind == a or piece.kind == b) then
                    return true
                end
                break
            end
        end
    end
    return false
end

-- Whether any piece of colour `by` attacks `cell`. Looks outwards from the cell.
local function isAttacked(position: Position, cell: Cell, by: Color): boolean
    local board = position.board
    for _, from in knightTargets[cell] do
        local piece = board[from]
        if piece and piece.color == by and piece.kind == "knight" then
            return true
        end
    end
    for _, from in kingTargets[cell] do
        local piece = board[from]
        if piece and piece.color == by and piece.kind == "king" then
            return true
        end
    end
    -- a pawn of `by` attacks this cell from one rank behind it, on either side
    local behind = -pawnDirection(by)
    for _, side in { -1, 1 } do
        local from = offset(cell, side, behind)
        local piece = if from then board[from] else nil
        if piece and piece.color == by and piece.kind == "pawn" then
            return true
        end
    end
    return rayHits(position, orthogonalRays[cell], by, "rook", "queen")
        or rayHits(position, diagonalRays[cell], by, "bishop", "queen")
end

local function isInCheck(position: Position, color: Color): boolean
    local king = findKing(position, color)
    return king ~= nil and isAttacked(position, king, opponent(color))
end

local function addPawnMove(moves: { Move }, from: Cell, to: Cell, color: Color, enPassant: Cell?)
    if rankOf(to) == backRank(opponent(color)) then
        for _, kind in PROMOTIONS do
            table.insert(moves, { from = from, to = to, promotion = kind })
        end
    else
        table.insert(moves, { from = from, to = to, enPassant = enPassant })
    end
end

local function pawnMoves(position: Position, from: Cell, color: Color, moves: { Move })
    local board = position.board
    local direction = pawnDirection(color)

    local ahead = offset(from, 0, direction)
    if ahead and not board[ahead] then
        addPawnMove(moves, from, ahead, color)
        local startRank = if color == "white" then 2 else 7
        local twoAhead = offset(ahead, 0, direction)
        if rankOf(from) == startRank and twoAhead and not board[twoAhead] then
            table.insert(moves, { from = from, to = twoAhead })
        end
    end

    for _, side in { -1, 1 } do
        local target = offset(from, side, direction)
        if target then
            local piece = board[target]
            if piece and piece.color ~= color then
                addPawnMove(moves, from, target, color)
            elseif not piece and target == position.enPassant then
                addPawnMove(moves, from, target, color, offset(target, 0, -direction))
            end
        end
    end
end

local function castlingMoves(position: Position, from: Cell, color: Color, moves: { Move })
    local rank = backRank(color)
    local enemy = opponent(color)
    local rights = castlingRights(position, color)
    if from ~= cellOf(5, rank) or isAttacked(position, from, enemy) then
        return
    end
    for _, rule in CASTLES do
        local allowed = if rule.side == "king" then rights.king else rights.queen
        local rook = position.board[cellOf(rule.rookFrom, rank)]
        if allowed and rook and rook.kind == "rook" and rook.color == color then
            local clear = true
            for _, file in rule.empty do
                if position.board[cellOf(file, rank)] then
                    clear = false
                end
            end
            for _, file in rule.safe do
                if clear and isAttacked(position, cellOf(file, rank), enemy) then
                    clear = false
                end
            end
            if clear then
                table.insert(moves, {
                    from = from,
                    to = cellOf(rule.kingTo, rank),
                    castle = rule.side,
                })
            end
        end
    end
end

local function stepMoves(
    position: Position,
    from: Cell,
    color: Color,
    targets: { Cell },
    moves: { Move }
)
    for _, to in targets do
        local piece = position.board[to]
        if not piece or piece.color ~= color then
            table.insert(moves, { from = from, to = to })
        end
    end
end

local function slideMoves(
    position: Position,
    from: Cell,
    color: Color,
    list: { { Cell } },
    moves: { Move }
)
    for _, ray in list do
        for _, to in ray do
            local piece = position.board[to]
            if not piece or piece.color ~= color then
                table.insert(moves, { from = from, to = to })
            end
            if piece then
                break
            end
        end
    end
end

-- Moves that follow piece movement rules but may leave the mover's own king attacked.
local function pseudoLegalMoves(position: Position): { Move }
    local color = position.turn
    local moves: { Move } = {}
    for from, piece in position.board do
        if piece.color == color then
            local kind = piece.kind
            if kind == "pawn" then
                pawnMoves(position, from, color, moves)
            elseif kind == "knight" then
                stepMoves(position, from, color, knightTargets[from], moves)
            elseif kind == "king" then
                stepMoves(position, from, color, kingTargets[from], moves)
                castlingMoves(position, from, color, moves)
            else
                if kind == "rook" or kind == "queen" then
                    slideMoves(position, from, color, orthogonalRays[from], moves)
                end
                if kind == "bishop" or kind == "queen" then
                    slideMoves(position, from, color, diagonalRays[from], moves)
                end
            end
        end
    end
    return moves
end

-- Anything leaving or landing on a king or rook home cell ends the castling right tied to it.
local function touchCastling(position: Position, cell: Cell)
    for _, color: Color in { "white", "black" } do
        local rank = backRank(color)
        local rights = castlingRights(position, color)
        if cell == cellOf(5, rank) then
            rights.king = false
            rights.queen = false
        elseif cell == cellOf(8, rank) then
            rights.king = false
        elseif cell == cellOf(1, rank) then
            rights.queen = false
        end
    end
end

-- Returns the position after `move`. Does not check legality: only pass moves that came
-- from legalMoves or findMove.
local function applyMove(position: Position, move: Move): Position
    local board = table.clone(position.board) -- pieces are never mutated, only replaced
    local piece = board[move.from]
    assert(piece, "no piece on the move's from cell")
    local color = piece.color

    local captured = board[move.to]
    if move.enPassant then
        captured = board[move.enPassant]
        board[move.enPassant] = nil
    end
    board[move.from] = nil
    board[move.to] = if move.promotion then { kind = move.promotion, color = color } else piece

    if move.castle then
        local rank = backRank(color)
        for _, rule in CASTLES do
            if rule.side == move.castle then
                board[cellOf(rule.rookTo, rank)] = board[cellOf(rule.rookFrom, rank)]
                board[cellOf(rule.rookFrom, rank)] = nil
            end
        end
    end

    local nextPosition: Position = {
        board = board,
        turn = opponent(color),
        castling = {
            white = table.clone(position.castling.white),
            black = table.clone(position.castling.black),
        },
        enPassant = nil,
        halfmoveClock = if piece.kind == "pawn" or captured then 0 else position.halfmoveClock + 1,
    }
    touchCastling(nextPosition, move.from)
    touchCastling(nextPosition, move.to)

    local fromRank, toRank = rankOf(move.from), rankOf(move.to)
    if piece.kind == "pawn" and math.abs(toRank - fromRank) == 2 then
        nextPosition.enPassant = cellOf(fileOf(move.from), (fromRank + toRank) // 2)
    end
    return nextPosition
end

-- All legal moves for the side to move.
local function legalMoves(position: Position): { Move }
    local color = position.turn
    local moves: { Move } = {}
    for _, move in pseudoLegalMoves(position) do
        if not isInCheck(applyMove(position, move), color) then
            table.insert(moves, move)
        end
    end
    return moves
end

-- The legal move matching a client's request, or nil. Clients send only from/to (and a
-- promotion piece); flags like castle and en passant come from here.
local function findMove(position: Position, from: Cell, to: Cell, promotion: PieceKind?): Move?
    local piece = position.board[from]
    if not piece or piece.color ~= position.turn then
        return nil
    end
    for _, move in legalMoves(position) do
        if move.from == from and move.to == to and move.promotion == promotion then
            return move
        end
    end
    return nil
end

-- True when neither side can ever mate: K v K, K+B v K, K+N v K, or kings plus bishops that
-- all stand on the same colour of square.
local function isInsufficientMaterial(position: Position): boolean
    local minors: { { kind: PieceKind, shade: number } } = {}
    for cell, piece in position.board do
        local kind = piece.kind
        if kind == "pawn" or kind == "rook" or kind == "queen" then
            return false
        elseif kind ~= "king" then
            table.insert(minors, { kind = kind, shade = (fileOf(cell) + rankOf(cell)) % 2 })
        end
    end
    if #minors <= 1 then
        return true
    end
    for _, minor in minors do
        if minor.kind ~= "bishop" or minor.shade ~= minors[1].shade then
            return false
        end
    end
    return true
end

-- Status for the side to move. Repetition needs the game's history, so ./match checks it.
local function getStatus(position: Position): Status
    local inCheck = isInCheck(position, position.turn)
    if #legalMoves(position) == 0 then
        return if inCheck then "checkmate" else "stalemate"
    elseif isInsufficientMaterial(position) then
        return "insufficientMaterial"
    elseif position.halfmoveClock >= 100 then
        return "fiftyMoves"
    end
    return if inCheck then "check" else "playing"
end

return {
    cellOf = cellOf,
    fileOf = fileOf,
    rankOf = rankOf,
    cellName = cellName,
    cellFromName = cellFromName,
    opponent = opponent,

    newPosition = newPosition,
    fromFen = fromFen,
    toFen = toFen,
    positionKey = positionKey,
    findKing = findKing,
    isAttacked = isAttacked,
    isInCheck = isInCheck,
    pseudoLegalMoves = pseudoLegalMoves,
    legalMoves = legalMoves,
    findMove = findMove,
    applyMove = applyMove,
    isInsufficientMaterial = isInsufficientMaterial,
    getStatus = getStatus,
}
