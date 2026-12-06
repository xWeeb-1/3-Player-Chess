-- The ONE client entry point.
local Players = game:GetService("Players")

local App = require("../components/App")
local CharmSync = require("@game/ReplicatedStorage/Packages/CharmSync")
local Inputs = require("../components/Inputs")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local appStore = require("../stores/appStore")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")

local mount = Vide.mount

-- Server state sync. Order matters: register setters, then listen, then ask for state.
CharmSync.client.addSignals(appStore.syncSetters)
remotes.patch.OnClientEvent:Connect(function(payloads)
    CharmSync.client.patch(payloads)
end)
remotes.ready:FireServer()

-- New UI goes inside App rather than being mounted separately.
mount(App, Players.LocalPlayer.PlayerGui)
mount(Inputs, Players.LocalPlayer)
