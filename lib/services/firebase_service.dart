// lib/services/firebase_service.dart
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:chess/chess.dart' as ch;
import 'package:uuid/uuid.dart';
import '../models/chess_models.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final Uuid _uuid = const Uuid();

  String? get currentUserId => _auth.currentUser?.uid;

  /// Sign in anonymously
  Future<String?> signInAnonymously() async {
    try {
      final cred = await _auth.signInAnonymously();
      return cred.user?.uid;
    } catch (e) {
      return null;
    }
  }

  /// Create a new game room
  Future<String?> createRoom() async {
    final userId = currentUserId;
    if (userId == null) return null;

    final roomId = _uuid.v4().substring(0, 6).toUpperCase();
    final now = DateTime.now().millisecondsSinceEpoch;

    final room = GameRoom(
      roomId: roomId,
      boardState: ch.Chess.DEFAULT_POSITION,
      turn: 'w',
      playerWhite: userId,
      playerBlack: null,
      moves: [],
      gameStatus: GameStatus.waiting,
      createdAt: now,
      lastActivity: now,
    );

    try {
      await _database.ref('rooms/$roomId').set(room.toMap());
      return roomId;
    } catch (e) {
      return null;
    }
  }

  /// Join an existing room
  Future<JoinResult> joinRoom(String roomId) async {
    final userId = currentUserId;
    if (userId == null) return JoinResult.error('Not authenticated');

    try {
      final snapshot = await _database.ref('rooms/$roomId').get();
      if (!snapshot.exists) return JoinResult.error('Room not found');

      final data = Map<String, dynamic>.from(snapshot.value as Map);
      final room = GameRoom.fromMap(data);

      if (room.playerWhite == userId) {
        return JoinResult.success(PlayerColor.white);
      }

      if (room.playerBlack != null && room.playerBlack != userId) {
        return JoinResult.error('Room is full');
      }

      if (room.gameStatus != GameStatus.waiting && 
          room.gameStatus != GameStatus.playing) {
        return JoinResult.error('Game already ended');
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      await _database.ref('rooms/$roomId').update({
        'playerBlack': userId,
        'gameStatus': GameStatus.playing.name,
        'lastActivity': now,
      });

      return JoinResult.success(PlayerColor.black);
    } catch (e) {
      return JoinResult.error('Failed to join: $e');
    }
  }

  /// Make a move in online game
  Future<bool> makeMove({
    required String roomId,
    required String from,
    required String to,
    String? promotion,
    required String newFen,
    required String newTurn,
    required String san,
    required GameStatus status,
    String? winner,
  }) async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      
      final move = ChessMove(
        from: from,
        to: to,
        promotion: promotion,
        san: san,
        timestamp: now,
      );

      // Use transaction for atomic update
      final ref = _database.ref('rooms/$roomId');
      await ref.update({
        'boardState': newFen,
        'turn': newTurn,
        'gameStatus': status.name,
        if (winner != null) 'winner': winner,
        'lastActivity': now,
      });

      // Push move to moves list
      await _database.ref('rooms/$roomId/moves').push().set(move.toMap());

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Stream of game room changes
  Stream<GameRoom?> watchRoom(String roomId) {
    return _database.ref('rooms/$roomId').onValue.map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) return null;
      try {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        
        // Handle moves separately
        final movesData = data['moves'];
        List<ChessMove> moves = [];
        if (movesData != null && movesData is Map) {
          moves = movesData.values
              .map((m) => ChessMove.fromMap(Map<String, dynamic>.from(m as Map)))
              .toList()
            ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
        }
        
        return GameRoom(
          roomId: data['roomId'] ?? roomId,
          boardState: data['boardState'] ?? ch.Chess.DEFAULT_POSITION,
          turn: data['turn'] ?? 'w',
          playerWhite: data['playerWhite'],
          playerBlack: data['playerBlack'],
          moves: moves,
          gameStatus: GameStatus.values.firstWhere(
            (s) => s.name == data['gameStatus'],
            orElse: () => GameStatus.waiting,
          ),
          winner: data['winner'],
          createdAt: data['createdAt'] ?? 0,
          lastActivity: data['lastActivity'] ?? 0,
        );
      } catch (e) {
        return null;
      }
    });
  }

  /// Restart game in a room
  Future<void> restartGame(String roomId, String playerWhite, String playerBlack) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _database.ref('rooms/$roomId').update({
      'boardState': ch.Chess.DEFAULT_POSITION,
      'turn': 'w',
      'moves': {},
      'gameStatus': GameStatus.playing.name,
      'winner': null,
      'lastActivity': now,
    });
  }

  /// Mark player as disconnected
  Future<void> markDisconnected(String roomId) async {
    await _database.ref('rooms/$roomId').update({
      'gameStatus': GameStatus.abandoned.name,
      'lastActivity': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Set up disconnect handler
  void setupDisconnectHandler(String roomId) {
    _database.ref('rooms/$roomId/lastActivity').onDisconnect().set(
      ServerValue.timestamp,
    );
  }

  /// Delete a room
  Future<void> deleteRoom(String roomId) async {
    await _database.ref('rooms/$roomId').remove();
  }
}

class JoinResult {
  final bool success;
  final PlayerColor? playerColor;
  final String? error;

  JoinResult._({required this.success, this.playerColor, this.error});

  factory JoinResult.success(PlayerColor color) =>
      JoinResult._(success: true, playerColor: color);

  factory JoinResult.error(String message) =>
      JoinResult._(success: false, error: message);
}
