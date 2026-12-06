local Vide = require("@game/ReplicatedStorage/Packages/Vide")

local source = Vide.source
local derive = Vide.derive
local effect = Vide.effect
local cleanup = Vide.cleanup

local BASE_RESOLUTION = Vector2.new(1920, 1080)
local DOMINANT_AXIS = 0.5
local SCALE_POINTS = { 0.5, 0.75, 1, 1.25, 1.5, 1.75, 2, 3 }

local currentScale = source(1)

local function modifyScale(scale: number): number
    scale ^= 0.5

    for _, point in SCALE_POINTS do
        if scale < point then
            return point
        end
    end

    return SCALE_POINTS[#SCALE_POINTS]
end

local function usePx()
    local viewportSize = source(Vector2.zero)

    local getConstrainedViewportSize = derive(function()
        local viewport = viewportSize()
        local constrainedAspectRatio = math.min(viewport.X / viewport.Y, 16 / 9)

        return Vector2.new(viewport.Y * constrainedAspectRatio, viewport.Y)
    end)

    effect(function()
        local viewport = getConstrainedViewportSize()
        local scaleX = math.log(viewport.X / BASE_RESOLUTION.X, 2)
        local scaleY = math.log(viewport.Y / BASE_RESOLUTION.Y, 2)

        currentScale(modifyScale(2 ^ math.lerp(scaleX, scaleY, DOMINANT_AXIS)))

        cleanup(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            viewportSize(workspace.CurrentCamera.ViewportSize)
        end))

        viewportSize(workspace.CurrentCamera.ViewportSize)
    end)
end

local function setScale(scale: number)
    currentScale(scale)
end

local function px(x: number): () -> number
    return function()
        return math.round(x * currentScale())
    end
end

local function raw(scaled: number): number
    return math.round(scaled / currentScale())
end

local function scale(x: number): () -> number
    return function()
        return x * currentScale()
    end
end

local function offset(x: number, y: number): () -> UDim2
    return function()
        return UDim2.fromOffset(px(x)(), px(y)())
    end
end

local function udim2(xScale: number, xOffset: number, yScale: number, yOffset: number): () -> UDim2
    return function()
        return UDim2.new(xScale, px(xOffset)(), yScale, px(yOffset)())
    end
end

local function udim(udimScale: number, udimOffset: number): () -> UDim
    return function()
        return UDim.new(udimScale, px(udimOffset)())
    end
end

return setmetatable({
    usePx = usePx,
    setScale = setScale,
    raw = raw,
    scale = scale,
    offset = offset,
    udim2 = udim2,
    udim = udim,
}, {
    __call = function(_, value: number): () -> number
        return px(value)
    end,
})
