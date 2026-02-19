<?php
/**
 * BGA Framework stubs — type hints for PHPStan local analysis.
 * These classes only exist on BGA Studio servers; this file is
 * for static analysis only and is never deployed.
 */

// Core constant available on BGA servers
if (!defined('APP_GAMEMODULE_PATH')) {
    define('APP_GAMEMODULE_PATH', '');
}

/** @phpstan-ignore-next-line */
function clienttranslate(string $text): string { return $text; }

/**
 * @phpstan-ignore-next-line
 */
class BgaUserException extends RuntimeException {}
class BgaVisibleSystemException extends RuntimeException {}
class feException extends RuntimeException {}

class GameState
{
    public function nextState(string $transition): void {}
    public function setPlayerNonMultiactive(int $playerId, string $transition): void {}
    public function changeActivePlayer(int $playerId): void {}
}

/**
 * BGA base table class — all game classes extend this.
 */
class Table
{
    /** @var GameState */
    public $gamestate;

    public function __construct() {}

    // ── Player helpers ────────────────────────────────────────────────────────
    public function getActivePlayerId(): int { return 0; }
    public function getCurrentPlayerId(): int { return 0; }
    public function getActivePlayerName(): string { return ''; }
    public function loadPlayersBasicInfos(): array { return []; }
    public function activeNextPlayer(): void {}
    public function giveExtraTime(int $playerId): void {}

    // ── Database helpers ──────────────────────────────────────────────────────
    public function DbQuery(string $sql): void {}
    public function getCollectionFromDB(string $sql, bool $bSingleValue = false): array { return []; }
    public function getObjectListFromDB(string $sql, bool $bUniqueValue = false): array { return []; }
    /** @return mixed */
    public function getObjectFromDB(string $sql) { return null; }
    /** @return mixed */
    public function getUniqueValueFromDB(string $sql) { return null; }

    // ── Notifications ─────────────────────────────────────────────────────────
    public function notifyAllPlayers(string $type, string $message, array $args): void {}
    public function notifyPlayer(int $playerId, string $type, string $message, array $args): void {}

    // ── Actions ───────────────────────────────────────────────────────────────
    public function checkAction(string $action, bool $bThrowException = true): bool { return true; }

    // ── Stats ─────────────────────────────────────────────────────────────────
    public function incStat(int $delta, string $statName, ?int $playerId = null): void {}
    public function setStat(int $value, string $statName, ?int $playerId = null): void {}

    // ── i18n ─────────────────────────────────────────────────────────────────
    public function _(string $text): string { return $text; }

    // ── State labels ─────────────────────────────────────────────────────────
    public function initGameStateLabels(array $labels): void {}
    /** @return mixed */
    public function getGameStateValue(string $label) { return 0; }
    public function setGameStateValue(string $label, int $value): void {}

    // ── Game end (provided by framework, override to customise) ───────────────
    public function stGameEnd(): void {}
    public function argGameEnd(): array { return []; }

    // ── Upgrade ───────────────────────────────────────────────────────────────
    public function applyDbUpgradeToAllDB(string $sql): void {}
}

/**
 * BGA base view class.
 */
class game_view
{
    /** @var array<string,string> */
    public $tpl = [];

    public function getGameName(): string { return ''; }
    public function build_page(array $viewArgs): void {}

    public static function _(string $text): string { return $text; }
}
