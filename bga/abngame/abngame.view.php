<?php
/**
 * abngame.view.php — Page layout controller
 *
 * Docs: https://en.doc.boardgamearena.com/Game_view:_yourgamename.view.php
 */

class view_abngame_abngame extends game_view
{
    public function getGameName(): string
    {
        return 'abngame';
    }

    public function build_page(array $viewArgs): void
    {
        // Pass translated strings to template
        $this->tpl['MY_HAND_LABEL'] = self::_('My hand');
        $this->tpl['BOARD_LABEL']   = self::_('Board');
    }
}
