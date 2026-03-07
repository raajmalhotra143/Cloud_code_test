// lib/providers/game_provider.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:chess/chess.dart' as ch;
import '../models/chess_models.dart';
import '../services/ai_engine.dart';

class GameProvider extends ChangeNotifier {
  ch.Chess _chess = ch.Chess();
  AIDifficulty _difficulty = AIDifficulty.medium;
  bool _isAIThinking = false;
  bool _isPlayerTurn = true;
  PlayerColor _playerColor = PlayerColor.white;
  List<ChessMove> _moveHistory = [];
  List<String> _capturedWhite = [];
  List<String> _capturedBlack = [];
  String? _selectedSquare;
  List<String> _legalMoves = [];
  String? _lastMoveFrom;
  String? _lastMoveTo;
  GameStatus _gameStatus = GameStatus.playing;
  String? _winner;
  bool _isInitialized = false;
  Timer? _aiTimer;

  // Getters
  ch.Chess get chess => _chess;
  AIDifficulty get difficulty => _difficulty;
  bool get isAIThinking => _isAIThinking;
  bool get isPlayerTurn => _isPlayerTurn;
  PlayerColor get playerColor => _playerColor;
  List<ChessMove> get moveHistory => _moveHistory;
  List<String> get capturedWhite => _capturedWhite;
  List<String> get capturedBlack => _capturedBlack;
  String? get selectedSquare => _selectedSquare;
  List<String> get legalMoves => _legalMoves;
  String? get lastMoveFrom => _lastMoveFrom;
  String? get lastMoveTo => _lastMoveTo;
  GameStatus get gameStatus => _gameStatus;
  String? get winner => _winner;
  bool get isInitialized => _isInitialized;
  bool get isGameOver => _gameStatus != GameStatus.playing;

  String get currentTurnText {
    if (isGameOver) {
      switch (_gameStatus) {
        case GameStatus.checkmate:
          return _winner == 'w' ? 'White wins by checkmate!' : 'Black wins by checkmate!';
        case GameStatus.stalemate:
          return 'Draw by stalemate';
        case GameStatus.draw:
          return 'Draw';
        default:
          return 'Game over';
      }
    }
    return _chess.turn == ch.Color.WHITE ? "White's turn" : "Black's turn";
  }

  bool get isInCheck => _chess.in_check;

  void initGame({
    required AIDifficulty difficulty,
    PlayerColor playerColor = PlayerColor.white,
  }) {
    _aiTimer?.cancel();
    _chess = ch.Chess();
    _difficulty = difficulty;
    _playerColor = playerColor;
    _isPlayerTurn = playerColor == PlayerColor.white;
    _moveHistory = [];
    _capturedWhite = [];
    _capturedBlack = [];
    _selectedSquare = null;
    _legalMoves = [];
    _lastMoveFrom = null;
    _lastMoveTo = null;
    _gameStatus = GameStatus.playing;
    _winner = null;
    _isAIThinking = false;
    _isInitialized = true;
    notifyListeners();

    // If player is black, AI goes first
    if (playerColor == PlayerColor.black) {
      _scheduleAIMove();
    }
  }

  void selectSquare(String square) {
    if (isGameOver || !_isPlayerTurn || _isAIThinking) return;

    // If already selected and tapping same square, deselect
    if (_selectedSquare == square) {
      _selectedSquare = null;
      _legalMoves = [];
      notifyListeners();
      return;
    }

    // If a square is selected and tapping a legal move target
    if (_selectedSquare != null && _legalMoves.contains(square)) {
      _executePlayerMove(_selectedSquare!, square);
      return;
    }

    // Select a new square if it has a piece of the player's color
    final piece = _chess.get(square);
    final playerColorStr = _playerColor == PlayerColor.white ? 'w' : 'b';
    
    if (piece != null && piece.color.toString().toLowerCase().contains(playerColorStr)) {
      _selectedSquare = square;
      _legalMoves = _getLegalMovesForSquare(square);
      notifyListeners();
    } else {
      _selectedSquare = null;
      _legalMoves = [];
      notifyListeners();
    }
  }

  void makeMove(String from, String to, {String? promotion}) {
    _executePlayerMove(from, to, promotion: promotion);
  }

  void _executePlayerMove(String from, String to, {String? promotion}) {
    if (isGameOver) return;

    final move = _chess.move({
      'from': from,
      'to': to,
      if (promotion != null) 'promotion': promotion,
    });

    if (move == null) return;

    _lastMoveFrom = from;
    _lastMoveTo = to;
    _selectedSquare = null;
    _legalMoves = [];

    _recordMove(move, from, to, promotion);
    _updateCaptured(move);
    _checkGameStatus();

    if (!isGameOver) {
      _isPlayerTurn = false;
      notifyListeners();
      _scheduleAIMove();
    } else {
      notifyListeners();
    }
  }

  void _scheduleAIMove() {
    _isAIThinking = true;
    notifyListeners();

    // Small delay to make AI feel more natural
    final delay = _difficulty == AIDifficulty.easy
        ? const Duration(milliseconds: 500)
        : _difficulty == AIDifficulty.medium
            ? const Duration(milliseconds: 800)
            : const Duration(seconds: 1);

    _aiTimer = Timer(delay, () async {
      await _executeAIMove();
    });
  }

  Future<void> _executeAIMove() async {
    if (isGameOver) {
      _isAIThinking = false;
      notifyListeners();
      return;
    }

    final ai = AIEngine(difficulty: _difficulty);
    final moveMap = await compute(_computeAIMove, {
      'fen': _chess.fen,
      'difficulty': _difficulty.index,
    });

    if (moveMap == null) {
      _isAIThinking = false;
      notifyListeners();
      return;
    }

    final from = moveMap['from']!;
    final to = moveMap['to']!;
    final promotion = moveMap['promotion'];

    final move = _chess.move({
      'from': from,
      'to': to,
      if (promotion != null) 'promotion': promotion,
    });

    if (move == null) {
      _isAIThinking = false;
      notifyListeners();
      return;
    }

    _lastMoveFrom = from;
    _lastMoveTo = to;
    _recordMove(move, from, to, promotion);
    _updateCaptured(move);
    _checkGameStatus();

    _isAIThinking = false;
    _isPlayerTurn = !isGameOver;
    notifyListeners();
  }

  void _recordMove(dynamic move, String from, String to, String? promotion) {
    _moveHistory.add(ChessMove(
      from: from,
      to: to,
      promotion: promotion,
      san: move.toString(),
      timestamp: DateTime.now().millisecondsSinceEpoch,
    ));
  }

  void _updateCaptured(dynamic move) {
    // The `move` object is the result of `_chess.move()` and contains capture info.
    if (move != null && move.captured != null) {
      final ch.Piece capturedPiece = move.captured;

      // Helper to get the FEN character for a piece type.
      String pieceTypeToChar(ch.PieceType type) {
        switch (type) {
          case ch.PieceType.PAWN:
            return 'p';
          case ch.PieceType.KNIGHT:
            return 'n';
          case ch.PieceType.BISHOP:
            return 'b';
          case ch.PieceType.ROOK:
            return 'r';
          case ch.PieceType.QUEEN:
            return 'q';
          case ch.PieceType.KING:
            return 'k';
        }
      }

      final pieceChar = pieceTypeToChar(capturedPiece.type);

      if (capturedPiece.color == ch.Color.WHITE) {
        _capturedWhite.add(pieceChar);
      } else {
        _capturedBlack.add(pieceChar);
      }
    }
  }

  void _checkGameStatus() {
    if (_chess.in_checkmate) {
      _gameStatus = GameStatus.checkmate;
      _winner = _chess.turn == ch.Color.WHITE ? 'b' : 'w';
    } else if (_chess.in_stalemate) {
      _gameStatus = GameStatus.stalemate;
    } else if (_chess.in_draw || _chess.insufficient_material || _chess.in_threefold_repetition) {
      _gameStatus = GameStatus.draw;
    }
  }

  List<String> _getLegalMovesForSquare(String square) {
    final moves = _chess.generate_moves({'square': square});
    return moves.map((m) {
      final to = m.to;
      // Convert numeric to algebraic
      final file = String.fromCharCode('a'.codeUnitAt(0) + (to & 7));
      final rank = ((to >> 4) + 1).toString();
      return '$file$rank';
    }).toList();
  }

  void resetGame() {
    initGame(difficulty: _difficulty, playerColor: _playerColor);
  }

  @override
  void dispose() {
    _aiTimer?.cancel();
    super.dispose();
  }
}

// Top-level function for compute isolate
Map<String, String>? _computeAIMove(Map<String, dynamic> params) {
  final fen = params['fen'] as String;
  final difficultyIndex = params['difficulty'] as int;
  final difficulty = AIDifficulty.values[difficultyIndex];

  final chess = ch.Chess.fromFEN(fen);
  final moves = chess.generate_moves();
  if (moves.isEmpty) return null;

  final ai = AIEngine(difficulty: difficulty);

  // Synchronous version for isolate
  if (difficulty == AIDifficulty.easy) {
    final random = DateTime.now().millisecondsSinceEpoch % moves.length;
    final move = moves[random];
    final from = _sqToAlgebraic(move.from);
    final to = _sqToAlgebraic(move.to);
    return {
      'from': from,
      'to': to,
      if (move.promotion != null) 'promotion': move.promotion!.toLowerCase(),
    };
  }

  // Mini-max for medium/hard
  final depth = difficulty == AIDifficulty.medium ? 3 : 5;
  return _miniMaxSearch(chess, depth);
}

Map<String, String>? _miniMaxSearch(ch.Chess chess, int depth) {
  final moves = chess.generate_moves();
  if (moves.isEmpty) return null;

  Map<String, String>? bestMove;
  int bestValue = -999999;
  final isWhite = chess.turn == ch.Color.WHITE;

  for (final move in moves) {
    chess.move(move);
    final value = _minimaxEval(chess, depth - 1, -999999, 999999, !isWhite);
    chess.undo_move();

    final adjusted = isWhite ? value : -value;
    if (adjusted > bestValue) {
      bestValue = adjusted;
      bestMove = {
        'from': _sqToAlgebraic(move.from),
        'to': _sqToAlgebraic(move.to),
        if (move.promotion != null) 'promotion': move.promotion!.toLowerCase(),
      };
    }
  }

  return bestMove;
}

int _minimaxEval(ch.Chess chess, int depth, int alpha, int beta, bool maximizing) {
  if (depth == 0 || chess.game_over) return _evalPosition(chess);

  final moves = chess.generate_moves();
  if (moves.isEmpty) return chess.in_checkmate ? (maximizing ? -100000 : 100000) : 0;

  if (maximizing) {
    int max = -999999;
    for (final m in moves) {
      chess.move(m);
      final v = _minimaxEval(chess, depth - 1, alpha, beta, false);
      chess.undo_move();
      if (v > max) max = v;
      if (v > alpha) alpha = v;
      if (beta <= alpha) break;
    }
    return max;
  } else {
    int min = 999999;
    for (final m in moves) {
      chess.move(m);
      final v = _minimaxEval(chess, depth - 1, alpha, beta, true);
      chess.undo_move();
      if (v < min) min = v;
      if (v < beta) beta = v;
      if (beta <= alpha) break;
    }
    return min;
  }
}

int _evalPosition(ch.Chess chess) {
  if (chess.in_checkmate) return chess.turn == ch.Color.WHITE ? -100000 : 100000;
  if (chess.in_stalemate || chess.in_draw) return 0;

  const pieceVals = {'p': 100, 'n': 320, 'b': 330, 'r': 500, 'q': 900, 'k': 20000};
  int score = 0;

  for (int sq = 0; sq < 128; sq++) {
    if (sq & 0x88 != 0) continue;
    final piece = chess.get(_sqToAlgebraic(sq));
    if (piece == null) continue;
    final val = pieceVals[piece.type.toLowerCase()] ?? 0;
    score += piece.color == ch.Color.WHITE ? val : -val;
  }
  return score;
}

String _sqToAlgebraic(int sq) {
  final file = String.fromCharCode('a'.codeUnitAt(0) + (sq & 7));
  final rank = ((sq >> 4) + 1).toString();
  return '$file$rank';
}
