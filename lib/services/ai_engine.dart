// lib/services/ai_engine.dart
import 'dart:math';
import 'package:chess/chess.dart' as ch;
import '../models/chess_models.dart';

class AIEngine {
  final AIDifficulty difficulty;
  final Random _random = Random();

  // Piece values for evaluation
  static const Map<String, int> _pieceValues = {
    'p': 100,
    'n': 320,
    'b': 330,
    'r': 500,
    'q': 900,
    'k': 20000,
  };

  // Positional bonus tables (from white's perspective)
  static const List<int> _pawnTable = [
     0,  0,  0,  0,  0,  0,  0,  0,
    50, 50, 50, 50, 50, 50, 50, 50,
    10, 10, 20, 30, 30, 20, 10, 10,
     5,  5, 10, 25, 25, 10,  5,  5,
     0,  0,  0, 20, 20,  0,  0,  0,
     5, -5,-10,  0,  0,-10, -5,  5,
     5, 10, 10,-20,-20, 10, 10,  5,
     0,  0,  0,  0,  0,  0,  0,  0,
  ];

  static const List<int> _knightTable = [
    -50,-40,-30,-30,-30,-30,-40,-50,
    -40,-20,  0,  0,  0,  0,-20,-40,
    -30,  0, 10, 15, 15, 10,  0,-30,
    -30,  5, 15, 20, 20, 15,  5,-30,
    -30,  0, 15, 20, 20, 15,  0,-30,
    -30,  5, 10, 15, 15, 10,  5,-30,
    -40,-20,  0,  5,  5,  0,-20,-40,
    -50,-40,-30,-30,-30,-30,-40,-50,
  ];

  static const List<int> _bishopTable = [
    -20,-10,-10,-10,-10,-10,-10,-20,
    -10,  0,  0,  0,  0,  0,  0,-10,
    -10,  0,  5, 10, 10,  5,  0,-10,
    -10,  5,  5, 10, 10,  5,  5,-10,
    -10,  0, 10, 10, 10, 10,  0,-10,
    -10, 10, 10, 10, 10, 10, 10,-10,
    -10,  5,  0,  0,  0,  0,  5,-10,
    -20,-10,-10,-10,-10,-10,-10,-20,
  ];

  static const List<int> _rookTable = [
     0,  0,  0,  0,  0,  0,  0,  0,
     5, 10, 10, 10, 10, 10, 10,  5,
    -5,  0,  0,  0,  0,  0,  0, -5,
    -5,  0,  0,  0,  0,  0,  0, -5,
    -5,  0,  0,  0,  0,  0,  0, -5,
    -5,  0,  0,  0,  0,  0,  0, -5,
    -5,  0,  0,  0,  0,  0,  0, -5,
     0,  0,  0,  5,  5,  0,  0,  0,
  ];

  static const List<int> _queenTable = [
    -20,-10,-10, -5, -5,-10,-10,-20,
    -10,  0,  0,  0,  0,  0,  0,-10,
    -10,  0,  5,  5,  5,  5,  0,-10,
     -5,  0,  5,  5,  5,  5,  0, -5,
      0,  0,  5,  5,  5,  5,  0, -5,
    -10,  5,  5,  5,  5,  5,  0,-10,
    -10,  0,  5,  0,  0,  0,  0,-10,
    -20,-10,-10, -5, -5,-10,-10,-20,
  ];

  static const List<int> _kingTable = [
    -30,-40,-40,-50,-50,-40,-40,-30,
    -30,-40,-40,-50,-50,-40,-40,-30,
    -30,-40,-40,-50,-50,-40,-40,-30,
    -30,-40,-40,-50,-50,-40,-40,-30,
    -20,-30,-30,-40,-40,-30,-30,-20,
    -10,-20,-20,-20,-20,-20,-20,-10,
     20, 20,  0,  0,  0,  0, 20, 20,
     20, 30, 10,  0,  0, 10, 30, 20,
  ];

  AIEngine({required this.difficulty});

  /// Get the best move for the current position
  Future<Map<String, String>?> getBestMove(ch.Chess chess) async {
    final moves = chess.generate_moves();
    if (moves.isEmpty) return null;

    switch (difficulty) {
      case AIDifficulty.easy:
        return _getRandomMove(moves);
      case AIDifficulty.medium:
        return await _getMiniMaxMove(chess, depth: 3);
      case AIDifficulty.impossible:
        return await _getMiniMaxMove(chess, depth: 5);
    }
  }

  Map<String, String>? _getRandomMove(List<ch.Move> moves) {
    if (moves.isEmpty) return null;
    // Easy mode: 70% random, 30% slightly smart
    if (_random.nextDouble() < 0.7) {
      final move = moves[_random.nextInt(moves.length)];
      return _moveToMap(move);
    } else {
      // Pick a capture if available, otherwise random
      final captures = moves.where((m) => m.captured != null).toList();
      if (captures.isNotEmpty) {
        return _moveToMap(captures[_random.nextInt(captures.length)]);
      }
      return _moveToMap(moves[_random.nextInt(moves.length)]);
    }
  }

  Future<Map<String, String>?> _getMiniMaxMove(ch.Chess chess, {required int depth}) async {
    final moves = chess.generate_moves();
    if (moves.isEmpty) return null;

    Map<String, String>? bestMove;
    int bestValue = -999999;
    final isWhite = chess.turn == ch.Color.WHITE;

    // Shuffle for variety
    moves.shuffle(_random);

    for (final move in moves) {
      chess.move(move);
      final value = _minimax(chess, depth - 1, -999999, 999999, !isWhite);
      chess.undo_move();

      final adjustedValue = isWhite ? value : -value;
      if (adjustedValue > bestValue) {
        bestValue = adjustedValue;
        bestMove = _moveToMap(move);
      }
    }

    return bestMove;
  }

  int _minimax(ch.Chess chess, int depth, int alpha, int beta, bool maximizing) {
    if (depth == 0 || chess.game_over) {
      return _evaluatePosition(chess);
    }

    final moves = chess.generate_moves();
    if (moves.isEmpty) {
      if (chess.in_checkmate) return maximizing ? -100000 : 100000;
      return 0; // stalemate
    }

    if (maximizing) {
      int maxEval = -999999;
      for (final move in moves) {
        chess.move(move);
        final eval = _minimax(chess, depth - 1, alpha, beta, false);
        chess.undo_move();
        maxEval = max(maxEval, eval);
        alpha = max(alpha, eval);
        if (beta <= alpha) break; // Alpha-beta pruning
      }
      return maxEval;
    } else {
      int minEval = 999999;
      for (final move in moves) {
        chess.move(move);
        final eval = _minimax(chess, depth - 1, alpha, beta, true);
        chess.undo_move();
        minEval = min(minEval, eval);
        beta = min(beta, eval);
        if (beta <= alpha) break; // Alpha-beta pruning
      }
      return minEval;
    }
  }

  int _evaluatePosition(ch.Chess chess) {
    if (chess.in_checkmate) {
      return chess.turn == ch.Color.WHITE ? -100000 : 100000;
    }
    if (chess.in_stalemate || chess.in_draw) return 0;

    int score = 0;

    // Evaluate each square
    for (int sq = 0; sq < 128; sq++) {
      if (sq & 0x88 != 0) continue; // Skip invalid squares

      final piece = chess.get(_squareToAlgebraic(sq));
      if (piece == null) continue;

      final pieceValue = _pieceValues[piece.type.toLowerCase()] ?? 0;
      final tableIndex = piece.color == ch.Color.WHITE
          ? (7 - (sq >> 4)) * 8 + (sq & 7)
          : (sq >> 4) * 8 + (sq & 7);

      int positionalBonus = 0;
      switch (piece.type.toLowerCase()) {
        case 'p': positionalBonus = _safeIndex(_pawnTable, tableIndex); break;
        case 'n': positionalBonus = _safeIndex(_knightTable, tableIndex); break;
        case 'b': positionalBonus = _safeIndex(_bishopTable, tableIndex); break;
        case 'r': positionalBonus = _safeIndex(_rookTable, tableIndex); break;
        case 'q': positionalBonus = _safeIndex(_queenTable, tableIndex); break;
        case 'k': positionalBonus = _safeIndex(_kingTable, tableIndex); break;
      }

      final total = pieceValue + positionalBonus;
      score += piece.color == ch.Color.WHITE ? total : -total;
    }

    return score;
  }

  int _safeIndex(List<int> table, int index) {
    if (index < 0 || index >= table.length) return 0;
    return table[index];
  }

  String _squareToAlgebraic(int sq) {
    final file = String.fromCharCode('a'.codeUnitAt(0) + (sq & 7));
    final rank = ((sq >> 4) + 1).toString();
    return '$file$rank';
  }

  Map<String, String> _moveToMap(ch.Move move) {
    return {
      'from': _squareToAlgebraic(move.from),
      'to': _squareToAlgebraic(move.to),
      if (move.promotion != null) 'promotion': move.promotion!.toLowerCase(),
    };
  }
}
