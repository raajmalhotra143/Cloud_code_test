// lib/screens/offline_game_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/chess_models.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/chess_board_widget.dart';
import '../widgets/captured_pieces_widget.dart';
import '../widgets/move_history_widget.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/promotion_dialog.dart';

class OfflineGameScreen extends StatefulWidget {
  const OfflineGameScreen({super.key});

  @override
  State<OfflineGameScreen> createState() => _OfflineGameScreenState();
}

class _OfflineGameScreenState extends State<OfflineGameScreen> {
  bool _gameOverShown = false;

  @override
  Widget build(BuildContext context) {
    return Consumer2<GameProvider, SettingsProvider>(
      builder: (context, game, settings, _) {
        // Show game over dialog
        if (game.isGameOver && !_gameOverShown) {
          _gameOverShown = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            GameOverDialog.show(
              context,
              status: game.gameStatus,
              winner: game.winner,
              myColor: game.playerColor,
              onRestart: () {
                setState(() => _gameOverShown = false);
                game.resetGame();
              },
              onExit: () {
                setState(() => _gameOverShown = false);
                Navigator.pop(context);
              },
            );
          });
        }
        if (!game.isGameOver) _gameOverShown = false;

        final isFlipped = game.playerColor == PlayerColor.black;

        return Scaffold(
          backgroundColor: const Color(0xFF1A0F0A),
          body: SafeArea(
            child: Column(
              children: [
                _buildTopBar(context, game),
                const SizedBox(height: 8),
                _buildPlayerInfo(game, isTopPlayer: true, isFlipped: isFlipped),
                const SizedBox(height: 4),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: ChessBoardWidget(
                        chess: game.chess,
                        playerColor: game.playerColor,
                        selectedSquare: game.selectedSquare,
                        legalMoves: settings.showLegalMoves ? game.legalMoves : [],
                        lastMoveFrom: settings.showLastMove ? game.lastMoveFrom : null,
                        lastMoveTo: settings.showLastMove ? game.lastMoveTo : null,
                        isFlipped: isFlipped,
                        boardStyle: settings.boardStyle,
                        onSquareTap: (square) => _handleSquareTap(context, game, square),
                        onPieceDrop: (from, to) => _handleDrop(context, game, from, to),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                _buildPlayerInfo(game, isTopPlayer: false, isFlipped: isFlipped),
                const SizedBox(height: 8),
                _buildMoveHistory(game),
                const SizedBox(height: 8),
                _buildStatusBar(game),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleSquareTap(BuildContext context, GameProvider game, String square) async {
    if (game.isGameOver || !game.isPlayerTurn || game.isAIThinking) return;

    // Check for promotion
    if (game.selectedSquare != null && game.legalMoves.contains(square)) {
      final piece = game.chess.get(game.selectedSquare!);
      final toRank = square[1];
      if (piece?.type.toString().toLowerCase() == 'p' &&
          (toRank == '8' || toRank == '1')) {
        final promotion = await PromotionDialog.show(
          context,
          game.playerColor == PlayerColor.white,
        );
        if (promotion != null) {
          game.makeMove(game.selectedSquare!, square, promotion: promotion);
          return;
        }
        return;
      }
    }
    game.selectSquare(square);
  }

  void _handleDrop(BuildContext context, GameProvider game, String from, String to) async {
    if (game.isGameOver || !game.isPlayerTurn || game.isAIThinking) return;

    final piece = game.chess.get(from);
    final toRank = to[1];
    if (piece?.type.toString().toLowerCase() == 'p' &&
        (toRank == '8' || toRank == '1')) {
      game.selectSquare(from);
      final promotion = await PromotionDialog.show(
        context,
        game.playerColor == PlayerColor.white,
      );
      if (promotion != null) {
        game.makeMove(from, to, promotion: promotion);
      }
      return;
    }

    game.selectSquare(from);
    game.selectSquare(to);
  }

  Widget _buildTopBar(BuildContext context, GameProvider game) {
    final difficultyLabel = {
      AIDifficulty.easy: 'Easy 🐣',
      AIDifficulty.medium: 'Medium ⚔️',
      AIDifficulty.impossible: 'Impossible 💀',
    }[game.difficulty] ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white70, size: 20),
            onPressed: () => _showExitDialog(context),
          ),
          const Text(
            'vs AI',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              difficultyLabel,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70, size: 22),
            onPressed: () {
              setState(() => _gameOverShown = false);
              game.resetGame();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerInfo(GameProvider game, {required bool isTopPlayer, required bool isFlipped}) {
    // Determine which player to show
    final showBlack = isTopPlayer != isFlipped;
    final isCurrentTurn = game.chess.turn.toString().toLowerCase().contains(showBlack ? 'b' : 'w');
    final captured = showBlack ? game.capturedBlack : game.capturedWhite;
    final capturedColor = showBlack ? 'b' : 'w';
    final playerLabel = showBlack ? '♚ Black (AI)' : '♔ White (You)';
    final aiLabel = showBlack
        ? (game.playerColor == PlayerColor.white ? '(AI)' : '(You)')
        : (game.playerColor == PlayerColor.white ? '(You)' : '(AI)');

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
            showBlack ? '♚ Black $aiLabel' : '♔ White $aiLabel',
            style: TextStyle(
              color: isCurrentTurn ? Colors.white : Colors.white54,
              fontSize: 13,
              fontWeight: isCurrentTurn ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(width: 8),
          if (game.isAIThinking && isCurrentTurn)
            Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.amber,
                  ),
                ),
                const SizedBox(width: 4),
                const Text('thinking...', style: TextStyle(color: Colors.amber, fontSize: 11)),
              ],
            ),
          const Spacer(),
          CapturedPiecesWidget(
            captured: captured,
            capturedColor: capturedColor,
            label: '',
          ),
        ],
      ),
    );
  }

  Widget _buildMoveHistory(GameProvider game) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: MoveHistoryWidget(moves: game.moveHistory),
    );
  }

  Widget _buildStatusBar(GameProvider game) {
    final inCheck = game.isInCheck && !game.isGameOver;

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
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (inCheck) ...[
              const Icon(Icons.warning_amber, color: Colors.red, size: 16),
              const SizedBox(width: 6),
            ],
            Text(
              inCheck ? '⚠️ Check!' : game.currentTurnText,
              style: TextStyle(
                color: inCheck ? Colors.red : Colors.white70,
                fontSize: 14,
                fontWeight: inCheck ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showExitDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C1810),
        title: const Text('Quit Game?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Your current game will be lost.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continue', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade800),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    if (result == true && mounted) Navigator.pop(context);
  }
}
