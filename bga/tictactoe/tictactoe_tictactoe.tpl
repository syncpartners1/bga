{* Smarty template for tictactoe *}

<div id="tictactoe_wrap">

    <div id="ttt_board" class="ttt_board">
        {* 9 cells rendered by JS *}
        {foreach from="0,1,2,3,4,5,6,7,8"|explode:"," item=cell}
        <div id="ttt_cell_{$cell}" class="ttt_cell" data-cell="{$cell}"></div>
        {/foreach}
    </div>

    <div id="ttt_status"></div>

</div>
