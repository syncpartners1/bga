-- Constants.lua
-- Shared constants accessible by both server and client.
-- Require this module with: local Constants = require(ReplicatedStorage.Modules.Constants)

local Constants = {}

-- Game configuration
Constants.MAX_PLAYERS       = 4
Constants.MIN_PLAYERS       = 2
Constants.STARTING_HAND_SIZE = 5
Constants.MAX_ROUNDS        = 10

-- Remote event / function names (keep in sync with GameManager)
Constants.REMOTE_EVENTS = {
    PLAY_CARD       = "PlayCard",
    PASS_TURN       = "PassTurn",
    GAME_STATE_UPDATE = "GameStateUpdate",
    PLAYER_SCORED   = "PlayerScored",
    GAME_ENDED      = "GameEnded",
}

Constants.REMOTE_FUNCTIONS = {
    GET_HAND        = "GetHand",
    GET_GAME_STATE  = "GetGameState",
}

-- Card types
Constants.CARD_TYPES = {
    WARRIOR = "warrior",
    ARCHER  = "archer",
    MAGE    = "mage",
}

-- Game states
Constants.GAME_STATE = {
    WAITING   = "waiting",
    PLAYING   = "playing",
    ENDED     = "ended",
}

return Constants
