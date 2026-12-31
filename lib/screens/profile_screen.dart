import 'package:flutter/material.dart';
import '../models/profile_models.dart';
import '../services/native_bridge.dart';
import '../services/storage_service.dart';
import '../widgets/effects_overlay.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _nameCtrl;
  final TextEditingController _customWordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: StorageService.instance.profile.name);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _customWordCtrl.dispose();
    super.dispose();
  }

  void _addCustomWord() {
    final w = _customWordCtrl.text.trim();
    if (w.isEmpty) return;
    final p = StorageService.instance.profile;
    if (!p.customWords.contains(w)) {
      p.customWords = [...p.customWords, w];
      p.unlockAchievement('custom_pack');
      StorageService.instance.saveProfile();
      NativeBridge.playSound('pop');
    }
    _customWordCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: StorageService.instance,
      builder: (context, _) {
        final p = StorageService.instance.profile;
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
                          'Profile, Quests & Packs',
                          style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                      children: [
                        // Player Identity Card
                        GlowCard(
                          accent: const Color(0xFFFF5C77),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  AvatarBadge(avatarIndex: p.avatarIndex, size: 58),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _nameCtrl,
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                                      decoration: const InputDecoration(
                                        labelText: 'Nickname',
                                        labelStyle: TextStyle(color: Colors.white54, fontSize: 12),
                                        border: InputBorder.none,
                                      ),
                                      onSubmitted: (v) {
                                        p.name = v.trim().isEmpty ? 'Artist' : v.trim();
                                        StorageService.instance.saveProfile();
                                      },
                                    ),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2EE6D6), foregroundColor: Colors.black),
                                    onPressed: () {
                                      p.name = _nameCtrl.text.trim().isEmpty ? 'Artist' : _nameCtrl.text.trim();
                                      StorageService.instance.saveProfile();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Profile saved!')),
                                      );
                                    },
                                    child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w900)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Level ${p.level} • ${p.xpInLevel}/180 XP', style: const TextStyle(color: Color(0xFF2EE6D6), fontWeight: FontWeight.w800, fontSize: 12.5)),
                                  Text('🏆 ${p.wins}W • ${p.gamesPlayed}G • 🪙 ${p.coins}', style: const TextStyle(color: Color(0xFFFFC847), fontWeight: FontWeight.w800, fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: p.levelProgress,
                                  minHeight: 8,
                                  backgroundColor: Colors.white12,
                                  color: const Color(0xFF2EE6D6),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text('Choose Avatar', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: List.generate(kAvatars.length, (i) {
                                  final sel = p.avatarIndex == i;
                                  return GestureDetector(
                                    onTap: () {
                                      p.avatarIndex = i;
                                      NativeBridge.hapticSelect();
                                      StorageService.instance.saveProfile();
                                    },
                                    child: AvatarBadge(
                                      avatarIndex: i,
                                      size: 40,
                                      ringColor: sel ? const Color(0xFFFFC847) : Colors.white24,
                                    ),
                                  );
                                }),
                              ),
                              const SizedBox(height: 10),
                              const Text('Title', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: kTitles.map((t) {
                                  final sel = p.title == t;
                                  return ChoiceChip(
                                    label: Text(t, style: const TextStyle(fontSize: 11)),
                                    selected: sel,
                                    selectedColor: const Color(0xFF9B6DFF),
                                    backgroundColor: const Color(0xFF21294A),
                                    labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                    onSelected: (_) {
                                      p.title = t;
                                      StorageService.instance.saveProfile();
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Daily Quests
                        GlowCard(
                          accent: const Color(0xFF3DF59A),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('🎯 Daily Quests', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 8),
                              ...p.dailyQuests.map((q) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0E1326),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(q.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                                            Text('${q.progress}/${q.target} • +${q.rewardCoins}🪙 +${q.rewardXp} XP', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                          ],
                                        ),
                                      ),
                                      if (q.claimed)
                                        const Text('✅', style: TextStyle(fontSize: 18))
                                      else if (q.done)
                                        FilledButton(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: const Color(0xFF3DF59A),
                                            foregroundColor: Colors.black,
                                            visualDensity: VisualDensity.compact,
                                          ),
                                          onPressed: () => StorageService.instance.claimQuest(q.id),
                                          child: const Text('Claim', style: TextStyle(fontWeight: FontWeight.w900)),
                                        )
                                      else
                                        Text('${((q.progress / q.target) * 100).round()}%', style: const TextStyle(color: Color(0xFF2EE6D6), fontWeight: FontWeight.w800)),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Custom Word Pack Builder
                        GlowCard(
                          accent: const Color(0xFFFFC847),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('📝 Custom Word Pack', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 4),
                              const Text('Add inside jokes, friends\' names, or local themes to use in Bots & LAN rooms!', style: TextStyle(color: Colors.white60, fontSize: 11.5)),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _customWordCtrl,
                                      onSubmitted: (_) => _addCustomWord(),
                                      style: const TextStyle(color: Colors.white),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: 'Add a word...',
                                        hintStyle: const TextStyle(color: Colors.white38),
                                        filled: true,
                                        fillColor: const Color(0xFF0E1326),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFC847), foregroundColor: Colors.black),
                                    onPressed: _addCustomWord,
                                    child: const Text('Add', style: TextStyle(fontWeight: FontWeight.w900)),
                                  ),
                                ],
                              ),
                              if (p.customWords.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: p.customWords.map((w) {
                                    return Chip(
                                      label: Text(w, style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                                      backgroundColor: const Color(0xFF222B4D),
                                      deleteIconColor: const Color(0xFFFF6B81),
                                      onDeleted: () {
                                        p.customWords = p.customWords.where((x) => x != w).toList();
                                        StorageService.instance.saveProfile();
                                      },
                                    );
                                  }).toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Achievements
                        GlowCard(
                          accent: const Color(0xFF9B6DFF),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('🏅 Achievements (${p.unlockedAchievements.length}/${kAchievements.length})', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: kAchievements.map((b) {
                                  final unlocked = p.unlockedAchievements.contains(b.id);
                                  return Container(
                                    width: (MediaQuery.of(context).size.width - 76) / 2,
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: unlocked ? const Color(0xFF261D46) : const Color(0xFF0E1326),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: unlocked ? const Color(0xFF9B6DFF) : Colors.white10,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Text(unlocked ? b.emoji : '🔒', style: const TextStyle(fontSize: 20)),
                                        const SizedBox(width: 7),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(b.title, style: TextStyle(color: unlocked ? Colors.white : Colors.white38, fontWeight: FontWeight.w800, fontSize: 11.5)),
                                              Text(b.desc, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 9.5)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Audio / Haptics settings
                        GlowCard(
                          accent: const Color(0xFF38BDF8),
                          child: Column(
                            children: [
                              SwitchListTile(
                                title: const Text('Synthesized Sound FX', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                                value: p.soundEnabled,
                                activeThumbColor: const Color(0xFF2EE6D6),
                                onChanged: (v) {
                                  p.soundEnabled = v;
                                  StorageService.instance.saveProfile();
                                },
                              ),
                              SwitchListTile(
                                title: const Text('Haptic Feedback', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                                value: p.hapticsEnabled,
                                activeThumbColor: const Color(0xFF2EE6D6),
                                onChanged: (v) {
                                  p.hapticsEnabled = v;
                                  StorageService.instance.saveProfile();
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
