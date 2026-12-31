import 'dart:math';

class WordPack {
  const WordPack({
    required this.id,
    required this.name,
    required this.emoji,
    required this.words,
  });

  final String id;
  final String name;
  final String emoji;
  final List<String> words;
}

const List<WordPack> kWordPacks = [
  WordPack(
    id: 'classic',
    name: 'Classic Mix',
    emoji: '🎯',
    words: [
      'rocket', 'pizza', 'guitar', 'bicycle', 'crown', 'castle', 'umbrella', 'octopus',
      'lighthouse', 'robot', 'volcano', 'penguin', 'airplane', 'snowman', 'trophy', 'butterfly',
      'rainbow', 'hamburger', 'camera', 'ghost', 'compass', 'lantern', 'mermaid', 'treasure',
      'dragon', 'pirate', 'wizard', 'cactus', 'balloon', 'telescope', 'pyramid', 'dolphin',
      'submarine', 'windmill', 'anchor', 'tornado', 'headphones', 'skateboard', 'boomerang',
      'hourglass', 'parachute', 'snowflake', 'flamingo', 'hedgehog', 'jellyfish', 'fireplace',
      'house', 'tree', 'flower', 'boat', 'fish', 'sword', 'car', 'coffee', 'glasses', 'moon',
    ],
  ),
  WordPack(
    id: 'desi',
    name: 'Desi & India',
    emoji: '🇮🇳',
    words: [
      'chai', 'samosa', 'taj mahal', 'cricket', 'auto rickshaw', 'peacock', 'diya', 'kite',
      'lotus', 'tabla', 'mango', 'biryani', 'jalebi', 'elephant', 'rangoli', 'bangle',
      'turban', 'scooter', 'train', 'coconut', 'umbrella', 'monsoon', 'flute', 'garland',
      'gulab jamun', 'dosa', 'banyan tree', 'lantern', 'rickshaw', 'peacock feather',
      'marigold', 'tiger', 'rickshaw horn', 'cricket bat', 'chai kettle',
    ],
  ),
  WordPack(
    id: 'animals',
    name: 'Animals',
    emoji: '🐾',
    words: [
      'cat', 'dog', 'elephant', 'giraffe', 'penguin', 'octopus', 'flamingo', 'kangaroo',
      'chameleon', 'hedgehog', 'jellyfish', 'narwhal', 'panda', 'peacock', 'squirrel', 'toucan',
      'walrus', 'dolphin', 'shark', 'turtle', 'owl', 'fox', 'koala', 'llama', 'sloth',
      'butterfly', 'ladybug', 'crab', 'lobster', 'whale', 'crocodile', 'zebra', 'monkey',
      'raccoon', 'otter', 'seahorse',
    ],
  ),
  WordPack(
    id: 'food',
    name: 'Food & Drinks',
    emoji: '🍕',
    words: [
      'pizza', 'hamburger', 'sushi', 'taco', 'donut', 'cupcake', 'ice cream', 'popcorn',
      'pancake', 'waffle', 'spaghetti', 'sandwich', 'pineapple', 'watermelon', 'avocado',
      'croissant', 'pretzel', 'ramen', 'samosa', 'biryani', 'chai', 'mango', 'strawberry',
      'chocolate', 'lollipop', 'cheese', 'broccoli', 'carrot', 'hotdog', 'french fries',
      'coffee', 'milkshake', 'cookie', 'banana',
    ],
  ),
  WordPack(
    id: 'gaming',
    name: 'Gaming',
    emoji: '🎮',
    words: [
      'controller', 'joystick', 'treasure chest', 'sword', 'shield', 'potion', 'dragon',
      'castle', 'portal', 'laser', 'headset', 'pixel heart', 'trophy', 'slime', 'wizard hat',
      'bow and arrow', 'spaceship', 'dungeon', 'armor', 'dice', 'chess piece', 'mushroom',
      'coin', 'bomb', 'key', 'robot', 'level up', 'camping tent', 'sniper scope', 'rocket',
    ],
  ),
  WordPack(
    id: 'space',
    name: 'Space & Sci-Fi',
    emoji: '🚀',
    words: [
      'rocket', 'astronaut', 'saturn', 'ufo', 'alien', 'moon', 'comet', 'galaxy',
      'telescope', 'satellite', 'meteor', 'black hole', 'solar panel', 'spaceship', 'crater',
      'nebula', 'eclipse', 'sun', 'star', 'planet', 'mars rover', 'space station', 'wormhole',
      'laser gun', 'jetpack', 'time machine',
    ],
  ),
  WordPack(
    id: 'movies',
    name: 'Movies & Heroes',
    emoji: '🎬',
    words: [
      'popcorn', 'clapperboard', 'lightsaber', 'superhero', 'wizard', 'vampire', 'zombie',
      'pirate ship', 'magic wand', 'red carpet', 'oscar', 'crown', 'mask', 'dinosaur',
      'giant robot', 'detective', 'treasure map', 'jetpack', 'cowboy', 'ninja', 'samurai',
      'cape', 'shield', 'bat signal', 'broomstick',
    ],
  ),
  WordPack(
    id: 'objects',
    name: 'Objects',
    emoji: '🧰',
    words: [
      'camera', 'clock', 'glasses', 'scissors', 'hammer', 'wrench', 'key', 'lock',
      'umbrella', 'backpack', 'lantern', 'candle', 'mirror', 'trophy', 'guitar', 'violin',
      'piano', 'drum', 'megaphone', 'microphone', 'envelope', 'book', 'pencil', 'paintbrush',
      'bucket', 'ladder', 'wheel', 'magnet', 'battery', 'compass', 'lamp',
    ],
  ),
  WordPack(
    id: 'nature',
    name: 'Nature & Travel',
    emoji: '🌄',
    words: [
      'mountain', 'waterfall', 'palm tree', 'campfire', 'lighthouse', 'volcano', 'island',
      'rainbow', 'tornado', 'snowflake', 'igloo', 'pyramid', 'bridge', 'sailboat', 'hot air balloon',
      'compass', 'tent', 'canyon', 'cactus', 'forest', 'sunrise', 'cloud', 'lightning', 'river',
      'beach', 'coral reef',
    ],
  ),
  WordPack(
    id: 'chaos',
    name: 'Funny & Chaos',
    emoji: '🤪',
    words: [
      'flying pig', 'disco ball', 'banana peel', 'ninja cat', 'pizza slice', 'angry cloud',
      'dancing robot', 'sleeping dragon', 'rocket shark', 'party hat', 'rubber duck', 'lava lamp',
      'selfie stick', 'ghost pirate', 'magic taco', 'couch potato', 'brain freeze', 'cheese wheel',
      'super banana', 'tiny castle', 'laser frog', 'sleepy owl',
    ],
  ),
];

List<String> getWordPool(List<String> packIds, {List<String> customWords = const []}) {
  final pool = <String>[];
  for (final id in packIds) {
    if (id == 'custom') {
      pool.addAll(customWords.where((w) => w.trim().isNotEmpty));
    } else {
      final pack = kWordPacks.where((p) => p.id == id);
      if (pack.isNotEmpty) pool.addAll(pack.first.words);
    }
  }
  if (pool.isEmpty) pool.addAll(kWordPacks.first.words);
  return pool.toSet().toList();
}

List<String> pickWordChoices(
  List<String> packIds, {
  List<String> customWords = const [],
  List<String>? preferWords,
  int count = 3,
}) {
  final rng = Random();
  final pool = (preferWords != null && preferWords.isNotEmpty)
      ? List<String>.from(preferWords)
      : getWordPool(packIds, customWords: customWords);
  pool.shuffle(rng);
  return pool.take(count).toList();
}

String getTodayKey() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}

String getDailyChallengeWord() {
  final all = kWordPacks.expand((p) => p.words).toSet().toList()..sort();
  final now = DateTime.now();
  final seed = now.year * 10000 + now.month * 100 + now.day;
  return all[seed % all.length];
}

int levenshteinDistance(String a, String b) {
  final s1 = a.toLowerCase().trim();
  final s2 = b.toLowerCase().trim();
  if (s1 == s2) return 0;
  if (s1.isEmpty) return s2.length;
  if (s2.isEmpty) return s1.length;

  final v = List<int>.generate(s2.length + 1, (i) => i);
  for (var i = 0; i < s1.length; i++) {
    var prev = i + 1;
    for (var j = 0; j < s2.length; j++) {
      final cost = s1[i] == s2[j] ? 0 : 1;
      final cur = [v[j + 1] + 1, prev + 1, v[j] + cost].reduce(min);
      v[j] = prev;
      prev = cur;
    }
    v[s2.length] = prev;
  }
  return v[s2.length];
}

bool isCloseGuess(String guess, String target) {
  final g = guess.toLowerCase().trim();
  final t = target.toLowerCase().trim();
  if (g.isEmpty || g == t) return false;
  if (t.length >= 4 && g.length >= 3 && (t.contains(g) || g.contains(t))) return true;
  final maxDist = max(1, (t.length * 0.32).floor());
  return t.length >= 4 && levenshteinDistance(g, t) <= maxDist;
}

String maskWord(String word, Set<int> revealed) {
  final buf = StringBuffer();
  for (var i = 0; i < word.length; i++) {
    if (i > 0) buf.write(' ');
    final ch = word[i];
    if (ch == ' ') {
      buf.write(' ');
    } else if (revealed.contains(i)) {
      buf.write(ch.toUpperCase());
    } else {
      buf.write('_');
    }
  }
  return buf.toString();
}
