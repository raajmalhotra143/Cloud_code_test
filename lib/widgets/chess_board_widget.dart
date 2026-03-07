// lib/widgets/chess_board_widget.dart
import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as ch;
import '../models/chess_models.dart';
import '../utils/app_theme.dart';
import 'chess_piece_widget.dart';

typedef OnSquareTap = void Function(String square);
typedef OnPieceDrop = void Function(String from, String to);

class ChessBoardWidget extends StatefulWidget {
  final ch.Chess chess;
  final PlayerColor playerColor;
  final String? selectedSquare;
  final List<String> legalMoves;
  final String? lastMoveFrom;
  final String? lastMoveTo;
  final bool showCoordinates;
  final bool isFlipped;
  final OnSquareTap onSquareTap;
  final OnPieceDrop onPieceDrop;
  final bool interactive;
  final int boardStyle;

  const ChessBoardWidget({
    super.key,
    required this.chess,
    required this.playerColor,
    required this.selectedSquare,
    required this.legalMoves,
    required this.onSquareTap,
    required this.onPieceDrop,
    this.lastMoveFrom,
    this.lastMoveTo,
    this.showCoordinates = true,
    this.isFlipped = false,
    this.interactive = true,
    this.boardStyle = 0,
  });

  @override
  State<ChessBoardWidget> createState() => _ChessBoardWidgetState();
}

class _ChessBoardWidgetState extends State<ChessBoardWidget>
    with SingleTickerProviderStateMixin {
  String? _draggedFrom;
  late AnimationController _animController;
  String? _animatedPieceTo;
  String? _previousMoveTo;

  static const List<List<Color>> _boardStyles = [
    [Color(0xFFF0D9B5), Color(0xFFB58863)], // Classic
    [Color(0xFFDEB887), Color(0xFF8B4513)], // Wood
    [Color(0xFFE8E8E8), Color(0xFF708090)], // Marble
    [Color(0xFFEEEED2), Color(0xFF769656)], // Green
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.maxWidth;
      final squareSize = size / 8;

      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.brown.shade800, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Board squares
            _buildBoardSquares(size, squareSize),
            // Pieces
            _buildPieces(size, squareSize),
            // Coordinates
            if (widget.showCoordinates) _buildCoordinates(size, squareSize),
          ],
        ),
      );
    });
  }

  Widget _buildBoardSquares(double size, double squareSize) {
    final styles = _boardStyles[widget.boardStyle.clamp(0, 3)];
    return SizedBox(
      width: size,
      height: size,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
        ),
        itemCount: 64,
        itemBuilder: (context, index) {
          final visualRow = index ~/ 8;
          final visualCol = index % 8;

          final boardRow = widget.isFlipped ? visualRow : 7 - visualRow;
          final boardCol = widget.isFlipped ? 7 - visualCol : visualCol;

          final square = _indexToSquare(boardRow, boardCol);
          final isLight = (boardRow + boardCol) % 2 == 0;

          Color squareColor = isLight ? styles[0] : styles[1];

          // Highlight last move
          if (square == widget.lastMoveFrom || square == widget.lastMoveTo) {
            squareColor = AppTheme.lastMoveColor.withOpacity(0.7);
          }

          // Highlight selected
          if (square == widget.selectedSquare) {
            squareColor = AppTheme.selectedSquare.withOpacity(0.85);
          }

          // Check highlight
          if (widget.chess.in_check) {
            final turn = widget.chess.turn;
            if (_isKingSquare(square, turn)) {
              squareColor = AppTheme.checkColor;
            }
          }

          return GestureDetector(
            onTap: () {
              if (widget.interactive) widget.onSquareTap(square);
            },
            child: Container(
              color: squareColor,
              child: _buildLegalMoveIndicator(square, squareSize),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLegalMoveIndicator(String square, double squareSize) {
    if (!widget.legalMoves.contains(square)) return const SizedBox.shrink();

    final hasPiece = widget.chess.get(square) != null;

    if (hasPiece) {
      // Ring indicator for captures
      return Center(
        child: Container(
          width: squareSize * 0.9,
          height: squareSize * 0.9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppTheme.legalMoveColor.withOpacity(0.7),
              width: 4,
            ),
          ),
        ),
      );
    } else {
      // Dot indicator for empty squares
      return Center(
        child: Container(
          width: squareSize * 0.35,
          height: squareSize * 0.35,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.legalMoveColor.withOpacity(0.6),
          ),
        ),
      );
    }
  }

  Widget _buildPieces(double size, double squareSize) {
    final List<Widget> pieceWidgets = [];

    for (int rank = 0; rank < 8; rank++) {
      for (int file = 0; file < 8; file++) {
        final square = _indexToSquare(rank, file);
        final piece = widget.chess.get(square);
        if (piece == null) continue;
        if (square == _draggedFrom) continue; // Don't render where dragging from

        final visualRow = widget.isFlipped ? rank : 7 - rank;
        final visualCol = widget.isFlipped ? 7 - file : file;

        final left = visualCol * squareSize;
        final top = visualRow * squareSize;

        pieceWidgets.add(
          Positioned(
            left: left,
            top: top,
            width: squareSize,
            height: squareSize,
            child: widget.interactive
                ? _buildDraggablePiece(square, piece, squareSize)
                : ChessPieceWidget(
                    piece: piece,
                    size: squareSize,
                  ),
          ),
        );
      }
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(children: pieceWidgets),
    );
  }

  Widget _buildDraggablePiece(String square, ch.Piece piece, double squareSize) {
    final myColorStr = widget.playerColor == PlayerColor.white ? 'w' : 'b';
    final canDrag = piece.color.toString().toLowerCase().contains(myColorStr);

    if (!canDrag) {
      return ChessPieceWidget(piece: piece, size: squareSize);
    }

    return Draggable<String>(
      data: square,
      feedback: Material(
        color: Colors.transparent,
        child: ChessPieceWidget(
          piece: piece,
          size: squareSize * 1.3,
          isLifted: true,
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.3,
        child: ChessPieceWidget(piece: piece, size: squareSize),
      ),
      onDragStarted: () {
        setState(() => _draggedFrom = square);
        widget.onSquareTap(square);
      },
      onDragEnd: (_) {
        setState(() => _draggedFrom = null);
      },
      child: DragTarget<String>(
        onAcceptWithDetails: (details) {
          widget.onPieceDrop(details.data, square);
        },
        builder: (context, candidates, rejected) {
          return GestureDetector(
            onTap: () => widget.onSquareTap(square),
            child: ChessPieceWidget(piece: piece, size: squareSize),
          );
        },
      ),
    );
  }

  Widget _buildCoordinates(double size, double squareSize) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          // File labels (a-h) at bottom
          ...List.generate(8, (i) {
            final col = widget.isFlipped ? 7 - i : i;
            final label = String.fromCharCode('a'.codeUnitAt(0) + col);
            final isLight = col % 2 != 0;
            return Positioned(
              left: i * squareSize + squareSize - 12,
              bottom: 2,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isLight
                      ? (_boardStyles[widget.boardStyle.clamp(0, 3)][1])
                      : (_boardStyles[widget.boardStyle.clamp(0, 3)][0]),
                ),
              ),
            );
          }),
          // Rank labels (1-8) at left
          ...List.generate(8, (i) {
            final row = widget.isFlipped ? i : 7 - i;
            final label = (row + 1).toString();
            final isLight = row % 2 != 0;
            return Positioned(
              left: 2,
              top: i * squareSize + 2,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isLight
                      ? (_boardStyles[widget.boardStyle.clamp(0, 3)][1])
                      : (_boardStyles[widget.boardStyle.clamp(0, 3)][0]),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  bool _isKingSquare(String square, ch.Color color) {
    final piece = widget.chess.get(square);
    return piece != null && piece.type == ch.PieceType.KING && piece.color == color;
  }

  String _indexToSquare(int rank, int file) {
    final fileChar = String.fromCharCode('a'.codeUnitAt(0) + file);
    return '$fileChar${rank + 1}';
  }
}
