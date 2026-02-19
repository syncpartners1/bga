<?php
// Static game data — cards, tokens, tiles, etc.
// This file is included by Game.php constructor.
// All variables defined here are accessible throughout game logic.
// Do NOT store static data in the database; put it here.

// Example: card definitions
$this->card_types = [
    1 => [
        'name'        => 'Warrior',
        'description' => 'Attacks adjacent pieces.',
        'value'       => 3,
        'color'       => 'red',
    ],
    2 => [
        'name'        => 'Archer',
        'description' => 'Attacks from range 2.',
        'value'       => 2,
        'color'       => 'blue',
    ],
    3 => [
        'name'        => 'Mage',
        'description' => 'Special ability: draw 2 cards.',
        'value'       => 4,
        'color'       => 'purple',
    ],
];

// Example: board tile definitions
$this->tile_types = [
    'forest'  => ['movement_cost' => 2, 'defense_bonus' => 1],
    'plains'  => ['movement_cost' => 1, 'defense_bonus' => 0],
    'mountain'=> ['movement_cost' => 3, 'defense_bonus' => 2],
];
