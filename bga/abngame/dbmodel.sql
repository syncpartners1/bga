-- BGA database schema for abngame
-- Add all CREATE TABLE statements here. Never call CREATE TABLE from PHP directly.
-- This file is executed once when a new game is created.

-- Example: track pieces on the board
CREATE TABLE IF NOT EXISTS `piece` (
    `id`        INT(10) UNSIGNED NOT NULL AUTO_INCREMENT,
    `player_id` INT(10) UNSIGNED NOT NULL,
    `location`  VARCHAR(32)      NOT NULL DEFAULT 'hand',  -- 'hand', 'board', 'discard'
    `pos_x`     INT              NOT NULL DEFAULT 0,
    `pos_y`     INT              NOT NULL DEFAULT 0,
    `type`      VARCHAR(32)      NOT NULL DEFAULT 'default',
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

-- Example: player-specific state
CREATE TABLE IF NOT EXISTS `player_state` (
    `player_id`  INT(10) UNSIGNED NOT NULL,
    `score`      INT              NOT NULL DEFAULT 0,
    `hand_count` INT              NOT NULL DEFAULT 0,
    PRIMARY KEY (`player_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
