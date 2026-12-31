import 'package:flutter/material.dart';
import '../data/word_packs.dart';
import '../models/draw_action.dart';
import '../models/game_models.dart';
import '../services/native_bridge.dart';
import '../services/storage_service.dart';
import '../widgets/drawing_toolbar.dart';
import '../widgets/effects_overlay.dart';
import '../widgets/sketch_canvas.dart';

class TelephoneScreen extends StatefulWidget {
  const TelephoneScreen({super.key});

  @override
  State<TelephoneScreen> createState() => _TelephoneScreenState();
}

class _TelephoneScreenState extends State<TelephoneScreen> {
  // Phases: setup | handoff | turn | reveal
  String _phase = 'setup';
  final _namesCtrl = TextEditingController(text: 'Player 1, Player 2, Player 3, Player 4');
  final _guessCtrl = TextEditingController();
  final SketchCanvasController _canvas = SketchCanvasController();
  final BrushSettings _settings = BrushSettings();
  List<String> _players = [];
  int _turn = 0;
  final List<RelayEntry> _chain = [];

  @override
  void dispose() {
    _namesCtrl.dispose();
    _guessCtrl.dispose();
    _canvas.dispose();
    super.dispose();
  }

  void _startRelay() {
    final parsed = _namesCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parsed.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter at least 2 player names separated by commas.')),
      );
      return;
    }
    _players = parsed.take(8).toList();
    _chain.clear();
    _turn = 0;
    final seed = pickWordChoices(['classic', 'chaos'], count: 1).first;
    _chain.add(RelayEntry(playerName: 'Prompt', isDrawing: false, text: seed));
    _canvas.clear(notifyRemote: false);
    _guessCtrl.clear();
    setState(() => _phase = 'handoff');
    NativeBridge.playSound('start');
  }

  bool get _isDrawTurn => _turn.isEven;

  void _submitTurn() {
    final player = _players[_turn];
    if (_isDrawTurn) {
      if (_canvas.actions.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Draw something first!')),
        );
        return;
      }
      _chain.add(RelayEntry(
        playerName: player,
        isDrawing: true,
        actions: List<DrawAction>.from(_canvas.actions),
        backdrop: _canvas.backdrop,
      ));
      _canvas.clear(notifyRemote: false);
    } else {
      final guess = _guessCtrl.text.trim();
      if (guess.isEmpty) return;
      _chain.add(RelayEntry(playerName: player, isDrawing: false, text: guess));
      _guessCtrl.clear();
    }

    _turn += 1;
    if (_turn >= _players.length) {
      StorageService.instance.profile.unlockAchievement('relay_1');
      StorageService.instance.profile.xp += 60;
      StorageService.instance.profile.coins += 35;
      StorageService.instance.saveProfile();
      NativeBridge.playSound('fanfare');
      setState(() => _phase = 'reveal');
    } else {
      NativeBridge.playSound('pop');
      setState(() => _phase = 'handoff');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedDoodleBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      '📞 Telephone Relay',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _phase == 'setup'
                    ? _buildSetup()
                    : _phase == 'handoff'
                        ? _buildHandoff()
                        : _phase == 'turn'
                            ? _buildTurn()
                            : _buildReveal(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSetup() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GlowCard(
            accent: const Color(0xFFFFC847),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pass & Play Party Mode', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 6),
                const Text(
                  'One phone! Alternate Drawing → Guessing → Drawing. Watch how hilariously the idea mutates at the end!',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _namesCtrl,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Player Names (comma separated)',
                    labelStyle: const TextStyle(color: Colors.white60),
                    filled: true,
                    fillColor: const Color(0xFF0D1122),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFC847),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _startRelay,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Start Telephone Relay!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHandoff() {
    final name = _players[_turn];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlowCard(
          accent: const Color(0xFFFF5C77),
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🙈', style: TextStyle(fontSize: 54)),
              const SizedBox(height: 10),
              Text('Pass phone to $name', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(
                _isDrawTurn ? 'Your mission: DRAW the prompt!' : 'Your mission: GUESS the drawing!',
                style: const TextStyle(color: Color(0xFF2EE6D6), fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5C77),
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  if (!_isDrawTurn) {
                    _canvas.loadActions(_chain.last.actions ?? const []);
                    _canvas.setBackdrop(_chain.last.backdrop);
                  } else {
                    _canvas.clear(notifyRemote: false);
                  }
                  setState(() => _phase = 'turn');
                },
                child: const Text("I'm Ready! Reveal", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTurn() {
    final prev = _chain.last;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2240),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFFC847).withValues(alpha: 0.5)),
            ),
            child: Text(
              _isDrawTurn ? 'Draw: "${prev.text?.toUpperCase()}"' : 'What did ${prev.playerName} draw?',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFFFC847), fontWeight: FontWeight.w900, fontSize: 17),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SketchCanvas(
              controller: _canvas,
              settings: _settings,
              interactive: _isDrawTurn,
            ),
          ),
          const SizedBox(height: 8),
          if (_isDrawTurn) ...[
            DrawingToolbar(
              controller: _canvas,
              settings: _settings,
              onSettingsChanged: () => setState(() {}),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF3DF59A),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _submitTurn,
                child: const Text('Done Drawing → Next Player', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _guessCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Write your guess...',
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: const Color(0xFF151B32),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5C77),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _submitTurn,
                  child: const Text('Submit', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReveal() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Center(
          child: Text('😂 The Big Reveal!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFFFFC847))),
        ),
        const SizedBox(height: 12),
        ..._chain.map((e) {
          if (!e.isDrawing) {
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1A2240),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2EE6D6).withValues(alpha: 0.45)),
              ),
              child: Row(
                children: [
                  const Text('💬', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.playerName, style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w700)),
                        Text('"${e.text}"', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          final c = SketchCanvasController()
            ..setBackdrop(e.backdrop)
            ..loadActions(e.actions ?? const []);
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF151B32),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFF5C77).withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('🎨 ${e.playerName} drew:', style: const TextStyle(color: Color(0xFFFFC847), fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                SizedBox(
                  height: 210,
                  child: SketchCanvas(controller: c, settings: BrushSettings(), interactive: false),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFFF5C77),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: () => setState(() => _phase = 'setup'),
          child: const Text('Play Another Chain!', style: TextStyle(fontWeight: FontWeight.w900)),
        ),
      ],
    );
  }
}
