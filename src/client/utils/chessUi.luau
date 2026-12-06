-- Look and wording of the 2D chess board UI, shared by the Chess* components.
-- Pieces are Unicode chess glyphs for now; real images can replace GLYPHS later
-- (user-uploaded ids in shared/assets/images.luau).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local config = require("@game/ReplicatedStorage/Shared/config")
local types = require("@game/ReplicatedStorage/Shared/types")

-- Whether the lobby lets this player pick more than one seat. The server checks the same rule.
local ALLOW_MULTI_SEAT = RunService:IsStudio() or config.chess.multiSeatOutsideStudio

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
    abandoned = "A player left the game.",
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
        return title, "Checkmate."
    end
    local title = if result.reason == "abandoned" then "Match ended" else "Draw"
    return title, DRAW_REASONS[result.reason] or ""
end

return {
    ALLOW_MULTI_SEAT = ALLOW_MULTI_SEAT,
    GLYPHS = GLYPHS,
    COLORS = COLORS,
    FONT = FONT,
    FONT_BOLD = FONT_BOLD,
    pieceColor = pieceColor,
    pieceOutline = pieceOutline,
    colorName = colorName,
    isLocalPlayer = isLocalPlayer,
    playerName = playerName,
    describeResult = describeResult,
}
