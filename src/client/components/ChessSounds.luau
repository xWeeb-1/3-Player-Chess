-- Match sounds: move, capture, check and game over, from shared/assets/sounds.luau.
-- One sound per change: game over beats check, check beats capture, capture beats a plain move.
-- A sound with no id registered yet is skipped. Joining mid-match plays nothing.
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local rules = require("@game/ReplicatedStorage/Shared/chess/rules")
local sounds = require("@game/ReplicatedStorage/Shared/assets/sounds")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local effect = Vide.effect
local untrack = Vide.untrack

local KEYS = { "chessMove", "chessCapture", "chessCheck", "chessGameOver" }

type Props = {
    view: () -> types.ChessMatchView,
    position: () -> types.ChessPosition,
}

local function countPieces(position: types.ChessPosition): number
    local count = 0
    for _ in position.board do
        count += 1
    end
    return count
end

local function ChessSounds(props: Props)
    local instances: { [string]: Sound } = {}
    for _, key in KEYS do
        local sound = sounds[key]
        if sound then
            instances[key] = create "Sound" {
                Name = key,
                SoundId = sound.asset,
                Volume = sound.volume,
            } :: Sound
        end
    end

    local function play(key: string)
        local sound = instances[key]
        if sound then
            sound:Play()
        end
    end

    local seenPly: number? = nil
    local seenPieces = 0
    local seenOver = false
    -- tracks the position, which is rebuilt on every match update; the view is read untracked
    effect(function()
        local position = props.position()
        untrack(function()
            local view = props.view()
            local pieces = countPieces(position)
            local over = view.result ~= nil
            local moved = seenPly ~= nil and view.ply > seenPly

            if seenPly ~= nil then
                if over and not seenOver then
                    play("chessGameOver")
                elseif moved and rules.isInCheck(position, position.turn) then
                    play("chessCheck")
                elseif moved and pieces < seenPieces then
                    play("chessCapture")
                elseif moved then
                    play("chessMove")
                end
            end

            seenPly = view.ply
            seenPieces = pieces
            seenOver = over
        end)
    end)

    local children = {}
    for _, instance in instances do
        table.insert(children, instance)
    end

    return create "Folder" {
        Name = "ChessSounds",
        children,
    }
end

return ChessSounds
