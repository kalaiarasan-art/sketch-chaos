import 'dart:async';
import 'package:flutter/material.dart';
import '../models/draw_action.dart';
import '../models/game_models.dart';
import '../services/native_bridge.dart';
import '../services/storage_service.dart';
import '../widgets/drawing_toolbar.dart';
import '../widgets/effects_overlay.dart';
import '../widgets/sketch_canvas.dart';

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key, this.dailyPrompt, this.initialDrawing});

  final String? dailyPrompt;
  final SavedDrawing? initialDrawing;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  final SketchCanvasController _canvas = SketchCanvasController();
  final BrushSettings _settings = BrushSettings();
  bool _zoomEnabled = false;
  bool _replaying = false;
  int _replayCount = 0;
  Timer? _replayTimer;

  @override
  void initState() {
    super.initState();
    _canvas.onPickColor = (_) => setState(() {});
    if (widget.initialDrawing != null) {
      _canvas.setBackdrop(widget.initialDrawing!.backdrop);
      _canvas.loadActions(widget.initialDrawing!.actions);
    }
  }

  @override
  void dispose() {
    _replayTimer?.cancel();
    _canvas.dispose();
    super.dispose();
  }

  Future<void> _saveToGallery() async {
    if (_canvas.actions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draw something first!')),
      );
      return;
    }
    var title = widget.dailyPrompt ?? widget.initialDrawing?.title ?? '';
    if (title.isEmpty) {
      final ctrl = TextEditingController();
      final res = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF161B31),
          title: const Text('Name Your Artwork', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(hintText: 'e.g. Neon Dragon', hintStyle: TextStyle(color: Colors.white38)),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim().isEmpty ? 'My Sketch' : ctrl.text.trim()),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (res == null) return;
      title = res;
    }

    await StorageService.instance.saveDrawing(
      SavedDrawing(
        id: 'd_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        author: StorageService.instance.profile.name,
        createdAt: DateTime.now(),
        backdrop: _canvas.backdrop,
        actions: List<DrawAction>.from(_canvas.actions),
        isDaily: widget.dailyPrompt != null,
      ),
    );
    NativeBridge.playSound('correct');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.dailyPrompt != null
                ? '🔥 Daily Challenge saved! (+65 coins & streak updated!)'
                : 'Saved "$title" to Art Gallery!',
          ),
        ),
      );
    }
  }

  Future<void> _exportPng() async {
    final bytes = await _canvas.exportPng();
    if (bytes == null) return;
    final ok = await NativeBridge.saveImage(bytes, 'sketchchaos_${DateTime.now().millisecondsSinceEpoch}.png');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Saved PNG to Pictures/SketchChaos!' : 'Could not save PNG on this device.')),
      );
    }
  }

  Future<void> _sharePng() async {
    final bytes = await _canvas.exportPng();
    if (bytes == null) return;
    await NativeBridge.shareImage(
      bytes,
      'sketchchaos_${DateTime.now().millisecondsSinceEpoch}.png',
      widget.dailyPrompt != null
          ? 'My SketchChaos Daily Challenge: "${widget.dailyPrompt}"!'
          : 'Made with SketchChaos Pro Sketchpad!',
    );
  }

  void _toggleReplay() {
    if (_replaying) {
      _replayTimer?.cancel();
      setState(() => _replaying = false);
      return;
    }
    if (_canvas.actions.isEmpty) return;
    setState(() {
      _replaying = true;
      _replayCount = 0;
    });
    _replayTimer = Timer.periodic(const Duration(milliseconds: 110), (t) {
      if (_replayCount >= _canvas.actions.length) {
        t.cancel();
        if (mounted) setState(() => _replaying = false);
        return;
      }
      if (mounted) setState(() => _replayCount += 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedDoodleBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 8, 2),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.dailyPrompt != null ? '🔥 Daily Challenge' : 'Pro Sketchpad',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16.5),
                          ),
                          if (widget.dailyPrompt != null)
                            Text(
                              'Draw: "${widget.dailyPrompt!.toUpperCase()}"',
                              style: const TextStyle(color: Color(0xFF3DF59A), fontWeight: FontWeight.w700, fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Timelapse Replay',
                      icon: Icon(_replaying ? Icons.stop_rounded : Icons.play_circle_outline_rounded, color: const Color(0xFFFFC847)),
                      onPressed: _toggleReplay,
                    ),
                    IconButton(
                      tooltip: 'Export PNG to Photos',
                      icon: const Icon(Icons.download_rounded, color: Color(0xFF2EE6D6)),
                      onPressed: _exportPng,
                    ),
                    IconButton(
                      tooltip: 'Share PNG',
                      icon: const Icon(Icons.share_rounded, color: Color(0xFF9B6DFF)),
                      onPressed: _sharePng,
                    ),
                    IconButton(
                      tooltip: 'Save to Gallery',
                      icon: const Icon(Icons.bookmark_add_rounded, color: Color(0xFFFF5C77)),
                      onPressed: _saveToGallery,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                  child: SketchCanvas(
                    controller: _canvas,
                    settings: _settings,
                    interactive: !_replaying,
                    zoomEnabled: _zoomEnabled,
                    visibleActionCount: _replaying ? _replayCount : null,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: DrawingToolbar(
                  controller: _canvas,
                  settings: _settings,
                  onSettingsChanged: () => setState(() {}),
                  zoomEnabled: _zoomEnabled,
                  onToggleZoom: () => setState(() => _zoomEnabled = !_zoomEnabled),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
