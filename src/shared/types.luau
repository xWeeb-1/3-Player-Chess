-- Types that more than one feature (or both client and server) need.
-- Feature-private types stay in the feature's own module.

-- chess
-- Cells are numbered 1..64: cell = (rank - 1) * 8 + file, so a1 = 1, h1 = 8, a8 = 57.
export type ChessCell = number
export type ChessColor = "white" | "black"
export type ChessPieceKind = "pawn" | "knight" | "bishop" | "rook" | "queen" | "king"

export type ChessPiece = {
    kind: ChessPieceKind,
    color: ChessColor,
}

export type ChessMove = {
    from: ChessCell,
    to: ChessCell,
    promotion: ChessPieceKind?,
    castle: ("king" | "queen")?,
    enPassant: ChessCell?, -- cell of the pawn removed by an en passant capture
}

export type ChessCastling = {
    king: boolean,
    queen: boolean,
}

export type ChessPosition = {
    board: { [ChessCell]: ChessPiece },
    turn: ChessColor,
    castling: { white: ChessCastling, black: ChessCastling },
    enPassant: ChessCell?, -- cell a pawn skipped over on the last move
    halfmoveClock: number, -- plies since the last capture or pawn move
}

export type ChessStatus =
    "playing"
    | "check"
    | "checkmate"
    | "stalemate"
    | "fiftyMoves"
    | "insufficientMaterial"

-- Three seats (1, 2, 3) take turns, one ply each. Ply 1 is seat 1 as white, ply 2 seat 2 as
-- black, ply 3 seat 3 as white, ply 4 seat 1 as black, and so on.
export type ChessSeat = number

export type ChessResultReason =
    "checkmate"
    | "stalemate"
    | "fiftyMoves"
    | "insufficientMaterial"
    | "repetition"

export type ChessResult = {
    reason: ChessResultReason,
    winner: ChessSeat?, -- the seat that delivered checkmate; nil for a draw
}

export type ChessMatch = {
    position: ChessPosition,
    ply: number, -- the ply about to be played, starting at 1
    repetitions: { [string]: number },
    result: ChessResult?,
}

export type Cleanup = () -> ()

-- A ModuleScript must return exactly one value; types-only modules return {}.
return {}
