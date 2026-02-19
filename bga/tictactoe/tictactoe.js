/**
 * tictactoe.js — Client-side game interface for Tic-Tac-Toe
 *
 * Docs: https://en.doc.boardgamearena.com/Game_interface_logic:_yourgamename.js
 */
define([
    'dojo', 'dojo/_base/declare',
    'ebg/core/gamegui',
], function (dojo, declare) {
    return declare('bgagame.tictactoe', ebg.core.gamegui, {

        constructor: function () {
            console.log('tictactoe: constructor');
            this.mySymbol = null; // 'X' or 'O' for the current player
        },

        // =====================================================================
        // Setup
        // =====================================================================

        setup: function (gamedatas) {
            console.log('tictactoe: setup', gamedatas);

            var myId = this.player_id;
            this.mySymbol = gamedatas.player_symbols[myId] || '?';

            // Render existing marks on the board
            for (var cellId in gamedatas.board) {
                var playerId = gamedatas.board[cellId];
                if (playerId) {
                    var symbol = gamedatas.player_symbols[playerId];
                    this._renderMark(parseInt(cellId, 10), symbol, playerId);
                }
            }

            // Connect cell click events
            dojo.query('.ttt_cell').connect('onclick', this, '_onCellClick');

            this.setupNotifications();
            console.log('tictactoe: setup done');
        },

        // =====================================================================
        // State management
        // =====================================================================

        onEnteringState: function (stateName, args) {
            console.log('tictactoe: onEnteringState', stateName, args);

            if (stateName === 'playerTurn' && this.isCurrentPlayerActive()) {
                // Highlight clickable cells
                var emptyCells = args.args.emptyCells;
                for (var i = 0; i < emptyCells.length; i++) {
                    dojo.addClass('ttt_cell_' + emptyCells[i], 'ttt_cell_clickable');
                }
            }
        },

        onLeavingState: function (stateName) {
            console.log('tictactoe: onLeavingState', stateName);
            dojo.query('.ttt_cell_clickable').removeClass('ttt_cell_clickable');
        },

        onUpdateActionButtons: function (stateName) {
            if (stateName === 'playerTurn' && this.isCurrentPlayerActive()) {
                this.addActionButton(
                    'btn_place_mark',
                    _('Place ${symbol}').replace('${symbol}', this.mySymbol || 'mark'),
                    function () {
                        // Scroll/focus the board; the real action is the cell click
                        var board = dojo.byId('ttt_board');
                        if (board) { board.scrollIntoView({ behavior: 'smooth', block: 'center' }); }
                    }
                );
            }
        },

        // =====================================================================
        // Player actions
        // =====================================================================

        _onCellClick: function (evt) {
            evt.preventDefault();
            if (!this.checkAction('actPlaceMark', true)) { return; }

            var cellId = parseInt(dojo.attr(evt.currentTarget, 'data-cell'), 10);
            if (dojo.hasClass(evt.currentTarget, 'ttt_cell_taken')) { return; }

            this.ajaxcall(
                '/tictactoe/tictactoe/actPlaceMark.html',
                { cellId: cellId, lock: true },
                this, function () {}, function () {}
            );
        },

        // =====================================================================
        // Notifications
        // =====================================================================

        setupNotifications: function () {
            dojo.subscribe('markPlaced', this, '_notif_markPlaced');
            this.notifqueue.setSynchronous('markPlaced', 300);

            dojo.subscribe('win', this, '_notif_win');
            this.notifqueue.setSynchronous('win', 1000);

            dojo.subscribe('draw', this, '_notif_draw');
        },

        _notif_markPlaced: function (notif) {
            var cellId   = notif.args.cell_id;
            var symbol   = notif.args.symbol;
            var playerId = notif.args.player_id;
            this._renderMark(cellId, symbol, playerId);
        },

        _notif_win: function (notif) {
            var winLine = notif.args.win_line;
            for (var i = 0; i < winLine.length; i++) {
                dojo.addClass('ttt_cell_' + winLine[i], 'ttt_cell_win');
            }
        },

        _notif_draw: function (notif) {
            dojo.addClass('ttt_board', 'ttt_draw');
        },

        // =====================================================================
        // Helpers
        // =====================================================================

        _renderMark: function (cellId, symbol, playerId) {
            var cell = dojo.byId('ttt_cell_' + cellId);
            if (!cell) { return; }
            cell.textContent = symbol;
            dojo.addClass(cell, 'ttt_cell_taken ttt_cell_' + symbol.toLowerCase());
            dojo.removeClass(cell, 'ttt_cell_clickable');
        },

    });
});
