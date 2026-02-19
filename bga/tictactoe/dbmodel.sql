-- Tic-Tac-Toe database schema
-- 9 cells (0-8), row-major order:  0|1|2 / 3|4|5 / 6|7|8

CREATE TABLE IF NOT EXISTS `cell` (
    `cell_id`   INT(2) UNSIGNED NOT NULL,   -- 0..8
    `player_id` INT(10) UNSIGNED DEFAULT NULL, -- NULL = empty
    PRIMARY KEY (`cell_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
