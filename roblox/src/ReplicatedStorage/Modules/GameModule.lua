-- GameModule.lua
-- Shared game logic module (accessible from both server and client).
-- Require: local GameModule = require(ReplicatedStorage.Modules.GameModule)

local Constants = require(script.Parent.Constants)

local GameModule = {}

-- ============================================================================
-- Card utilities
-- ============================================================================

--- Create a new card instance.
--- @param cardType string  One of Constants.CARD_TYPES
--- @param id       number  Unique card ID
--- @return table
function GameModule.createCard(cardType: string, id: number): {type: string, id: number, value: number}
    local values = {
        [Constants.CARD_TYPES.WARRIOR] = 3,
        [Constants.CARD_TYPES.ARCHER]  = 2,
        [Constants.CARD_TYPES.MAGE]    = 4,
    }
    return {
        type  = cardType,
        id    = id,
        value = values[cardType] or 1,
    }
end

--- Build a shuffled deck of cards.
--- @param count number  Number of each card type to include
--- @return table[]
function GameModule.buildDeck(count: number): {{type: string, id: number, value: number}}
    local deck = {}
    local id = 1

    for _, cardType in ipairs({
        Constants.CARD_TYPES.WARRIOR,
        Constants.CARD_TYPES.ARCHER,
        Constants.CARD_TYPES.MAGE,
    }) do
        for _ = 1, count do
            table.insert(deck, GameModule.createCard(cardType, id))
            id = id + 1
        end
    end

    -- Fisher-Yates shuffle
    for i = #deck, 2, -1 do
        local j = math.random(1, i)
        deck[i], deck[j] = deck[j], deck[i]
    end

    return deck
end

--- Deal cards from the deck to a hand.
--- @param deck  table[]  Source deck (mutated)
--- @param count number   Number of cards to deal
--- @return table[]       Dealt cards
function GameModule.dealCards(deck: {{}}, count: number): {{}}
    local hand = {}
    for i = 1, math.min(count, #deck) do
        table.insert(hand, table.remove(deck, 1))
    end
    return hand
end

-- ============================================================================
-- Score utilities
-- ============================================================================

--- Calculate a player's score from their played cards.
--- @param playedCards table[]
--- @return number
function GameModule.calculateScore(playedCards: {{value: number}}): number
    local score = 0
    for _, card in ipairs(playedCards) do
        score = score + (card.value or 0)
    end
    return score
end

--- Determine the winner from a scores table {playerId -> score}.
--- @param scores table  {[playerId]: number}
--- @return string|number  The winning player's ID (or nil on tie)
function GameModule.getWinner(scores: {[string]: number}): (string|number|nil)
    local highScore = -1
    local winner = nil

    for playerId, score in pairs(scores) do
        if score > highScore then
            highScore = score
            winner = playerId
        elseif score == highScore then
            winner = nil -- tie
        end
    end

    return winner
end

return GameModule
