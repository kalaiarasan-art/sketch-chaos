import 'dart:math';
import '../models/draw_action.dart';

/// Hand-crafted normalized multi-stroke vector drawings so AI bots actually
/// sketch recognizable artwork stroke-by-stroke on the live canvas!
class BotArtLibrary {
  static DrawAction _line(String id, int c, double sz, List<List<double>> pts,
      {DrawToolType tool = DrawToolType.pen, bool filled = false}) {
    return DrawAction(
      id: id,
      tool: tool,
      color: c,
      size: sz,
      filled: filled,
      points: pts.map((p) => DrawPoint(p[0], p[1])).toList(),
    );
  }

  static DrawAction _arc(String id, int c, double sz, double cx, double cy,
      double rx, double ry, {double start = 0, double end = pi * 2, int steps = 20, bool filled = false, DrawToolType tool = DrawToolType.pen}) {
    final pts = <DrawPoint>[];
    for (var i = 0; i <= steps; i++) {
      final a = start + (end - start) * (i / steps);
      pts.add(DrawPoint(cx + cos(a) * rx, cy + sin(a) * ry));
    }
    return DrawAction(id: id, tool: tool, color: c, size: sz, filled: filled, points: pts);
  }

  static DrawAction _shape(String id, DrawToolType tool, int c, double sz,
      double x1, double y1, double x2, double y2, {bool filled = false}) {
    return DrawAction(
      id: id,
      tool: tool,
      color: c,
      size: sz,
      filled: filled,
      points: [DrawPoint(x1, y1), DrawPoint(x2, y2)],
    );
  }

  static List<String> get supportedWords => _blueprints.keys.toList();

  static List<DrawAction> actionsForWord(String word) {
    final key = word.toLowerCase().trim();
    final builder = _blueprints[key];
    if (builder != null) return builder();
    // Playful fallback abstract art with a hint glyph for unmapped custom words
    return [
      _shape('fb1', DrawToolType.circle, 0xFFFF5C77, 7, 0.25, 0.22, 0.75, 0.78),
      _shape('fb2', DrawToolType.star, 0xFFFFC847, 6, 0.36, 0.34, 0.64, 0.64, filled: true),
      _line('fb3', 0xFF1F2937, 6, [[0.18, 0.80], [0.82, 0.80]]),
    ];
  }

  static final Map<String, List<DrawAction> Function()> _blueprints = {
    'rocket': () => [
      _line('r1', 0xFF334155, 8, [[0.50, 0.14], [0.40, 0.34], [0.40, 0.66], [0.60, 0.66], [0.60, 0.34], [0.50, 0.14]]),
      _shape('r2', DrawToolType.triangle, 0xFFFF5C77, 6, 0.40, 0.14, 0.60, 0.34, filled: true),
      _shape('r3', DrawToolType.circle, 0xFF2EE6D6, 6, 0.44, 0.38, 0.56, 0.50, filled: true),
      _shape('r4', DrawToolType.circle, 0xFF1E293B, 5, 0.44, 0.38, 0.56, 0.50),
      _line('r5', 0xFFFF5C77, 8, [[0.40, 0.52], [0.28, 0.68], [0.40, 0.65]]),
      _line('r6', 0xFFFF5C77, 8, [[0.60, 0.52], [0.72, 0.68], [0.60, 0.65]]),
      _line('r7', 0xFFFF8C42, 10, [[0.44, 0.68], [0.50, 0.86], [0.56, 0.68]]),
      _line('r8', 0xFFFFC847, 7, [[0.47, 0.69], [0.50, 0.80], [0.53, 0.69]]),
      _shape('r9', DrawToolType.star, 0xFFFFC847, 4, 0.18, 0.22, 0.26, 0.30, filled: true),
      _shape('r10', DrawToolType.star, 0xFF9B6DFF, 4, 0.74, 0.28, 0.82, 0.36, filled: true),
    ],
    'house': () => [
      _shape('h1', DrawToolType.rect, 0xFFF59E0B, 7, 0.26, 0.46, 0.74, 0.82, filled: true),
      _shape('h2', DrawToolType.rect, 0xFF1E293B, 6, 0.26, 0.46, 0.74, 0.82),
      _shape('h3', DrawToolType.triangle, 0xFFEF4444, 7, 0.20, 0.20, 0.80, 0.48, filled: true),
      _shape('h4', DrawToolType.triangle, 0xFF1E293B, 6, 0.20, 0.20, 0.80, 0.48),
      _shape('h5', DrawToolType.rect, 0xFF78350F, 5, 0.45, 0.62, 0.56, 0.82, filled: true),
      _shape('h6', DrawToolType.rect, 0xFF38BDF8, 5, 0.31, 0.54, 0.41, 0.64, filled: true),
      _shape('h7', DrawToolType.rect, 0xFF38BDF8, 5, 0.59, 0.54, 0.69, 0.64, filled: true),
      _shape('h8', DrawToolType.rect, 0xFF64748B, 5, 0.62, 0.23, 0.70, 0.37, filled: true),
      _arc('h9', 0xFF94A3B8, 6, 0.67, 0.16, 0.04, 0.03),
      _line('h10', 0xFF22C55E, 10, [[0.10, 0.83], [0.90, 0.83]]),
    ],
    'pizza': () => [
      _shape('p1', DrawToolType.triangle, 0xFFFACC15, 7, 0.26, 0.22, 0.74, 0.80, filled: true),
      _shape('p2', DrawToolType.triangle, 0xFF92400E, 6, 0.26, 0.22, 0.74, 0.80),
      _line('p3', 0xFFD97706, 18, [[0.26, 0.79], [0.50, 0.84], [0.74, 0.79]]),
      _shape('p4', DrawToolType.circle, 0xFFDC2626, 4, 0.44, 0.44, 0.53, 0.53, filled: true),
      _shape('p5', DrawToolType.circle, 0xFFDC2626, 4, 0.37, 0.62, 0.46, 0.71, filled: true),
      _shape('p6', DrawToolType.circle, 0xFFDC2626, 4, 0.54, 0.61, 0.63, 0.70, filled: true),
      _shape('p7', DrawToolType.circle, 0xFF16A34A, 4, 0.46, 0.58, 0.51, 0.63, filled: true),
      _line('p8', 0xFF78350F, 5, [[0.43, 0.38], [0.46, 0.40]]),
      _line('p9', 0xFF78350F, 5, [[0.55, 0.52], [0.58, 0.55]]),
    ],
    'cat': () => [
      _arc('c1', 0xFF1E293B, 7, 0.50, 0.54, 0.23, 0.21),
      _line('c2', 0xFF1E293B, 7, [[0.32, 0.40], [0.30, 0.20], [0.44, 0.34]]),
      _line('c3', 0xFF1E293B, 7, [[0.68, 0.40], [0.70, 0.20], [0.56, 0.34]]),
      _line('c4', 0xFFFF8BA7, 6, [[0.34, 0.36], [0.33, 0.25], [0.41, 0.33]]),
      _line('c5', 0xFFFF8BA7, 6, [[0.66, 0.36], [0.67, 0.25], [0.59, 0.33]]),
      _shape('c6', DrawToolType.circle, 0xFF1E293B, 4, 0.40, 0.48, 0.45, 0.53, filled: true),
      _shape('c7', DrawToolType.circle, 0xFF1E293B, 4, 0.55, 0.48, 0.60, 0.53, filled: true),
      _shape('c8', DrawToolType.triangle, 0xFFFF5C77, 4, 0.47, 0.56, 0.53, 0.61, filled: true),
      _line('c9', 0xFF1E293B, 5, [[0.36, 0.56], [0.18, 0.53]]),
      _line('c10', 0xFF1E293B, 5, [[0.36, 0.60], [0.18, 0.64]]),
      _line('c11', 0xFF1E293B, 5, [[0.64, 0.56], [0.82, 0.53]]),
      _line('c12', 0xFF1E293B, 5, [[0.64, 0.60], [0.82, 0.64]]),
    ],
    'umbrella': () => [
      _arc('u1', 0xFF8B5CF6, 10, 0.50, 0.44, 0.30, 0.24, start: pi, end: pi * 2),
      _arc('u2', 0xFF6D28D9, 6, 0.30, 0.44, 0.10, 0.05, start: pi, end: pi * 2),
      _arc('u3', 0xFF6D28D9, 6, 0.50, 0.44, 0.10, 0.05, start: pi, end: pi * 2),
      _arc('u4', 0xFF6D28D9, 6, 0.70, 0.44, 0.10, 0.05, start: pi, end: pi * 2),
      _line('u5', 0xFF1E293B, 7, [[0.50, 0.16], [0.50, 0.76]]),
      _arc('u6', 0xFF1E293B, 7, 0.44, 0.76, 0.06, 0.06, start: 0, end: pi),
      _line('u7', 0xFF38BDF8, 5, [[0.22, 0.20], [0.20, 0.28]]),
      _line('u8', 0xFF38BDF8, 5, [[0.78, 0.18], [0.76, 0.26]]),
      _line('u9', 0xFF38BDF8, 5, [[0.34, 0.12], [0.32, 0.19]]),
    ],
    'crown': () => [
      _line('cr1', 0xFFF59E0B, 10, [[0.18, 0.68], [0.18, 0.32], [0.36, 0.50], [0.50, 0.22], [0.64, 0.50], [0.82, 0.32], [0.82, 0.68], [0.18, 0.68]]),
      _line('cr2', 0xFFFACC15, 16, [[0.20, 0.64], [0.80, 0.64]]),
      _shape('cr3', DrawToolType.circle, 0xFFEF4444, 5, 0.46, 0.50, 0.54, 0.58, filled: true),
      _shape('cr4', DrawToolType.circle, 0xFF3B82F6, 5, 0.28, 0.52, 0.34, 0.58, filled: true),
      _shape('cr5', DrawToolType.circle, 0xFF22C55E, 5, 0.66, 0.52, 0.72, 0.58, filled: true),
      _shape('cr6', DrawToolType.circle, 0xFFFFC847, 5, 0.47, 0.18, 0.53, 0.24, filled: true),
    ],
    'robot': () => [
      _line('rb1', 0xFF475569, 6, [[0.50, 0.16], [0.50, 0.26]]),
      _shape('rb2', DrawToolType.circle, 0xFFFF5C77, 4, 0.46, 0.11, 0.54, 0.19, filled: true),
      _shape('rb3', DrawToolType.roundedRect, 0xFF94A3B8, 7, 0.32, 0.26, 0.68, 0.48, filled: true),
      _shape('rb4', DrawToolType.roundedRect, 0xFF1E293B, 6, 0.32, 0.26, 0.68, 0.48),
      _shape('rb5', DrawToolType.circle, 0xFF2EE6D6, 4, 0.39, 0.32, 0.46, 0.39, filled: true),
      _shape('rb6', DrawToolType.circle, 0xFF2EE6D6, 4, 0.54, 0.32, 0.61, 0.39, filled: true),
      _line('rb7', 0xFF1E293B, 6, [[0.42, 0.43], [0.58, 0.43]]),
      _shape('rb8', DrawToolType.roundedRect, 0xFF64748B, 6, 0.28, 0.52, 0.72, 0.80, filled: true),
      _shape('rb9', DrawToolType.rect, 0xFFFFC847, 4, 0.39, 0.59, 0.61, 0.71, filled: true),
      _line('rb10', 0xFF1E293B, 8, [[0.28, 0.58], [0.16, 0.68]]),
      _line('rb11', 0xFF1E293B, 8, [[0.72, 0.58], [0.84, 0.68]]),
    ],
    'tree': () => [
      _shape('t1', DrawToolType.rect, 0xFF78350F, 6, 0.44, 0.55, 0.56, 0.86, filled: true),
      _shape('t2', DrawToolType.circle, 0xFF16A34A, 6, 0.26, 0.28, 0.58, 0.60, filled: true),
      _shape('t3', DrawToolType.circle, 0xFF22C55E, 6, 0.44, 0.28, 0.76, 0.60, filled: true),
      _shape('t4', DrawToolType.circle, 0xFF4ADE80, 6, 0.32, 0.14, 0.68, 0.46, filled: true),
      _shape('t5', DrawToolType.circle, 0xFFEF4444, 4, 0.38, 0.42, 0.43, 0.47, filled: true),
      _shape('t6', DrawToolType.circle, 0xFFEF4444, 4, 0.58, 0.36, 0.63, 0.41, filled: true),
      _line('t7', 0xFF15803D, 9, [[0.18, 0.86], [0.82, 0.86]]),
    ],
    'bicycle': () => [
      _shape('b1', DrawToolType.circle, 0xFF1E293B, 7, 0.16, 0.52, 0.42, 0.78),
      _shape('b2', DrawToolType.circle, 0xFF1E293B, 7, 0.58, 0.52, 0.84, 0.78),
      _line('b3', 0xFF3B82F6, 7, [[0.29, 0.65], [0.46, 0.65], [0.60, 0.45], [0.40, 0.45], [0.29, 0.65]]),
      _line('b4', 0xFF3B82F6, 7, [[0.46, 0.65], [0.38, 0.40]]),
      _line('b5', 0xFF1E293B, 9, [[0.32, 0.40], [0.44, 0.40]]),
      _line('b6', 0xFF3B82F6, 7, [[0.71, 0.65], [0.58, 0.36]]),
      _line('b7', 0xFF1E293B, 8, [[0.52, 0.35], [0.65, 0.35]]),
    ],
    'guitar': () => [
      _shape('g1', DrawToolType.circle, 0xFFD97706, 6, 0.24, 0.52, 0.54, 0.82, filled: true),
      _shape('g2', DrawToolType.circle, 0xFFF59E0B, 6, 0.34, 0.40, 0.58, 0.64, filled: true),
      _shape('g3', DrawToolType.circle, 0xFF451A03, 4, 0.40, 0.52, 0.50, 0.62, filled: true),
      _line('g4', 0xFF78350F, 12, [[0.50, 0.44], [0.76, 0.18]]),
      _shape('g5', DrawToolType.rect, 0xFF451A03, 4, 0.74, 0.12, 0.82, 0.22, filled: true),
      _line('g6', 0xFFFEF3C7, 2, [[0.36, 0.66], [0.76, 0.18]]),
      _line('g7', 0xFFFEF3C7, 2, [[0.40, 0.70], [0.79, 0.21]]),
    ],
    'snowman': () => [
      _shape('s1', DrawToolType.circle, 0xFFE2E8F0, 6, 0.30, 0.54, 0.70, 0.88, filled: true),
      _shape('s2', DrawToolType.circle, 0xFF64748B, 5, 0.30, 0.54, 0.70, 0.88),
      _shape('s3', DrawToolType.circle, 0xFFF1F5F9, 6, 0.35, 0.34, 0.65, 0.60, filled: true),
      _shape('s4', DrawToolType.circle, 0xFF64748B, 5, 0.35, 0.34, 0.65, 0.60),
      _shape('s5', DrawToolType.circle, 0xFFFFFFFF, 6, 0.40, 0.18, 0.60, 0.38, filled: true),
      _shape('s6', DrawToolType.circle, 0xFF64748B, 5, 0.40, 0.18, 0.60, 0.38),
      _shape('s7', DrawToolType.triangle, 0xFFF97316, 4, 0.48, 0.27, 0.60, 0.31, filled: true),
      _line('s8', 0xFFEF4444, 10, [[0.38, 0.38], [0.62, 0.38]]),
      _line('s9', 0xFF78350F, 6, [[0.35, 0.48], [0.18, 0.38]]),
      _line('s10', 0xFF78350F, 6, [[0.65, 0.48], [0.82, 0.38]]),
      _shape('s11', DrawToolType.rect, 0xFF1E293B, 5, 0.42, 0.08, 0.58, 0.19, filled: true),
      _line('s12', 0xFF1E293B, 7, [[0.37, 0.19], [0.63, 0.19]]),
    ],
    'flower': () => [
      _line('f1', 0xFF16A34A, 8, [[0.50, 0.48], [0.50, 0.88]]),
      _line('f2', 0xFF22C55E, 10, [[0.50, 0.72], [0.36, 0.62]]),
      _line('f3', 0xFF22C55E, 10, [[0.50, 0.74], [0.64, 0.64]]),
      _shape('f4', DrawToolType.circle, 0xFFEC4899, 5, 0.42, 0.18, 0.58, 0.34, filled: true),
      _shape('f5', DrawToolType.circle, 0xFFF472B6, 5, 0.42, 0.44, 0.58, 0.60, filled: true),
      _shape('f6', DrawToolType.circle, 0xFFEC4899, 5, 0.28, 0.31, 0.44, 0.47, filled: true),
      _shape('f7', DrawToolType.circle, 0xFFF472B6, 5, 0.56, 0.31, 0.72, 0.47, filled: true),
      _shape('f8', DrawToolType.circle, 0xFFFACC15, 5, 0.41, 0.30, 0.59, 0.48, filled: true),
    ],
    'car': () => [
      _shape('ca1', DrawToolType.roundedRect, 0xFFEF4444, 6, 0.16, 0.48, 0.84, 0.70, filled: true),
      _line('ca2', 0xFFDC2626, 7, [[0.28, 0.48], [0.38, 0.30], [0.66, 0.30], [0.74, 0.48]]),
      _line('ca3', 0xFF38BDF8, 18, [[0.41, 0.40], [0.64, 0.40]]),
      _shape('ca4', DrawToolType.circle, 0xFF1E293B, 5, 0.24, 0.62, 0.38, 0.78, filled: true),
      _shape('ca5', DrawToolType.circle, 0xFF1E293B, 5, 0.62, 0.62, 0.76, 0.78, filled: true),
      _shape('ca6', DrawToolType.circle, 0xFFCBD5E1, 3, 0.28, 0.66, 0.34, 0.74, filled: true),
      _shape('ca7', DrawToolType.circle, 0xFFCBD5E1, 3, 0.66, 0.66, 0.72, 0.74, filled: true),
      _shape('ca8', DrawToolType.circle, 0xFFFACC15, 3, 0.79, 0.53, 0.85, 0.59, filled: true),
    ],
    'fish': () => [
      _shape('fi1', DrawToolType.circle, 0xFF06B6D4, 6, 0.24, 0.32, 0.74, 0.68, filled: true),
      _line('fi2', 0xFF0891B2, 10, [[0.72, 0.50], [0.88, 0.32], [0.88, 0.68], [0.72, 0.50]]),
      _shape('fi3', DrawToolType.triangle, 0xFFFFC847, 5, 0.40, 0.20, 0.58, 0.36, filled: true),
      _shape('fi4', DrawToolType.circle, 0xFFFFFFFF, 4, 0.33, 0.41, 0.41, 0.49, filled: true),
      _shape('fi5', DrawToolType.circle, 0xFF0F172A, 3, 0.35, 0.43, 0.39, 0.47, filled: true),
      _arc('fi6', 0xFF0E7490, 5, 0.48, 0.50, 0.08, 0.14, start: -0.9, end: 0.9),
      _shape('fi7', DrawToolType.circle, 0xFF7DD3FC, 3, 0.14, 0.36, 0.20, 0.42),
      _shape('fi8', DrawToolType.circle, 0xFF7DD3FC, 3, 0.18, 0.24, 0.23, 0.29),
    ],
    'ghost': () => [
      _arc('gh1', 0xFFE2E8F0, 7, 0.50, 0.42, 0.22, 0.22, start: pi, end: pi * 2),
      _line('gh2', 0xFF94A3B8, 7, [[0.28, 0.42], [0.28, 0.74], [0.36, 0.66], [0.43, 0.76], [0.50, 0.66], [0.57, 0.76], [0.64, 0.66], [0.72, 0.74], [0.72, 0.42]]),
      _shape('gh3', DrawToolType.circle, 0xFF0F172A, 4, 0.40, 0.38, 0.46, 0.46, filled: true),
      _shape('gh4', DrawToolType.circle, 0xFF0F172A, 4, 0.54, 0.38, 0.60, 0.46, filled: true),
      _shape('gh5', DrawToolType.circle, 0xFF0F172A, 4, 0.46, 0.50, 0.54, 0.58, filled: true),
    ],
    'rainbow': () => [
      _arc('rbw1', 0xFFEF4444, 12, 0.50, 0.72, 0.36, 0.36, start: pi, end: pi * 2),
      _arc('rbw2', 0xFFF97316, 12, 0.50, 0.72, 0.31, 0.31, start: pi, end: pi * 2),
      _arc('rbw3', 0xFFFACC15, 12, 0.50, 0.72, 0.26, 0.26, start: pi, end: pi * 2),
      _arc('rbw4', 0xFF22C55E, 12, 0.50, 0.72, 0.21, 0.21, start: pi, end: pi * 2),
      _arc('rbw5', 0xFF3B82F6, 12, 0.50, 0.72, 0.16, 0.16, start: pi, end: pi * 2),
      _arc('rbw6', 0xFF8B5CF6, 12, 0.50, 0.72, 0.11, 0.11, start: pi, end: pi * 2),
      _shape('rbw7', DrawToolType.circle, 0xFFE2E8F0, 5, 0.10, 0.64, 0.26, 0.78, filled: true),
      _shape('rbw8', DrawToolType.circle, 0xFFE2E8F0, 5, 0.74, 0.64, 0.90, 0.78, filled: true),
    ],
    'volcano': () => [
      _line('v1', 0xFF57534E, 10, [[0.14, 0.84], [0.40, 0.38], [0.60, 0.38], [0.86, 0.84], [0.14, 0.84]]),
      _line('v2', 0xFFEF4444, 14, [[0.44, 0.39], [0.50, 0.56], [0.46, 0.72]]),
      _line('v3', 0xFFF97316, 12, [[0.56, 0.39], [0.54, 0.58], [0.62, 0.76]]),
      _line('v4', 0xFFFFC847, 10, [[0.42, 0.38], [0.58, 0.38]]),
      _arc('v5', 0xFF94A3B8, 12, 0.50, 0.25, 0.10, 0.08),
      _arc('v6', 0xFF64748B, 10, 0.42, 0.16, 0.08, 0.06),
      _line('v7', 0xFFEF4444, 6, [[0.44, 0.30], [0.36, 0.20]]),
      _line('v8', 0xFFFFC847, 6, [[0.56, 0.30], [0.66, 0.18]]),
    ],
    'boat': () => [
      _line('bt1', 0xFF78350F, 9, [[0.18, 0.60], [0.82, 0.60], [0.70, 0.78], [0.30, 0.78], [0.18, 0.60]]),
      _line('bt2', 0xFF451A03, 7, [[0.50, 0.60], [0.50, 0.20]]),
      _shape('bt3', DrawToolType.triangle, 0xFFFF5C77, 6, 0.50, 0.20, 0.76, 0.56, filled: true),
      _shape('bt4', DrawToolType.triangle, 0xFF2EE6D6, 6, 0.28, 0.28, 0.48, 0.56, filled: true),
      _line('bt5', 0xFF3B82F6, 8, [[0.10, 0.80], [0.24, 0.76], [0.38, 0.82], [0.52, 0.76], [0.68, 0.82], [0.88, 0.77]]),
    ],
    'camera': () => [
      _shape('cm1', DrawToolType.roundedRect, 0xFF334155, 7, 0.18, 0.32, 0.82, 0.76, filled: true),
      _shape('cm2', DrawToolType.rect, 0xFF475569, 6, 0.34, 0.22, 0.54, 0.33, filled: true),
      _shape('cm3', DrawToolType.circle, 0xFFE2E8F0, 5, 0.36, 0.38, 0.64, 0.68, filled: true),
      _shape('cm4', DrawToolType.circle, 0xFF0EA5E9, 5, 0.41, 0.43, 0.59, 0.63, filled: true),
      _shape('cm5', DrawToolType.circle, 0xFF0F172A, 4, 0.46, 0.48, 0.54, 0.58, filled: true),
      _shape('cm6', DrawToolType.circle, 0xFFFFC847, 4, 0.69, 0.39, 0.75, 0.45, filled: true),
    ],
    'sword': () => [
      _line('sw1', 0xFF94A3B8, 12, [[0.24, 0.76], [0.78, 0.18]]),
      _line('sw2', 0xFFE2E8F0, 5, [[0.28, 0.72], [0.76, 0.20]]),
      _line('sw3', 0xFFF59E0B, 11, [[0.26, 0.54], [0.46, 0.74]]),
      _line('sw4', 0xFF78350F, 12, [[0.22, 0.78], [0.34, 0.66]]),
      _shape('sw5', DrawToolType.circle, 0xFFFFC847, 5, 0.16, 0.76, 0.24, 0.84, filled: true),
    ],
    'trophy': () => [
      _line('tr1', 0xFFF59E0B, 10, [[0.30, 0.22], [0.70, 0.22], [0.64, 0.54], [0.50, 0.60], [0.36, 0.54], [0.30, 0.22]]),
      _arc('tr2', 0xFFF59E0B, 6, 0.28, 0.34, 0.08, 0.10, start: pi * 0.5, end: pi * 1.5),
      _arc('tr3', 0xFFF59E0B, 6, 0.72, 0.34, 0.08, 0.10, start: -pi * 0.5, end: pi * 0.5),
      _shape('tr4', DrawToolType.rect, 0xFFD97706, 6, 0.45, 0.58, 0.55, 0.74, filled: true),
      _shape('tr5', DrawToolType.roundedRect, 0xFF92400E, 6, 0.32, 0.73, 0.68, 0.84, filled: true),
      _shape('tr6', DrawToolType.star, 0xFFFFFBEB, 4, 0.43, 0.31, 0.57, 0.45, filled: true),
    ],
    'hamburger': () => [
      _arc('hb1', 0xFFD97706, 10, 0.50, 0.44, 0.28, 0.20, start: pi, end: pi * 2),
      _line('hb2', 0xFF22C55E, 10, [[0.20, 0.47], [0.32, 0.44], [0.46, 0.50], [0.60, 0.44], [0.78, 0.48]]),
      _line('hb3', 0xFFFACC15, 10, [[0.22, 0.54], [0.78, 0.54]]),
      _shape('hb4', DrawToolType.roundedRect, 0xFF78350F, 6, 0.20, 0.57, 0.80, 0.68, filled: true),
      _shape('hb5', DrawToolType.roundedRect, 0xFFD97706, 6, 0.22, 0.70, 0.78, 0.80, filled: true),
    ],
    'butterfly': () => [
      _line('bf1', 0xFF1E293B, 10, [[0.50, 0.28], [0.50, 0.76]]),
      _line('bf2', 0xFF1E293B, 4, [[0.50, 0.30], [0.42, 0.16]]),
      _line('bf3', 0xFF1E293B, 4, [[0.50, 0.30], [0.58, 0.16]]),
      _shape('bf4', DrawToolType.circle, 0xFFEC4899, 5, 0.18, 0.22, 0.48, 0.52, filled: true),
      _shape('bf5', DrawToolType.circle, 0xFFEC4899, 5, 0.52, 0.22, 0.82, 0.52, filled: true),
      _shape('bf6', DrawToolType.circle, 0xFF8B5CF6, 5, 0.24, 0.50, 0.48, 0.74, filled: true),
      _shape('bf7', DrawToolType.circle, 0xFF8B5CF6, 5, 0.52, 0.50, 0.76, 0.74, filled: true),
      _shape('bf8', DrawToolType.circle, 0xFFFACC15, 3, 0.28, 0.32, 0.38, 0.42, filled: true),
      _shape('bf9', DrawToolType.circle, 0xFFFACC15, 3, 0.62, 0.32, 0.72, 0.42, filled: true),
    ],
    'penguin': () => [
      _shape('pg1', DrawToolType.circle, 0xFF1E293B, 6, 0.30, 0.22, 0.70, 0.82, filled: true),
      _shape('pg2', DrawToolType.circle, 0xFFFFFFFF, 6, 0.37, 0.40, 0.63, 0.78, filled: true),
      _shape('pg3', DrawToolType.circle, 0xFFFFFFFF, 4, 0.40, 0.30, 0.46, 0.36, filled: true),
      _shape('pg4', DrawToolType.circle, 0xFFFFFFFF, 4, 0.54, 0.30, 0.60, 0.36, filled: true),
      _shape('pg5', DrawToolType.triangle, 0xFFF97316, 4, 0.45, 0.36, 0.55, 0.44, filled: true),
      _line('pg6', 0xFFF97316, 9, [[0.34, 0.82], [0.46, 0.82]]),
      _line('pg7', 0xFFF97316, 9, [[0.54, 0.82], [0.66, 0.82]]),
    ],
    'coffee': () => [
      _shape('cf1', DrawToolType.roundedRect, 0xFF8B5E3C, 6, 0.28, 0.38, 0.68, 0.78, filled: true),
      _shape('cf2', DrawToolType.roundedRect, 0xFF1E293B, 5, 0.28, 0.38, 0.68, 0.78),
      _arc('cf3', 0xFF1E293B, 7, 0.68, 0.56, 0.10, 0.12, start: -pi * 0.5, end: pi * 0.5),
      _line('cf4', 0xFF94A3B8, 6, [[0.39, 0.30], [0.37, 0.22], [0.41, 0.14]]),
      _line('cf5', 0xFF94A3B8, 6, [[0.50, 0.30], [0.48, 0.20], [0.52, 0.12]]),
      _line('cf6', 0xFF94A3B8, 6, [[0.61, 0.30], [0.59, 0.22], [0.63, 0.14]]),
      _line('cf7', 0xFF1E293B, 7, [[0.20, 0.80], [0.76, 0.80]]),
    ],
    'glasses': () => [
      _shape('gl1', DrawToolType.circle, 0xFF1E293B, 8, 0.14, 0.38, 0.44, 0.64),
      _shape('gl2', DrawToolType.circle, 0xFF1E293B, 8, 0.56, 0.38, 0.86, 0.64),
      _line('gl3', 0xFF1E293B, 8, [[0.44, 0.50], [0.56, 0.50]]),
      _line('gl4', 0xFF38BDF8, 5, [[0.22, 0.46], [0.30, 0.42]]),
      _line('gl5', 0xFF38BDF8, 5, [[0.64, 0.46], [0.72, 0.42]]),
    ],
    'moon': () => [
      _shape('m1', DrawToolType.circle, 0xFFFACC15, 6, 0.26, 0.20, 0.74, 0.76, filled: true),
      _shape('m2', DrawToolType.circle, 0xFFFFFFFF, 6, 0.40, 0.16, 0.84, 0.72, filled: true),
      _shape('m3', DrawToolType.star, 0xFF9B6DFF, 4, 0.64, 0.22, 0.74, 0.32, filled: true),
      _shape('m4', DrawToolType.star, 0xFF2EE6D6, 4, 0.70, 0.42, 0.78, 0.50, filled: true),
      _shape('m5', DrawToolType.star, 0xFFFF5C77, 4, 0.20, 0.66, 0.28, 0.74, filled: true),
    ],
    'lighthouse': () => [
      _line('lh1', 0xFFEF4444, 14, [[0.44, 0.34], [0.40, 0.82], [0.60, 0.82], [0.56, 0.34]]),
      _line('lh2', 0xFFFFFFFF, 12, [[0.42, 0.52], [0.58, 0.52]]),
      _line('lh3', 0xFFFFFFFF, 12, [[0.41, 0.68], [0.59, 0.68]]),
      _shape('lh4', DrawToolType.rect, 0xFFFACC15, 5, 0.43, 0.22, 0.57, 0.34, filled: true),
      _shape('lh5', DrawToolType.triangle, 0xFF1E293B, 5, 0.40, 0.12, 0.60, 0.23, filled: true),
      _line('lh6', 0xFFFFF59D, 10, [[0.58, 0.28], [0.88, 0.18]]),
      _line('lh7', 0xFFFFF59D, 10, [[0.58, 0.28], [0.88, 0.38]]),
      _line('lh8', 0xFF2563EB, 9, [[0.14, 0.84], [0.86, 0.84]]),
    ],
  };
}
