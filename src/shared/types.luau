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

-- Whether a seat is still in the match, or how it was knocked out.
export type ChessSeatStatus = "playing" | "resigned" | "timeout" | "left"

export type ChessResultReason =
    "checkmate"
    | "stalemate"
    | "fiftyMoves"
    | "insufficientMaterial"
    | "repetition"
    | "resigned" -- the last opponent resigned
    | "timeout" -- the last opponent ran out of time
    | "abandoned" -- the last opponent left the game

export type ChessResult = {
    reason: ChessResultReason,
    winner: ChessSeat?, -- the mating seat, or the last seat left; nil for a draw
}

export type ChessMatch = {
    position: ChessPosition,
    ply: number, -- the ply about to be played, starting at 1
    repetitions: { [string]: number },
    seat: ChessSeat, -- the seat to move; knocked out seats are skipped
    seatStates: { ChessSeatStatus }, -- index = seat
    result: ChessResult?,
}

-- What a seated player's client receives about their match (synced by the server).
export type ChessMatchView = {
    id: number,
    seats: { number }, -- UserId of the player in each seat
    fen: string, -- rules.fromFen(fen) rebuilds the position
    ply: number,
    turnSeat: ChessSeat, -- the seat to move
    seatStates: { ChessSeatStatus }, -- index = seat; who is still playing
    turnEndsAt: number?, -- workspace:GetServerTimeNow() when the move timer runs out
    lastMove: ChessMove?, -- from, to and promotion only
    result: ChessResult?,
}

-- A queue seat as one player sees it: free, held by this player, or held by someone else.
export type ChessSeatState = "open" | "mine" | "taken"

-- Synced to each player under `chess/{UserId}`.
export type ChessLobbyView = {
    queued: boolean,
    seats: { ChessSeatState }, -- index = seat; who holds each seat in the queue
    multiSeat: boolean, -- whether the server lets one player hold several seats here
    match: ChessMatchView?, -- the player's current or just-finished match
}

export type Cleanup = () -> ()

-- A ModuleScript must return exactly one value; types-only modules return {}.
return {}
