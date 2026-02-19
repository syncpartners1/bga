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
        $this->tpl['YOUR_TURN_LABEL'] = self::_('Your turn');
        $this->tpl['BOARD_LABEL']     = self::_('Board');
    }
}
