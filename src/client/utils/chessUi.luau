-- Look and wording of the 2D chess board UI, shared by the Chess* components.
-- Pieces use the uploaded images in shared/assets/images.luau (chess<Color><Kind>) and fall
-- back to the Unicode GLYPHS for any piece that has no id yet.
local Players = game:GetService("Players")
local images = require("@game/ReplicatedStorage/Shared/assets/images")
local types = require("@game/ReplicatedStorage/Shared/types")

local GLYPHS: { [types.ChessPieceKind]: string } = {
    king = "♚",
    queen = "♛",
    rook = "♜",
    bishop = "♝",
    knight = "♞",
    pawn = "♟",
}

local COLORS = {
    backdrop = Color3.fromHex("#14161a"),
    panel = Color3.fromHex("#22262d"),
    panelLight = Color3.fromHex("#323843"),
    text = Color3.fromHex("#eef0f3"),
    textMuted = Color3.fromHex("#9aa3ad"),
    accent = Color3.fromHex("#e8b44c"),
    lightSquare = Color3.fromHex("#ebd8b7"),
    darkSquare = Color3.fromHex("#ad8a68"),
    selected = Color3.fromHex("#f2d45c"),
    lastMove = Color3.fromHex("#cdd26a"),
    check = Color3.fromHex("#e0574f"),
    whitePiece = Color3.fromHex("#fbfbf8"),
    blackPiece = Color3.fromHex("#25221f"),
}

local FONT = Font.fromEnum(Enum.Font.BuilderSans)
local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local DRAW_REASONS: { [types.ChessResultReason]: string } = {
    stalemate = "Stalemate: the player to move had no legal move.",
    fiftyMoves = "Fifty moves passed with no capture or pawn move.",
    insufficientMaterial = "Nobody has enough pieces left to checkmate.",
    repetition = "The same position came up three times.",
}

-- Why the last seat standing won.
local WIN_REASONS: { [types.ChessResultReason]: string } = {
    checkmate = "Checkmate.",
    resigned = "Last player standing: the last opponent resigned.",
    timeout = "Last player standing: the last opponent ran out of time.",
    abandoned = "Last player standing: the last opponent left the game.",
}

-- Shown in place of a knocked out seat's next colour.
local SEAT_STATUS: { [types.ChessSeatStatus]: string } = {
    playing = "",
    resigned = "Resigned",
    timeout = "Out of time",
    left = "Left the match",
}

local function pieceColor(color: types.ChessColor): Color3
    return if color == "white" then COLORS.whitePiece else COLORS.blackPiece
end

-- Outline that keeps a piece readable on both square colours.
local function pieceOutline(color: types.ChessColor): Color3
    return if color == "white" then COLORS.blackPiece else COLORS.whitePiece
end

local function colorName(color: types.ChessColor): string
    return if color == "white" then "White" else "Black"
end

-- Uploaded image id for a piece (images.chessWhiteKing, ...), or nil when none is registered.
local function pieceImage(piece: types.ChessPiece): string?
    local kind = string.upper(string.sub(piece.kind, 1, 1)) .. string.sub(piece.kind, 2)
    return images[`chess{colorName(piece.color)}{kind}`]
end

local function isLocalPlayer(userId: number): boolean
    return userId == Players.LocalPlayer.UserId
end

local function playerName(userId: number): string
    local player = Players:GetPlayerByUserId(userId)
    return if player then player.DisplayName else "Left the game"
end

-- Title and detail line for a finished match.
local function describeResult(view: types.ChessMatchView): (string, string)
    local result = view.result
    if not result then
        return "", ""
    end
    if result.winner then
        local userId = view.seats[result.winner]
        local title = if isLocalPlayer(userId) then "You win!" else `{playerName(userId)} wins`
        return title, WIN_REASONS[result.reason] or ""
    end
    return "Draw", DRAW_REASONS[result.reason] or ""
end

-- 75 -> "1:15"
local function formatSeconds(seconds: number): string
    return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return {
    GLYPHS = GLYPHS,
    COLORS = COLORS,
    FONT = FONT,
    FONT_BOLD = FONT_BOLD,
    pieceColor = pieceColor,
    pieceOutline = pieceOutline,
    pieceImage = pieceImage,
    colorName = colorName,
    isLocalPlayer = isLocalPlayer,
    playerName = playerName,
    describeResult = describeResult,
    SEAT_STATUS = SEAT_STATUS,
    formatSeconds = formatSeconds,
}
