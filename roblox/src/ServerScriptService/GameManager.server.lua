-- GameManager.server.lua
-- Server-side game manager. Runs on the server only.
-- Handles: game state, turn management, scoring, RemoteEvents/Functions.
--
-- Roblox Luau scripting docs: https://create.roblox.com/docs/scripting/overview

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local RunService         = game:GetService("RunService")

-- Shared modules
local Modules    = ReplicatedStorage:WaitForChild("Modules")
local Constants  = require(Modules:WaitForChild("Constants"))
local GameModule = require(Modules:WaitForChild("GameModule"))

-- ============================================================================
-- RemoteEvent / RemoteFunction setup
-- ============================================================================
-- Create RemoteEvents folder in ReplicatedStorage if it doesn't exist
local remoteEventsFolder = ReplicatedStorage:FindFirstChild("RemoteEvents")
    or Instance.new("Folder", ReplicatedStorage)
remoteEventsFolder.Name = "RemoteEvents"

local remoteFunctionsFolder = ReplicatedStorage:FindFirstChild("RemoteFunctions")
    or Instance.new("Folder", ReplicatedStorage)
remoteFunctionsFolder.Name = "RemoteFunctions"

local function getOrCreateRemoteEvent(name: string): RemoteEvent
    local existing = remoteEventsFolder:FindFirstChild(name)
    if existing then return existing end
    local event = Instance.new("RemoteEvent")
    event.Name = name
    event.Parent = remoteEventsFolder
    return event
end

local function getOrCreateRemoteFunction(name: string): RemoteFunction
    local existing = remoteFunctionsFolder:FindFirstChild(name)
    if existing then return existing end
    local fn = Instance.new("RemoteFunction")
    fn.Name = name
    fn.Parent = remoteFunctionsFolder
    return fn
end

-- Create all remote events
local evtPlayCard        = getOrCreateRemoteEvent(Constants.REMOTE_EVENTS.PLAY_CARD)
local evtPassTurn        = getOrCreateRemoteEvent(Constants.REMOTE_EVENTS.PASS_TURN)
local evtGameStateUpdate = getOrCreateRemoteEvent(Constants.REMOTE_EVENTS.GAME_STATE_UPDATE)
local evtPlayerScored    = getOrCreateRemoteEvent(Constants.REMOTE_EVENTS.PLAYER_SCORED)
local evtGameEnded       = getOrCreateRemoteEvent(Constants.REMOTE_EVENTS.GAME_ENDED)

-- Create remote functions
local rfnGetHand      = getOrCreateRemoteFunction(Constants.REMOTE_FUNCTIONS.GET_HAND)
local rfnGetGameState = getOrCreateRemoteFunction(Constants.REMOTE_FUNCTIONS.GET_GAME_STATE)

-- ============================================================================
-- Game state
-- ============================================================================
local GameState = {
    status        = Constants.GAME_STATE.WAITING,
    deck          = {},
    round         = 0,
    currentPlayer = nil,  -- Player object
    playerOrder   = {},   -- ordered list of Player objects
    hands         = {},   -- {[player.UserId]: card[]}
    playedCards   = {},   -- {[player.UserId]: card[]}
    scores        = {},   -- {[player.UserId]: number}
    passedPlayers = {},   -- {[player.UserId]: boolean}
}

-- ============================================================================
-- Helpers
-- ============================================================================
local function broadcastGameState()
    for _, player in ipairs(Players:GetPlayers()) do
        evtGameStateUpdate:FireClient(player, {
            status        = GameState.status,
            round         = GameState.round,
            scores        = GameState.scores,
            currentPlayer = GameState.currentPlayer and GameState.currentPlayer.UserId or nil,
        })
    end
end

local function nextPlayer()
    if #GameState.playerOrder == 0 then return end

    local currentIndex = 1
    for i, p in ipairs(GameState.playerOrder) do
        if p == GameState.currentPlayer then
            currentIndex = i
            break
        end
    end

    local nextIndex = (currentIndex % #GameState.playerOrder) + 1
    GameState.currentPlayer = GameState.playerOrder[nextIndex]
end

local function checkRoundEnd(): boolean
    -- Round ends when all active players have passed
    for _, player in ipairs(GameState.playerOrder) do
        if not GameState.passedPlayers[player.UserId] then
            return false
        end
    end
    return true
end

local function endRound()
    -- Score the round
    for _, player in ipairs(GameState.playerOrder) do
        local uid = player.UserId
        local roundScore = GameModule.calculateScore(GameState.playedCards[uid] or {})
        GameState.scores[uid] = (GameState.scores[uid] or 0) + roundScore

        evtPlayerScored:FireAllClients({
            userId = uid,
            score  = GameState.scores[uid],
        })
    end

    -- Reset for next round or end game
    GameState.round = GameState.round + 1
    GameState.passedPlayers = {}
    GameState.playedCards = {}

    if GameState.round > Constants.MAX_ROUNDS then
        -- End game
        GameState.status = Constants.GAME_STATE.ENDED
        local winner = GameModule.getWinner(GameState.scores)
        evtGameEnded:FireAllClients({
            scores = GameState.scores,
            winner = winner,
        })
    else
        -- Deal new hands
        for _, player in ipairs(GameState.playerOrder) do
            GameState.hands[player.UserId] = GameModule.dealCards(GameState.deck, Constants.STARTING_HAND_SIZE)
        end
        broadcastGameState()
    end
end

-- ============================================================================
-- Game initialization
-- ============================================================================
local function startGame()
    print("GameManager: starting game")
    GameState.status      = Constants.GAME_STATE.PLAYING
    GameState.round       = 1
    GameState.deck        = GameModule.buildDeck(10)
    GameState.playerOrder = Players:GetPlayers()
    GameState.currentPlayer = GameState.playerOrder[1]

    for _, player in ipairs(GameState.playerOrder) do
        local uid = player.UserId
        GameState.hands[uid]       = GameModule.dealCards(GameState.deck, Constants.STARTING_HAND_SIZE)
        GameState.playedCards[uid] = {}
        GameState.scores[uid]      = 0
        GameState.passedPlayers[uid] = false
    end

    broadcastGameState()
end

-- ============================================================================
-- Remote event handlers
-- ============================================================================

-- Client fires when they play a card
evtPlayCard.OnServerEvent:Connect(function(player: Player, cardId: number)
    if GameState.status ~= Constants.GAME_STATE.PLAYING then return end
    if GameState.currentPlayer ~= player then
        warn("GameManager: player " .. player.Name .. " tried to play out of turn")
        return
    end

    local uid  = player.UserId
    local hand = GameState.hands[uid]
    if not hand then return end

    -- Find the card in hand
    local cardIndex = nil
    for i, card in ipairs(hand) do
        if card.id == cardId then
            cardIndex = i
            break
        end
    end

    if not cardIndex then
        warn("GameManager: card " .. tostring(cardId) .. " not in " .. player.Name .. "'s hand")
        return
    end

    -- Move card from hand to played cards
    local card = table.remove(hand, cardIndex)
    table.insert(GameState.playedCards[uid], card)

    print("GameManager: " .. player.Name .. " played card type=" .. card.type)
    broadcastGameState()
    nextPlayer()
end)

-- Client fires to pass their turn
evtPassTurn.OnServerEvent:Connect(function(player: Player)
    if GameState.status ~= Constants.GAME_STATE.PLAYING then return end
    if GameState.currentPlayer ~= player then return end

    GameState.passedPlayers[player.UserId] = true
    print("GameManager: " .. player.Name .. " passed")

    if checkRoundEnd() then
        endRound()
    else
        nextPlayer()
        broadcastGameState()
    end
end)

-- ============================================================================
-- Remote function handlers
-- ============================================================================

-- Client requests their hand
rfnGetHand.OnServerInvoke = function(player: Player): {}
    return GameState.hands[player.UserId] or {}
end

-- Client requests full game state
rfnGetGameState.OnServerInvoke = function(_player: Player): {}
    return {
        status        = GameState.status,
        round         = GameState.round,
        scores        = GameState.scores,
        currentPlayer = GameState.currentPlayer and GameState.currentPlayer.UserId or nil,
    }
end

-- ============================================================================
-- Player lifecycle
-- ============================================================================
Players.PlayerAdded:Connect(function(player: Player)
    print("GameManager: " .. player.Name .. " joined")
    if #Players:GetPlayers() >= Constants.MIN_PLAYERS
        and GameState.status == Constants.GAME_STATE.WAITING then
        startGame()
    end
end)

Players.PlayerRemoving:Connect(function(player: Player)
    print("GameManager: " .. player.Name .. " left")
    -- Remove from player order
    for i, p in ipairs(GameState.playerOrder) do
        if p == player then
            table.remove(GameState.playerOrder, i)
            break
        end
    end

    if GameState.currentPlayer == player then
        nextPlayer()
        broadcastGameState()
    end
end)

print("GameManager: server script loaded")
