/**
 * abngame.js — Client-side game interface
 *
 * Docs: https://en.doc.boardgamearena.com/Game_interface_logic:_yourgamename.js
 *
 * Key rules:
 * - F5 (page reload) must always restore a valid interface state
 * - All text visible to players must be translatable via _()
 * - Do not modify the BGA header/footer/chat
 */
define([
    'dojo', 'dojo/_base/declare',
    'ebg/core/gamegui',
    'ebg/counter',
    'ebg/stock',
], function (dojo, declare) {
    return declare('bgagame.abngame', ebg.core.gamegui, {

        constructor: function () {
            console.log('abngame: constructor');
            // Initialize component references
            this.hand_stock = null;
            this.player_counters = {};
        },

        // =====================================================================
        // Setup
        // =====================================================================

        /**
         * Called once when the page loads.
         * Build the initial game interface from gamedatas.
         * Must be idempotent — the same result on every F5.
         */
        setup: function (gamedatas) {
            console.log('abngame: setup', gamedatas);

            // Setup hand stock (displays cards in hand)
            this.hand_stock = new ebg.stock();
            this.hand_stock.create(this, $('my_hand'), 80, 120); // width, height
            this.hand_stock.image_items_per_row = 3;
            this.hand_stock.setSelectionMode(1); // single selection

            // Add card types to stock
            for (var typeId in gamedatas.card_types) {
                var type = gamedatas.card_types[typeId];
                // Sprite position: (typeId-1) % cols, Math.floor((typeId-1)/cols)
                this.hand_stock.addItemType(typeId, typeId, g_gamethemeurl + 'img/cards.png', typeId - 1);
            }

            // Add cards currently in hand
            if (gamedatas.hand) {
                for (var i in gamedatas.hand) {
                    var piece = gamedatas.hand[i];
                    this.hand_stock.addToStockWithId(piece.type, piece.id);
                }
            }

            // Render pieces on the board
            if (gamedatas.pieces) {
                for (var i in gamedatas.pieces) {
                    this.addPieceOnBoard(gamedatas.pieces[i]);
                }
            }

            // Setup player score counters
            for (var playerId in gamedatas.players) {
                var counter = new ebg.counter();
                counter.create('player_score_' + playerId);
                counter.setValue(gamedatas.players[playerId].player_score);
                this.player_counters[playerId] = counter;
            }

            // Connect hand selection event
            dojo.connect(this.hand_stock, 'onChangeSelection', this, 'onHandCardSelected');

            // Setup notifications
            this.setupNotifications();

            console.log('abngame: setup done');
        },

        // =====================================================================
        // State management
        // =====================================================================

        /**
         * Called when entering a new game state.
         * isCurrentPlayerActive: true if this client is the active player.
         */
        onEnteringState: function (stateName, args) {
            console.log('abngame: onEnteringState', stateName, args);

            switch (stateName) {
                case 'playerTurn':
                    if (this.isCurrentPlayerActive()) {
                        // Enable hand selection
                        this.hand_stock.setSelectionMode(1);
                        this.addActionButton('btn_pass', _('Pass'), 'onClickPass');
                    }
                    break;

                case 'playerReact':
                    if (this.isCurrentPlayerActive()) {
                        this.hand_stock.setSelectionMode(1);
                        this.addActionButton('btn_pass_react', _('Pass'), 'onClickPassReact');
                    }
                    break;
            }
        },

        /**
         * Called when leaving a game state.
         * Clean up any state-specific UI.
         */
        onLeavingState: function (stateName) {
            console.log('abngame: onLeavingState', stateName);
            this.hand_stock.setSelectionMode(0);
        },

        /**
         * Called when the status bar text needs to be updated.
         * Return an object with 'string' and 'args' to override default status.
         */
        onUpdateActionButtons: function (stateName, args) {
            console.log('abngame: onUpdateActionButtons', stateName, args);
        },

        // =====================================================================
        // Player actions
        // =====================================================================

        onHandCardSelected: function () {
            var selected = this.hand_stock.getSelectedItems();
            if (selected.length === 0) return;

            var stateName = this.gamedatas.gamestate.name;
            if (stateName === 'playerTurn' && this.isCurrentPlayerActive()) {
                this.actPlayCard(selected[0].id);
            } else if (stateName === 'playerReact' && this.isCurrentPlayerActive()) {
                this.actReact(selected[0].id);
            }

            this.hand_stock.unselectAll();
        },

        actPlayCard: function (pieceId) {
            if (!this.checkAction('actPlayCard')) return;

            this.ajaxcall(
                '/abngame/abngame/actPlayCard.html',
                { pieceId: pieceId, lock: true },
                this, function (result) {}, function (is_error) {}
            );
        },

        onClickPass: function () {
            if (!this.checkAction('actPass')) return;

            this.ajaxcall(
                '/abngame/abngame/actPass.html',
                { lock: true },
                this, function (result) {}, function (is_error) {}
            );
        },

        actReact: function (pieceId) {
            if (!this.checkAction('actReact')) return;

            this.ajaxcall(
                '/abngame/abngame/actReact.html',
                { pieceId: pieceId, lock: true },
                this, function (result) {}, function (is_error) {}
            );
        },

        onClickPassReact: function () {
            if (!this.checkAction('actPassReact')) return;

            this.ajaxcall(
                '/abngame/abngame/actPassReact.html',
                { lock: true },
                this, function (result) {}, function (is_error) {}
            );
        },

        // =====================================================================
        // Notifications
        // =====================================================================

        setupNotifications: function () {
            console.log('abngame: setupNotifications');

            dojo.subscribe('cardPlayed', this, 'notif_cardPlayed');
            this.notifqueue.setSynchronous('cardPlayed', 500); // 500ms animation

            dojo.subscribe('pass', this, 'notif_pass');
        },

        notif_cardPlayed: function (notif) {
            console.log('abngame: notif_cardPlayed', notif);
            var piece = notif.args.piece;

            // Remove from hand stock
            this.hand_stock.removeFromStockById(piece.id);

            // Place on board
            this.addPieceOnBoard(piece);

            // Update score if needed
        },

        notif_pass: function (notif) {
            console.log('abngame: notif_pass', notif);
            // No visual update needed for pass
        },

        // =====================================================================
        // Helpers
        // =====================================================================

        addPieceOnBoard: function (piece) {
            // Create a piece element on the board
            dojo.place(
                this.format_block('jstpl_piece', {
                    PIECE_ID:   piece.id,
                    PIECE_TYPE: piece.type,
                }),
                'board_area'
            );
        },

    });
});
