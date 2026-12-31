import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/draw_action.dart';
import '../models/game_models.dart';

class BrushSettings {
  BrushSettings({
    this.tool = DrawToolType.pen,
    this.color = const Color(0xFF111827),
    this.size = 7.0,
    this.opacity = 1.0,
    this.symmetry = SymmetryMode.off,
    this.filled = false,
    this.pressureAware = true,
    this.stamp = StampType.star,
    this.showGrid = false,
  });

  DrawToolType tool;
  Color color;
  double size;
  double opacity;
  SymmetryMode symmetry;
  bool filled;
  bool pressureAware;
  StampType stamp;
  bool showGrid;
}

class SketchCanvasController extends ChangeNotifier {
  final List<DrawAction> actions = [];
  final List<DrawAction> _redoStack = [];
  DrawAction? previewAction;
  CanvasBackdrop backdrop = CanvasBackdrop.paper;
  bool _dirtyFill = false;

  // Raster cache for fast real scanline flood-fill rendering
  ui.Image? _fillSnapshot;
  int _lastFillActionCount = -1;

  VoidCallback? onChanged;
  void Function(DrawAction action)? onStrokeStart;
  void Function(DrawAction action)? onStrokeUpdate;
  void Function(DrawAction action)? onStrokeEnd;
  VoidCallback? onUndo;
  VoidCallback? onClear;
  void Function(List<DrawAction> actions)? onSync;
  void Function(Color color)? onPickColor;

  void setBackdrop(CanvasBackdrop b) {
    backdrop = b;
    _invalidateFill();
    notifyListeners();
  }

  void _invalidateFill() {
    _dirtyFill = true;
    _fillSnapshot = null;
    _lastFillActionCount = -1;
  }

  void addAction(DrawAction action, {bool notifyRemote = false}) {
    actions.add(action);
    _redoStack.clear();
    if (action.tool == DrawToolType.fill) _invalidateFill();
    notifyListeners();
    onChanged?.call();
    if (notifyRemote) onStrokeStart?.call(action);
  }

  void upsertRemoteAction(DrawAction action) {
    final idx = actions.indexWhere((a) => a.id == action.id);
    if (idx >= 0) {
      actions[idx] = action;
    } else {
      actions.add(action);
    }
    if (action.tool == DrawToolType.fill) _invalidateFill();
    notifyListeners();
  }

  void undo({bool notifyRemote = true}) {
    if (actions.isEmpty) return;
    _redoStack.add(actions.removeLast());
    _invalidateFill();
    notifyListeners();
    onChanged?.call();
    if (notifyRemote) onUndo?.call();
  }

  bool get canUndo => actions.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  void redo({bool notifyRemote = true}) {
    if (_redoStack.isEmpty) return;
    actions.add(_redoStack.removeLast());
    _invalidateFill();
    notifyListeners();
    onChanged?.call();
    if (notifyRemote) onSync?.call(List<DrawAction>.from(actions));
  }

  void clear({bool notifyRemote = true}) {
    if (actions.isEmpty) return;
    actions.clear();
    _redoStack.clear();
    previewAction = null;
    _invalidateFill();
    notifyListeners();
    onChanged?.call();
    if (notifyRemote) onClear?.call();
  }

  void loadActions(List<DrawAction> list, {bool notifyRemote = false}) {
    actions
      ..clear()
      ..addAll(list);
    _redoStack.clear();
    previewAction = null;
    _invalidateFill();
    notifyListeners();
    if (notifyRemote) onSync?.call(List<DrawAction>.from(actions));
  }

  void setPreview(DrawAction? action) {
    previewAction = action;
    notifyListeners();
  }

  void refresh() => notifyListeners();

  Future<Color?> sampleColorAt(Offset norm, Size size) async {
    try {
      final w = 240;
      final h = max(120, (240 * (size.height / max(1, size.width))).round());
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      _paintCanvasContent(
        canvas,
        Size(w.toDouble(), h.toDouble()),
        actions,
        backdrop,
        false,
        null,
      );
      final pic = recorder.endRecording();
      final img = await pic.toImage(w, h);
      final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return null;
      final px = (norm.dx * (w - 1)).round().clamp(0, w - 1);
      final py = (norm.dy * (h - 1)).round().clamp(0, h - 1);
      final i = (py * w + px) * 4;
      return Color.fromARGB(
        255,
        data.getUint8(i),
        data.getUint8(i + 1),
        data.getUint8(i + 2),
      );
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> exportPng({int width = 1024, int height = 768}) async {
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final size = Size(width.toDouble(), height.toDouble());
      _paintCanvasContent(canvas, size, actions, backdrop, false, null);
      final pic = recorder.endRecording();
      final img = await pic.toImage(width, height);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  void markPainted() {
    _dirtyFill = false;
    _lastFillActionCount = actions.length;
  }

  bool get needsFillRebuild => _dirtyFill || _lastFillActionCount != actions.length;
  ui.Image? get fillSnapshot => _fillSnapshot;
  set fillSnapshot(ui.Image? img) => _fillSnapshot = img;
}

class SketchCanvas extends StatefulWidget {
  const SketchCanvas({
    super.key,
    required this.controller,
    required this.settings,
    this.interactive = true,
    this.zoomEnabled = false,
    this.activeSabotages = const [],
    this.sabotageShuffle = false,
    this.sabotageShake = false,
    this.visibleActionCount,
    this.borderRadius = 18,
  });

  final SketchCanvasController controller;
  final BrushSettings settings;
  final bool interactive;
  final bool zoomEnabled;
  final List<ActiveSabotage> activeSabotages;
  final bool sabotageShuffle;
  final bool sabotageShake;
  final int? visibleActionCount;
  final double borderRadius;

  @override
  State<SketchCanvas> createState() => _SketchCanvasState();
}

class _SketchCanvasState extends State<SketchCanvas> with SingleTickerProviderStateMixin {
  DrawAction? _activeStroke;
  DateTime? _lastMoveTime;
  Offset? _lastNormPos;
  int _lastNetSendMs = 0;
  final _rng = Random();
  late final AnimationController _vfxController;
  final TransformationController _transformCtrl = TransformationController();
  Size _canvasSize = const Size(400, 300);

  @override
  void initState() {
    super.initState();
    _vfxController = AnimationController(vsync: this, duration: const Duration(seconds: 4))
      ..repeat();
  }

  @override
  void dispose() {
    _vfxController.dispose();
    _transformCtrl.dispose();
    super.dispose();
  }

  bool _hasSabotage(SabotageType t) =>
      widget.activeSabotages.any((s) => s.type == t && s.isActive);

  Offset _toNorm(Offset local) {
    final x = (local.dx / max(1.0, _canvasSize.width)).clamp(0.0, 1.0);
    final y = (local.dy / max(1.0, _canvasSize.height)).clamp(0.0, 1.0);
    return Offset(x, y);
  }

  Color _effectiveColor() {
    if (widget.sabotageShuffle || _hasSabotage(SabotageType.shuffle)) {
      const chaotic = [
        Color(0xFFFF5C77),
        Color(0xFF2EE6D6),
        Color(0xFFFFC847),
        Color(0xFF9B6DFF),
        Color(0xFF3DF59A),
        Color(0xFF3B82F6),
        Color(0xFFFF8C42),
      ];
      return chaotic[_rng.nextInt(chaotic.length)];
    }
    return widget.settings.color;
  }

  void _onPointerDown(PointerDownEvent e) async {
    if (!widget.interactive || widget.zoomEnabled) return;
    var norm = _toNorm(e.localPosition);
    final tool = widget.settings.tool;

    if (tool == DrawToolType.eyedropper) {
      final sampled = await widget.controller.sampleColorAt(norm, _canvasSize);
      if (sampled != null) {
        widget.settings.color = sampled;
        widget.controller.onPickColor?.call(sampled);
      }
      return;
    }

    if (widget.sabotageShake || _hasSabotage(SabotageType.shake)) {
      norm = Offset(
        (norm.dx + (_rng.nextDouble() - 0.5) * 0.03).clamp(0, 1),
        (norm.dy + (_rng.nextDouble() - 0.5) * 0.03).clamp(0, 1),
      );
    }

    final id = 'a_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(999)}';
    final color = _effectiveColor();

    if (tool == DrawToolType.fill || tool == DrawToolType.stamp) {
      final action = DrawAction(
        id: id,
        tool: tool,
        color: color.toARGB32(),
        size: widget.settings.size,
        opacity: widget.settings.opacity,
        points: [DrawPoint(norm.dx, norm.dy)],
        symmetry: tool == DrawToolType.stamp ? widget.settings.symmetry : SymmetryMode.off,
        seed: _rng.nextInt(999999),
        stampIndex: widget.settings.stamp.index,
      );
      widget.controller.addAction(action, notifyRemote: true);
      return;
    }

    final pVal = widget.settings.pressureAware
        ? (e.pressure > 0.01 && e.pressure != 1.0 ? e.pressure.clamp(0.3, 1.35) : 0.72)
        : 0.75;

    final startPoint = DrawPoint(norm.dx, norm.dy, p: pVal);
    _activeStroke = DrawAction(
      id: id,
      tool: tool,
      color: color.toARGB32(),
      size: widget.settings.size,
      opacity: widget.settings.opacity,
      points: tool.isShape ? [startPoint, startPoint] : [startPoint],
      symmetry: widget.settings.symmetry,
      filled: widget.settings.filled,
      seed: _rng.nextInt(999999),
    );
    _lastMoveTime = DateTime.now();
    _lastNormPos = norm;

    if (tool.isShape) {
      widget.controller.setPreview(_activeStroke);
    } else {
      widget.controller.addAction(_activeStroke!, notifyRemote: true);
    }
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!widget.interactive || widget.zoomEnabled || _activeStroke == null) return;
    var norm = _toNorm(e.localPosition);

    if (widget.sabotageShake || _hasSabotage(SabotageType.shake)) {
      norm = Offset(
        (norm.dx + (_rng.nextDouble() - 0.5) * 0.028).clamp(0, 1),
        (norm.dy + (_rng.nextDouble() - 0.5) * 0.028).clamp(0, 1),
      );
    }

    final now = DateTime.now();
    double pressure = 0.72;
    if (widget.settings.pressureAware && _lastMoveTime != null && _lastNormPos != null) {
      if (e.pressure > 0.01 && e.pressure != 1.0) {
        pressure = e.pressure.clamp(0.28, 1.4);
      } else {
        final dt = max(8, now.difference(_lastMoveTime!).inMilliseconds);
        final dist = (norm - _lastNormPos!).distance;
        final speed = dist / (dt / 1000.0); // norm units / sec
        pressure = (1.15 - speed * 0.42).clamp(0.38, 1.15);
      }
    }
    _lastMoveTime = now;
    _lastNormPos = norm;

    if (_activeStroke!.tool.isShape) {
      _activeStroke!.points[1] = DrawPoint(norm.dx, norm.dy, p: pressure);
      widget.controller.setPreview(_activeStroke);
      return;
    }

    // Filter ultra-tiny jitter for crisp compressed strokes
    final last = _activeStroke!.points.last;
    if ((Offset(last.x, last.y) - norm).distance < 0.0025) return;
    _activeStroke!.points.add(DrawPoint(norm.dx, norm.dy, p: pressure));
    widget.controller.refresh();

    final ms = now.millisecondsSinceEpoch;
    if (ms - _lastNetSendMs >= 28) {
      _lastNetSendMs = ms;
      widget.controller.onStrokeUpdate?.call(_activeStroke!);
    }
  }

  void _onPointerUp(PointerUpEvent e) {
    if (_activeStroke == null) return;
    final done = _activeStroke!;
    _activeStroke = null;
    if (done.tool.isShape) {
      widget.controller.setPreview(null);
      widget.controller.addAction(done, notifyRemote: true);
    } else {
      widget.controller.onStrokeEnd?.call(done);
    }
  }

  void _onPointerCancel(PointerCancelEvent e) {
    _activeStroke = null;
    widget.controller.setPreview(null);
  }

  @override
  Widget build(BuildContext context) {
    final mirror = _hasSabotage(SabotageType.mirror);
    final spin = _hasSabotage(SabotageType.spin);
    final fog = _hasSabotage(SabotageType.fog);
    final spotlight = _hasSabotage(SabotageType.spotlight);

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: LayoutBuilder(
        builder: (context, constraints) {
          _canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
          return AnimatedBuilder(
            animation: Listenable.merge([widget.controller, _vfxController]),
            builder: (context, _) {
              final t = _vfxController.value;
              final rawActions = widget.controller.actions;
              final visibleActions = widget.visibleActionCount != null
                  ? rawActions.take(widget.visibleActionCount!.clamp(0, rawActions.length)).toList()
                  : rawActions;

              Widget core = Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _SketchPainter(
                      actions: visibleActions,
                      preview: widget.controller.previewAction,
                      backdrop: widget.controller.backdrop,
                      showGrid: widget.settings.showGrid,
                    ),
                    size: Size.infinite,
                  ),
                  if (fog) CustomPaint(painter: _FogOverlayPainter(t), size: Size.infinite),
                  if (spotlight)
                    CustomPaint(painter: _SpotlightOverlayPainter(t), size: Size.infinite),
                ],
              );

              if (mirror) {
                core = Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(-1, 1, 1),
                  child: core,
                );
              }
              if (spin) {
                core = Transform.rotate(
                  angle: sin(t * pi * 2) * 0.25 + pi,
                  child: core,
                );
              }

              Widget interactiveSurface = Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _onPointerDown,
                onPointerMove: _onPointerMove,
                onPointerUp: _onPointerUp,
                onPointerCancel: _onPointerCancel,
                child: core,
              );

              if (widget.zoomEnabled) {
                interactiveSurface = InteractiveViewer(
                  transformationController: _transformCtrl,
                  minScale: 1.0,
                  maxScale: 3.5,
                  panEnabled: true,
                  scaleEnabled: true,
                  child: core,
                );
              }

              return DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.controller.backdrop.bg,
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  border: Border.all(color: Colors.white24, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x44000000),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: interactiveSurface,
              );
            },
          );
        },
      ),
    );
  }
}

class _SketchPainter extends CustomPainter {
  _SketchPainter({
    required this.actions,
    required this.preview,
    required this.backdrop,
    required this.showGrid,
  });

  final List<DrawAction> actions;
  final DrawAction? preview;
  final CanvasBackdrop backdrop;
  final bool showGrid;

  @override
  void paint(Canvas canvas, Size size) {
    _paintCanvasContent(canvas, size, actions, backdrop, showGrid, preview);
  }

  @override
  bool shouldRepaint(covariant _SketchPainter oldDelegate) => true;
}

void _paintCanvasContent(
  Canvas canvas,
  Size size,
  List<DrawAction> actions,
  CanvasBackdrop backdrop,
  bool showGrid,
  DrawAction? preview,
) {
  // 1. Backdrop fill
  canvas.drawRect(Offset.zero & size, Paint()..color = backdrop.bg);

  // Backdrop built-in textures
  if (backdrop == CanvasBackdrop.blueprint || backdrop == CanvasBackdrop.graph) {
    final gp = Paint()
      ..color = backdrop.gridColor.withValues(alpha: backdrop == CanvasBackdrop.blueprint ? 0.45 : 0.75)
      ..strokeWidth = 1;
    const step = 24.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gp);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gp);
    }
  } else if (backdrop == CanvasBackdrop.dots) {
    final dp = Paint()..color = backdrop.gridColor;
    const step = 24.0;
    for (double x = 12; x < size.width; x += step) {
      for (double y = 12; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.4, dp);
      }
    }
  }

  // 2. Render actions — if there are flood fills, use a fast scanline raster buffer when encountered!
  final hasFills = actions.any((a) => a.tool == DrawToolType.fill);
  if (!hasFills) {
    for (final a in actions) {
      _drawActionWithSymmetry(canvas, size, a, backdrop);
    }
  } else {
    _renderWithScanlineFills(canvas, size, actions, backdrop);
  }

  if (preview != null) {
    _drawActionWithSymmetry(canvas, size, preview, backdrop);
  }

  // 3. Optional faint reference grid overlay (rule-of-thirds + center cross)
  if (showGrid) {
    final gp = Paint()
      ..color = (backdrop.isDark ? Colors.white : Colors.black).withValues(alpha: 0.14)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), gp);
    canvas.drawLine(Offset(size.width * 2 / 3, 0), Offset(size.width * 2 / 3, size.height), gp);
    canvas.drawLine(Offset(0, size.height / 3), Offset(size.width, size.height / 3), gp);
    canvas.drawLine(Offset(0, size.height * 2 / 3), Offset(size.width, size.height * 2 / 3), gp);
  }
}

void _renderWithScanlineFills(
  Canvas canvas,
  Size size,
  List<DrawAction> actions,
  CanvasBackdrop backdrop,
) {
  // Fast bounded raster region fill using scanline BFS against rendered strokes up to that fill.
  // For silky 60fps mobile perf while staying genuinely smart & accurate, render fills
  // as clipped polygon/flood approximation using a compact 96x72 cell grid!
  const gw = 96;
  const gh = 72;
  final drawnSoFar = <DrawAction>[];
  for (final a in actions) {
    if (a.tool == DrawToolType.fill && a.points.isNotEmpty) {
      _drawSmartGridFloodFill(canvas, size, a, drawnSoFar, gw, gh, backdrop);
    } else {
      _drawActionWithSymmetry(canvas, size, a, backdrop);
    }
    drawnSoFar.add(a);
  }
}

void _drawSmartGridFloodFill(
  Canvas canvas,
  Size size,
  DrawAction fillAction,
  List<DrawAction> priorActions,
  int gw,
  int gh,
  CanvasBackdrop backdrop,
) {
  // Rasterize barrier mask (1 = wall/ink) from prior actions in a compact grid
  final wall = Uint8List(gw * gh);

  void markPoint(double nx, double ny, int rCells) {
    final cx = (nx * (gw - 1)).round();
    final cy = (ny * (gh - 1)).round();
    for (int dy = -rCells; dy <= rCells; dy++) {
      for (int dx = -rCells; dx <= rCells; dx++) {
        final x = cx + dx;
        final y = cy + dy;
        if (x >= 0 && x < gw && y >= 0 && y < gh) {
          wall[y * gw + x] = 1;
        }
      }
    }
  }

  void markSegment(DrawPoint p0, DrawPoint p1) {
    final steps = max(2, ((Offset(p1.x, p1.y) - Offset(p0.x, p0.y)).distance * gw).ceil());
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      markPoint(p0.x + (p1.x - p0.x) * t, p0.y + (p1.y - p0.y) * t, 1);
    }
  }

  for (final pa in priorActions) {
    if (pa.tool == DrawToolType.eraser || pa.tool == DrawToolType.fill || pa.points.isEmpty) continue;
    if (pa.tool.isShape && pa.points.length >= 2) {
      final p1 = pa.points[0];
      final p2 = pa.points[1];
      final minX = min(p1.x, p2.x);
      final maxX = max(p1.x, p2.x);
      final minY = min(p1.y, p2.y);
      final maxY = max(p1.y, p2.y);
      if (pa.tool == DrawToolType.circle) {
        final cx = (minX + maxX) / 2;
        final cy = (minY + maxY) / 2;
        final rx = (maxX - minX) / 2;
        final ry = (maxY - minY) / 2;
        for (int i = 0; i < 48; i++) {
          final ang = (i / 48) * pi * 2;
          markPoint(cx + cos(ang) * rx, cy + sin(ang) * ry, 0);
        }
      } else {
        markSegment(DrawPoint(minX, minY), DrawPoint(maxX, minY));
        markSegment(DrawPoint(maxX, minY), DrawPoint(maxX, maxY));
        markSegment(DrawPoint(maxX, maxY), DrawPoint(minX, maxY));
        markSegment(DrawPoint(minX, maxY), DrawPoint(minX, minY));
      }
    } else if (pa.points.length >= 2) {
      for (int i = 0; i < pa.points.length - 1; i++) {
        markSegment(pa.points[i], pa.points[i + 1]);
      }
    }
  }

  final sx = (fillAction.points.first.x * (gw - 1)).round().clamp(0, gw - 1);
  final sy = (fillAction.points.first.y * (gh - 1)).round().clamp(0, gh - 1);
  final visited = Uint8List(gw * gh);
  final queue = Queue<int>();
  final startIdx = sy * gw + sx;
  queue.add(startIdx);
  visited[startIdx] = 1;

  final cw = size.width / gw;
  final ch = size.height / gh;
  final paint = Paint()
    ..color = Color(fillAction.color).withValues(alpha: fillAction.opacity)
    ..style = PaintingStyle.fill;

  final fillPath = Path();
  while (queue.isNotEmpty) {
    final idx = queue.removeFirst();
    final x = idx % gw;
    final y = idx ~/ gw;
    fillPath.addRect(Rect.fromLTWH(x * cw - 0.5, y * ch - 0.5, cw + 1.0, ch + 1.0));

    final neighbors = [
      if (x > 0) idx - 1,
      if (x < gw - 1) idx + 1,
      if (y > 0) idx - gw,
      if (y < gh - 1) idx + gw,
    ];
    for (final n in neighbors) {
      if (visited[n] == 0 && wall[n] == 0) {
        visited[n] = 1;
        queue.add(n);
      }
    }
  }
  canvas.drawPath(fillPath, paint);
}

List<List<DrawPoint>> _expandSymmetry(List<DrawPoint> pts, SymmetryMode mode) {
  if (mode == SymmetryMode.off) return [pts];
  final out = <List<DrawPoint>>[pts];
  switch (mode) {
    case SymmetryMode.off:
      break;
    case SymmetryMode.vertical:
      out.add(pts.map((p) => DrawPoint(1 - p.x, p.y, p: p.p)).toList());
      break;
    case SymmetryMode.horizontal:
      out.add(pts.map((p) => DrawPoint(p.x, 1 - p.y, p: p.p)).toList());
      break;
    case SymmetryMode.quad:
      out.add(pts.map((p) => DrawPoint(1 - p.x, p.y, p: p.p)).toList());
      out.add(pts.map((p) => DrawPoint(p.x, 1 - p.y, p: p.p)).toList());
      out.add(pts.map((p) => DrawPoint(1 - p.x, 1 - p.y, p: p.p)).toList());
      break;
    case SymmetryMode.radial6:
    case SymmetryMode.radial8:
      final n = mode == SymmetryMode.radial6 ? 6 : 8;
      for (int i = 1; i < n; i++) {
        final angle = (2 * pi * i) / n;
        final ca = cos(angle);
        final sa = sin(angle);
        out.add(pts.map((p) {
          final dx = p.x - 0.5;
          final dy = p.y - 0.5;
          return DrawPoint(0.5 + dx * ca - dy * sa, 0.5 + dx * sa + dy * ca, p: p.p);
        }).toList());
      }
      break;
  }
  return out;
}

void _drawActionWithSymmetry(
  Canvas canvas,
  Size size,
  DrawAction action,
  CanvasBackdrop backdrop,
) {
  if (action.points.isEmpty) return;
  final scale = min(size.width, size.height) / 360.0;
  final strokeW = max(1.2, action.size * scale);
  final baseColor = Color(action.color).withValues(alpha: action.opacity);
  final sets = _expandSymmetry(action.points, action.symmetry);

  for (int si = 0; si < sets.length; si++) {
    final pts = sets[si];
    if (action.tool == DrawToolType.stamp) {
      final p = Offset(pts.first.x * size.width, pts.first.y * size.height);
      final emoji = StampType.values[action.stampIndex % StampType.values.length].emoji;
      final tp = TextPainter(
        text: TextSpan(text: emoji, style: TextStyle(fontSize: max(18, strokeW * 3.6))),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
      continue;
    }

    if (action.tool.isShape) {
      _drawShape(canvas, size, action.tool, pts, baseColor, strokeW, action.filled);
      continue;
    }

    _drawBrushStroke(canvas, size, action, pts, baseColor, strokeW, backdrop, si);
  }
}

void _drawBrushStroke(
  Canvas canvas,
  Size size,
  DrawAction action,
  List<DrawPoint> pts,
  Color baseColor,
  double strokeW,
  CanvasBackdrop backdrop,
  int symIndex,
) {
  final offsets = pts.map((p) => Offset(p.x * size.width, p.y * size.height)).toList();

  if (action.tool == DrawToolType.spray) {
    final rng = Random(action.seed + symIndex * 101);
    final paint = Paint()..color = baseColor.withValues(alpha: action.opacity * 0.55);
    final radius = strokeW * 2.2;
    for (final o in offsets) {
      for (int i = 0; i < 14; i++) {
        final a = rng.nextDouble() * pi * 2;
        final d = sqrt(rng.nextDouble()) * radius;
        canvas.drawCircle(o + Offset(cos(a) * d, sin(a) * d), max(0.8, strokeW * 0.14), paint);
      }
    }
    return;
  }

  if (action.tool == DrawToolType.pixel) {
    final cell = max(4.0, strokeW * 1.45);
    final paint = Paint()..color = baseColor;
    for (final o in offsets) {
      final gx = (o.dx / cell).floor() * cell;
      final gy = (o.dy / cell).floor() * cell;
      canvas.drawRect(Rect.fromLTWH(gx, gy, cell, cell), paint);
    }
    return;
  }

  if (action.tool == DrawToolType.crayon) {
    final rng = Random(action.seed + symIndex * 53);
    final paint = Paint()
      ..color = baseColor.withValues(alpha: action.opacity * 0.42)
      ..strokeWidth = max(1.0, strokeW * 0.34)
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < offsets.length - 1; i++) {
      for (int s = 0; s < 5; s++) {
        final j = Offset((rng.nextDouble() - 0.5) * strokeW, (rng.nextDouble() - 0.5) * strokeW);
        canvas.drawLine(offsets[i] + j, offsets[i + 1] + j * 0.8, paint);
      }
    }
    if (offsets.length == 1) {
      canvas.drawCircle(offsets.first, strokeW * 0.5, paint..style = PaintingStyle.fill);
    }
    return;
  }

  if (action.tool == DrawToolType.rainbow) {
    if (offsets.length == 1) {
      canvas.drawCircle(offsets.first, strokeW * 0.5, Paint()..color = baseColor);
      return;
    }
    for (int i = 0; i < offsets.length - 1; i++) {
      final hue = ((i * 9.0) + (action.seed % 360)) % 360.0;
      final c = HSVColor.fromAHSV(action.opacity, hue, 0.92, 0.98).toColor();
      canvas.drawLine(
        offsets[i],
        offsets[i + 1],
        Paint()
          ..color = c
          ..strokeWidth = strokeW * ((pts[i].p + pts[i + 1].p) * 0.65)
          ..strokeCap = StrokeCap.round,
      );
    }
    return;
  }

  if (action.tool == DrawToolType.dashed) {
    final path = _smoothPath(offsets);
    final paint = Paint()
      ..color = baseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      final dash = max(6.0, strokeW * 2.0);
      final gap = max(5.0, strokeW * 1.6);
      while (dist < metric.length) {
        final next = min(metric.length, dist + dash);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist = next + gap;
      }
    }
    return;
  }

  if (action.tool == DrawToolType.calligraphy) {
    final paint = Paint()
      ..color = baseColor
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < offsets.length - 1; i++) {
      final d = offsets[i + 1] - offsets[i];
      final angle = atan2(d.dy, d.dx);
      final widthFactor = (sin(angle - pi / 4).abs() * 0.85 + 0.35);
      paint.strokeWidth = strokeW * widthFactor * 1.4;
      canvas.drawLine(offsets[i], offsets[i + 1], paint);
    }
    if (offsets.length == 1) {
      canvas.drawRect(
        Rect.fromCenter(center: offsets.first, width: strokeW * 1.2, height: strokeW * 0.5),
        paint..style = PaintingStyle.fill,
      );
    }
    return;
  }

  if (action.tool == DrawToolType.neon) {
    final path = _smoothPath(offsets);
    canvas.drawPath(
      path,
      Paint()
        ..color = baseColor.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 2.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeW * 1.4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = baseColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 1.3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeW * 0.45),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.2, strokeW * 0.48)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    return;
  }

  if (action.tool == DrawToolType.marker) {
    final path = _smoothPath(offsets);
    canvas.drawPath(
      path,
      Paint()
        ..color = baseColor.withValues(alpha: action.opacity * 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 2.1
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.round,
    );
    return;
  }

  if (action.tool == DrawToolType.eraser) {
    final path = _smoothPath(offsets);
    canvas.drawPath(
      path,
      Paint()
        ..color = backdrop.bg
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    return;
  }

  // Default smooth Pen (pressure/velocity-aware tapered strokes)
  if (offsets.length == 1) {
    canvas.drawCircle(offsets.first, strokeW * 0.55, Paint()..color = baseColor);
    return;
  }
  final paint = Paint()
    ..color = baseColor
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  for (int i = 0; i < offsets.length - 1; i++) {
    final avgP = (pts[i].p + pts[i + 1].p) * 0.5;
    paint.strokeWidth = max(1.1, strokeW * (0.65 + avgP * 0.55));
    canvas.drawLine(offsets[i], offsets[i + 1], paint);
  }
}

Path _smoothPath(List<Offset> pts) {
  final path = Path();
  if (pts.isEmpty) return path;
  path.moveTo(pts.first.dx, pts.first.dy);
  if (pts.length == 1) {
    path.lineTo(pts.first.dx + 0.1, pts.first.dy + 0.1);
    return path;
  }
  for (int i = 1; i < pts.length - 1; i++) {
    final mid = Offset((pts[i].dx + pts[i + 1].dx) / 2, (pts[i].dy + pts[i + 1].dy) / 2);
    path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
  }
  path.lineTo(pts.last.dx, pts.last.dy);
  return path;
}

void _drawShape(
  Canvas canvas,
  Size size,
  DrawToolType tool,
  List<DrawPoint> pts,
  Color color,
  double strokeW,
  bool filled,
) {
  if (pts.length < 2) return;
  final a = Offset(pts[0].x * size.width, pts[0].y * size.height);
  final b = Offset(pts[1].x * size.width, pts[1].y * size.height);
  final rect = Rect.fromPoints(a, b);
  final paint = Paint()
    ..color = color
    ..strokeWidth = strokeW
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = (filled && tool != DrawToolType.line && tool != DrawToolType.arrow)
        ? PaintingStyle.fill
        : PaintingStyle.stroke;

  switch (tool) {
    case DrawToolType.line:
      canvas.drawLine(a, b, paint);
      break;
    case DrawToolType.arrow:
      canvas.drawLine(a, b, paint);
      final ang = atan2(b.dy - a.dy, b.dx - a.dx);
      final headLen = max(12.0, strokeW * 2.8);
      canvas.drawLine(b, b - Offset(cos(ang - 0.5) * headLen, sin(ang - 0.5) * headLen), paint);
      canvas.drawLine(b, b - Offset(cos(ang + 0.5) * headLen, sin(ang + 0.5) * headLen), paint);
      break;
    case DrawToolType.rect:
      canvas.drawRect(rect, paint);
      break;
    case DrawToolType.roundedRect:
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(max(8, rect.shortestSide * 0.18))), paint);
      break;
    case DrawToolType.circle:
      canvas.drawOval(rect, paint);
      break;
    case DrawToolType.triangle:
      final path = Path()
        ..moveTo(rect.center.dx, rect.top)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(rect.left, rect.bottom)
        ..close();
      canvas.drawPath(path, paint);
      break;
    case DrawToolType.star:
      final path = Path();
      final cx = rect.center.dx;
      final cy = rect.center.dy;
      final outerR = min(rect.width, rect.height) / 2;
      final innerR = outerR * 0.44;
      for (int i = 0; i < 10; i++) {
        final r = i.isEven ? outerR : innerR;
        final ang = -pi / 2 + i * pi / 5;
        final px = cx + cos(ang) * r;
        final py = cy + sin(ang) * r;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
      break;
    case DrawToolType.heart:
      final w = rect.width;
      final h = rect.height;
      final x = rect.left;
      final y = rect.top;
      final path = Path()
        ..moveTo(x + w * 0.5, y + h * 0.92)
        ..cubicTo(x + w * 0.05, y + h * 0.62, x + w * 0.0, y + h * 0.12, x + w * 0.5, y + h * 0.30)
        ..cubicTo(x + w * 1.0, y + h * 0.12, x + w * 0.95, y + h * 0.62, x + w * 0.5, y + h * 0.92)
        ..close();
      canvas.drawPath(path, paint);
      break;
    case DrawToolType.bubble:
      final body = Rect.fromLTRB(rect.left, rect.top, rect.right, rect.bottom - rect.height * 0.18);
      final rrect = RRect.fromRectAndRadius(body, Radius.circular(max(10, body.shortestSide * 0.25)));
      canvas.drawRRect(rrect, paint);
      final tail = Path()
        ..moveTo(body.left + body.width * 0.25, body.bottom - 1)
        ..lineTo(body.left + body.width * 0.18, rect.bottom)
        ..lineTo(body.left + body.width * 0.42, body.bottom - 1);
      canvas.drawPath(tail, paint);
      break;
    default:
      break;
  }
}

class _FogOverlayPainter extends CustomPainter {
  _FogOverlayPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.84)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26);
    for (int i = 0; i < 6; i++) {
      final cx = size.width * ((0.18 + i * 0.17 + sin(t * pi * 2 + i) * 0.12).clamp(0.05, 0.95));
      final cy = size.height * ((0.22 + (i % 3) * 0.28 + cos(t * pi * 2 + i * 1.3) * 0.10).clamp(0.1, 0.9));
      canvas.drawCircle(Offset(cx, cy), size.shortestSide * 0.23, p);
    }
  }

  @override
  bool shouldRepaint(covariant _FogOverlayPainter old) => true;
}

class _SpotlightOverlayPainter extends CustomPainter {
  _SpotlightOverlayPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * (0.5 + cos(t * pi * 2) * 0.28);
    final cy = size.height * (0.5 + sin(t * pi * 4) * 0.24);
    final outer = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: size.shortestSide * 0.23));
    final masked = Path.combine(PathOperation.difference, outer, hole);
    canvas.drawPath(masked, Paint()..color = const Color(0xE80A0D18));
    canvas.drawCircle(
      Offset(cx, cy),
      size.shortestSide * 0.23,
      Paint()
        ..color = const Color(0x55FFC847)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightOverlayPainter old) => true;
}
