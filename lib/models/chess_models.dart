// lib/models/chess_models.dart
import 'package:chess/chess.dart' as ch;

enum GameMode { online, offline }
enum AIDifficulty { easy, medium, impossible }
enum GameStatus { waiting, playing, checkmate, stalemate, draw, abandoned }
enum PlayerColor { white, black }

class ChessMove {
  final String from;
  final String to;
  final String? promotion;
  final String san; // Standard Algebraic Notation
  final int timestamp;

  ChessMove({
    required this.from,
    required this.to,
    this.promotion,
    required this.san,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
    'from': from,
    'to': to,
    'promotion': promotion,
    'san': san,
    'timestamp': timestamp,
  };

  factory ChessMove.fromMap(Map<String, dynamic> map) => ChessMove(
    from: map['from'] ?? '',
    to: map['to'] ?? '',
    promotion: map['promotion'],
    san: map['san'] ?? '',
    timestamp: map['timestamp'] ?? 0,
  );
}

class ChessPiece {
  final String type; // p, n, b, r, q, k
  final String color; // w, b
  final int square; // 0-63

  ChessPiece({
    required this.type,
    required this.color,
    required this.square,
  });

  String get emoji {
    final pieces = {
      'wk': '♔', 'wq': '♕', 'wr': '♖', 'wb': '♗', 'wn': '♘', 'wp': '♙',
      'bk': '♚', 'bq': '♛', 'br': '♜', 'bb': '♝', 'bn': '♞', 'bp': '♟',
    };
    return pieces['$color$type'] ?? '?';
  }

  String get assetName {
    final colorStr = color == 'w' ? 'white' : 'black';
    final pieceNames = {
      'p': 'pawn', 'n': 'knight', 'b': 'bishop',
      'r': 'rook', 'q': 'queen', 'k': 'king',
    };
    return '${colorStr}_${pieceNames[type]}';
  }
}

class GameRoom {
  final String roomId;
  final String boardState; // FEN string
  final String turn; // 'w' or 'b'
  final String? playerWhite;
  final String? playerBlack;
  final List<ChessMove> moves;
  final GameStatus gameStatus;
  final String? winner;
  final int createdAt;
  final int lastActivity;

  GameRoom({
    required this.roomId,
    required this.boardState,
    required this.turn,
    this.playerWhite,
    this.playerBlack,
    required this.moves,
    required this.gameStatus,
    this.winner,
    required this.createdAt,
    required this.lastActivity,
  });

  Map<String, dynamic> toMap() => {
    'roomId': roomId,
    'boardState': boardState,
    'turn': turn,
    'playerWhite': playerWhite,
    'playerBlack': playerBlack,
    'moves': moves.map((m) => m.toMap()).toList(),
    'gameStatus': gameStatus.name,
    'winner': winner,
    'createdAt': createdAt,
    'lastActivity': lastActivity,
  };

  factory GameRoom.fromMap(Map<String, dynamic> map) => GameRoom(
    roomId: map['roomId'] ?? '',
    boardState: map['boardState'] ?? ch.Chess.DEFAULT_POSITION,
    turn: map['turn'] ?? 'w',
    playerWhite: map['playerWhite'],
    playerBlack: map['playerBlack'],
    moves: (map['moves'] as List<dynamic>? ?? [])
        .map((m) => ChessMove.fromMap(Map<String, dynamic>.from(m)))
        .toList(),
    gameStatus: GameStatus.values.firstWhere(
      (s) => s.name == map['gameStatus'],
      orElse: () => GameStatus.waiting,
    ),
    winner: map['winner'],
    createdAt: map['createdAt'] ?? 0,
    lastActivity: map['lastActivity'] ?? 0,
  );

  bool isReady() => playerWhite != null && playerBlack != null;

  GameRoom copyWith({
    String? boardState,
    String? turn,
    String? playerWhite,
    String? playerBlack,
    List<ChessMove>? moves,
    GameStatus? gameStatus,
    String? winner,
    int? lastActivity,
  }) {
    return GameRoom(
      roomId: roomId,
      boardState: boardState ?? this.boardState,
      turn: turn ?? this.turn,
      playerWhite: playerWhite ?? this.playerWhite,
      playerBlack: playerBlack ?? this.playerBlack,
      moves: moves ?? this.moves,
      gameStatus: gameStatus ?? this.gameStatus,
      winner: winner ?? this.winner,
      createdAt: createdAt,
      lastActivity: lastActivity ?? this.lastActivity,
    );
  }
}
