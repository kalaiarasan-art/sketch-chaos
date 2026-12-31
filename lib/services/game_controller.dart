import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../data/bot_art_library.dart';
import '../data/word_packs.dart';
import '../models/draw_action.dart';
import '../models/game_models.dart';
import '../widgets/sketch_canvas.dart';
import 'local_host_server.dart';
import 'native_bridge.dart';
import 'storage_service.dart';

enum SessionKind { idle, bots, lanHost, onlineClient }

class GameController extends ChangeNotifier {
  GameController();

  final SketchCanvasController canvas = SketchCanvasController();
  final _rng = Random();

  SessionKind sessionKind = SessionKind.idle;
  WebSocket? _ws;
  String? serverUrl;
  List<String> localIps = [];
  String? lastError;
  bool connecting = false;

  // Room & Match state
  String roomCode = '';
  String roomName = '';
  String hostId = '';
  String myId = 'me';
  GameMode mode = GameMode.classic;
  List<String> packIds = ['classic'];
  int totalRounds = 3;
  int roundDuration = 70;
  String phase = 'lobby'; // lobby | choosing | drawing | round_end | game_over
  int roundNumber = 1;
  String? drawerId;
  int timeLeft = 0;
  String hintMask = '';
  String myWord = '';
  String lastRevealedWord = '';
  List<String> wordChoices = [];
  List<PlayerInfo> players = [];
  List<ChatMessage> messages = [];
  List<FloatingReaction> reactions = [];
  List<ActiveSabotage> activeSabotages = [];
  List<Map<String, dynamic>> podium = [];
  List<DrawAction> lastRoundActions = [];
  int confettiCounter = 0;
  int myCorrectThisMatch = 0;
  DateTime? _roundStartedAt;

  // Timers for Bot Mode & Reaction cleanup
  Timer? _tickTimer;
  Timer? _phaseTimer;
  Timer? _botDrawTimer;
  Timer? _botGuessTimer;
  Timer? _reactionPruneTimer;
  int _botTurnIdx = 0;
  Set<int> _botRevealed = {};

  bool get isDrawer => drawerId == myId;
  bool get isHost => hostId == myId || sessionKind == SessionKind.bots || sessionKind == SessionKind.lanHost;
  bool get hasGuessed => players.any((p) => p.id == myId && p.guessed);

  PlayerInfo? get me => players.where((p) => p.id == myId).firstOrNull;
  PlayerInfo? get currentDrawer => players.where((p) => p.id == drawerId).firstOrNull;

  bool hasSabotage(SabotageType t) =>
      activeSabotages.any((s) => s.type == t && s.isActive);

  void attachCanvasCallbacks() {
    canvas.onStrokeStart = (action) {
      if (isDrawer && phase == 'drawing' && _ws != null) {
        _send({'type': 'stroke_add', 'action': action.toJson()});
      }
    };
    canvas.onStrokeUpdate = (action) {
      if (isDrawer && phase == 'drawing' && _ws != null) {
        _send({'type': 'stroke_update', 'action': action.toJson()});
      }
    };
    canvas.onStrokeEnd = (action) {
      if (isDrawer && phase == 'drawing' && _ws != null) {
        _send({'type': 'stroke_update', 'action': action.toJson()});
      }
    };
    canvas.onUndo = () {
      if (isDrawer && _ws != null) _send({'type': 'canvas_undo'});
    };
    canvas.onClear = () {
      if (isDrawer && _ws != null) _send({'type': 'canvas_clear'});
    };
    canvas.onSync = (actions) {
      if (isDrawer && _ws != null) {
        _send({'type': 'canvas_sync', 'actions': actions.map((a) => a.toJson()).toList()});
      }
    };
  }

  void _ensureReactionPruner() {
    _reactionPruneTimer ??= Timer.periodic(const Duration(milliseconds: 220), (_) {
      final now = DateTime.now();
      final beforeR = reactions.length;
      reactions.removeWhere((r) => now.difference(r.createdAt).inMilliseconds > 2200);
      final beforeS = activeSabotages.length;
      activeSabotages.removeWhere((s) => !s.isActive);
      if (reactions.length != beforeR || activeSabotages.length != beforeS) {
        notifyListeners();
      }
    });
  }

  // -------------------- BOT SOLO MODE --------------------
  void startBotMatch({
    required GameMode gameMode,
    required List<String> selectedPacks,
    int rounds = 3,
  }) {
    leaveSession();
    attachCanvasCallbacks();
    _ensureReactionPruner();
    sessionKind = SessionKind.bots;
    mode = gameMode;
    packIds = selectedPacks.isEmpty ? ['classic'] : List<String>.from(selectedPacks);
    totalRounds = rounds;
    roundDuration = gameMode == GameMode.duel ? 45 : 65;
    roomCode = 'BOTS';
    roomName = 'Smart Bot Arena';
    myId = 'me';
    hostId = 'me';
    roundNumber = 1;
    _botTurnIdx = 0;
    myCorrectThisMatch = 0;
    messages.clear();
    reactions.clear();
    activeSabotages.clear();
    podium.clear();

    final prof = StorageService.instance.profile;
    players = [
      PlayerInfo(
        id: 'me',
        name: prof.name,
        avatarIndex: prof.avatarIndex,
        colorHex: prof.avatar.colorHex,
        title: prof.title,
        coins: 80,
      ),
      PlayerInfo(id: 'b1', name: 'DoodleNova', avatarIndex: 6, colorHex: '#EC4899', isBot: true, coins: 70, title: 'Neon Ninja'),
      PlayerInfo(id: 'b2', name: 'PixelFox', avatarIndex: 0, colorHex: '#FF6B4A', isBot: true, coins: 70, title: 'Brush Bandit'),
      PlayerInfo(id: 'b3', name: 'InkyOwl', avatarIndex: 9, colorHex: '#A78BFA', isBot: true, coins: 70, title: 'Color Wizard'),
      if (gameMode != GameMode.duel)
        PlayerInfo(id: 'b4', name: 'TurboPengu', avatarIndex: 7, colorHex: '#38BDF8', isBot: true, coins: 70, title: 'Sketch Sprinter'),
    ];
    _addSystem('🤖 Smart Bot Arena ready! Get hyped!');
    NativeBridge.playSound('start');
    _startNextBotTurn();
    notifyListeners();
  }

  void _startNextBotTurn() {
    _cancelBotTimers();
    if (_botTurnIdx >= players.length) {
      _botTurnIdx = 0;
      roundNumber += 1;
    }
    if (roundNumber > totalRounds) {
      _finishBotMatch();
      return;
    }
    for (final p in players) {
      p.guessed = false;
    }
    canvas.clear(notifyRemote: false);
    activeSabotages.clear();
    _botRevealed = {};
    final drawer = players[_botTurnIdx];
    drawerId = drawer.id;
    _botTurnIdx += 1;
    myWord = '';
    hintMask = '';

    if (drawer.id == myId) {
      phase = 'choosing';
      wordChoices = pickWordChoices(
        packIds,
        customWords: StorageService.instance.profile.customWords,
        count: 3,
      );
      timeLeft = 15;
      _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        timeLeft -= 1;
        if (timeLeft <= 0) {
          chooseWord(wordChoices.isNotEmpty ? wordChoices.first : 'rocket');
        }
        notifyListeners();
      });
    } else {
      phase = 'choosing';
      timeLeft = 2;
      _addSystem('🎨 ${drawer.name} is picking a secret word...');
      _phaseTimer = Timer(const Duration(milliseconds: 1400), () {
        final pick = pickWordChoices(
          packIds,
          preferWords: BotArtLibrary.supportedWords,
          count: 1,
        ).first;
        _beginBotDrawingPhase(pick, isHumanDrawing: false);
      });
    }
    notifyListeners();
  }

  void _beginBotDrawingPhase(String word, {required bool isHumanDrawing}) {
    _cancelBotTimers();
    myWord = word.toLowerCase().trim();
    phase = 'drawing';
    timeLeft = roundDuration;
    _roundStartedAt = DateTime.now();
    _botRevealed = {};
    hintMask = maskWord(myWord, _botRevealed);
    canvas.clear(notifyRemote: false);
    canvas.setBackdrop(CanvasBackdrop.paper);
    NativeBridge.playSound('start');

    if (isHumanDrawing) {
      _addSystem('✏️ Your turn! Draw "$myWord"!');
      _scheduleBotGuessers(myWord);
    } else {
      final d = currentDrawer;
      _addSystem('👀 ${d?.name ?? "Bot"} is drawing! Guess fast for bonus coins!');
      _streamBotDrawing(myWord);
      _scheduleBotReactions();
    }

    final r1 = (roundDuration * 0.58).floor();
    final r2 = (roundDuration * 0.30).floor();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      timeLeft -= 1;
      if (timeLeft <= 10 && timeLeft > 0) NativeBridge.playSound('tick');
      if (timeLeft == r1 || timeLeft == r2) {
        _revealBotHintLetter();
      }
      if (mode == GameMode.sabotage && isHumanDrawing && timeLeft == roundDuration - 16 && _rng.nextBool()) {
        _triggerRandomBotSabotage();
      }
      if (timeLeft <= 0) {
        _endBotTurn('timeout');
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void _revealBotHintLetter() {
    final cand = <int>[];
    for (var i = 0; i < myWord.length; i++) {
      if (myWord[i] != ' ' && !_botRevealed.contains(i)) cand.add(i);
    }
    if (cand.length > 1) {
      _botRevealed.add(cand[_rng.nextInt(cand.length)]);
      hintMask = maskWord(myWord, _botRevealed);
    }
  }

  void _streamBotDrawing(String word) {
    final script = BotArtLibrary.actionsForWord(word);
    int actionIdx = 0;
    int pointIdx = 1;
    DrawAction? active;

    _botDrawTimer = Timer.periodic(const Duration(milliseconds: 140), (timer) {
      if (phase != 'drawing' || actionIdx >= script.length) {
        timer.cancel();
        return;
      }
      final src = script[actionIdx];
      if (src.tool.isShape || src.points.length <= 2) {
        canvas.addAction(src, notifyRemote: false);
        actionIdx += 1;
        pointIdx = 1;
        active = null;
      } else {
        if (active == null) {
          active = DrawAction(
            id: 'bot_${src.id}',
            tool: src.tool,
            color: src.color,
            size: src.size,
            opacity: src.opacity,
            filled: src.filled,
            symmetry: src.symmetry,
            points: [src.points.first],
          );
          canvas.addAction(active!, notifyRemote: false);
          pointIdx = 1;
        } else {
          if (pointIdx < src.points.length) {
            active!.points.add(src.points[pointIdx]);
            canvas.upsertRemoteAction(active!);
            pointIdx += 1;
          } else {
            actionIdx += 1;
            active = null;
          }
        }
      }
    });
  }

  void _scheduleBotGuessers(String word) {
    final bots = players.where((p) => p.isBot).toList()..shuffle(_rng);
    int step = 0;
    final funnyWrong = ['potato?', 'looks like a cloud', 'cheese?', 'dragon!', 'abstract art 😂', 'hmm banana?', 'is that a boat?'];

    _botGuessTimer = Timer.periodic(const Duration(milliseconds: 3400), (timer) {
      if (phase != 'drawing') {
        timer.cancel();
        return;
      }
      if (canvas.actions.isEmpty) return;
      final remaining = bots.where((b) => !b.guessed).toList();
      if (remaining.isEmpty) {
        timer.cancel();
        return;
      }
      final bot = remaining[_rng.nextInt(remaining.length)];
      step += 1;
      // Bots guess more reliably once more strokes hit the canvas
      final chance = (canvas.actions.length * 0.16) + (step * 0.14);
      if (chance >= 0.65 && _rng.nextDouble() < chance.clamp(0.25, 0.85)) {
        bot.guessed = true;
        bot.streak += 1;
        final ratio = (timeLeft / roundDuration).clamp(0.2, 1.0);
        final pts = (160 + 280 * ratio).round();
        bot.score += pts;
        bot.coins += 22;
        final human = me;
        if (human != null) {
          human.score += 75;
          human.coins += 15;
        }
        messages.add(ChatMessage(
          text: '🎉 ${bot.name} guessed it! (+$pts)',
          isSystem: true,
          isCorrect: true,
        ));
        NativeBridge.playSound('correct');
        _spawnReaction(['🔥', '👏', '🎨', '✨'][_rng.nextInt(4)], bot.name);
        if (players.where((p) => p.id != drawerId).every((p) => p.guessed)) {
          _endBotTurn('all_guessed');
        }
      } else {
        messages.add(ChatMessage(
          from: bot.name,
          colorHex: bot.colorHex,
          text: funnyWrong[_rng.nextInt(funnyWrong.length)],
        ));
      }
      notifyListeners();
    });
  }

  void _scheduleBotReactions() {
    _botGuessTimer = Timer.periodic(const Duration(seconds: 7), (timer) {
      if (phase != 'drawing') {
        timer.cancel();
        return;
      }
      final bots = players.where((p) => p.isBot).toList();
      if (bots.isEmpty) return;
      final b = bots[_rng.nextInt(bots.length)];
      const emojis = ['👀', '🤔', '🔥', '😂', '🎨'];
      _spawnReaction(emojis[_rng.nextInt(emojis.length)], b.name);
      notifyListeners();
    });
  }

  void _triggerRandomBotSabotage() {
    final bots = players.where((p) => p.isBot && p.coins >= 40).toList();
    if (bots.isEmpty) return;
    final bot = bots[_rng.nextInt(bots.length)];
    final options = [SabotageType.mirror, SabotageType.fog, SabotageType.shake, SabotageType.shuffle];
    final pick = options[_rng.nextInt(options.length)];
    bot.coins -= pick.cost;
    final human = me;
    if (human != null && human.shielded) {
      human.shielded = false;
      _addSystem('🛡️ Your Ink Shield blocked ${bot.name}\'s ${pick.label}!');
      notifyListeners();
      return;
    }
    activeSabotages.add(ActiveSabotage(
      type: pick,
      fromName: bot.name,
      expiresAt: DateTime.now().add(const Duration(seconds: 6)),
    ));
    NativeBridge.playSound('sabotage');
    NativeBridge.hapticHeavy();
    _addSystem('⚡ ${bot.name} hit you with ${pick.emoji} ${pick.label}!');
    notifyListeners();
  }

  void _endBotTurn(String reason) {
    _cancelBotTimers();
    lastRevealedWord = myWord;
    lastRoundActions = List<DrawAction>.from(canvas.actions);
    phase = 'round_end';
    _addSystem('Round ended! Word was "${myWord.toUpperCase()}".');
    notifyListeners();
    _phaseTimer = Timer(const Duration(seconds: 5), () {
      if (sessionKind == SessionKind.bots) _startNextBotTurn();
    });
  }

  void _finishBotMatch() {
    _cancelBotTimers();
    phase = 'game_over';
    final sorted = List<PlayerInfo>.from(players)..sort((a, b) => b.score.compareTo(a.score));
    podium = sorted
        .map((p) => {'id': p.id, 'name': p.name, 'score': p.score, 'avatarIndex': p.avatarIndex, 'colorHex': p.colorHex})
        .toList();
    final prof = StorageService.instance.profile;
    prof.gamesPlayed += 1;
    prof.xp += 85 + myCorrectThisMatch * 25;
    prof.coins += 40 + myCorrectThisMatch * 12;
    if (sorted.isNotEmpty && sorted.first.id == myId) {
      prof.wins += 1;
      prof.coins += 60;
      prof.unlockAchievement('first_win');
      confettiCounter += 1;
    }
    if (prof.level >= 5) prof.unlockAchievement('level_5');
    StorageService.instance.bumpQuest('match', 1);
    StorageService.instance.saveProfile();
    NativeBridge.playSound('fanfare');
    notifyListeners();
  }

  // -------------------- LAN HOST (ZERO COST!) --------------------
  Future<bool> hostLanRoom({
    required GameMode gameMode,
    required List<String> selectedPacks,
    int rounds = 3,
    int duration = 70,
  }) async {
    leaveSession();
    attachCanvasCallbacks();
    _ensureReactionPruner();
    connecting = true;
    lastError = null;
    notifyListeners();

    final prof = StorageService.instance.profile;
    final ok = await LocalHostServer.instance.start(
      mode: gameMode.id,
      packIds: selectedPacks,
      customWords: prof.customWords,
      totalRounds: rounds,
      roundDuration: duration,
      roomName: "${prof.name}'s Room",
    );
    if (!ok) {
      connecting = false;
      lastError = 'Could not start local host server.';
      notifyListeners();
      return false;
    }
    localIps = await NativeBridge.getLocalIps();
    prof.unlockAchievement('host_1');
    await StorageService.instance.saveProfile();

    final connected = await connectOnline(
      url: 'ws://127.0.0.1:${LocalHostServer.instance.port}',
      code: LocalHostServer.instance.roomCode,
      createRoom: false,
      asLanHost: true,
    );
    if (connected) {
      sessionKind = SessionKind.lanHost;
      roomCode = LocalHostServer.instance.roomCode;
      serverUrl = localIps.isNotEmpty
          ? 'ws://${localIps.first}:${LocalHostServer.instance.port}'
          : 'ws://127.0.0.1:${LocalHostServer.instance.port}';
      notifyListeners();
    }
    return connected;
  }

  // -------------------- ONLINE WEBSOCKET CLIENT --------------------
  Future<bool> connectOnline({
    required String url,
    String code = '',
    bool createRoom = false,
    bool isPublic = true,
    GameMode gameMode = GameMode.classic,
    List<String> selectedPacks = const ['classic'],
    int rounds = 3,
    int duration = 70,
    bool asLanHost = false,
  }) async {
    if (!asLanHost) leaveSession();
    attachCanvasCallbacks();
    _ensureReactionPruner();
    connecting = true;
    lastError = null;
    notifyListeners();

    var normalized = url.trim();
    if (!normalized.startsWith('ws://') && !normalized.startsWith('wss://')) {
      normalized = 'ws://$normalized';
    }
    final prof = StorageService.instance.profile;
    try {
      _ws = await WebSocket.connect(normalized).timeout(const Duration(seconds: 7));
      sessionKind = asLanHost ? SessionKind.lanHost : SessionKind.onlineClient;
      serverUrl = normalized;
      if (!asLanHost) StorageService.instance.recordRecentServer(normalized);

      _ws!.listen(
        (raw) => _handleServerMessage(raw.toString()),
        onDone: () {
          if (sessionKind != SessionKind.idle) {
            _addSystem('Disconnected from room.');
            notifyListeners();
          }
        },
        onError: (_) {
          lastError = 'Connection error.';
          notifyListeners();
        },
      );

      if (createRoom) {
        _send({
          'type': 'create_room',
          'name': prof.name,
          'avatarIndex': prof.avatarIndex,
          'colorHex': prof.avatar.colorHex,
          'title': prof.title,
          'isPublic': isPublic,
          'mode': gameMode.id,
          'packIds': selectedPacks,
          'totalRounds': rounds,
          'roundDuration': duration,
        });
      } else {
        _send({
          'type': 'join_room',
          'code': code.toUpperCase().trim(),
          'name': prof.name,
          'avatarIndex': prof.avatarIndex,
          'colorHex': prof.avatar.colorHex,
          'title': prof.title,
        });
      }
      connecting = false;
      notifyListeners();
      return true;
    } catch (e) {
      connecting = false;
      lastError = 'Could not connect to $normalized';
      notifyListeners();
      return false;
    }
  }

  void _handleServerMessage(String raw) {
    Map<String, dynamic> m;
    try {
      m = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return;
    }
    final type = m['type'];
    if (type == 'error') {
      lastError = (m['message'] ?? 'Error').toString();
      _addSystem('⚠️ $lastError');
    } else if (type == 'joined') {
      myId = (m['playerId'] ?? '').toString();
      _applyRoomState(Map<String, dynamic>.from(m['room'] as Map));
      final existing = (m['strokes'] as List?) ?? const [];
      canvas.loadActions(existing.map((e) => DrawAction.fromJson(Map<String, dynamic>.from(e as Map))).toList());
      messages.clear();
      _addSystem('Joined room $roomCode!');
    } else if (type == 'room_state') {
      _applyRoomState(Map<String, dynamic>.from(m['room'] as Map));
    } else if (type == 'word_choices') {
      wordChoices = ((m['choices'] as List?) ?? const []).map((e) => e.toString()).toList();
      phase = 'choosing';
    } else if (type == 'secret_word') {
      myWord = (m['word'] ?? '').toString();
    } else if (type == 'round_started') {
      drawerId = (m['drawerId'] ?? '').toString();
      roundNumber = (m['roundNumber'] as num?)?.toInt() ?? 1;
      totalRounds = (m['totalRounds'] as num?)?.toInt() ?? totalRounds;
      hintMask = (m['hintMask'] ?? '').toString();
      timeLeft = (m['duration'] as num?)?.toInt() ?? roundDuration;
      if (drawerId != myId) myWord = '';
      phase = 'drawing';
      _roundStartedAt = DateTime.now();
      activeSabotages.clear();
      canvas.clear(notifyRemote: false);
      NativeBridge.playSound('start');
    } else if (type == 'tick') {
      timeLeft = (m['timeLeft'] as num?)?.toInt() ?? timeLeft;
      if (m['hintMask'] != null) hintMask = m['hintMask'].toString();
      if (timeLeft <= 10 && timeLeft > 0) NativeBridge.playSound('tick');
    } else if (type == 'stroke_add') {
      canvas.addAction(DrawAction.fromJson(Map<String, dynamic>.from(m['action'] as Map)), notifyRemote: false);
    } else if (type == 'stroke_update') {
      canvas.upsertRemoteAction(DrawAction.fromJson(Map<String, dynamic>.from(m['action'] as Map)));
    } else if (type == 'canvas_undo') {
      canvas.undo(notifyRemote: false);
    } else if (type == 'canvas_clear') {
      canvas.clear(notifyRemote: false);
    } else if (type == 'canvas_sync') {
      final list = ((m['actions'] as List?) ?? const [])
          .map((e) => DrawAction.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      canvas.loadActions(list);
    } else if (type == 'correct_guess') {
      final name = (m['name'] ?? '').toString();
      final pts = (m['points'] as num?)?.toInt() ?? 0;
      messages.add(ChatMessage(text: '🎉 $name guessed it! (+$pts)', isSystem: true, isCorrect: true));
      NativeBridge.playSound('correct');
      if (m['playerId'] == myId) {
        confettiCounter += 1;
        myCorrectThisMatch += 1;
        _recordGuessAchievement((m['streak'] as num?)?.toInt() ?? 1);
      }
    } else if (type == 'round_ended') {
      lastRevealedWord = (m['word'] ?? '').toString();
      lastRoundActions = List<DrawAction>.from(canvas.actions);
      phase = 'round_end';
      if (m['room'] is Map) _applyRoomState(Map<String, dynamic>.from(m['room'] as Map));
      _addSystem('Round ended! Word was "${lastRevealedWord.toUpperCase()}".');
    } else if (type == 'reaction') {
      _spawnReaction((m['emoji'] ?? '🔥').toString(), (m['from'] ?? '').toString());
    } else if (type == 'sabotage') {
      final sType = SabotageType.fromId(m['kind'] as String?);
      if (sType != null) {
        final dur = (m['duration'] as num?)?.toInt() ?? 7;
        activeSabotages.add(ActiveSabotage(
          type: sType,
          fromName: (m['from'] ?? '').toString(),
          expiresAt: DateTime.now().add(Duration(seconds: dur)),
        ));
        NativeBridge.playSound('sabotage');
        NativeBridge.hapticHeavy();
      }
    } else if (type == 'chat') {
      final isClose = m['close'] == true;
      if (isClose) NativeBridge.playSound('close');
      messages.add(ChatMessage(
        text: (m['text'] ?? '').toString(),
        from: m['from'] as String?,
        colorHex: m['colorHex'] as String?,
        isSystem: m['system'] == true,
        isClose: isClose,
      ));
    } else if (type == 'game_over') {
      phase = 'game_over';
      podium = ((m['podium'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final prof = StorageService.instance.profile;
      prof.gamesPlayed += 1;
      prof.xp += 90 + myCorrectThisMatch * 25;
      prof.coins += 45 + myCorrectThisMatch * 12;
      if (podium.isNotEmpty && podium.first['id'] == myId) {
        prof.wins += 1;
        prof.unlockAchievement('first_win');
        confettiCounter += 1;
      }
      StorageService.instance.bumpQuest('match', 1);
      StorageService.instance.saveProfile();
      NativeBridge.playSound('fanfare');
    }
    notifyListeners();
  }

  void _applyRoomState(Map<String, dynamic> r) {
    roomCode = (r['code'] ?? roomCode).toString();
    roomName = (r['name'] ?? roomName).toString();
    hostId = (r['hostId'] ?? hostId).toString();
    mode = GameMode.fromId(r['mode'] as String?);
    packIds = ((r['packIds'] as List?) ?? packIds).map((e) => e.toString()).toList();
    totalRounds = (r['totalRounds'] as num?)?.toInt() ?? totalRounds;
    roundDuration = (r['roundDuration'] as num?)?.toInt() ?? roundDuration;
    phase = (r['phase'] ?? phase).toString();
    roundNumber = (r['roundNumber'] as num?)?.toInt() ?? roundNumber;
    drawerId = r['drawerId'] as String?;
    timeLeft = (r['timeLeft'] as num?)?.toInt() ?? timeLeft;
    if (r['hintMask'] != null) hintMask = r['hintMask'].toString();
    players = ((r['players'] as List?) ?? const [])
        .map((e) => PlayerInfo.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // -------------------- SHARED PLAYER ACTIONS --------------------
  void startGame() {
    if (sessionKind == SessionKind.bots) {
      startBotMatch(gameMode: mode, selectedPacks: packIds, rounds: totalRounds);
      return;
    }
    _send({'type': 'start_game'});
  }

  void chooseWord(String word) {
    if (sessionKind == SessionKind.bots) {
      _beginBotDrawingPhase(word, isHumanDrawing: true);
      return;
    }
    myWord = word;
    _send({'type': 'choose_word', 'word': word});
    notifyListeners();
  }

  void requestHint() {
    if (!isDrawer || phase != 'drawing') return;
    if (sessionKind == SessionKind.bots) {
      _revealBotHintLetter();
      notifyListeners();
      return;
    }
    _send({'type': 'hint_request'});
  }

  void sendChatOrGuess(String rawText) {
    final text = rawText.trim();
    if (text.isEmpty) return;

    if (sessionKind != SessionKind.bots) {
      _send({'type': 'chat', 'text': text});
      return;
    }

    // Bot mode evaluation
    final human = me;
    if (human == null) return;
    if (phase == 'drawing' && !isDrawer && !human.guessed) {
      if (text.toLowerCase() == myWord.toLowerCase()) {
        human.guessed = true;
        human.streak += 1;
        final ratio = (timeLeft / roundDuration).clamp(0.15, 1.0);
        final mult = human.streak >= 3 ? 1.5 : human.streak == 2 ? 1.25 : 1.0;
        final pts = ((150 + 350 * ratio) * mult).round();
        human.score += pts;
        human.coins += 25 + (20 * ratio).round();
        myCorrectThisMatch += 1;
        confettiCounter += 1;
        messages.add(ChatMessage(text: '🎉 You guessed "$myWord"! (+$pts)', isSystem: true, isCorrect: true));
        NativeBridge.playSound('correct');
        NativeBridge.hapticMedium();
        _recordGuessAchievement(human.streak);
        _endBotTurn('guessed');
        return;
      }
      if (isCloseGuess(text, myWord)) {
        NativeBridge.playSound('close');
        messages.add(ChatMessage(text: '🔥 "$text" is burning hot!', isSystem: true, isClose: true));
        notifyListeners();
        return;
      }
      NativeBridge.playSound('wrong');
    }
    messages.add(ChatMessage(from: human.name, colorHex: human.colorHex, text: text));
    notifyListeners();
  }

  void _recordGuessAchievement(int streak) {
    final prof = StorageService.instance.profile;
    prof.correctGuesses += 1;
    if (streak >= 3) prof.unlockAchievement('streak_3');
    if (prof.correctGuesses >= 15) prof.unlockAchievement('guesses_15');
    if (_roundStartedAt != null && DateTime.now().difference(_roundStartedAt!).inSeconds <= 12) {
      prof.unlockAchievement('fast_guess');
    }
    StorageService.instance.bumpQuest('guess', 1);
    StorageService.instance.saveProfile();
  }

  void sendReaction(String emoji) {
    NativeBridge.playSound('reaction');
    NativeBridge.hapticSelect();
    if (sessionKind == SessionKind.bots) {
      _spawnReaction(emoji, me?.name ?? 'You');
      notifyListeners();
      return;
    }
    _send({'type': 'reaction', 'emoji': emoji});
  }

  void triggerSabotage(SabotageType type) {
    final human = me;
    if (human == null || phase != 'drawing' || mode != GameMode.sabotage) return;
    if (human.coins < type.cost) {
      _addSystem('Need ${type.cost} coins for ${type.label}!');
      notifyListeners();
      return;
    }
    final prof = StorageService.instance.profile;
    prof.sabotagesTriggered += 1;
    if (prof.sabotagesTriggered >= 5) prof.unlockAchievement('chaos_5');
    StorageService.instance.saveProfile();

    if (sessionKind != SessionKind.bots) {
      _send({'type': 'sabotage', 'kind': type.id});
      return;
    }
    human.coins -= type.cost;
    if (type == SabotageType.shield) {
      human.shielded = true;
      _addSystem('🛡️ Ink Shield active! Next sabotage blocked.');
    } else {
      activeSabotages.add(ActiveSabotage(
        type: type,
        fromName: human.name,
        expiresAt: DateTime.now().add(const Duration(seconds: 7)),
      ));
      NativeBridge.playSound('sabotage');
      NativeBridge.hapticHeavy();
      _addSystem('⚡ You unleashed ${type.emoji} ${type.label}!');
    }
    notifyListeners();
  }

  void _spawnReaction(String emoji, String from) {
    reactions.add(FloatingReaction(
      id: '${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(999)}',
      emoji: emoji,
      from: from,
      xFrac: 0.1 + _rng.nextDouble() * 0.78,
      createdAt: DateTime.now(),
    ));
  }

  void _addSystem(String text) {
    messages.add(ChatMessage(text: text, isSystem: true));
    if (messages.length > 60) messages.removeAt(0);
  }

  void _send(Map<String, dynamic> msg) {
    try {
      _ws?.add(jsonEncode(msg));
    } catch (_) {}
  }

  void _cancelBotTimers() {
    _tickTimer?.cancel();
    _phaseTimer?.cancel();
    _botDrawTimer?.cancel();
    _botGuessTimer?.cancel();
  }

  void leaveSession() {
    _cancelBotTimers();
    _ws?.close();
    _ws = null;
    if (sessionKind == SessionKind.lanHost) {
      LocalHostServer.instance.stop();
    }
    sessionKind = SessionKind.idle;
    activeSabotages.clear();
    reactions.clear();
    messages.clear();
    players.clear();
    phase = 'lobby';
    notifyListeners();
  }

  @override
  void dispose() {
    leaveSession();
    _reactionPruneTimer?.cancel();
    canvas.dispose();
    super.dispose();
  }
}
