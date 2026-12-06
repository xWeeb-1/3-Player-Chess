-- One square of the 2D board: colour, piece glyph, highlight and move markers.
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local colors = require("@game/ReplicatedStorage/Shared/utils/colors")
local px = require("../utils/px")
local rules = require("@game/ReplicatedStorage/Shared/chess/rules")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local derive = Vide.derive
local show = Vide.show
local source = Vide.source

local COLORS = chessUi.COLORS

export type Mark = "none" | "selected" | "check" | "lastMove"

type Props = {
    cell: () -> types.ChessCell,
    piece: () -> types.ChessPiece?,
    mark: () -> Mark,
    target: () -> boolean, -- the selected piece can move here
    position: UDim2,
    size: UDim2,
    showFile: boolean, -- file letter in the corner (bottom row)
    showRank: boolean, -- rank number in the corner (left column)
    onActivated: () -> (),
}

local MARK_TINT: { [Mark]: { color: Color3, alpha: number } } = {
    selected = { color = COLORS.selected, alpha = 0.65 },
    check = { color = COLORS.check, alpha = 0.7 },
    lastMove = { color = COLORS.lastMove, alpha = 0.45 },
}

local function ChessSquare(props: Props)
    local hovering = source(false)

    local isLight = derive(function()
        local cell = props.cell()
        return (rules.fileOf(cell) + rules.rankOf(cell)) % 2 == 1
    end)

    local baseColor = function()
        return if isLight() then COLORS.lightSquare else COLORS.darkSquare
    end

    -- coordinates use the other square colour so they stay readable
    local labelColor = function()
        return if isLight() then COLORS.darkSquare else COLORS.lightSquare
    end

    local hasPiece = function()
        return props.piece() ~= nil
    end

    return create "TextButton" {
        Name = function()
            return rules.cellName(props.cell())
        end,
        AutoButtonColor = false,
        Position = props.position,
        Size = props.size,
        BorderSizePixel = 0,
        BackgroundColor3 = function()
            local color = baseColor()
            local tint = MARK_TINT[props.mark()]
            if tint then
                color = color:Lerp(tint.color, tint.alpha)
            end
            return if hovering() then colors.lighten(color, 0.08) else color
        end,

        Text = function()
            local piece = props.piece()
            return if piece then chessUi.GLYPHS[piece.kind] else ""
        end,
        TextSize = px(66),
        TextColor3 = function()
            local piece = props.piece()
            return if piece then chessUi.pieceColor(piece.color) else COLORS.text
        end,

        create "UIStroke" {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
            Thickness = px.scale(1.5),
            Color = function()
                local piece = props.piece()
                return if piece then chessUi.pieceOutline(piece.color) else COLORS.backdrop
            end,
        },

        if props.showFile
            then create "TextLabel" {
                Name = "File",
                AnchorPoint = Vector2.new(1, 1),
                Position = px.udim2(1, -4, 1, -2),
                Size = px.offset(16, 18),
                BackgroundTransparency = 1,
                Text = function()
                    return string.sub(rules.cellName(props.cell()), 1, 1)
                end,
                FontFace = chessUi.FONT_BOLD,
                TextSize = px(16),
                TextColor3 = labelColor,
                TextXAlignment = Enum.TextXAlignment.Right,
            }
            else nil,

        if props.showRank
            then create "TextLabel" {
                Name = "Rank",
                Position = px.offset(4, 2),
                Size = px.offset(16, 18),
                BackgroundTransparency = 1,
                Text = function()
                    return tostring(rules.rankOf(props.cell()))
                end,
                FontFace = chessUi.FONT_BOLD,
                TextSize = px(16),
                TextColor3 = labelColor,
                TextXAlignment = Enum.TextXAlignment.Left,
            }
            else nil,

        -- quiet move: a dot in the middle
        show(function()
            return props.target() and not hasPiece()
        end, function()
            return create "Frame" {
                Name = "MoveDot",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(0.3, 0.3),
                BackgroundColor3 = COLORS.backdrop,
                BackgroundTransparency = 0.75,

                create "UICorner" {
                    CornerRadius = UDim.new(1, 0),
                },
            }
        end),

        -- capture: a ring around the piece
        show(function()
            return props.target() and hasPiece()
        end, function()
            return create "Frame" {
                Name = "CaptureRing",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(0.9, 0.9),
                BackgroundTransparency = 1,

                create "UICorner" {
                    CornerRadius = UDim.new(1, 0),
                },
                create "UIStroke" {
                    Thickness = px.scale(6),
                    Color = COLORS.backdrop,
                    Transparency = 0.6,
                },
            }
        end),

        MouseEnter = function()
            hovering(true)
        end,
        MouseLeave = function()
            hovering(false)
        end,
        Activated = function()
            props.onActivated()
        end,
    }
end

return ChessSquare
