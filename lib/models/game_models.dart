import 'draw_action.dart';

enum GameMode {
  classic('classic', 'Classic Blitz', 'Draw fast, guess faster, rack up streaks!'),
  sabotage('sabotage', 'Ink Sabotage', 'Spend coins to flip, fog, spin & shake the canvas!'),
  duel('duel', 'Speed Duel', 'Fast-paced 45s rounds with turbo multipliers!');

  const GameMode(this.id, this.title, this.subtitle);
  final String id;
  final String title;
  final String subtitle;

  static GameMode fromId(String? id) {
    for (final m in GameMode.values) {
      if (m.id == id) return m;
    }
    return GameMode.classic;
  }
}

enum SabotageType {
  mirror('mirror', 'Mirror Flip', '🪞', 40, 'Flips the canvas left-to-right!'),
  fog('fog', 'Fog Cloud', '🌫️', 40, 'Rolling mist covers parts of the art!'),
  shake('shake', 'Quake Brush', '🫨', 40, 'Makes strokes wobble wildly!'),
  spin('spin', 'Spin Cycle', '🌀', 45, 'Spins the canvas upside down!'),
  spotlight('spotlight', 'Spotlight', '🔦', 45, 'Only a moving flashlight beam shows!'),
  shuffle('shuffle', 'Color Chaos', '🎲', 35, 'Randomizes brush colors!'),
  shield('shield', 'Ink Shield', '🛡️', 35, 'Blocks the next incoming sabotage!');

  const SabotageType(this.id, this.label, this.emoji, this.cost, this.desc);
  final String id;
  final String label;
  final String emoji;
  final int cost;
  final String desc;

  static SabotageType? fromId(String? id) {
    for (final s in SabotageType.values) {
      if (s.id == id) return s;
    }
    return null;
  }
}

class ActiveSabotage {
  ActiveSabotage({
    required this.type,
    required this.fromName,
    required this.expiresAt,
  });

  final SabotageType type;
  final String fromName;
  final DateTime expiresAt;

  bool get isActive => DateTime.now().isBefore(expiresAt);
}

class PlayerInfo {
  PlayerInfo({
    required this.id,
    required this.name,
    this.avatarIndex = 0,
    this.colorHex = '#FF5C77',
    this.score = 0,
    this.coins = 60,
    this.streak = 0,
    this.guessed = false,
    this.shielded = false,
    this.isBot = false,
    this.title = 'Sketcher',
    this.fastestGuessMs = 999999,
    this.sabotagesUsed = 0,
  });

  final String id;
  String name;
  int avatarIndex;
  String colorHex;
  int score;
  int coins;
  int streak;
  bool guessed;
  bool shielded;
  bool isBot;
  String title;
  int fastestGuessMs;
  int sabotagesUsed;

  factory PlayerInfo.fromJson(Map<String, dynamic> j) => PlayerInfo(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? 'Player').toString(),
        avatarIndex: (j['avatarIndex'] as num?)?.toInt() ?? 0,
        colorHex: (j['colorHex'] ?? '#FF5C77').toString(),
        score: (j['score'] as num?)?.toInt() ?? 0,
        coins: (j['coins'] as num?)?.toInt() ?? 60,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        guessed: j['guessed'] == true,
        shielded: j['shielded'] == true,
        isBot: j['isBot'] == true,
        title: (j['title'] ?? 'Sketcher').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'avatarIndex': avatarIndex,
        'colorHex': colorHex,
        'score': score,
        'coins': coins,
        'streak': streak,
        'guessed': guessed,
        'shielded': shielded,
        'isBot': isBot,
        'title': title,
      };
}

class ChatMessage {
  ChatMessage({
    required this.text,
    this.from,
    this.colorHex,
    this.isSystem = false,
    this.isCorrect = false,
    this.isClose = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  final String text;
  final String? from;
  final String? colorHex;
  final bool isSystem;
  final bool isCorrect;
  final bool isClose;
  final DateTime timestamp;
}

class FloatingReaction {
  FloatingReaction({
    required this.id,
    required this.emoji,
    required this.from,
    required this.xFrac,
    required this.createdAt,
  });

  final String id;
  final String emoji;
  final String from;
  final double xFrac;
  final DateTime createdAt;
}

class SavedDrawing {
  SavedDrawing({
    required this.id,
    required this.title,
    required this.author,
    required this.createdAt,
    required this.backdrop,
    required this.actions,
    this.isDaily = false,
  });

  final String id;
  final String title;
  final String author;
  final DateTime createdAt;
  final CanvasBackdrop backdrop;
  final List<DrawAction> actions;
  final bool isDaily;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'createdAt': createdAt.toIso8601String(),
        'backdrop': backdrop.name,
        'actions': actions.map((a) => a.toJson()).toList(),
        'isDaily': isDaily,
      };

  factory SavedDrawing.fromJson(Map<String, dynamic> j) => SavedDrawing(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? 'Untitled').toString(),
        author: (j['author'] ?? 'Me').toString(),
        createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()) ?? DateTime.now(),
        backdrop: CanvasBackdrop.fromName(j['backdrop'] as String?),
        actions: ((j['actions'] as List?) ?? const [])
            .map((e) => DrawAction.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        isDaily: j['isDaily'] == true,
      );
}

class RelayEntry {
  RelayEntry({
    required this.playerName,
    required this.isDrawing,
    this.text,
    this.actions,
    this.backdrop = CanvasBackdrop.paper,
  });

  final String playerName;
  final bool isDrawing;
  final String? text;
  final List<DrawAction>? actions;
  final CanvasBackdrop backdrop;
}
