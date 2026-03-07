// lib/widgets/captured_pieces_widget.dart
import 'package:flutter/material.dart';
import 'chess_piece_widget.dart';

class CapturedPiecesWidget extends StatelessWidget {
  final List<String> captured; // piece types like 'p', 'n', 'q'
  final String capturedColor; // 'w' or 'b' - color of captured pieces
  final String label;

  const CapturedPiecesWidget({
    super.key,
    required this.captured,
    required this.capturedColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final sortedPieces = _sortByValue(captured);

    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.white70),
        ),
        const SizedBox(width: 4),
        ...sortedPieces.map((type) => Padding(
          padding: const EdgeInsets.only(right: 1),
          child: SmallChessPiece(
            pieceKey: '$capturedColor$type',
            size: 18,
          ),
        )),
        if (sortedPieces.isEmpty)
          const Text('—', style: TextStyle(color: Colors.white38, fontSize: 12)),
      ],
    );
  }

  List<String> _sortByValue(List<String> pieces) {
    const order = ['q', 'r', 'b', 'n', 'p'];
    final result = List<String>.from(pieces);
    result.sort((a, b) => order.indexOf(a).compareTo(order.indexOf(b)));
    return result;
  }
}

class MaterialAdvantageWidget extends StatelessWidget {
  final List<String> capturedByWhite;
  final List<String> capturedByBlack;

  const MaterialAdvantageWidget({
    super.key,
    required this.capturedByWhite,
    required this.capturedByBlack,
  });

  static const Map<String, int> _pieceValues = {
    'p': 1, 'n': 3, 'b': 3, 'r': 5, 'q': 9,
  };

  @override
  Widget build(BuildContext context) {
    int whiteScore = capturedByWhite.fold(0, (sum, p) => sum + (_pieceValues[p] ?? 0));
    int blackScore = capturedByBlack.fold(0, (sum, p) => sum + (_pieceValues[p] ?? 0));
    int diff = whiteScore - blackScore;

    if (diff == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '+${diff.abs()}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: diff > 0 ? Colors.white : Colors.white70,
        ),
      ),
    );
  }
}
