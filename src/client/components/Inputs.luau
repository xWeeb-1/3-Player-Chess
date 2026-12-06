-- All player input, declared as one InputContext through Vide.
-- Actions write to inputStore (or appStore-gated systems); nothing else listens to devices.
-- One typed helper per Enum.InputActionType: add a new one (e.g. Direction3D) by copying a
-- helper, changing Type and the action value type. Unused helpers keep a `_` prefix.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local inputStore = require("../stores/inputStore")
local objects = require("@game/ReplicatedStorage/Shared/utils/objects")

local create = Vide.create

type InputProps = {
    key: Enum.KeyCode?,
    button: (() -> GuiButton)?,
    directional: {
        up: Enum.KeyCode?,
        down: Enum.KeyCode?,
        left: Enum.KeyCode?,
        right: Enum.KeyCode?,
    }?,
}

type InputActionProps = {
    name: string,
    enabled: () -> boolean,
    inputs: { InputProps },
}

type BoolInputActionProps = InputActionProps & {
    action: (boolean) -> any,
}

type Direction1DInputActionProps = InputActionProps & {
    action: (number) -> any,
}

type Direction2DInputActionProps = InputActionProps & {
    action: (Vector2) -> any,
}

local function mapInputs(inputs: { InputProps })
    return objects.map(inputs, function(input: InputProps)
        return create("InputBinding")({
            Name = if input.key
                then input.key.Name
                else if input.directional then "Directional" else "UIButton",
            KeyCode = input.key,
            UIButton = input.button,

            Up = input.directional and input.directional.up,
            Left = input.directional and input.directional.left,
            Right = input.directional and input.directional.right,
            Down = input.directional and input.directional.down,
        })
    end)
end

local function _BoolInputAction(props: BoolInputActionProps)
    return create("InputAction")({
        StateChanged = props.action,
        Name = props.name,
        Type = Enum.InputActionType.Bool,
        Enabled = props.enabled,

        mapInputs(props.inputs),
    })
end

local function _Direction2DInputAction(props: Direction2DInputActionProps)
    return create("InputAction")({
        StateChanged = props.action,
        Name = props.name,
        Type = Enum.InputActionType.Direction2D,
        Enabled = props.enabled,

        mapInputs(props.inputs),
    })
end

local function ViewportPositionInputAction(props: Direction2DInputActionProps)
    return create("InputAction")({
        StateChanged = props.action,
        Name = props.name,
        Type = Enum.InputActionType.ViewportPosition,
        Enabled = props.enabled,

        mapInputs(props.inputs),
    })
end

local function _Direction1DInputAction(props: Direction1DInputActionProps)
    return create("InputAction")({
        StateChanged = props.action,
        Name = props.name,
        Type = Enum.InputActionType.Direction1D,
        Enabled = props.enabled,

        mapInputs(props.inputs),
    })
end

local function Inputs()
    -- Gate actions on game state by bridging Charm getters into Vide first:
    --   local isPlaying = VideCharm.useSignalState(appStore.isPlaying)
    --   enabled = function() return isPlaying() end

    return create("InputContext")({
        Name = "GameplayContext",

        ViewportPositionInputAction({
            name = "MousePos",
            enabled = function()
                return true
            end,
            action = function(input)
                inputStore.mousePos(input)
                return
            end,
            inputs = {
                { key = Enum.KeyCode.MousePosition },
            },
        }),

        -- _BoolInputAction({
        --     name = "Sprint",
        --     enabled = function() return true end,
        --     action = function(input) inputStore.sprint(input) end,
        --     inputs = {
        --         -- Keyboard
        --         { key = Enum.KeyCode.LeftShift },
        --         -- Gamepad
        --         { key = Enum.KeyCode.ButtonL3 },
        --     },
        -- }),
    })
end

return Inputs
