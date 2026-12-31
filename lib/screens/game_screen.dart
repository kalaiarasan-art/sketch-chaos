import 'package:flutter/material.dart';
import '../models/draw_action.dart';
import '../models/game_models.dart';
import '../services/game_controller.dart';
import '../services/native_bridge.dart';
import '../services/storage_service.dart';
import '../widgets/drawing_toolbar.dart';
import '../widgets/effects_overlay.dart';
import '../widgets/sketch_canvas.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.game});
  final GameController game;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final BrushSettings _settings = BrushSettings();
  final _chatCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _zoomEnabled = false;
  int _lastMsgCount = 0;

  @override
  void initState() {
    super.initState();
    widget.game.canvas.onPickColor = (_) => setState(() {});
  }

  @override
  void dispose() {
    _chatCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _sendGuess() {
    final t = _chatCtrl.text.trim();
    if (t.isEmpty) return;
    widget.game.sendChatOrGuess(t);
    _chatCtrl.clear();
  }

  Future<void> _saveRoundArt() async {
    final actions = widget.game.lastRoundActions.isNotEmpty
        ? widget.game.lastRoundActions
        : widget.game.canvas.actions;
    if (actions.isEmpty) return;
    final title = widget.game.lastRevealedWord.isNotEmpty
        ? widget.game.lastRevealedWord
        : (widget.game.myWord.isNotEmpty ? widget.game.myWord : 'Round Sketch');
    await StorageService.instance.saveDrawing(
      SavedDrawing(
        id: 'd_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        author: widget.game.currentDrawer?.name ?? StorageService.instance.profile.name,
        createdAt: DateTime.now(),
        backdrop: widget.game.canvas.backdrop,
        actions: List<DrawAction>.from(actions),
      ),
    );
    NativeBridge.playSound('correct');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved "$title" to Art Gallery!')),
      );
    }
  }

  void _openSabotageSheet() {
    final g = widget.game;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B32),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('⚡ Ink Sabotage Shop', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
                const Spacer(),
                Text('🪙 ${g.me?.coins ?? 0}', style: const TextStyle(color: Color(0xFFFFC847), fontWeight: FontWeight.w900)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SabotageType.values.map((s) {
                final canAfford = (g.me?.coins ?? 0) >= s.cost;
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    g.triggerSabotage(s);
                  },
                  child: Container(
                    width: (MediaQuery.of(ctx).size.width - 48) / 2,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: canAfford ? const Color(0xFF21294A) : Colors.white10,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: canAfford ? const Color(0xFFFF5C77).withValues(alpha: 0.6) : Colors.white12,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(s.emoji, style: const TextStyle(fontSize: 20)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                s.label,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                              ),
                            ),
                            Text('${s.cost}🪙', style: const TextStyle(color: Color(0xFFFFC847), fontSize: 11, fontWeight: FontWeight.w900)),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(s.desc, style: const TextStyle(color: Colors.white60, fontSize: 10.5)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.game,
      builder: (context, _) {
        final g = widget.game;
        if (g.messages.length != _lastMsgCount) {
          _lastMsgCount = g.messages.length;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollCtrl.hasClients) {
              _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
            }
          });
        }

        final showWord = g.isDrawer && g.myWord.isNotEmpty;
        final headerWord = g.phase == 'round_end'
            ? g.lastRevealedWord.toUpperCase()
            : (showWord ? g.myWord.toUpperCase() : (g.hintMask.isEmpty ? '...' : g.hintMask));

        return PopScope(
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) g.leaveSession();
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            body: AnimatedDoodleBackground(
              child: SafeArea(
                child: Stack(
                  children: [
                    Column(
                      children: [
                        // Top Game HUD
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 6, 10, 4),
                          child: Row(
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                                onPressed: () {
                                  g.leaveSession();
                                  Navigator.pop(context);
                                },
                              ),
                              // Round badge
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF232C50),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'R${g.roundNumber}/${g.totalRounds}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w800),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // Word / Hint pill
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: showWord ? const Color(0xFF3E1833) : const Color(0xFF1A2240),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: showWord ? const Color(0xFFFF5C77) : const Color(0xFF2EE6D6).withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: Text(
                                    headerWord,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: showWord ? const Color(0xFFFFC847) : Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: showWord ? 15 : 14,
                                      letterSpacing: showWord ? 1.0 : 2.2,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // Timer circle
                              Container(
                                width: 42,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: g.timeLeft <= 10 ? const Color(0xFFFF5C77) : const Color(0xFF232C50),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${g.timeLeft}s',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Compact Live Player Leaderboard Strip
                        SizedBox(
                          height: 46,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            scrollDirection: Axis.horizontal,
                            itemCount: g.players.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 6),
                            itemBuilder: (_, i) {
                              final p = g.players[i];
                              final drawing = p.id == g.drawerId;
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: p.guessed
                                      ? const Color(0xFF144234)
                                      : (drawing ? const Color(0xFF3E1C36) : const Color(0xFF19203B)),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: p.guessed
                                        ? const Color(0xFF3DF59A)
                                        : (drawing ? const Color(0xFFFF5C77) : Colors.white12),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AvatarBadge(avatarIndex: p.avatarIndex, size: 28),
                                    const SizedBox(width: 5),
                                    Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${p.name}${p.shielded ? "🛡️" : ""}${drawing ? "✏️" : ""}',
                                          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                                        ),
                                        Text(
                                          '${p.score} pts',
                                          style: const TextStyle(color: Color(0xFFFFC847), fontSize: 10, fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),

                        // Active Sabotage Warning Banner
                        if (g.activeSabotages.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF5C77).withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '⚡ SABOTAGE: ${g.activeSabotages.map((s) => "${s.type.emoji} ${s.type.label}").join(" • ")}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11.5),
                            ),
                          ),

                        // Main Canvas Arena
                        Expanded(
                          flex: g.isDrawer ? 5 : 4,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                SketchCanvas(
                                  controller: g.canvas,
                                  settings: _settings,
                                  interactive: g.isDrawer && g.phase == 'drawing',
                                  zoomEnabled: g.isDrawer && _zoomEnabled,
                                  activeSabotages: g.activeSabotages,
                                ),
                                // Hint button for drawer
                                if (g.isDrawer && g.phase == 'drawing')
                                  Positioned(
                                    right: 8,
                                    top: 8,
                                    child: GestureDetector(
                                      onTap: g.requestHint,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Text('💡 Hint', style: TextStyle(color: Color(0xFFFFC847), fontSize: 11, fontWeight: FontWeight.w800)),
                                      ),
                                    ),
                                  ),
                                // Word Choice Overlay
                                if (g.phase == 'choosing' && g.isDrawer)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xEA0E1120),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Text(
                                          'Pick a Secret Word!',
                                          style: TextStyle(color: Color(0xFFFFC847), fontSize: 20, fontWeight: FontWeight.w900),
                                        ),
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 10,
                                          alignment: WrapAlignment.center,
                                          children: g.wordChoices.map((w) {
                                            return FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor: const Color(0xFFFF5C77),
                                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                              ),
                                              onPressed: () => g.chooseWord(w),
                                              child: Text(w.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900)),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ),
                                  ),
                                // Round End Overlay
                                if (g.phase == 'round_end')
                                  Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xDE0E1120),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Text('The word was', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                        Text(
                                          g.lastRevealedWord.toUpperCase(),
                                          style: const TextStyle(color: Color(0xFFFFC847), fontSize: 28, fontWeight: FontWeight.w900),
                                        ),
                                        const SizedBox(height: 10),
                                        OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: const Color(0xFF2EE6D6),
                                            side: const BorderSide(color: Color(0xFF2EE6D6)),
                                          ),
                                          onPressed: _saveRoundArt,
                                          icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                                          label: const Text('Save to Gallery'),
                                        ),
                                      ],
                                    ),
                                  ),
                                // Game Over Podium Overlay
                                if (g.phase == 'game_over')
                                  _PodiumOverlay(
                                    podium: g.podium,
                                    onReplay: g.isHost ? g.startGame : null,
                                    onExit: () {
                                      g.leaveSession();
                                      Navigator.pop(context);
                                    },
                                  ),
                                FloatingReactionsLayer(reactions: g.reactions),
                              ],
                            ),
                          ),
                        ),

                        // Bottom Section: Drawing Tools (if drawer) OR Chat/Guess + Sabotage + Reactions
                        if (g.isDrawer && g.phase == 'drawing')
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            child: DrawingToolbar(
                              controller: g.canvas,
                              settings: _settings,
                              onSettingsChanged: () => setState(() {}),
                              zoomEnabled: _zoomEnabled,
                              onToggleZoom: () => setState(() => _zoomEnabled = !_zoomEnabled),
                            ),
                          )
                        else
                          Expanded(
                            flex: 2,
                            child: Container(
                              margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                              padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF151B32),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: const Color(0xFF2A345B)),
                              ),
                              child: Column(
                                children: [
                                  // Reactions + Sabotage bar
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 30,
                                          child: ListView(
                                            scrollDirection: Axis.horizontal,
                                            children: ['🔥', '😂', '🤯', '❤️', '👀', '👑', '🎨'].map((e) {
                                              return GestureDetector(
                                                onTap: () => g.sendReaction(e),
                                                child: Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                                  child: Text(e, style: const TextStyle(fontSize: 20)),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      ),
                                      if (g.mode == GameMode.sabotage && g.phase == 'drawing')
                                        GestureDetector(
                                          onTap: _openSabotageSheet,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(colors: [Color(0xFFFF5C77), Color(0xFFFF8C42)]),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '⚡ Sabotage (${g.me?.coins ?? 0}🪙)',
                                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const Divider(color: Colors.white12, height: 8),
                                  // Chat feed
                                  Expanded(
                                    child: ListView.builder(
                                      controller: _scrollCtrl,
                                      itemCount: g.messages.length,
                                      itemBuilder: (_, i) {
                                        final m = g.messages[i];
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 1.5),
                                          child: Text(
                                            m.isSystem ? m.text : '${m.from}: ${m.text}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: m.isSystem ? FontWeight.w700 : FontWeight.w500,
                                              color: m.isCorrect
                                                  ? const Color(0xFF3DF59A)
                                                  : m.isClose
                                                      ? const Color(0xFFFF8C42)
                                                      : m.isSystem
                                                          ? const Color(0xFFFFC847)
                                                          : Colors.white,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  // Guess input
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _chatCtrl,
                                          onSubmitted: (_) => _sendGuess(),
                                          style: const TextStyle(color: Colors.white, fontSize: 13.5),
                                          decoration: InputDecoration(
                                            isDense: true,
                                            hintText: g.hasGuessed ? 'You got it! Chat here...' : 'Type your guess...',
                                            hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                                            filled: true,
                                            fillColor: const Color(0xFF0D1122),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide.none,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(0xFF2EE6D6),
                                          foregroundColor: Colors.black,
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                        onPressed: _sendGuess,
                                        child: const Text('Send', style: TextStyle(fontWeight: FontWeight.w900)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    ConfettiBurst(triggerKey: g.confettiCounter),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PodiumOverlay extends StatelessWidget {
  const _PodiumOverlay({
    required this.podium,
    required this.onReplay,
    required this.onExit,
  });

  final List<Map<String, dynamic>> podium;
  final VoidCallback? onReplay;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xF20E1120),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🏆 Final Standings', style: TextStyle(color: Color(0xFFFFC847), fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: podium.length,
              itemBuilder: (_, i) {
                final p = podium[i];
                final medal = i == 0 ? '🥇' : (i == 1 ? '🥈' : (i == 2 ? '🥉' : '#${i + 1}'));
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: i == 0 ? const Color(0xFF3A2D11) : const Color(0xFF1A2240),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(medal, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      AvatarBadge(avatarIndex: (p['avatarIndex'] as num?)?.toInt() ?? 0, size: 28),
                      const SizedBox(width: 8),
                      Expanded(child: Text((p['name'] ?? '').toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
                      Text('${p['score']} pts', style: const TextStyle(color: Color(0xFFFFC847), fontWeight: FontWeight.w900)),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (onReplay != null)
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF5C77)),
                    onPressed: onReplay,
                    child: const Text('Play Again', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              if (onReplay != null) const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: onExit,
                  child: const Text('Home'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
