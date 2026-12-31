import 'package:flutter/material.dart';
import '../data/word_packs.dart';
import '../models/game_models.dart';
import '../services/game_controller.dart';
import '../services/storage_service.dart';
import '../widgets/effects_overlay.dart';
import 'lobby_screen.dart';

class OnlineHubScreen extends StatefulWidget {
  const OnlineHubScreen({super.key, required this.game});
  final GameController game;

  @override
  State<OnlineHubScreen> createState() => _OnlineHubScreenState();
}

class _OnlineHubScreenState extends State<OnlineHubScreen> {
  final _urlCtrl = TextEditingController(text: '192.168.43.1:8787');
  final _codeCtrl = TextEditingController();
  GameMode _mode = GameMode.sabotage;
  final Set<String> _packs = {'classic', 'desi'};
  int _rounds = 3;
  int _duration = 70;
  bool _busy = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    final recent = StorageService.instance.profile.recentServers;
    if (recent.isNotEmpty) {
      _urlCtrl.text = recent.first;
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _hostLan() async {
    setState(() {
      _busy = true;
      _status = 'Starting free built-in server on your Wi-Fi / Hotspot...';
    });
    final ok = await widget.game.hostLanRoom(
      gameMode: _mode,
      selectedPacks: _packs.toList(),
      rounds: _rounds,
      duration: _duration,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => LobbyScreen(game: widget.game)));
    } else {
      setState(() => _status = widget.game.lastError ?? 'Could not start host.');
    }
  }

  Future<void> _connectAnd({required bool create}) async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      setState(() => _status = 'Enter a LAN IP (e.g. 192.168.1.10:8787) or free wss:// server URL.');
      return;
    }
    setState(() {
      _busy = true;
      _status = create ? 'Creating room...' : 'Joining room...';
    });
    final ok = await widget.game.connectOnline(
      url: url,
      code: _codeCtrl.text.trim().toUpperCase(),
      createRoom: create,
      gameMode: _mode,
      selectedPacks: _packs.toList(),
      rounds: _rounds,
      duration: _duration,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => LobbyScreen(game: widget.game)));
    } else {
      setState(() => _status = widget.game.lastError ?? 'Failed to connect.');
    }
  }

  void _showFreeServerGuide() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B31),
        title: const Text('Host Online for \$0 (Free!)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        content: const SingleChildScrollView(
          child: Text(
            '1) Instant Wi-Fi / Hotspot (Zero Setup)\n'
            '   Turn on your phone Hotspot or join the same Wi-Fi.\n'
            '   Tap "Host Free LAN / Hotspot Room"!\n'
            '   Friends join via APK or ANY browser using the IP shown in Lobby.\n\n'
            '2) Play Worldwide Over Internet (\$0/month)\n'
            '   The project includes a ready Node.js server in:\n'
            '   sketch_chaos/server/\n'
            '   Deploy it free on Render.com (free web service) or run it with Node/Termux.\n'
            '   Paste your wss://your-app.onrender.com URL here!\n\n'
            'No credit card, no Firebase bills, no forced sign-ups.',
            style: TextStyle(color: Colors.white70, height: 1.45, fontSize: 13),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Awesome!', style: TextStyle(color: Color(0xFF2EE6D6), fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recent = StorageService.instance.profile.recentServers;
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
                    const Expanded(
                      child: Text(
                        'Online & Free LAN Hub',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.help_outline_rounded, color: Color(0xFF2EE6D6)),
                      onPressed: _showFreeServerGuide,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  children: [
                    // 1. Instant Free LAN / Hotspot Host Card
                    GlowCard(
                      accent: const Color(0xFF3DF59A),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF12362B), Color(0xFF161E36)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Text('📡', style: TextStyle(fontSize: 24)),
                              SizedBox(width: 8),
                              Text('Host Right From Your Phone', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: Colors.white)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Zero internet cost! Starts a built-in server on your Wi-Fi or Hotspot. Friends join via APK OR their phone browser!',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            children: GameMode.values.map((m) {
                              return ChoiceChip(
                                label: Text(m.title, style: const TextStyle(fontSize: 11.5)),
                                selected: _mode == m,
                                selectedColor: const Color(0xFF3DF59A).withValues(alpha: 0.35),
                                backgroundColor: const Color(0xFF222B4D),
                                labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                onSelected: (_) => setState(() => _mode = m),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: kWordPacks.take(6).map((p) {
                              final sel = _packs.contains(p.id);
                              return FilterChip(
                                label: Text('${p.emoji} ${p.name}', style: const TextStyle(fontSize: 11)),
                                selected: sel,
                                selectedColor: const Color(0xFF2EE6D6).withValues(alpha: 0.3),
                                backgroundColor: const Color(0xFF1F2744),
                                labelStyle: const TextStyle(color: Colors.white),
                                onSelected: (v) => setState(() {
                                  if (v) {
                                    _packs.add(p.id);
                                  } else if (_packs.length > 1) {
                                    _packs.remove(p.id);
                                  }
                                }),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF3DF59A),
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: _busy ? null : _hostLan,
                              icon: const Icon(Icons.wifi_tethering_rounded),
                              label: const Text('Host Free LAN / Hotspot Room', style: TextStyle(fontWeight: FontWeight.w900)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. Join LAN or Free Online WebSocket Server
                    GlowCard(
                      accent: const Color(0xFF9B6DFF),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Text('🌍', style: TextStyle(fontSize: 22)),
                              SizedBox(width: 8),
                              Text('Join LAN or Free Online Server', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Paste a friend\'s Hotspot IP:8787 or your free Render.com wss:// server URL.',
                            style: TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _urlCtrl,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'Server URL or Host IP:Port',
                              labelStyle: const TextStyle(color: Colors.white60),
                              filled: true,
                              fillColor: const Color(0xFF0E1326),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          if (recent.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              children: recent
                                  .map((s) => ActionChip(
                                        label: Text(s, style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
                                        backgroundColor: const Color(0xFF21294A),
                                        onPressed: () => setState(() => _urlCtrl.text = s),
                                      ))
                                  .toList(),
                            ),
                          ],
                          const SizedBox(height: 10),
                          TextField(
                            controller: _codeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 4,
                            style: const TextStyle(color: Colors.white, letterSpacing: 4, fontWeight: FontWeight.w900),
                            decoration: InputDecoration(
                              counterText: '',
                              labelText: '4-Letter Room Code (optional for LAN)',
                              labelStyle: const TextStyle(color: Colors.white60, letterSpacing: 0),
                              filled: true,
                              fillColor: const Color(0xFF0E1326),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFFF5C77),
                                    padding: const EdgeInsets.symmetric(vertical: 13),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                                  ),
                                  onPressed: _busy ? null : () => _connectAnd(create: false),
                                  child: const Text('Join Room', style: TextStyle(fontWeight: FontWeight.w900)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF2EE6D6),
                                    side: const BorderSide(color: Color(0xFF2EE6D6)),
                                    padding: const EdgeInsets.symmetric(vertical: 13),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                                  ),
                                  onPressed: _busy ? null : () => _connectAnd(create: true),
                                  child: const Text('Create Online', style: TextStyle(fontWeight: FontWeight.w900)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_status != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F2747),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            if (_busy)
                              const Padding(
                                padding: EdgeInsets.only(right: 10),
                                child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                              ),
                            Expanded(child: Text(_status!, style: const TextStyle(color: Colors.white))),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
