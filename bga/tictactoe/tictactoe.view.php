<?php
/**
 * tictactoe.view.php — Page layout controller
 */

class view_tictactoe_tictactoe extends game_view
{
    public function getGameName(): string
    {
        return 'tictactoe';
    }

    public function build_page(array $viewArgs): void
    {
        // No server-side template variables needed — board is built entirely by JS
    }
}
