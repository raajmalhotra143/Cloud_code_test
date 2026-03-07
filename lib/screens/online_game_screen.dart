// lib/screens/online_game_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/chess_models.dart';
import '../providers/online_game_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/chess_board_widget.dart';
import '../widgets/move_history_widget.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/promotion_dialog.dart';

class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({super.key});

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen> {
  bool _gameOverShown = false;

  @override
  Widget build(BuildContext context) {
    return Consumer2<OnlineGameProvider, SettingsProvider>(
      builder: (context, game, settings, _) {
        final room = game.room;
        final isWaiting = room?.gameStatus == GameStatus.waiting;
        final isFlipped = game.myColor == PlayerColor.black;

        // Show game over dialog
        if (game.isGameOver && !_gameOverShown && room != null) {
          _gameOverShown = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            GameOverDialog.show(
              context,
              status: room.gameStatus,
              winner: room.winner,
              myColor: game.myColor,
              isOnline: true,
              onRestart: () {
                setState(() => _gameOverShown = false);
                game.restartGame();
              },
              onExit: () {
                setState(() => _gameOverShown = false);
                game.leaveRoom();
                Navigator.pop(context);
              },
            );
          });
        }
        if (!game.isGameOver) _gameOverShown = false;

        return WillPopScope(
          onWillPop: () => _onWillPop(context, game),
          child: Scaffold(
            backgroundColor: const Color(0xFF0D1B2A),
            body: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(context, game),
                  if (isWaiting)
                    _buildWaitingBanner(game.roomId ?? '')
                  else ...[
                    const SizedBox(height: 4),
                    _buildOnlinePlayerInfo(game, isTopPlayer: true, isFlipped: isFlipped),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ChessBoardWidget(
                            chess: game.chess,
                            playerColor: game.myColor ?? PlayerColor.white,
                            selectedSquare: game.selectedSquare,
                            legalMoves: settings.showLegalMoves ? game.legalMoves : [],
                            lastMoveFrom: settings.showLastMove ? game.lastMoveFrom : null,
                            lastMoveTo: settings.showLastMove ? game.lastMoveTo : null,
                            isFlipped: isFlipped,
                            boardStyle: settings.boardStyle,
                            onSquareTap: (sq) => _handleTap(context, game, sq),
                            onPieceDrop: (f, t) => _handleDrop(context, game, f, t),
                            interactive: game.isMyTurn && !game.isGameOver,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildOnlinePlayerInfo(game, isTopPlayer: false, isFlipped: isFlipped),
                    const SizedBox(height: 8),
                    _buildMoveHistory(game),
                    const SizedBox(height: 8),
                    _buildStatusBar(game),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, OnlineGameProvider game) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white70, size: 20),
            onPressed: () => _onWillPop(context, game),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Online Game',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              if (game.roomId != null)
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: game.roomId!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Room ID copied!'), duration: Duration(seconds: 1)),
                    );
                  },
                  child: Row(
                    children: [
                      Text(
                        'Room: ${game.roomId}',
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.copy, color: Colors.white38, size: 12),
                    ],
                  ),
                ),
            ],
          ),
          const Spacer(),
          if (game.myColor != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: game.myColor == PlayerColor.white
                    ? Colors.white.withOpacity(0.15)
                    : Colors.black.withOpacity(0.4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: game.myColor == PlayerColor.white
                      ? Colors.white38
                      : Colors.white24,
                ),
              ),
              child: Text(
                game.myColor == PlayerColor.white ? '♔ White' : '♚ Black',
                style: TextStyle(
                  color: game.myColor == PlayerColor.white ? Colors.black87 : Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWaitingBanner(String roomId) {
    return Expanded(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 60,
              height: 60,
              child: CircularProgressIndicator(
                color: Color(0xFF4CAF50),
                strokeWidth: 3,
              ),
            ).animate(onPlay: (c) => c.repeat()).rotate(duration: 2.seconds),
            const SizedBox(height: 24),
            const Text(
              'Waiting for opponent...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Share your Room ID',
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: roomId));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      roomId,
                      style: const TextStyle(
                        color: Color(0xFF4CAF50),
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 8,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.copy, color: Color(0xFF4CAF50)),
                  ],
                ),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true))
              .shimmer(duration: 2.seconds, color: Colors.white24),
            const SizedBox(height: 8),
            const Text(
              'Tap to copy',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnlinePlayerInfo(OnlineGameProvider game, {required bool isTopPlayer, required bool isFlipped}) {
    final showOpponent = isTopPlayer != isFlipped;
    final myColorStr = game.myColor == PlayerColor.white ? 'w' : 'b';
    final displayColorStr = showOpponent
        ? (myColorStr == 'w' ? 'b' : 'w')
        : myColorStr;

    final isCurrentTurn = game.chess.turn.toString().toLowerCase().contains(displayColorStr) &&
        game.room?.gameStatus == GameStatus.playing;
    final pieceSymbol = displayColorStr == 'w' ? '♔' : '♚';
    final label = showOpponent ? 'Opponent' : 'You';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCurrentTurn && !game.isGameOver
                  ? Colors.greenAccent
                  : Colors.transparent,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$pieceSymbol $label',
            style: TextStyle(
              color: isCurrentTurn ? Colors.white : Colors.white54,
              fontSize: 13,
              fontWeight: isCurrentTurn ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const Spacer(),
          if (isCurrentTurn && !showOpponent)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Your turn',
                style: TextStyle(color: Color(0xFF4CAF50), fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMoveHistory(OnlineGameProvider game) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: MoveHistoryWidget(moves: game.room?.moves ?? []),
    );
  }

  Widget _buildStatusBar(OnlineGameProvider game) {
    final inCheck = game.chess.in_check &&
        !game.isGameOver &&
        game.room?.gameStatus == GameStatus.playing;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: inCheck
              ? Colors.red.withOpacity(0.2)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: inCheck ? Colors.red.withOpacity(0.5) : Colors.transparent,
          ),
        ),
        child: Center(
          child: Text(
            inCheck ? '⚠️ Check!' : game.statusText,
            style: TextStyle(
              color: inCheck ? Colors.red : Colors.white70,
              fontSize: 14,
              fontWeight: inCheck ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  void _handleTap(BuildContext context, OnlineGameProvider game, String square) async {
    if (!game.isMyTurn || game.isGameOver) return;

    if (game.selectedSquare != null && game.legalMoves.contains(square)) {
      if (game.needsPromotion(game.selectedSquare!, square)) {
        final promotion = await PromotionDialog.show(
          context,
          game.myColor == PlayerColor.white,
        );
        if (promotion != null) {
          game.executeMoveWithPromotion(game.selectedSquare!, square, promotion);
          return;
        }
        return;
      }
    }
    game.selectSquare(square);
  }

  void _handleDrop(BuildContext context, OnlineGameProvider game, String from, String to) async {
    if (!game.isMyTurn || game.isGameOver) return;

    if (game.needsPromotion(from, to)) {
      game.selectSquare(from);
      final promotion = await PromotionDialog.show(
        context,
        game.myColor == PlayerColor.white,
      );
      if (promotion != null) {
        game.executeMoveWithPromotion(from, to, promotion);
      }
      return;
    }
    game.makeMove(from, to);
  }

  Future<bool> _onWillPop(BuildContext context, OnlineGameProvider game) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A2E44),
        title: const Text('Leave Game?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Your opponent will win if you leave.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade800),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (result == true) {
      await game.leaveRoom();
      if (mounted) Navigator.pop(context);
      return true;
    }
    return false;
  }
}
