// lib/widgets/promotion_dialog.dart
import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as ch;
import 'chess_piece_widget.dart';

class PromotionDialog extends StatelessWidget {
  final bool isWhite;
  final Function(String) onPromotion;

  const PromotionDialog({
    super.key,
    required this.isWhite,
    required this.onPromotion,
  });

  static Future<String?> show(BuildContext context, bool isWhite) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PromotionDialog(
        isWhite: isWhite,
        onPromotion: (piece) => Navigator.of(ctx).pop(piece),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorStr = isWhite ? 'w' : 'b';
    final pieces = ['q', 'r', 'b', 'n'];
    final color = isWhite ? ch.Color.WHITE : ch.Color.BLACK;
    final pieceTypes = {
      'q': ch.PieceType.QUEEN,
      'r': ch.PieceType.ROOK,
      'b': ch.PieceType.BISHOP,
      'n': ch.PieceType.KNIGHT,
    };

    return Dialog(
      backgroundColor: const Color(0xFF2C1810),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Promote Pawn',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose a piece',
              style: TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: pieces.map((type) {
                final piece = ch.Piece(pieceTypes[type]!, color);
                return GestureDetector(
                  onTap: () => onPromotion(type),
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: ChessPieceWidget(piece: piece, size: 60),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
