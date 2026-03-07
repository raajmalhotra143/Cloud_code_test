// lib/widgets/game_over_dialog.dart
import 'package:flutter/material.dart';
import '../models/chess_models.dart';

class GameOverDialog extends StatelessWidget {
  final GameStatus status;
  final String? winner; // 'w', 'b', or null
  final PlayerColor? myColor;
  final VoidCallback onRestart;
  final VoidCallback onExit;
  final bool isOnline;

  const GameOverDialog({
    super.key,
    required this.status,
    this.winner,
    this.myColor,
    required this.onRestart,
    required this.onExit,
    this.isOnline = false,
  });

  static Future<void> show(
    BuildContext context, {
    required GameStatus status,
    String? winner,
    PlayerColor? myColor,
    required VoidCallback onRestart,
    required VoidCallback onExit,
    bool isOnline = false,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => GameOverDialog(
        status: status,
        winner: winner,
        myColor: myColor,
        onRestart: () {
          Navigator.of(ctx).pop();
          onRestart();
        },
        onExit: () {
          Navigator.of(ctx).pop();
          onExit();
        },
        isOnline: isOnline,
      ),
    );
  }

  String get _title {
    switch (status) {
      case GameStatus.checkmate:
        if (myColor == null) {
          return winner == 'w' ? '♔ White Wins!' : '♚ Black Wins!';
        }
        final myColorStr = myColor == PlayerColor.white ? 'w' : 'b';
        return winner == myColorStr ? '🏆 You Win!' : '😔 Defeat';
      case GameStatus.stalemate:
        return '🤝 Stalemate';
      case GameStatus.draw:
        return '🤝 Draw';
      case GameStatus.abandoned:
        return '🚪 Opponent Left';
      default:
        return 'Game Over';
    }
  }

  String get _subtitle {
    switch (status) {
      case GameStatus.checkmate:
        return 'Checkmate!';
      case GameStatus.stalemate:
        return 'No legal moves available';
      case GameStatus.draw:
        return 'The game is a draw';
      case GameStatus.abandoned:
        return isOnline ? 'You win by forfeit!' : 'Opponent disconnected';
      default:
        return '';
    }
  }

  Color get _titleColor {
    if (status == GameStatus.checkmate) {
      if (myColor == null) return Colors.amber;
      final myColorStr = myColor == PlayerColor.white ? 'w' : 'b';
      return winner == myColorStr ? Colors.amber : Colors.redAccent;
    }
    return Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF2C1810),
              const Color(0xFF1A0F0A),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.amber.withOpacity(0.3), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.amber.withOpacity(0.15),
                    Colors.transparent,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    _title,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: _titleColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _subtitle,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white60,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            // Divider
            Divider(color: Colors.white12, height: 1),
            // Buttons
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: onRestart,
                      icon: const Icon(Icons.refresh, size: 20),
                      label: Text(isOnline ? 'Rematch' : 'Play Again'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD4A017),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onExit,
                      icon: const Icon(Icons.home, size: 20),
                      label: const Text('Main Menu'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
