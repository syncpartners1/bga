<?php
/**
 * Game.php — Main server-side game logic for abngame
 *
 * BGA Framework: PHP server-side game class.
 * All game actions, state transitions, and data queries go here.
 *
 * Docs: https://en.doc.boardgamearena.com/Main_game_logic:_yourgamename.game.php
 */

declare(strict_types=1);

require_once(APP_GAMEMODULE_PATH . 'module/table/table.game.php');

class abngame extends Table
{
    public function __construct()
    {
        parent::__construct();

        // Load static game data from material.inc.php
        include('material.inc.php');

        $this->initGameStateLabels([
            // Game state labels (define PHP constants here if needed)
        ]);
    }

    protected function getGameName(): string
    {
        return 'abngame';
    }

    // =========================================================================
    // Setup
    // =========================================================================

    /**
     * Called once when a new game is created.
     * Initialize all database tables and game state.
     */
    protected function setupNewGame($players, $options = []): void
    {
        // Initialize player scores and state
        $sql = 'INSERT INTO player_state (player_id, score, hand_count) VALUES ';
        $rows = [];
        foreach ($players as $playerId => $player) {
            $pid = (int)$playerId;
            $rows[] = "($pid, 0, 0)";

            // Set the default BGA player score
            $this->DbQuery("UPDATE player SET player_score = 0 WHERE player_id = $pid");
        }
        $this->DbQuery($sql . implode(',', $rows));

        // Set first player
        $this->activeNextPlayer();
    }

    /**
     * Return all game state data to the client on page load / F5.
     * This is called every time the game page is (re)loaded.
     */
    protected function getAllDatas(): array
    {
        $currentPlayerId = (int)$this->getCurrentPlayerId();

        $result = [];

        // Static card type definitions (needed by JS setup)
        $result['card_types'] = $this->card_types;

        // Players info
        $result['players'] = $this->getCollectionFromDB(
            'SELECT player_id, player_score, player_name, player_color FROM player'
        );

        // Pieces on the board
        $result['pieces'] = $this->getObjectListFromDB(
            'SELECT * FROM piece WHERE location = "board"'
        );

        // Current player's hand (private data)
        $result['hand'] = $this->getObjectListFromDB(
            "SELECT * FROM piece WHERE location = 'hand' AND player_id = $currentPlayerId"
        );

        return $result;
    }

    /**
     * Compute and return the game result.
     * Called automatically when game ends.
     */
    public function getGameProgression(): int
    {
        // Return a value 0–100 representing how far the game has progressed
        // Used for "game progression" display in BGA lobby
        return 0; // TODO: implement based on your win condition
    }

    // =========================================================================
    // State Arguments (arg*)
    // =========================================================================

    /** Data sent to client when entering STATE_PLAYER_TURN */
    public function argPlayerTurn(): array
    {
        return [
            'possibleCards' => $this->getObjectListFromDB(
                'SELECT * FROM piece WHERE location = "hand" AND player_id = ' .
                (int)$this->getActivePlayerId()
            ),
        ];
    }

    /** Data sent to client when entering STATE_PLAYER_REACT */
    public function argPlayerReact(): array
    {
        return [];
    }

    // =========================================================================
    // State Actions (st* = automatic transitions)
    // =========================================================================

    /** Runs automatically on game setup state */
    public function stGameSetup(): void
    {
        $this->gamestate->nextState('');
    }

    /** Move to next player or end game */
    public function stNextPlayer(): void
    {
        // TODO: check end-game condition
        $endGame = false;

        if ($endGame) {
            // Score players and end
            $this->gamestate->nextState('endGame');
        } else {
            $this->activeNextPlayer();
            $this->giveExtraTime($this->getActivePlayerId());
            $this->gamestate->nextState('nextTurn');
        }
    }

    // =========================================================================
    // Player Actions (act* = triggered by client)
    // =========================================================================

    /**
     * Player plays a card from their hand.
     * Called from JS: this.ajaxcall('/abngame/abngame/actPlayCard.html', ...)
     */
    public function actPlayCard(int $pieceId): void
    {
        $this->checkAction('actPlayCard');
        $playerId = (int)$this->getActivePlayerId();

        // Validate the piece belongs to this player
        $piece = $this->getObjectFromDB(
            "SELECT * FROM piece WHERE id = $pieceId AND player_id = $playerId AND location = 'hand'"
        );
        if ($piece === null) {
            throw new BgaUserException($this->_('Invalid piece selection'));
        }

        // Move piece to board
        $this->DbQuery("UPDATE piece SET location = 'board' WHERE id = $pieceId");

        // Update stat
        $this->incStat(1, 'cards_played', $playerId);

        // Notify all players
        $this->notifyAllPlayers('cardPlayed', clienttranslate('${player_name} plays a card'), [
            'player_id'   => $playerId,
            'player_name' => $this->getActivePlayerName(),
            'piece'       => $piece,
        ]);

        $this->gamestate->nextState('playCard');
    }

    /** Player passes their turn */
    public function actPass(): void
    {
        $this->checkAction('actPass');
        $playerId = (int)$this->getActivePlayerId();

        $this->notifyAllPlayers('pass', clienttranslate('${player_name} passes'), [
            'player_id'   => $playerId,
            'player_name' => $this->getActivePlayerName(),
        ]);

        $this->gamestate->nextState('pass');
    }

    /** Player plays a reaction card */
    public function actReact(int $pieceId): void
    {
        $this->checkAction('actReact');
        // TODO: implement reaction logic
        $this->gamestate->setPlayerNonMultiactive($this->getCurrentPlayerId(), 'done');
    }

    /** Player passes on reaction */
    public function actPassReact(): void
    {
        $this->checkAction('actPassReact');
        $this->gamestate->setPlayerNonMultiactive($this->getCurrentPlayerId(), 'done');
    }

    // =========================================================================
    // Zombie handling (required by BGA)
    // =========================================================================

    public function zombieTurn(array $state, int $activePlayer): void
    {
        $stateName = $state['name'];

        if ($state['type'] === 'activeplayer') {
            switch ($stateName) {
                case 'playerTurn':
                    $this->gamestate->nextState('pass');
                    break;
                default:
                    throw new feException('Zombie mode not supported in state: ' . $stateName);
            }
        } elseif ($state['type'] === 'multipleactiveplayer') {
            $this->gamestate->setPlayerNonMultiactive($activePlayer, '');
        }
    }

    // =========================================================================
    // Upgrade (migrations)
    // =========================================================================

    public function upgradeTableDb(int $fromVersion): void
    {
        // Add ALTER TABLE statements here for game updates
        // if ($fromVersion <= 2104130942) {
        //     $this->applyDbUpgradeToAllDB("ALTER TABLE piece ADD COLUMN ...");
        // }
    }
}
