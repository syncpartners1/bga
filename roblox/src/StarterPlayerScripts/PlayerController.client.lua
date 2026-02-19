-- PlayerController.client.lua
-- Client-side player controller. Runs on each player's machine.
-- Handles: UI input, game state display, server event responses.
--
-- Roblox LocalScript docs: https://create.roblox.com/docs/scripting/scripts#local-scripts

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

-- Shared modules
local Modules    = ReplicatedStorage:WaitForChild("Modules")
local Constants  = require(Modules:WaitForChild("Constants"))

-- RemoteEvents
local remoteEventsFolder    = ReplicatedStorage:WaitForChild("RemoteEvents")
local remoteFunctionsFolder = ReplicatedStorage:WaitForChild("RemoteFunctions")

local evtPlayCard           = remoteEventsFolder:WaitForChild(Constants.REMOTE_EVENTS.PLAY_CARD)
local evtPassTurn           = remoteEventsFolder:WaitForChild(Constants.REMOTE_EVENTS.PASS_TURN)
local evtGameStateUpdate    = remoteEventsFolder:WaitForChild(Constants.REMOTE_EVENTS.GAME_STATE_UPDATE)
local evtPlayerScored       = remoteEventsFolder:WaitForChild(Constants.REMOTE_EVENTS.PLAYER_SCORED)
local evtGameEnded          = remoteEventsFolder:WaitForChild(Constants.REMOTE_EVENTS.GAME_ENDED)

local rfnGetHand            = remoteFunctionsFolder:WaitForChild(Constants.REMOTE_FUNCTIONS.GET_HAND)
local rfnGetGameState       = remoteFunctionsFolder:WaitForChild(Constants.REMOTE_FUNCTIONS.GET_GAME_STATE)

-- ============================================================================
-- Local state
-- ============================================================================
local LocalState = {
    hand         = {},
    gameState    = nil,
    isMyTurn     = false,
    selectedCard = nil,
}

-- ============================================================================
-- UI helpers
-- ============================================================================

-- A minimal in-game HUD (ScreenGui)
local function createHUD(): ScreenGui
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "GameHUD"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = PlayerGui

    -- Status label
    local statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "StatusLabel"
    statusLabel.Size = UDim2.new(1, 0, 0, 40)
    statusLabel.Position = UDim2.new(0, 0, 0, 0)
    statusLabel.BackgroundTransparency = 0.5
    statusLabel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    statusLabel.TextScaled = true
    statusLabel.Text = "Waiting for game..."
    statusLabel.Parent = screenGui

    -- Hand area (bottom of screen)
    local handFrame = Instance.new("Frame")
    handFrame.Name = "HandFrame"
    handFrame.Size = UDim2.new(1, 0, 0, 120)
    handFrame.Position = UDim2.new(0, 0, 1, -130)
    handFrame.BackgroundTransparency = 0.3
    handFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 60)
    handFrame.Parent = screenGui

    -- Pass button
    local passBtn = Instance.new("TextButton")
    passBtn.Name = "PassButton"
    passBtn.Size = UDim2.new(0, 100, 0, 40)
    passBtn.Position = UDim2.new(1, -110, 1, -50)
    passBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    passBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    passBtn.Text = "Pass Turn"
    passBtn.Visible = false
    passBtn.Parent = screenGui

    return screenGui
end

local hud = createHUD()

local function getStatusLabel(): TextLabel
    return hud:FindFirstChild("StatusLabel") :: TextLabel
end

local function getHandFrame(): Frame
    return hud:FindFirstChild("HandFrame") :: Frame
end

local function getPassButton(): TextButton
    return hud:FindFirstChild("PassButton") :: TextButton
end

-- ============================================================================
-- Hand rendering
-- ============================================================================

local function renderHand(hand: {{}})
    local handFrame = getHandFrame()

    -- Clear existing card buttons
    for _, child in ipairs(handFrame:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    local cardWidth  = 80
    local cardHeight = 100
    local padding    = 10
    local startX     = padding

    for i, card in ipairs(hand) do
        local btn = Instance.new("TextButton")
        btn.Name = "Card_" .. card.id
        btn.Size = UDim2.new(0, cardWidth, 0, cardHeight)
        btn.Position = UDim2.new(0, startX + (i - 1) * (cardWidth + padding), 0, 10)
        btn.BackgroundColor3 = Color3.fromRGB(200, 200, 50)
        btn.TextColor3 = Color3.fromRGB(0, 0, 0)
        btn.Text = card.type .. "\n(" .. card.value .. ")"
        btn.TextScaled = true
        btn.Parent = handFrame

        -- Highlight selected card
        local cardRef = card
        btn.MouseButton1Click:Connect(function()
            if not LocalState.isMyTurn then return end

            -- Deselect previous
            if LocalState.selectedCard then
                local prevBtn = handFrame:FindFirstChild("Card_" .. LocalState.selectedCard.id)
                if prevBtn then
                    (prevBtn :: TextButton).BackgroundColor3 = Color3.fromRGB(200, 200, 50)
                end
            end

            -- Select this card
            LocalState.selectedCard = cardRef
            btn.BackgroundColor3 = Color3.fromRGB(100, 230, 100)

            -- Send play action to server
            evtPlayCard:FireServer(cardRef.id)
        end)

        startX = startX + 0 -- already handled by i-1 offset above
    end
end

local function updateHUD(state: {})
    if not state then return end

    local isMyTurn = state.currentPlayer == LocalPlayer.UserId
    LocalState.isMyTurn = isMyTurn

    local statusText = "Round " .. tostring(state.round or 0)
    if state.status == Constants.GAME_STATE.WAITING then
        statusText = "Waiting for players..."
    elseif state.status == Constants.GAME_STATE.ENDED then
        statusText = "Game Over!"
    elseif isMyTurn then
        statusText = statusText .. " — YOUR TURN"
    else
        statusText = statusText .. " — Waiting..."
    end

    getStatusLabel().Text = statusText
    getPassButton().Visible = isMyTurn
end

-- ============================================================================
-- Server event handlers
-- ============================================================================

evtGameStateUpdate.OnClientEvent:Connect(function(state: {})
    print("PlayerController: game state update", state.status)
    LocalState.gameState = state
    updateHUD(state)

    -- Refresh hand on state update
    local hand = rfnGetHand:InvokeServer()
    LocalState.hand = hand
    renderHand(hand)
end)

evtPlayerScored.OnClientEvent:Connect(function(data: {userId: number, score: number})
    print("PlayerController: player " .. data.userId .. " scored " .. data.score)
    -- TODO: show score popup
end)

evtGameEnded.OnClientEvent:Connect(function(data: {scores: {}, winner: number|string|nil})
    print("PlayerController: game ended")
    local winnerText = data.winner
        and ("Winner: Player " .. tostring(data.winner))
        or  "It's a tie!"
    getStatusLabel().Text = "GAME OVER — " .. winnerText
    getPassButton().Visible = false
end)

-- ============================================================================
-- Pass button
-- ============================================================================

getPassButton().MouseButton1Click:Connect(function()
    if not LocalState.isMyTurn then return end
    evtPassTurn:FireServer()
end)

-- ============================================================================
-- Init
-- ============================================================================

-- Fetch initial game state
local ok, result = pcall(function()
    return rfnGetGameState:InvokeServer()
end)
if ok and result then
    LocalState.gameState = result
    updateHUD(result)
end

local ok2, hand = pcall(function()
    return rfnGetHand:InvokeServer()
end)
if ok2 and hand then
    LocalState.hand = hand
    renderHand(hand)
end

print("PlayerController: client script loaded for " .. LocalPlayer.Name)
