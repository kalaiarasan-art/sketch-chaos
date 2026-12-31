class AvatarOption {
  const AvatarOption(this.emoji, this.label, this.colorHex);
  final String emoji;
  final String label;
  final String colorHex;
}

const List<AvatarOption> kAvatars = [
  AvatarOption('🦊', 'Fox', '#FF6B4A'),
  AvatarOption('🐙', 'Octo', '#9B6DFF'),
  AvatarOption('🐱', 'Kitty', '#FF5C77'),
  AvatarOption('🐼', 'Panda', '#2EE6D6'),
  AvatarOption('🦁', 'Lion', '#FFC847'),
  AvatarOption('🐸', 'Frog', '#3DF59A'),
  AvatarOption('🦄', 'Uni', '#EC4899'),
  AvatarOption('🐧', 'Pengu', '#38BDF8'),
  AvatarOption('🦖', 'Rex', '#4ADE80'),
  AvatarOption('🦉', 'Owl', '#A78BFA'),
  AvatarOption('🐺', 'Wolf', '#94A3B8'),
  AvatarOption('🐲', 'Dragon', '#F97316'),
  AvatarOption('🐝', 'Bee', '#FACC15'),
  AvatarOption('🦋', 'Moth', '#C084FC'),
  AvatarOption('🚀', 'Astro', '#60A5FA'),
  AvatarOption('👾', 'Pixel', '#F43F5E'),
];

const List<String> kTitles = [
  'Doodle Rookie',
  'Sketch Sprinter',
  'Neon Ninja',
  'Color Wizard',
  'Chaos Gremlin',
  'Brush Bandit',
  'Masterpiece',
  'Grand Sketcher',
  'Ink Legend',
];

class DailyQuest {
  DailyQuest({
    required this.id,
    required this.title,
    required this.target,
    required this.progress,
    required this.rewardCoins,
    required this.rewardXp,
    this.claimed = false,
  });

  final String id;
  final String title;
  final int target;
  int progress;
  final int rewardCoins;
  final int rewardXp;
  bool claimed;

  bool get done => progress >= target;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'target': target,
        'progress': progress,
        'rewardCoins': rewardCoins,
        'rewardXp': rewardXp,
        'claimed': claimed,
      };

  factory DailyQuest.fromJson(Map<String, dynamic> j) => DailyQuest(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        target: (j['target'] as num?)?.toInt() ?? 1,
        progress: (j['progress'] as num?)?.toInt() ?? 0,
        rewardCoins: (j['rewardCoins'] as num?)?.toInt() ?? 40,
        rewardXp: (j['rewardXp'] as num?)?.toInt() ?? 50,
        claimed: j['claimed'] == true,
      );
}

class AchievementBadge {
  const AchievementBadge(this.id, this.emoji, this.title, this.desc);
  final String id;
  final String emoji;
  final String title;
  final String desc;
}

const List<AchievementBadge> kAchievements = [
  AchievementBadge('first_sketch', '🎨', 'First Stroke', 'Save your first artwork to Gallery'),
  AchievementBadge('first_win', '🏆', 'Champion', 'Win a match against bots or friends'),
  AchievementBadge('fast_guess', '⚡', 'Lightning Eye', 'Guess a word within 12 seconds'),
  AchievementBadge('streak_3', '🔥', 'On Fire', 'Hit a 3x correct guess streak'),
  AchievementBadge('chaos_5', '💣', 'Chaos Agent', 'Trigger 5 Ink Sabotages'),
  AchievementBadge('daily_1', '📅', 'Daily Artist', 'Complete a Daily Sketch Challenge'),
  AchievementBadge('gallery_5', '🖼️', 'Curator', 'Save 5 drawings to your Gallery'),
  AchievementBadge('relay_1', '📞', 'Storyteller', 'Finish a Telephone Relay party game'),
  AchievementBadge('host_1', '📡', 'Party Host', 'Host a free Wi-Fi/Hotspot room'),
  AchievementBadge('level_5', '👑', 'Rising Star', 'Reach Player Level 5'),
  AchievementBadge('guesses_15', '🧠', 'Mind Reader', 'Make 15 correct guesses'),
  AchievementBadge('custom_pack', '📝', 'Wordsmith', 'Create a custom word pack'),
];

class PlayerProfile {
  PlayerProfile({
    this.name = 'Artist',
    this.avatarIndex = 0,
    this.title = 'Doodle Rookie',
    this.xp = 0,
    this.coins = 120,
    this.gamesPlayed = 0,
    this.wins = 0,
    this.correctGuesses = 0,
    this.sabotagesTriggered = 0,
    this.dailyStreak = 0,
    this.lastDailyDate = '',
    this.lastQuestDate = '',
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.recentServers = const [],
    this.unlockedAchievements = const [],
    this.customWords = const [],
    this.dailyQuests = const [],
  });

  String name;
  int avatarIndex;
  String title;
  int xp;
  int coins;
  int gamesPlayed;
  int wins;
  int correctGuesses;
  int sabotagesTriggered;
  int dailyStreak;
  String lastDailyDate;
  String lastQuestDate;
  bool soundEnabled;
  bool hapticsEnabled;
  List<String> recentServers;
  List<String> unlockedAchievements;
  List<String> customWords;
  List<DailyQuest> dailyQuests;

  int get level => (xp ~/ 180) + 1;
  int get xpInLevel => xp % 180;
  double get levelProgress => xpInLevel / 180.0;

  AvatarOption get avatar => kAvatars[avatarIndex % kAvatars.length];

  bool unlockAchievement(String id) {
    if (unlockedAchievements.contains(id)) return false;
    unlockedAchievements = [...unlockedAchievements, id];
    coins += 50;
    xp += 60;
    return true;
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'avatarIndex': avatarIndex,
        'title': title,
        'xp': xp,
        'coins': coins,
        'gamesPlayed': gamesPlayed,
        'wins': wins,
        'correctGuesses': correctGuesses,
        'sabotagesTriggered': sabotagesTriggered,
        'dailyStreak': dailyStreak,
        'lastDailyDate': lastDailyDate,
        'lastQuestDate': lastQuestDate,
        'soundEnabled': soundEnabled,
        'hapticsEnabled': hapticsEnabled,
        'recentServers': recentServers,
        'unlockedAchievements': unlockedAchievements,
        'customWords': customWords,
        'dailyQuests': dailyQuests.map((q) => q.toJson()).toList(),
      };

  factory PlayerProfile.fromJson(Map<String, dynamic> j) => PlayerProfile(
        name: (j['name'] ?? 'Artist').toString(),
        avatarIndex: (j['avatarIndex'] as num?)?.toInt() ?? 0,
        title: (j['title'] ?? 'Doodle Rookie').toString(),
        xp: (j['xp'] as num?)?.toInt() ?? 0,
        coins: (j['coins'] as num?)?.toInt() ?? 120,
        gamesPlayed: (j['gamesPlayed'] as num?)?.toInt() ?? 0,
        wins: (j['wins'] as num?)?.toInt() ?? 0,
        correctGuesses: (j['correctGuesses'] as num?)?.toInt() ?? 0,
        sabotagesTriggered: (j['sabotagesTriggered'] as num?)?.toInt() ?? 0,
        dailyStreak: (j['dailyStreak'] as num?)?.toInt() ?? 0,
        lastDailyDate: (j['lastDailyDate'] ?? '').toString(),
        lastQuestDate: (j['lastQuestDate'] ?? '').toString(),
        soundEnabled: j['soundEnabled'] != false,
        hapticsEnabled: j['hapticsEnabled'] != false,
        recentServers: ((j['recentServers'] as List?) ?? const []).map((e) => e.toString()).toList(),
        unlockedAchievements:
            ((j['unlockedAchievements'] as List?) ?? const []).map((e) => e.toString()).toList(),
        customWords: ((j['customWords'] as List?) ?? const []).map((e) => e.toString()).toList(),
        dailyQuests: ((j['dailyQuests'] as List?) ?? const [])
            .map((e) => DailyQuest.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}
