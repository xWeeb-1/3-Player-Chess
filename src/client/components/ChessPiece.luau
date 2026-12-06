-- One chess piece, filling its parent: the uploaded image for its colour and kind, or the
-- outlined Unicode glyph while that image has no id (see chessUi.pieceImage).
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local px = require("../utils/px")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create

type Props = {
    piece: () -> types.ChessPiece?,
    glyphSize: number, -- base-pixel text size of the fallback glyph
    zIndex: number?,
    transparency: (() -> number)?, -- fades the piece, e.g. for a knocked-out seat
}

local function ChessPiece(props: Props)
    local transparency = props.transparency or function()
        return 0
    end

    local image = function(): string?
        local piece = props.piece()
        return if piece then chessUi.pieceImage(piece) else nil
    end

    local glyph = function(): string
        local piece = props.piece()
        return if piece and not image() then chessUi.GLYPHS[piece.kind] else ""
    end

    local pieceColor = function(): types.ChessColor
        local piece = props.piece()
        return if piece then piece.color else "white"
    end

    return create "ImageLabel" {
        Name = "Piece",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = props.zIndex or 1,
        Image = function()
            return image() or ""
        end,
        ImageTransparency = transparency,
        ScaleType = Enum.ScaleType.Fit,

        create "TextLabel" {
            Name = "Glyph",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = props.zIndex or 1,
            Text = glyph,
            TextTransparency = transparency,
            TextSize = px(props.glyphSize),
            TextColor3 = function()
                return chessUi.pieceColor(pieceColor())
            end,

            create "UIStroke" {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
                Thickness = px.scale(1.5),
                Transparency = transparency,
                Color = function()
                    return chessUi.pieceOutline(pieceColor())
                end,
            },
        },
    }
end

return ChessPiece
