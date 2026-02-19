<?php
// Game state machine definition
// Each state has a numeric ID. 1 = game start, 99 = game end.
// Declare constants for readability.

define('STATE_GAME_SETUP',  1);
define('STATE_PLAYER_TURN', 2);
define('STATE_PLAYER_REACT', 3);
define('STATE_NEXT_PLAYER', 10);
define('STATE_GAME_END',    99);

$machinestates = [

    // -------------------------------------------------------------------------
    // State 1: Game setup (automatic, runs once at game start)
    // -------------------------------------------------------------------------
    STATE_GAME_SETUP => [
        'name'              => 'gameSetup',
        'description'       => '',
        'type'              => 'manager',
        'action'            => 'stGameSetup',
        'transitions'       => ['' => STATE_PLAYER_TURN],
    ],

    // -------------------------------------------------------------------------
    // State 2: Active player takes their turn
    // -------------------------------------------------------------------------
    STATE_PLAYER_TURN => [
        'name'              => 'playerTurn',
        'description'       => clienttranslate('${actplayer} must play a card or pass'),
        'descriptionmyturn' => clienttranslate('${you} must play a card or pass'),
        'type'              => 'activeplayer',
        'args'              => 'argPlayerTurn',
        'possibleactions'   => ['actPlayCard', 'actPass'],
        'transitions'       => [
            'playCard'  => STATE_PLAYER_REACT,
            'pass'      => STATE_NEXT_PLAYER,
        ],
    ],

    // -------------------------------------------------------------------------
    // State 3: Other players may react
    // -------------------------------------------------------------------------
    STATE_PLAYER_REACT => [
        'name'              => 'playerReact',
        'description'       => clienttranslate('Other players may react'),
        'descriptionmyturn' => clienttranslate('${you} may play a reaction card'),
        'type'              => 'multipleactiveplayer',
        'args'              => 'argPlayerReact',
        'possibleactions'   => ['actReact', 'actPassReact'],
        'transitions'       => [
            'done' => STATE_NEXT_PLAYER,
        ],
    ],

    // -------------------------------------------------------------------------
    // State 10: Move to next player (automatic)
    // -------------------------------------------------------------------------
    STATE_NEXT_PLAYER => [
        'name'              => 'nextPlayer',
        'description'       => '',
        'type'              => 'game',
        'action'            => 'stNextPlayer',
        'transitions'       => [
            'nextTurn' => STATE_PLAYER_TURN,
            'endGame'  => STATE_GAME_END,
        ],
    ],

    // -------------------------------------------------------------------------
    // State 99: Game end (required, do not remove)
    // -------------------------------------------------------------------------
    STATE_GAME_END => [
        'name'        => 'gameEnd',
        'description' => clienttranslate('End of game'),
        'type'        => 'manager',
        'action'      => 'stGameEnd',
        'args'        => 'argGameEnd',
    ],
];
