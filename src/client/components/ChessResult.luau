-- Covers the board when the match ends: the winner or why it was a draw, and a
-- button to queue again (joining the queue also leaves the finished match).
local ChessButton = require("./ChessButton")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local px = require("../utils/px")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local derive = Vide.derive

local COLORS = chessUi.COLORS

type Props = {
    view: () -> types.ChessMatchView,
}

local function ChessResult(props: Props)
    local title = derive(function()
        return (chessUi.describeResult(props.view()))
    end)
    local detail = derive(function()
        local _, text = chessUi.describeResult(props.view())
        return text
    end)

    return create "Frame" {
        Name = "ChessResult",
        Size = UDim2.fromScale(1, 1),
        Active = true, -- keeps clicks off the board underneath
        BackgroundColor3 = COLORS.backdrop,
        BackgroundTransparency = 0.35,

        create "Frame" {
            Name = "Card",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = px.offset(480, 260),
            BackgroundColor3 = COLORS.panel,

            create "UICorner" {
                CornerRadius = px.udim(0, 16),
            },
            create "UIPadding" {
                PaddingTop = px.udim(0, 28),
                PaddingBottom = px.udim(0, 28),
                PaddingLeft = px.udim(0, 28),
                PaddingRight = px.udim(0, 28),
            },
            create "UIListLayout" {
                SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = px.udim(0, 12),
            },

            create "TextLabel" {
                Name = "Title",
                LayoutOrder = 1,
                Size = px.udim2(1, 0, 0, 52),
                BackgroundTransparency = 1,
                Text = title,
                TextTruncate = Enum.TextTruncate.AtEnd,
                FontFace = chessUi.FONT_BOLD,
                TextSize = px(44),
                TextColor3 = COLORS.accent,
            },

            create "TextLabel" {
                Name = "Detail",
                LayoutOrder = 2,
                Size = px.udim2(1, 0, 0, 56),
                BackgroundTransparency = 1,
                Text = detail,
                TextWrapped = true,
                FontFace = chessUi.FONT,
                TextSize = px(24),
                TextColor3 = COLORS.textMuted,
            },

            ChessButton {
                layoutOrder = 3,
                size = px.offset(240, 56),
                primary = true,
                text = "Play again",
                onActivated = function()
                    remotes.joinChessQueue:FireServer({}) -- first free seat
                end,
            },
        },
    }
end

return ChessResult
