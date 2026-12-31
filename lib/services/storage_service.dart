import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../data/word_packs.dart';
import '../models/game_models.dart';
import '../models/profile_models.dart';
import 'native_bridge.dart';

class StorageService extends ChangeNotifier {
  static final StorageService instance = StorageService._();
  StorageService._();

  PlayerProfile profile = PlayerProfile();
  List<SavedDrawing> gallery = [];
  String? _dirPath;
  bool _loaded = false;

  Future<void> init() async {
    if (_loaded) return;
    _dirPath = await NativeBridge.getFilesDir();
    await _loadProfile();
    await _loadGallery();
    _ensureDailyQuests();
    NativeBridge.soundEnabled = profile.soundEnabled;
    NativeBridge.hapticsEnabled = profile.hapticsEnabled;
    _loaded = true;
    notifyListeners();
  }

  File get _profileFile => File('$_dirPath/sketchchaos_profile.json');
  File get _galleryFile => File('$_dirPath/sketchchaos_gallery.json');

  Future<void> _loadProfile() async {
    try {
      if (await _profileFile.exists()) {
        final raw = await _profileFile.readAsString();
        profile = PlayerProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {}
  }

  Future<void> saveProfile() async {
    NativeBridge.soundEnabled = profile.soundEnabled;
    NativeBridge.hapticsEnabled = profile.hapticsEnabled;
    notifyListeners();
    try {
      if (_dirPath != null) {
        await _profileFile.writeAsString(jsonEncode(profile.toJson()));
      }
    } catch (_) {}
  }

  Future<void> _loadGallery() async {
    try {
      if (await _galleryFile.exists()) {
        final raw = await _galleryFile.readAsString();
        final list = jsonDecode(raw) as List;
        gallery = list
            .map((e) => SavedDrawing.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (_) {}
  }

  Future<void> saveDrawing(SavedDrawing drawing) async {
    gallery.insert(0, drawing);
    if (gallery.length > 60) {
      gallery = gallery.sublist(0, 60);
    }
    profile.unlockAchievement('first_sketch');
    if (gallery.length >= 5) profile.unlockAchievement('gallery_5');
    if (drawing.isDaily) {
      final today = getTodayKey();
      if (profile.lastDailyDate != today) {
        profile.lastDailyDate = today;
        profile.dailyStreak += 1;
        profile.coins += 65;
        profile.xp += 80;
        profile.unlockAchievement('daily_1');
        bumpQuest('daily', 1);
      }
    }
    await saveProfile();
    await _persistGallery();
  }

  Future<void> deleteDrawing(String id) async {
    gallery.removeWhere((d) => d.id == id);
    notifyListeners();
    await _persistGallery();
  }

  Future<void> _persistGallery() async {
    try {
      if (_dirPath != null) {
        await _galleryFile.writeAsString(
          jsonEncode(gallery.map((g) => g.toJson()).toList()),
        );
      }
    } catch (_) {}
  }

  void _ensureDailyQuests() {
    final today = getTodayKey();
    if (profile.lastQuestDate != today || profile.dailyQuests.isEmpty) {
      profile.lastQuestDate = today;
      profile.dailyQuests = [
        DailyQuest(id: 'guess', title: 'Guess 3 words correctly', target: 3, progress: 0, rewardCoins: 55, rewardXp: 70),
        DailyQuest(id: 'match', title: 'Finish 1 match (Bots or Online)', target: 1, progress: 0, rewardCoins: 60, rewardXp: 80),
        DailyQuest(id: 'daily', title: 'Sketch the Daily Challenge', target: 1, progress: 0, rewardCoins: 65, rewardXp: 90),
      ];
      saveProfile();
    }
  }

  void bumpQuest(String id, int amount) {
    var changed = false;
    for (final q in profile.dailyQuests) {
      if (q.id == id && !q.done) {
        q.progress = (q.progress + amount).clamp(0, q.target);
        changed = true;
      }
    }
    if (changed) saveProfile();
  }

  void claimQuest(String id) {
    for (final q in profile.dailyQuests) {
      if (q.id == id && q.done && !q.claimed) {
        q.claimed = true;
        profile.coins += q.rewardCoins;
        profile.xp += q.rewardXp;
        if (profile.level >= 5) profile.unlockAchievement('level_5');
        NativeBridge.playSound('correct');
        NativeBridge.hapticMedium();
        saveProfile();
        return;
      }
    }
  }

  void recordRecentServer(String url) {
    final clean = url.trim();
    if (clean.isEmpty) return;
    final list = [clean, ...profile.recentServers.where((s) => s != clean)];
    profile.recentServers = list.take(6).toList();
    saveProfile();
  }
}
