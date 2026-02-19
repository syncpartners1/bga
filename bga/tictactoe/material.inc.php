<?php
// Static game data for Tic-Tac-Toe.
// Included by Game.php constructor.

// Winning combinations: sets of 3 cell_ids that form a line
$this->winning_lines = [
    [0, 1, 2], // top row
    [3, 4, 5], // middle row
    [6, 7, 8], // bottom row
    [0, 3, 6], // left column
    [1, 4, 7], // centre column
    [2, 5, 8], // right column
    [0, 4, 8], // diagonal
    [2, 4, 6], // anti-diagonal
];
