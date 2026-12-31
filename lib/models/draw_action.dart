import 'dart:ui';

enum DrawToolType {
  pen,
  marker,
  calligraphy,
  neon,
  spray,
  rainbow,
  pixel,
  dashed,
  crayon,
  eraser,
  fill,
  eyedropper,
  line,
  arrow,
  rect,
  roundedRect,
  circle,
  triangle,
  star,
  heart,
  bubble,
  stamp,
}

extension DrawToolTypeX on DrawToolType {
  String get id => name;

  String get label {
    switch (this) {
      case DrawToolType.pen:
        return 'Pen';
      case DrawToolType.marker:
        return 'Marker';
      case DrawToolType.calligraphy:
        return 'Callig';
      case DrawToolType.neon:
        return 'Neon';
      case DrawToolType.spray:
        return 'Spray';
      case DrawToolType.rainbow:
        return 'Rainbow';
      case DrawToolType.pixel:
        return 'Pixel';
      case DrawToolType.dashed:
        return 'Dash';
      case DrawToolType.crayon:
        return 'Crayon';
      case DrawToolType.eraser:
        return 'Eraser';
      case DrawToolType.fill:
        return 'Fill';
      case DrawToolType.eyedropper:
        return 'Pick';
      case DrawToolType.line:
        return 'Line';
      case DrawToolType.arrow:
        return 'Arrow';
      case DrawToolType.rect:
        return 'Rect';
      case DrawToolType.roundedRect:
        return 'Round';
      case DrawToolType.circle:
        return 'Circle';
      case DrawToolType.triangle:
        return 'Tri';
      case DrawToolType.star:
        return 'Star';
      case DrawToolType.heart:
        return 'Heart';
      case DrawToolType.bubble:
        return 'Bubble';
      case DrawToolType.stamp:
        return 'Stamp';
    }
  }

  bool get isShape =>
      this == DrawToolType.line ||
      this == DrawToolType.arrow ||
      this == DrawToolType.rect ||
      this == DrawToolType.roundedRect ||
      this == DrawToolType.circle ||
      this == DrawToolType.triangle ||
      this == DrawToolType.star ||
      this == DrawToolType.heart ||
      this == DrawToolType.bubble;

  bool get isBrush =>
      !isShape &&
      this != DrawToolType.fill &&
      this != DrawToolType.eyedropper &&
      this != DrawToolType.stamp;

  static DrawToolType fromId(String? id) {
    for (final t in DrawToolType.values) {
      if (t.name == id) return t;
    }
    return DrawToolType.pen;
  }
}

enum StampType {
  star,
  heart,
  sparkle,
  flame,
  bolt,
  crown,
  moon,
  sun,
  cloud,
  flower,
  diamond,
  music,
  smile,
  skull,
  check,
  exclaim,
  question,
  paw,
}

extension StampTypeX on StampType {
  String get emoji {
    switch (this) {
      case StampType.star:
        return '⭐';
      case StampType.heart:
        return '❤️';
      case StampType.sparkle:
        return '✨';
      case StampType.flame:
        return '🔥';
      case StampType.bolt:
        return '⚡';
      case StampType.crown:
        return '👑';
      case StampType.moon:
        return '🌙';
      case StampType.sun:
        return '☀️';
      case StampType.cloud:
        return '☁️';
      case StampType.flower:
        return '🌸';
      case StampType.diamond:
        return '💎';
      case StampType.music:
        return '🎵';
      case StampType.smile:
        return '😊';
      case StampType.skull:
        return '💀';
      case StampType.check:
        return '✅';
      case StampType.exclaim:
        return '❗';
      case StampType.question:
        return '❓';
      case StampType.paw:
        return '🐾';
    }
  }
}

enum SymmetryMode {
  off(0, 'Off', '•'),
  vertical(1, 'Mirror V', '|'),
  horizontal(2, 'Mirror H', '—'),
  quad(3, 'Quad', '+'),
  radial6(4, '6x Radial', '✳'),
  radial8(5, '8x Radial', '✺');

  const SymmetryMode(this.code, this.label, this.symbol);
  final int code;
  final String label;
  final String symbol;

  static SymmetryMode fromCode(int? code) {
    for (final m in SymmetryMode.values) {
      if (m.code == code) return m;
    }
    return SymmetryMode.off;
  }
}

enum CanvasBackdrop {
  paper('Paper', Color(0xFFFFFFFF), Color(0xFFE8ECF5), false),
  cream('Cream', Color(0xFFFFF8E8), Color(0xFFEADFC7), false),
  chalk('Chalkboard', Color(0xFF1F3830), Color(0xFF2D5146), true),
  blueprint('Blueprint', Color(0xFF11356B), Color(0xFF2D63B0), true),
  neonVoid('Neon Dark', Color(0xFF0E1224), Color(0xFF1E2646), true),
  graph('Graph Grid', Color(0xFFFCFDFF), Color(0xFFD5E2F5), false),
  dots('Dot Grid', Color(0xFFFFFEFA), Color(0xFFD0D5E2), false),
  sunset('Warm Glow', Color(0xFFFFF1EB), Color(0xFFF3D1C6), false);

  const CanvasBackdrop(this.label, this.bg, this.gridColor, this.isDark);
  final String label;
  final Color bg;
  final Color gridColor;
  final bool isDark;

  static CanvasBackdrop fromName(String? name) {
    for (final b in CanvasBackdrop.values) {
      if (b.name == name) return b;
    }
    return CanvasBackdrop.paper;
  }
}

class DrawPoint {
  const DrawPoint(this.x, this.y, {this.p = 0.65});

  /// Normalized 0..1 coordinates so strokes sync identically across any screen size.
  final double x;
  final double y;

  /// Pressure/width multiplier (0.25..1.4).
  final double p;

  Map<String, dynamic> toJson() => {
        'x': double.parse(x.toStringAsFixed(4)),
        'y': double.parse(y.toStringAsFixed(4)),
        if ((p - 0.65).abs() > 0.05) 'p': double.parse(p.toStringAsFixed(2)),
      };

  factory DrawPoint.fromJson(Map<String, dynamic> json) => DrawPoint(
        (json['x'] as num?)?.toDouble() ?? 0.5,
        (json['y'] as num?)?.toDouble() ?? 0.5,
        p: (json['p'] as num?)?.toDouble() ?? 0.65,
      );
}

class DrawAction {
  DrawAction({
    required this.id,
    required this.tool,
    required this.color,
    required this.size,
    this.opacity = 1.0,
    required this.points,
    this.symmetry = SymmetryMode.off,
    this.filled = false,
    this.seed = 1,
    this.stampIndex = 0,
  });

  final String id;
  final DrawToolType tool;
  final int color;
  final double size;
  final double opacity;
  final List<DrawPoint> points;
  final SymmetryMode symmetry;
  final bool filled;
  final int seed;
  final int stampIndex;

  DrawAction copyWith({
    List<DrawPoint>? points,
    int? color,
    double? size,
    double? opacity,
    bool? filled,
  }) =>
      DrawAction(
        id: id,
        tool: tool,
        color: color ?? this.color,
        size: size ?? this.size,
        opacity: opacity ?? this.opacity,
        points: points ?? List<DrawPoint>.from(this.points),
        symmetry: symmetry,
        filled: filled ?? this.filled,
        seed: seed,
        stampIndex: stampIndex,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tool': tool.id,
        'color': color,
        'size': double.parse(size.toStringAsFixed(1)),
        'opacity': double.parse(opacity.toStringAsFixed(2)),
        'points': points.map((p) => p.toJson()).toList(),
        'symmetry': symmetry.code,
        'filled': filled,
        'seed': seed,
        'stampIndex': stampIndex,
      };

  factory DrawAction.fromJson(Map<String, dynamic> json) => DrawAction(
        id: (json['id'] ?? '${DateTime.now().microsecondsSinceEpoch}').toString(),
        tool: DrawToolTypeX.fromId(json['tool'] as String?),
        color: (json['color'] as num?)?.toInt() ?? 0xFF111827,
        size: (json['size'] as num?)?.toDouble() ?? 6.0,
        opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
        points: ((json['points'] as List?) ?? const [])
            .map((e) => DrawPoint.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        symmetry: SymmetryMode.fromCode((json['symmetry'] as num?)?.toInt()),
        filled: json['filled'] == true,
        seed: (json['seed'] as num?)?.toInt() ?? 1,
        stampIndex: (json['stampIndex'] as num?)?.toInt() ?? 0,
      );
}
