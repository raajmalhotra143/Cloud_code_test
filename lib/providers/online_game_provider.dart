// lib/providers/online_game_provider.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:chess/chess.dart' as ch;
import '../models/chess_models.dart';
import '../services/firebase_service.dart';

class OnlineGameProvider extends ChangeNotifier {
  final FirebaseService _firebase = FirebaseService();

  GameRoom? _room;
  PlayerColor? _myColor;
  String? _roomId;
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _roomSubscription;

  // Board state
  ch.Chess _chess = ch.Chess();
  String? _selectedSquare;
  List<String> _legalMoves = [];
  String? _lastMoveFrom;
  String? _lastMoveTo;
  bool _isInitialized = false;

  // Getters
  GameRoom? get room => _room;
  PlayerColor? get myColor => _myColor;
  String? get roomId => _roomId;
  bool get isLoading => _isLoading;
  String? get error => _error;
  ch.Chess get chess => _chess;
  String? get selectedSquare => _selectedSquare;
  List<String> get legalMoves => _legalMoves;
  String? get lastMoveFrom => _lastMoveFrom;
  String? get lastMoveTo => _lastMoveTo;
  bool get isInitialized => _isInitialized;
  bool get isGameOver => _room?.gameStatus != GameStatus.playing &&
      _room?.gameStatus != GameStatus.waiting;

  bool get isMyTurn {
    if (_room == null || _myColor == null) return false;
    final myColorStr = _myColor == PlayerColor.white ? 'w' : 'b';
    return _chess.turn.toString().toLowerCase().contains(myColorStr) &&
        _room?.gameStatus == GameStatus.playing;
  }

  String get statusText {
    if (_room == null) return '';
    switch (_room!.gameStatus) {
      case GameStatus.waiting:
        return 'Waiting for opponent...';
      case GameStatus.playing:
        return isMyTurn ? 'Your turn' : "Opponent's turn";
      case GameStatus.checkmate:
        final winner = _room!.winner;
        final myColorStr = _myColor == PlayerColor.white ? 'w' : 'b';
        return winner == myColorStr ? '🏆 You win!' : '😔 You lose';
      case GameStatus.stalemate:
        return '🤝 Draw by stalemate';
      case GameStatus.draw:
        return '🤝 Draw';
      case GameStatus.abandoned:
        return '🚪 Opponent disconnected. You win!';
    }
  }

  Future<void> initialize() async {
    if (_firebase.currentUserId == null) {
      await _firebase.signInAnonymously();
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<String?> createRoom() async {
    _setLoading(true);
    _clearError();

    final roomId = await _firebase.createRoom();
    if (roomId == null) {
      _setError('Failed to create room');
      _setLoading(false);
      return null;
    }

    _roomId = roomId;
    _myColor = PlayerColor.white;
    _watchRoom(roomId);

    _setLoading(false);
    return roomId;
  }

  Future<bool> joinRoom(String roomId) async {
    _setLoading(true);
    _clearError();

    final result = await _firebase.joinRoom(roomId.trim().toUpperCase());
    if (!result.success) {
      _setError(result.error ?? 'Failed to join room');
      _setLoading(false);
      return false;
    }

    _roomId = roomId.trim().toUpperCase();
    _myColor = result.playerColor;
    _watchRoom(_roomId!);

    _setLoading(false);
    return true;
  }

  void _watchRoom(String roomId) {
    _roomSubscription?.cancel();
    _roomSubscription = _firebase.watchRoom(roomId).listen((room) {
      if (room == null) return;

      _room = room;
      _chess = ch.Chess.fromFEN(room.boardState);

      // Clear selection on opponent's move
      _selectedSquare = null;
      _legalMoves = [];

      // Update last move highlights
      if (room.moves.isNotEmpty) {
        final lastMove = room.moves.last;
        _lastMoveFrom = lastMove.from;
        _lastMoveTo = lastMove.to;
      }

      notifyListeners();
    });

    _firebase.setupDisconnectHandler(roomId);
  }

  void selectSquare(String square) {
    if (!isMyTurn || isGameOver) return;

    if (_selectedSquare == square) {
      _selectedSquare = null;
      _legalMoves = [];
      notifyListeners();
      return;
    }

    if (_selectedSquare != null && _legalMoves.contains(square)) {
      _executeMove(_selectedSquare!, square);
      return;
    }

    final piece = _chess.get(square);
    final myColorStr = _myColor == PlayerColor.white ? 'w' : 'b';

    if (piece != null && piece.color.toString().toLowerCase().contains(myColorStr)) {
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
    _executeMove(from, to, promotion: promotion);
  }

  Future<void> _executeMove(String from, String to, {String? promotion}) async {
    if (!isMyTurn || isGameOver || _roomId == null) return;

    // Check for pawn promotion
    final piece = _chess.get(from);
    final toRank = to[1];
    if (piece?.type.toLowerCase() == 'p' &&
        (toRank == '8' || toRank == '1') &&
        promotion == null) {
      // Will be handled by promotion dialog in UI
      return;
    }

    // Validate move locally
    final tempChess = ch.Chess.fromFEN(_chess.fen);
    final move = tempChess.move({
      'from': from,
      'to': to,
      if (promotion != null) 'promotion': promotion,
    });

    if (move == null) {
      _selectedSquare = null;
      _legalMoves = [];
      notifyListeners();
      return;
    }

    _selectedSquare = null;
    _legalMoves = [];

    // Determine game status
    GameStatus status = GameStatus.playing;
    String? winner;

    if (tempChess.in_checkmate) {
      status = GameStatus.checkmate;
      winner = _myColor == PlayerColor.white ? 'w' : 'b';
    } else if (tempChess.in_stalemate) {
      status = GameStatus.stalemate;
    } else if (tempChess.in_draw) {
      status = GameStatus.draw;
    }

    await _firebase.makeMove(
      roomId: _roomId!,
      from: from,
      to: to,
      promotion: promotion,
      newFen: tempChess.fen,
      newTurn: tempChess.turn == ch.Color.WHITE ? 'w' : 'b',
      san: move.toString(),
      status: status,
      winner: winner,
    );
  }

  bool needsPromotion(String from, String to) {
    final piece = _chess.get(from);
    final toRank = to[1];
    return piece?.type.toLowerCase() == 'p' &&
        (toRank == '8' || toRank == '1');
  }

  void executeMoveWithPromotion(String from, String to, String promotion) {
    _executeMove(from, to, promotion: promotion);
  }

  Future<void> restartGame() async {
    if (_roomId == null || _room == null) return;
    final white = _room!.playerWhite ?? '';
    final black = _room!.playerBlack ?? '';
    await _firebase.restartGame(_roomId!, white, black);
  }

  List<String> _getLegalMovesForSquare(String square) {
    final moves = _chess.generate_moves({'square': square});
    return moves.map((m) {
      final to = m.to;
      final file = String.fromCharCode('a'.codeUnitAt(0) + (to & 7));
      final rank = ((to >> 4) + 1).toString();
      return '$file$rank';
    }).toList();
  }

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void _setError(String msg) {
    _error = msg;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }

  Future<void> leaveRoom() async {
    _roomSubscription?.cancel();
    if (_roomId != null) {
      await _firebase.markDisconnected(_roomId!);
    }
    _room = null;
    _roomId = null;
    _myColor = null;
    _chess = ch.Chess();
    _selectedSquare = null;
    _legalMoves = [];
    _lastMoveFrom = null;
    _lastMoveTo = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    super.dispose();
  }
}
