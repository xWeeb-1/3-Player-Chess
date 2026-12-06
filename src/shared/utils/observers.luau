local Players = game:GetService("Players")
type Cleanup = () -> ()

export type Observer<Key> = {
    add: <Args...>(instance: Key, factory: (Args...) -> Cleanup?, Args...) -> (),
    remove: (instance: Key) -> (),
    clear: () -> (),
}

local function noop() end

local function createObserver<Key>(setup: (Observer<Key>) -> Cleanup): Cleanup
    local cleanups: { [Key]: Cleanup } = {}

    local function remove(key: Key)
        local cleanup = cleanups[key]
        if cleanup then
            cleanups[key] = nil
            cleanup()
        end
    end

    local function add<Args...>(key: Key, factory: (Args...) -> Cleanup?, ...: Args...)
        remove(key)
        cleanups[key] = factory(...) or noop
    end

    local function clear()
        for key, cleanup in cleanups do
            cleanup()
            cleanups[key] = nil
        end
    end

    local stop = setup({
        add = add,
        remove = remove,
        clear = clear,
    })

    return function()
        stop()
        clear()
    end
end

local function observePlayers(callback: (Player) -> Cleanup?): Cleanup
    return createObserver(function(observer: Observer<Player>)
        local playerAdded = Players.PlayerAdded:Connect(function(player)
            observer.add(player, callback, player)
        end)

        local playerRemoving = Players.PlayerRemoving:Connect(function(player)
            observer.remove(player)
        end)

        for _, player in Players:GetPlayers() do
            observer.add(player, callback, player)
        end

        return function()
            playerAdded:Disconnect()
            playerRemoving:Disconnect()
        end
    end)
end

local function observeCharacter(player: Player, callback: (Model) -> Cleanup?): Cleanup
    return createObserver(function(observer: Observer<"character">)
        local characterAdded = player.CharacterAdded:Connect(function(character)
            observer.add("character", callback, character)
        end)

        local characterRemoved = player.CharacterRemoving:Connect(function(_character)
            observer.remove("character")
        end)

        if player.Character then
            observer.add("character", callback, player.Character)
        end

        return function()
            characterAdded:Disconnect()
            characterRemoved:Disconnect()
        end
    end)
end

return {
    createObserver = createObserver,
    observeCharacter = observeCharacter,
    observePlayers = observePlayers,
}
