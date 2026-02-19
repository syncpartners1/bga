<?php
// Tic-Tac-Toe state machine

define('STATE_GAME_SETUP',   1);
define('STATE_PLAYER_TURN',  2);
define('STATE_NEXT_PLAYER',  10);
define('STATE_GAME_END',     99);

$machinestates = [

    // -------------------------------------------------------------------------
    // State 1: Setup (automatic)
    // -------------------------------------------------------------------------
    STATE_GAME_SETUP => [
        'name'        => 'gameSetup',
        'description' => '',
        'type'        => 'manager',
        'action'      => 'stGameSetup',
        'transitions' => ['' => STATE_PLAYER_TURN],
    ],

    // -------------------------------------------------------------------------
    // State 2: Active player places their mark
    // -------------------------------------------------------------------------
    STATE_PLAYER_TURN => [
        'name'              => 'playerTurn',
        'description'       => clienttranslate('${actplayer} must place their mark'),
        'descriptionmyturn' => clienttranslate('${you} must click an empty cell'),
        'type'              => 'activeplayer',
        'args'              => 'argPlayerTurn',
        'possibleactions'   => ['actPlaceMark'],
        'transitions'       => [
            'next'    => STATE_NEXT_PLAYER,
            'endGame' => STATE_GAME_END,
        ],
    ],

    // -------------------------------------------------------------------------
    // State 10: Advance to next player or end game (automatic)
    // -------------------------------------------------------------------------
    STATE_NEXT_PLAYER => [
        'name'        => 'nextPlayer',
        'description' => '',
        'type'        => 'game',
        'action'      => 'stNextPlayer',
        'transitions' => [
            'nextTurn' => STATE_PLAYER_TURN,
            'endGame'  => STATE_GAME_END,
        ],
    ],

    // -------------------------------------------------------------------------
    // State 99: Game end (required)
    // -------------------------------------------------------------------------
    STATE_GAME_END => [
        'name'        => 'gameEnd',
        'description' => clienttranslate('End of game'),
        'type'        => 'manager',
        'action'      => 'stGameEnd',
        'args'        => 'argGameEnd',
    ],
];
