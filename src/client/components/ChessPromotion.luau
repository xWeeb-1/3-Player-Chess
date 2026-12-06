-- Picker shown over the board when a pawn reaches the last rank.
-- Clicking outside the picker cancels the move.
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local colors = require("@game/ReplicatedStorage/Shared/utils/colors")
local px = require("../utils/px")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create

local COLORS = chessUi.COLORS
local CHOICES: { types.ChessPieceKind } = { "queen", "rook", "bishop", "knight" }

type Props = {
    color: () -> types.ChessColor,
    onPick: (types.ChessPieceKind) -> (),
    onCancel: () -> (),
}

local function ChessPromotion(props: Props)
    local buttons = {}
    for index, kind in CHOICES do
        buttons[index] = create "TextButton" {
            Name = kind,
            LayoutOrder = index,
            Size = px.offset(96, 96),
            AutoButtonColor = true,
            BackgroundColor3 = COLORS.lightSquare,
            Text = chessUi.GLYPHS[kind],
            TextSize = px(72),
            TextColor3 = function()
                return chessUi.pieceColor(props.color())
            end,

            create "UICorner" {
                CornerRadius = px.udim(0, 10),
            },
            create "UIStroke" {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
                Thickness = px.scale(1.5),
                Color = function()
                    return chessUi.pieceOutline(props.color())
                end,
            },

            Activated = function()
                props.onPick(kind)
            end,
        }
    end

    return create "TextButton" {
        Name = "ChessPromotion",
        Size = UDim2.fromScale(1, 1),
        AutoButtonColor = false,
        BackgroundColor3 = COLORS.backdrop,
        BackgroundTransparency = 0.4,
        Text = "",

        Activated = function()
            props.onCancel()
        end,

        create "Frame" {
            Name = "Picker",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = px.offset(4 * 96 + 3 * 12 + 2 * 20, 96 + 60 + 2 * 20),
            BackgroundColor3 = colors.darken(COLORS.panel, 0.1),

            create "UICorner" {
                CornerRadius = px.udim(0, 14),
            },
            create "UIPadding" {
                PaddingTop = px.udim(0, 20),
                PaddingBottom = px.udim(0, 20),
                PaddingLeft = px.udim(0, 20),
                PaddingRight = px.udim(0, 20),
            },

            create "TextLabel" {
                Name = "Title",
                Size = px.udim2(1, 0, 0, 40),
                BackgroundTransparency = 1,
                Text = "Promote to",
                FontFace = chessUi.FONT_BOLD,
                TextSize = px(28),
                TextColor3 = COLORS.text,
            },

            create "Frame" {
                Name = "Choices",
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.fromScale(0, 1),
                Size = px.udim2(1, 0, 0, 96),
                BackgroundTransparency = 1,

                create "UIListLayout" {
                    FillDirection = Enum.FillDirection.Horizontal,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = px.udim(0, 12),
                },

                buttons,
            },
        },
    }
end

return ChessPromotion
