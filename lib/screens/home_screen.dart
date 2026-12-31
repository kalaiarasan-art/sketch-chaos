import 'package:flutter/material.dart';
import '../data/word_packs.dart';
import '../models/game_models.dart';
import '../models/profile_models.dart';
import '../services/game_controller.dart';
import '../services/native_bridge.dart';
import '../services/storage_service.dart';
import '../widgets/effects_overlay.dart';
import 'gallery_screen.dart';
import 'game_screen.dart';
import 'online_hub_screen.dart';
import 'profile_screen.dart';
import 'studio_screen.dart';
import 'telephone_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GameController _game = GameController();

  @override
  void dispose() {
    _game.dispose();
    super.dispose();
  }

  void _openBotSetup() {
    GameMode mode = GameMode.sabotage;
    final packs = <String>{'classic', 'desi'};
    int rounds = 3;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B32),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) {
          final hasCustom = StorageService.instance.profile.customWords.isNotEmpty;
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🤖 Smart Bot Arena',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Play instantly offline against AI bots that sketch live vector art & guess smartly!',
                  style: TextStyle(fontSize: 12.5, color: Colors.white60),
                ),
                const SizedBox(height: 14),
                const Text('Game Mode', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: GameMode.values.map((m) {
                    final sel = mode == m;
                    return ChoiceChip(
                      label: Text(m.title),
                      selected: sel,
                      selectedColor: const Color(0xFFFF5C77),
                      backgroundColor: const Color(0xFF222B4D),
                      labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      onSelected: (_) => setM(() => mode = m),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('Word Packs', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...kWordPacks.map((p) {
                      final sel = packs.contains(p.id);
                      return FilterChip(
                        label: Text('${p.emoji} ${p.name}', style: const TextStyle(fontSize: 12)),
                        selected: sel,
                        selectedColor: const Color(0xFF2EE6D6).withValues(alpha: 0.35),
                        checkmarkColor: const Color(0xFF2EE6D6),
                        backgroundColor: const Color(0xFF222B4D),
                        labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        onSelected: (v) {
                          setM(() {
                            if (v) {
                              packs.add(p.id);
                            } else if (packs.length > 1) {
                              packs.remove(p.id);
                            }
                          });
                        },
                      );
                    }),
                    if (hasCustom)
                      FilterChip(
                        label: const Text('📝 My Custom Pack', style: TextStyle(fontSize: 12)),
                        selected: packs.contains('custom'),
                        selectedColor: const Color(0xFFFFC847).withValues(alpha: 0.35),
                        backgroundColor: const Color(0xFF222B4D),
                        labelStyle: const TextStyle(color: Colors.white),
                        onSelected: (v) => setM(() => v ? packs.add('custom') : packs.remove('custom')),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Rounds:', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    for (final r in [2, 3, 5])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('$r'),
                          selected: rounds == r,
                          selectedColor: const Color(0xFF9B6DFF),
                          backgroundColor: const Color(0xFF222B4D),
                          labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                          onSelected: (_) => setM(() => rounds = r),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFF5C77),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _game.startBotMatch(
                        gameMode: mode,
                        selectedPacks: packs.toList(),
                        rounds: rounds,
                      );
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => GameScreen(game: _game)),
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 24),
                    label: const Text('Start Match!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: StorageService.instance,
      builder: (context, _) {
        final prof = StorageService.instance.profile;
        final dailyWord = getDailyChallengeWord();
        final dailyDone = prof.lastDailyDate == getTodayKey();
        final claimableQuests = prof.dailyQuests.where((q) => q.done && !q.claimed).length;

        return Scaffold(
          body: AnimatedDoodleBackground(
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
                children: [
                  // Top Profile Bar
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          NativeBridge.hapticSelect();
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
                        },
                        child: Row(
                          children: [
                            AvatarBadge(avatarIndex: prof.avatarIndex, size: 46),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      prof.name,
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white),
                                    ),
                                    if (claimableQuests > 0) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFF5C77),
                                          borderRadius: BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          '$claimableQuests!',
                                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  'Lv.${prof.level} • ${prof.title}',
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF2EE6D6), fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F2747),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: const Color(0xFFFFC847).withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          children: [
                            const Text('🪙', style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 5),
                            Text(
                              '${prof.coins}',
                              style: const TextStyle(color: Color(0xFFFFC847), fontWeight: FontWeight.w900, fontSize: 13.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Hero Logo Banner
                  Center(
                    child: Column(
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFFFF5C77), Color(0xFFFFC847), Color(0xFF2EE6D6)],
                          ).createShader(bounds),
                          child: const Text(
                            'SketchChaos',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.8,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            '100% FREE • ONLINE • LAN HOST • PRO STUDIO',
                            style: TextStyle(fontSize: 10.5, letterSpacing: 1.0, fontWeight: FontWeight.w800, color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Primary Card: Online & Free LAN/Hotspot Multiplayer
                  GlowCard(
                    accent: const Color(0xFFFF5C77),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3E1833), Color(0xFF1F1C3D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    padding: const EdgeInsets.all(18),
                    onTap: () {
                      NativeBridge.playSound('pop');
                      NativeBridge.hapticMedium();
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => OnlineHubScreen(game: _game)),
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF5C77).withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFFF5C77)),
                          ),
                          child: const Text('🌐', style: TextStyle(fontSize: 30)),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Online & Free LAN Party',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Host from your phone (Wi-Fi/Hotspot + browser join!) or connect any free online server.',
                                style: TextStyle(fontSize: 12, color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Secondary Card: Smart Bot Arena (Instant Play!)
                  GlowCard(
                    accent: const Color(0xFF2EE6D6),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF113542), Color(0xFF17203A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    padding: const EdgeInsets.all(18),
                    onTap: () {
                      NativeBridge.playSound('pop');
                      NativeBridge.hapticLight();
                      _openBotSetup();
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2EE6D6).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFF2EE6D6)),
                          ),
                          child: const Text('🤖', style: TextStyle(fontSize: 30)),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Play Now vs Smart Bots',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Classic Blitz, Ink Sabotage & Speed Duel! Bots draw real art stroke-by-stroke.',
                                style: TextStyle(fontSize: 12, color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 2x2 Action Grid
                  Row(
                    children: [
                      Expanded(
                        child: GlowCard(
                          accent: const Color(0xFFFFC847),
                          onTap: () {
                            NativeBridge.playSound('pop');
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const TelephoneScreen()));
                          },
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('📞', style: TextStyle(fontSize: 28)),
                              SizedBox(height: 8),
                              Text('Telephone Relay', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
                              SizedBox(height: 2),
                              Text('Pass-and-play Draw → Guess → Draw!', style: TextStyle(fontSize: 11.5, color: Colors.white60)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GlowCard(
                          accent: const Color(0xFF9B6DFF),
                          onTap: () {
                            NativeBridge.playSound('pop');
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const StudioScreen()));
                          },
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('🖌️', style: TextStyle(fontSize: 28)),
                              SizedBox(height: 8),
                              Text('Pro Sketchpad', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
                              SizedBox(height: 2),
                              Text('12 brushes, symmetry, fill & PNG export!', style: TextStyle(fontSize: 11.5, color: Colors.white60)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Daily Sketch Challenge Banner
                  GlowCard(
                    accent: const Color(0xFF3DF59A),
                    onTap: () {
                      NativeBridge.playSound('pop');
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StudioScreen(dailyPrompt: dailyWord),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3DF59A).withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(dailyDone ? '✅' : '🔥', style: const TextStyle(fontSize: 24)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dailyDone ? 'Daily Challenge Completed!' : 'Daily Sketch Challenge',
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Colors.white),
                              ),
                              Text(
                                'Today: "${dailyWord.toUpperCase()}" • Streak: ${prof.dailyStreak}d',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF3DF59A), fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        const Text(
                          '+65🪙',
                          style: TextStyle(color: Color(0xFFFFC847), fontWeight: FontWeight.w900, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Bottom Mini Cards: Gallery & Profile/Quests
                  Row(
                    children: [
                      Expanded(
                        child: GlowCard(
                          accent: const Color(0xFF38BDF8),
                          padding: const EdgeInsets.all(12),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GalleryScreen())),
                          child: Row(
                            children: [
                              const Text('🖼️', style: TextStyle(fontSize: 22)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Art Gallery', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 13.5)),
                                    Text('${StorageService.instance.gallery.length} saved + replay', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GlowCard(
                          accent: const Color(0xFFEC4899),
                          padding: const EdgeInsets.all(12),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                          child: Row(
                            children: [
                              const Text('🏆', style: TextStyle(fontSize: 22)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Quests & Packs', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 13.5)),
                                    Text('${prof.unlockedAchievements.length}/${kAchievements.length} badges', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
