import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/game_controller.dart';
import '../services/local_host_server.dart';
import '../services/native_bridge.dart';
import '../widgets/effects_overlay.dart';
import 'game_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key, required this.game});
  final GameController game;

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  bool _navigatedToGame = false;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_onGameUpdate);
  }

  @override
  void dispose() {
    widget.game.removeListener(_onGameUpdate);
    super.dispose();
  }

  void _onGameUpdate() {
    if (!mounted) return;
    if ((widget.game.phase == 'choosing' || widget.game.phase == 'drawing') && !_navigatedToGame) {
      _navigatedToGame = true;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => GameScreen(game: widget.game)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.game,
      builder: (context, _) {
        final g = widget.game;
        final isLan = g.sessionKind == SessionKind.lanHost;
        final ip = g.localIps.isNotEmpty ? g.localIps.first : '192.168.43.1';
        final browserUrl = 'http://$ip:${LocalHostServer.instance.port}';
        final shareText = isLan
            ? 'Join my SketchChaos game! Code: ${g.roomCode}\nAPK IP: $ip:${LocalHostServer.instance.port}\nOr open in browser: $browserUrl'
            : 'Join my SketchChaos room! Code: ${g.roomCode}\nServer: ${g.serverUrl ?? ""}';

        return Scaffold(
          body: AnimatedDoodleBackground(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white),
                          onPressed: () {
                            g.leaveSession();
                            Navigator.pop(context);
                          },
                        ),
                        Expanded(
                          child: Text(
                            g.roomName.isEmpty ? 'Waiting Lobby' : g.roomName,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.share_rounded, color: Color(0xFF2EE6D6)),
                          onPressed: () => NativeBridge.shareText(shareText),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GlowCard(
                      accent: const Color(0xFFFFC847),
                      child: Column(
                        children: [
                          const Text('ROOM CODE', style: TextStyle(fontSize: 11, color: Colors.white60, letterSpacing: 2, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          GestureDetector(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: g.roomCode));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Room code copied!')),
                              );
                            },
                            child: Text(
                              g.roomCode.isEmpty ? '----' : g.roomCode,
                              style: const TextStyle(fontSize: 38, letterSpacing: 8, fontWeight: FontWeight.w900, color: Color(0xFFFFC847)),
                            ),
                          ),
                          if (isLan) ...[
                            const Divider(color: Colors.white12, height: 18),
                            const Text('Friends with APK enter IP:', style: TextStyle(color: Colors.white60, fontSize: 11.5)),
                            SelectableText(
                              '$ip:${LocalHostServer.instance.port}',
                              style: const TextStyle(color: Color(0xFF3DF59A), fontWeight: FontWeight.w900, fontSize: 15),
                            ),
                            const SizedBox(height: 6),
                            const Text('Friends WITHOUT APK open in Chrome:', style: TextStyle(color: Colors.white60, fontSize: 11.5)),
                            SelectableText(
                              browserUrl,
                              style: const TextStyle(color: Color(0xFF2EE6D6), fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              Chip(
                                label: Text(g.mode.title, style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                                backgroundColor: const Color(0xFFFF5C77).withValues(alpha: 0.3),
                              ),
                              Chip(
                                label: Text('${g.totalRounds} rounds', style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                                backgroundColor: const Color(0xFF222B4D),
                              ),
                              Chip(
                                label: Text('${g.roundDuration}s draw', style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                                backgroundColor: const Color(0xFF222B4D),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          'Players (${g.players.length}/12)',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.separated(
                        itemCount: g.players.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final p = g.players[i];
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A213C),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: p.id == g.myId ? const Color(0xFF2EE6D6) : Colors.white12,
                              ),
                            ),
                            child: Row(
                              children: [
                                AvatarBadge(avatarIndex: p.avatarIndex, size: 38),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                                      Text(p.title, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                if (p.id == g.hostId)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFC847).withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: const Text('HOST 👑', style: TextStyle(color: Color(0xFFFFC847), fontSize: 10, fontWeight: FontWeight.w900)),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    if (g.isHost)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: g.players.length >= 2 ? const Color(0xFFFF5C77) : Colors.white24,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: g.players.length >= 2 ? g.startGame : null,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            g.players.length >= 2 ? 'Start Match!' : 'Waiting for at least 2 players...',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                          ),
                        ),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.all(10),
                        child: Text('Waiting for host to start...', style: TextStyle(color: Colors.white70)),
                      ),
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
