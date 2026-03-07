// lib/widgets/move_history_widget.dart
import 'package:flutter/material.dart';
import '../models/chess_models.dart';

class MoveHistoryWidget extends StatefulWidget {
  final List<ChessMove> moves;

  const MoveHistoryWidget({super.key, required this.moves});

  @override
  State<MoveHistoryWidget> createState() => _MoveHistoryWidgetState();
}

class _MoveHistoryWidgetState extends State<MoveHistoryWidget> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant MoveHistoryWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.moves.length != oldWidget.moves.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pairs = <List<ChessMove>>[];
    for (int i = 0; i < widget.moves.length; i += 2) {
      if (i + 1 < widget.moves.length) {
        pairs.add([widget.moves[i], widget.moves[i + 1]]);
      } else {
        pairs.add([widget.moves[i]]);
      }
    }

    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(8),
      ),
      child: widget.moves.isEmpty
          ? const Center(
              child: Text(
                'No moves yet',
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            )
          : ListView.builder(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              itemCount: pairs.length,
              itemBuilder: (context, i) {
                final pair = pairs[i];
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MoveNumberLabel(number: i + 1),
                    const SizedBox(width: 4),
                    _MoveSANChip(
                      san: pair[0].san,
                      isWhite: true,
                      isLast: widget.moves.length % 2 == 1 && i == pairs.length - 1,
                    ),
                    const SizedBox(width: 2),
                    if (pair.length > 1)
                      _MoveSANChip(
                        san: pair[1].san,
                        isWhite: false,
                        isLast: i == pairs.length - 1,
                      ),
                    const SizedBox(width: 8),
                  ],
                );
              },
            ),
    );
  }
}

class _MoveNumberLabel extends StatelessWidget {
  final int number;
  const _MoveNumberLabel({required this.number});

  @override
  Widget build(BuildContext context) {
    return Text(
      '$number.',
      style: const TextStyle(
        color: Colors.white38,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _MoveSANChip extends StatelessWidget {
  final String san;
  final bool isWhite;
  final bool isLast;

  const _MoveSANChip({
    required this.san,
    required this.isWhite,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isLast
            ? (isWhite ? Colors.white24 : Colors.white12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        san,
        style: TextStyle(
          color: isWhite ? Colors.white : Colors.white70,
          fontSize: 13,
          fontWeight: isLast ? FontWeight.bold : FontWeight.normal,
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}
