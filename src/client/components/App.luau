local ChessScreen = require("./ChessScreen")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local px = require("../utils/px")

local create = Vide.create

local function App()
    -- px scales UI to the screen: every offset Size/Position/TextSize goes through px
    px.usePx()

    -- non-UI behaviours that need App's scope are called here, e.g. CameraController()

    return create "ScreenGui" {
        Name = "App",
        IgnoreGuiInset = true,
        ResetOnSpawn = false,

        -- child components go here

        -- chess
        ChessScreen(),
    }
end

return App
