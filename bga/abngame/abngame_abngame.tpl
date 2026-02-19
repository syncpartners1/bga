{* Smarty template for abngame *}
{* Docs: https://en.doc.boardgamearena.com/Game_layout:_view_and_template *}

<div id="abngame_wrap">

    <!-- Game board -->
    <div id="game_board">
        <div id="board_area">
            <!-- Pieces are rendered dynamically by JS -->
        </div>
    </div>

    <!-- Player hand area -->
    <div id="hand_area">
        <h3>{$MY_HAND_LABEL}</h3>
        <div id="my_hand">
            <!-- Cards in hand are rendered dynamically by JS -->
        </div>
    </div>

</div>

<!-- Piece template (used by JS Stock component) -->
<div id="piece_template" style="display:none">
    <div class="piece" id="piece_{PIECE_ID}">
        <div class="piece_inner piece_type_{PIECE_TYPE}"></div>
    </div>
</div>
