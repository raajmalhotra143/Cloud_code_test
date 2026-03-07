// lib/widgets/chess_piece_widget.dart
import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as ch;

class ChessPieceWidget extends StatelessWidget {
  final ch.Piece piece;
  final double size;
  final bool isLifted;

  const ChessPieceWidget({
    super.key,
    required this.piece,
    required this.size,
    this.isLifted = false,
  });

  static const Map<String, String> _pieceUnicode = {
    'wk': '♔', 'wq': '♕', 'wr': '♖', 'wb': '♗', 'wn': '♘', 'wp': '♙',
    'bk': '♚', 'bq': '♛', 'br': '♜', 'bb': '♝', 'bn': '♞', 'bp': '♟',
  };

  @override
  Widget build(BuildContext context) {
    final colorStr = piece.color == ch.Color.WHITE ? 'w' : 'b';
    final key = '$colorStr${piece.type.toString().toLowerCase()}';
    final unicode = _pieceUnicode[key] ?? '?';

    final isWhite = piece.color == ch.Color.WHITE;
    final fontSize = size * 0.75;

    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: AnimatedScale(
          scale: isLifted ? 1.15 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Shadow / outline for visibility
              Text(
                unicode,
                style: TextStyle(
                  fontSize: fontSize,
                  color: isWhite ? Colors.black87 : Colors.transparent,
                  shadows: isWhite
                      ? [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 2,
                            offset: const Offset(0.5, 0.5),
                          )
                        ]
                      : null,
                  fontFamily: 'NotoChess',
                ),
              ),
              // Actual piece text
              Text(
                unicode,
                style: TextStyle(
                  fontSize: fontSize,
                  color: isWhite
                      ? const Color(0xFFFFFBEB)
                      : const Color(0xFF1A1A2E),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Small piece widget for captured pieces display
class SmallChessPiece extends StatelessWidget {
  final String pieceKey; // e.g., 'wp', 'bq'
  final double size;

  const SmallChessPiece({
    super.key,
    required this.pieceKey,
    this.size = 20,
  });

  static const Map<String, String> _pieceUnicode = {
    'wk': '♔', 'wq': '♕', 'wr': '♖', 'wb': '♗', 'wn': '♘', 'wp': '♙',
    'bk': '♚', 'bq': '♛', 'br': '♜', 'bb': '♝', 'bn': '♞', 'bp': '♟',
  };

  @override
  Widget build(BuildContext context) {
    final unicode = _pieceUnicode[pieceKey] ?? '?';
    final isWhite = pieceKey.startsWith('w');

    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          unicode,
          style: TextStyle(
            fontSize: size * 0.85,
            color: isWhite ? const Color(0xFFFFFBEB) : const Color(0xFF1A1A2E),
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
