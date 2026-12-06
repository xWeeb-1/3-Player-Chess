-- src/client/components/Inputs.luau
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local VideCharm = require("@game/ReplicatedStorage/Packages/VideCharm")
local appStore = require("../stores/appStore")
local inputStore = require("../stores/inputStore")
local objects = require("@game/ReplicatedStorage/Shared/utils/objects")

local create = Vide.create
local useSignalState = VideCharm.useSignalState

type InputProps = {
    key: Enum.KeyCode?,
    button: (() -> GuiButton)?,
    directional: { up: Enum.KeyCode?, down: Enum.KeyCode? }?,
}

type InputActionProps = { name: string, enabled: () -> boolean, inputs: { InputProps } }
type BoolInputActionProps = InputActionProps & { action: (boolean) -> any }
type Direction1DInputActionProps = InputActionProps & { action: (number) -> any }

local function mapInputs(inputs: { InputProps })
    return objects.map(inputs, function(input: InputProps)
        return create "InputBinding" {
            Name = if input.key
                then input.key.Name
                else if input.directional then "Directional" else "UIButton",
            KeyCode = input.key,
            UIButton = input.button,
            Up = input.directional and input.directional.up,
            Down = input.directional and input.directional.down,
        }
    end)
end

local function BoolInputAction(props: BoolInputActionProps)
    return create "InputAction" {
        StateChanged = props.action,
        Name = props.name,
        Type = Enum.InputActionType.Bool,
        Enabled = props.enabled,
        mapInputs(props.inputs),
    }
end

local function Direction1DInputAction(props: Direction1DInputActionProps)
    return create "InputAction" {
        StateChanged = props.action,
        Name = props.name,
        Type = Enum.InputActionType.Direction1D,
        Enabled = props.enabled,
        mapInputs(props.inputs),
    }
end

local function Inputs()
    -- Charm getter -> Vide source, so `enabled` re-evaluates when it changes
    local isCatching = useSignalState(appStore.isCatching)

    return create "InputContext" {
        Name = "GameplayContext",

        BoolInputAction {
            name = "Sprint",
            enabled = function()
                return not isCatching()
            end,
            action = function(input)
                inputStore.sprint(input)
                return
            end,
            inputs = {
                -- Keyboard
                { key = Enum.KeyCode.LeftShift },
                -- Gamepad
                { key = Enum.KeyCode.ButtonL3 },
            },
        },

        Direction1DInputAction {
            name = "Throttle",
            enabled = function()
                return true
            end,
            action = function(input)
                inputStore.throttle(input)
                return
            end,
            inputs = {
                -- Keyboard (Direction1D accepts only up/down)
                { directional = { up = Enum.KeyCode.W, down = Enum.KeyCode.S } },
                -- Gamepad
                { directional = { up = Enum.KeyCode.ButtonR2, down = Enum.KeyCode.ButtonL2 } },
            },
        },
    }
end

return Inputs
