<?php
/**
 * Game.php — Tic-Tac-Toe server-side logic
 *
 * Rules:
 *   Two players alternate placing X (player 1) and O (player 2) on a 3×3 grid.
 *   First to get three in a row (row, column, or diagonal) wins.
 *   If all 9 cells are filled with no winner, the game is a draw.
 *
 * Docs: https://en.doc.boardgamearena.com/Main_game_logic:_yourgamename.game.php
 */

declare(strict_types=1);

require_once(APP_GAMEMODULE_PATH . 'module/table/table.game.php');

class tictactoe extends Table
{
    public function __construct()
    {
        parent::__construct();
        include('material.inc.php');
        $this->initGameStateLabels([]);
    }

    protected function getGameName(): string
    {
        return 'tictactoe';
    }

    // =========================================================================
    // Setup
    // =========================================================================

    protected function setupNewGame($players, $options = []): void
    {
        // Insert 9 empty cells
        $rows = [];
        for ($i = 0; $i < 9; $i++) {
            $rows[] = "($i, NULL)";
        }
        $this->DbQuery('INSERT INTO cell (cell_id, player_id) VALUES ' . implode(',', $rows));

        // Initialise scores to 0
        foreach (array_keys($players) as $playerId) {
            $pid = (int)$playerId;
            $this->DbQuery("UPDATE player SET player_score = 0 WHERE player_id = $pid");
        }

        // Randomly pick who goes first
        $this->activeNextPlayer();
    }

    protected function getAllDatas(): array
    {
        $result = [];

        $result['players'] = $this->getCollectionFromDB(
            'SELECT player_id, player_score, player_name, player_color FROM player'
        );

        // Board state: cell_id => player_id (or null)
        $cells = $this->getObjectListFromDB('SELECT cell_id, player_id FROM cell ORDER BY cell_id');
        $board = [];
        foreach ($cells as $cell) {
            $board[(int)$cell['cell_id']] = $cell['player_id'];
        }
        $result['board'] = $board;

        // Which symbol does the current player use? (first player = X, second = O)
        $result['player_symbols'] = $this->getPlayerSymbols();

        return $result;
    }

    public function getGameProgression(): int
    {
        $filled = (int)$this->getUniqueValueFromDB(
            'SELECT COUNT(*) FROM cell WHERE player_id IS NOT NULL'
        );
        return (int)round($filled / 9 * 100);
    }

    // =========================================================================
    // Helpers
    // =========================================================================

    /**
     * Returns ['player_id' => 'X'|'O'] for both players.
     * The player who acts in state 1 (first to move) is always X.
     */
    private function getPlayerSymbols(): array
    {
        $players = $this->loadPlayersBasicInfos();
        $ids = array_keys($players);
        sort($ids);
        return [
            $ids[0] => 'X',
            $ids[1] => 'O',
        ];
    }

    /**
     * Check if a player has a winning line on the current board.
     * Returns the winning cell IDs, or null if no win yet.
     */
    private function checkWinner(int $playerId): ?array
    {
        $cells = $this->getCollectionFromDB(
            'SELECT cell_id, player_id FROM cell',
            true
        );

        foreach ($this->winning_lines as $line) {
            if ((string)$cells[$line[0]] === (string)$playerId &&
                (string)$cells[$line[1]] === (string)$playerId &&
                (string)$cells[$line[2]] === (string)$playerId
            ) {
                return $line;
            }
        }
        return null;
    }

    /**
     * Returns true when all 9 cells are filled (draw or just after a win).
     */
    private function isBoardFull(): bool
    {
        $empty = (int)$this->getUniqueValueFromDB(
            'SELECT COUNT(*) FROM cell WHERE player_id IS NULL'
        );
        return $empty === 0;
    }

    // =========================================================================
    // State args
    // =========================================================================

    public function argPlayerTurn(): array
    {
        // Return list of still-empty cell IDs so the client can enable only those
        $rows = $this->getObjectListFromDB(
            'SELECT cell_id FROM cell WHERE player_id IS NULL'
        );
        return [
            'emptyCells' => array_column($rows, 'cell_id'),
        ];
    }

    // =========================================================================
    // State actions (automatic)
    // =========================================================================

    public function stGameSetup(): void
    {
        $this->gamestate->nextState('');
    }

    public function stNextPlayer(): void
    {
        if ($this->isBoardFull()) {
            // Draw — no score changes
            $this->notifyAllPlayers('draw', clienttranslate('The board is full — it\'s a draw!'), []);
            $this->gamestate->nextState('endGame');
        } else {
            $this->activeNextPlayer();
            $this->giveExtraTime($this->getActivePlayerId());
            $this->gamestate->nextState('nextTurn');
        }
    }

    // =========================================================================
    // Player actions
    // =========================================================================

    public function actPlaceMark(int $cellId): void
    {
        $this->checkAction('actPlaceMark');

        if ($cellId < 0 || $cellId > 8) {
            throw new BgaUserException($this->_('Invalid cell'));
        }

        $playerId = (int)$this->getActivePlayerId();

        // Verify the cell is empty
        $existing = $this->getUniqueValueFromDB(
            "SELECT player_id FROM cell WHERE cell_id = $cellId"
        );
        if ($existing !== null) {
            throw new BgaUserException($this->_('That cell is already taken'));
        }

        // Place the mark
        $this->DbQuery("UPDATE cell SET player_id = $playerId WHERE cell_id = $cellId");

        $symbols = $this->getPlayerSymbols();
        $symbol  = $symbols[$playerId] ?? '?';

        $this->notifyAllPlayers('markPlaced', clienttranslate('${player_name} places ${symbol} on cell ${cell_id}'), [
            'player_id'   => $playerId,
            'player_name' => $this->getActivePlayerName(),
            'cell_id'     => $cellId,
            'symbol'      => $symbol,
        ]);

        // Check for a win
        $winLine = $this->checkWinner($playerId);
        if ($winLine !== null) {
            $this->DbQuery("UPDATE player SET player_score = 1 WHERE player_id = $playerId");
            $this->notifyAllPlayers('win', clienttranslate('${player_name} wins!'), [
                'player_id'   => $playerId,
                'player_name' => $this->getActivePlayerName(),
                'win_line'    => $winLine,
            ]);
            $this->incStat(1, 'games_won', $playerId);
            $this->gamestate->nextState('endGame');
        } else {
            $this->incStat(1, 'marks_placed', $playerId);
            $this->gamestate->nextState('next');
        }
    }

    // =========================================================================
    // Zombie handling
    // =========================================================================

    public function zombieTurn(array $state, int $activePlayer): void
    {
        if ($state['type'] === 'activeplayer') {
            // Place in the first available empty cell
            $cellId = (int)$this->getUniqueValueFromDB(
                'SELECT cell_id FROM cell WHERE player_id IS NULL ORDER BY cell_id LIMIT 1'
            );
            $this->actPlaceMark($cellId);
        }
    }

    // =========================================================================
    // Upgrade (migrations)
    // =========================================================================

    public function upgradeTableDb(int $fromVersion): void
    {
        // Add ALTER TABLE statements here for future updates
    }
}
