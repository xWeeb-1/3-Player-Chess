local function luminance(color: Color3): number
    return 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
end

local function lighten(color: Color3, amount: number): Color3
    return color:Lerp(Color3.new(1, 1, 1), amount)
end

local function darken(color: Color3, amount: number): Color3
    return color:Lerp(Color3.new(0, 0, 0), amount)
end

local function contrastShift(color: Color3, amount: number): Color3
    if luminance(color) > 0.5 then
        return darken(color, amount)
    else
        return lighten(color, amount)
    end
end

return {
    luminance = luminance,
    lighten = lighten,
    darken = darken,
    contrastShift = contrastShift,
}
