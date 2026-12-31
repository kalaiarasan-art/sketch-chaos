import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/native_bridge.dart';
import '../services/storage_service.dart';
import '../widgets/effects_overlay.dart';
import '../widgets/sketch_canvas.dart';
import 'studio_screen.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  Future<void> _export(BuildContext context, SavedDrawing d) async {
    final c = SketchCanvasController()
      ..setBackdrop(d.backdrop)
      ..loadActions(d.actions);
    final bytes = await c.exportPng();
    if (bytes == null) return;
    final ok = await NativeBridge.saveImage(bytes, 'sketch_${d.id}.png');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Saved "${d.title}" to Pictures/SketchChaos!' : 'Export failed.')),
      );
    }
  }

  Future<void> _share(SavedDrawing d) async {
    final c = SketchCanvasController()
      ..setBackdrop(d.backdrop)
      ..loadActions(d.actions);
    final bytes = await c.exportPng();
    if (bytes == null) return;
    await NativeBridge.shareImage(bytes, 'sketch_${d.id}.png', '"${d.title}" drawn on SketchChaos!');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: StorageService.instance,
      builder: (context, _) {
        final items = StorageService.instance.gallery;
        return Scaffold(
          body: AnimatedDoodleBackground(
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Text(
                          '🖼️ Art Gallery (${items.length})',
                          style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('🎨', style: TextStyle(fontSize: 52)),
                                const SizedBox(height: 8),
                                const Text('No masterpieces yet!', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                const Text('Save sketches from Pro Sketchpad or round ends.', style: TextStyle(color: Colors.white60, fontSize: 13)),
                                const SizedBox(height: 14),
                                FilledButton(
                                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF5C77)),
                                  onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const StudioScreen())),
                                  child: const Text('Open Sketchpad'),
                                ),
                              ],
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.86,
                            ),
                            itemCount: items.length,
                            itemBuilder: (_, i) {
                              final d = items[i];
                              final c = SketchCanvasController()
                                ..setBackdrop(d.backdrop)
                                ..loadActions(d.actions);
                              return GlowCard(
                                accent: d.isDaily ? const Color(0xFF3DF59A) : const Color(0xFF38BDF8),
                                padding: const EdgeInsets.all(8),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => StudioScreen(initialDrawing: d)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: IgnorePointer(
                                        child: SketchCanvas(
                                          controller: c,
                                          settings: BrushSettings(),
                                          interactive: false,
                                          borderRadius: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${d.isDaily ? "🔥 " : ""}${d.title}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            d.author,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(color: Colors.white54, fontSize: 10.5),
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => _export(context, d),
                                          child: const Padding(
                                            padding: EdgeInsets.all(3),
                                            child: Icon(Icons.download_rounded, size: 17, color: Color(0xFF2EE6D6)),
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => _share(d),
                                          child: const Padding(
                                            padding: EdgeInsets.all(3),
                                            child: Icon(Icons.share_rounded, size: 17, color: Color(0xFF9B6DFF)),
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => StorageService.instance.deleteDrawing(d.id),
                                          child: const Padding(
                                            padding: EdgeInsets.all(3),
                                            child: Icon(Icons.delete_outline_rounded, size: 17, color: Color(0xFFFF6B81)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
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
