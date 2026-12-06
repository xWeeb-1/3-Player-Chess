-- Shown when the player has no match: join the queue, or cancel while waiting.
local ChessButton = require("./ChessButton")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local px = require("../utils/px")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")

local create = Vide.create

local COLORS = chessUi.COLORS

type Props = {
    queued: () -> boolean,
}

local function ChessLobby(props: Props)
    return create "Frame" {
        Name = "ChessLobby",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = px.offset(600, 330),
        BackgroundColor3 = COLORS.panel,

        create "UICorner" {
            CornerRadius = px.udim(0, 16),
        },
        create "UIPadding" {
            PaddingTop = px.udim(0, 32),
            PaddingBottom = px.udim(0, 32),
            PaddingLeft = px.udim(0, 40),
            PaddingRight = px.udim(0, 40),
        },
        create "UIListLayout" {
            SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = px.udim(0, 16),
        },

        create "TextLabel" {
            Name = "Title",
            LayoutOrder = 1,
            Size = px.udim2(1, 0, 0, 48),
            BackgroundTransparency = 1,
            Text = "Three Player Chess",
            FontFace = chessUi.FONT_BOLD,
            TextSize = px(40),
            TextColor3 = COLORS.text,
        },

        create "TextLabel" {
            Name = "Info",
            LayoutOrder = 2,
            Size = px.udim2(1, 0, 0, 100),
            BackgroundTransparency = 1,
            Text = function()
                return if props.queued()
                    then "Looking for players. The match starts when three are queued."
                    else "Three players share one board and take turns. Colours alternate, so you play both white and black. Whoever delivers checkmate wins."
            end,
            TextWrapped = true,
            FontFace = chessUi.FONT,
            TextSize = px(24),
            TextColor3 = COLORS.textMuted,
        },

        ChessButton {
            layoutOrder = 3,
            size = px.offset(260, 60),
            primary = true,
            text = function()
                return if props.queued() then "Cancel" else "Find match"
            end,
            onActivated = function()
                if props.queued() then
                    remotes.leaveChessQueue:FireServer()
                else
                    remotes.joinChessQueue:FireServer()
                end
            end,
        },
    }
end

return ChessLobby
