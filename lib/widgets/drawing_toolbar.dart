import 'package:flutter/material.dart';
import '../models/draw_action.dart';
import '../services/native_bridge.dart';
import 'sketch_canvas.dart';

const List<Color> kStudioPalette = [
  Color(0xFF111827), Color(0xFF475569), Color(0xFF94A3B8), Color(0xFFFFFFFF),
  Color(0xFFDC2626), Color(0xFFFF5C77), Color(0xFFF97316), Color(0xFFFFC847),
  Color(0xFFFACC15), Color(0xFF84CC16), Color(0xFF22C55E), Color(0xFF14B8A6),
  Color(0xFF2EE6D6), Color(0xFF38BDF8), Color(0xFF3B82F6), Color(0xFF6366F1),
  Color(0xFF9B6DFF), Color(0xFFEC4899), Color(0xFFF472B6), Color(0xFF78350F),
  Color(0xFF92400E), Color(0xFFD97706), Color(0xFFFDE68A), Color(0xFFFECACA),
  Color(0xFFBFDBFE), Color(0xFFDDD6FE), Color(0xFFBBF7D0), Color(0xFFFB923C),
  Color(0xFFE879F9), Color(0xFF22D3EE), Color(0xFF0F172A), Color(0xFFFFE4C4),
];

class DrawingToolbar extends StatefulWidget {
  const DrawingToolbar({
    super.key,
    required this.controller,
    required this.settings,
    required this.onSettingsChanged,
    this.zoomEnabled = false,
    this.onToggleZoom,
    this.showBackdropPicker = true,
  });

  final SketchCanvasController controller;
  final BrushSettings settings;
  final VoidCallback onSettingsChanged;
  final bool zoomEnabled;
  final VoidCallback? onToggleZoom;
  final bool showBackdropPicker;

  @override
  State<DrawingToolbar> createState() => _DrawingToolbarState();
}

class _DrawingToolbarState extends State<DrawingToolbar> {
  int _tab = 0; // 0=Brushes, 1=Shapes, 2=Stamps, 3=FX/Paper
  final List<Color> _recent = [
    const Color(0xFF111827),
    const Color(0xFFFF5C77),
    const Color(0xFF2EE6D6),
    const Color(0xFFFFC847),
    const Color(0xFF9B6DFF),
    const Color(0xFF22C55E),
  ];

  void _pickColor(Color c) {
    widget.settings.color = c;
    _recent.removeWhere((e) => e.toARGB32() == c.toARGB32());
    _recent.insert(0, c);
    if (_recent.length > 8) _recent.removeLast();
    NativeBridge.hapticSelect();
    widget.onSettingsChanged();
    setState(() {});
  }

  void _openColorStudio() {
    var hsv = HSVColor.fromColor(widget.settings.color);
    var opacity = widget.settings.opacity;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161B31),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            final current = hsv.toColor().withValues(alpha: opacity);
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Color Studio',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                      const Spacer(),
                      Container(
                        width: 44,
                        height: 28,
                        decoration: BoxDecoration(
                          color: current,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white54, width: 1.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kStudioPalette.map((c) {
                      final sel = c.toARGB32() == widget.settings.color.toARGB32();
                      return GestureDetector(
                        onTap: () {
                          hsv = HSVColor.fromColor(c);
                          _pickColor(c);
                          setModal(() {});
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sel ? const Color(0xFFFFC847) : Colors.white24,
                              width: sel ? 3 : 1,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  _gradientSlider(
                    label: 'Hue',
                    value: hsv.hue / 360.0,
                    gradient: LinearGradient(
                      colors: List.generate(7, (i) => HSVColor.fromAHSV(1, i * 60.0, 1, 1).toColor()),
                    ),
                    onChanged: (v) {
                      hsv = hsv.withHue((v * 360).clamp(0, 359.9));
                      setModal(() {});
                    },
                  ),
                  _gradientSlider(
                    label: 'Saturation',
                    value: hsv.saturation,
                    gradient: LinearGradient(
                      colors: [hsv.withSaturation(0).toColor(), hsv.withSaturation(1).toColor()],
                    ),
                    onChanged: (v) {
                      hsv = hsv.withSaturation(v);
                      setModal(() {});
                    },
                  ),
                  _gradientSlider(
                    label: 'Brightness',
                    value: hsv.value,
                    gradient: LinearGradient(
                      colors: [Colors.black, hsv.withValue(1).toColor()],
                    ),
                    onChanged: (v) {
                      hsv = hsv.withValue(v);
                      setModal(() {});
                    },
                  ),
                  _gradientSlider(
                    label: 'Opacity ${(opacity * 100).round()}%',
                    value: opacity,
                    gradient: LinearGradient(
                      colors: [hsv.toColor().withValues(alpha: 0.1), hsv.toColor()],
                    ),
                    onChanged: (v) {
                      opacity = v.clamp(0.1, 1.0);
                      setModal(() {});
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF5C77),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        widget.settings.opacity = opacity;
                        _pickColor(hsv.toColor());
                        Navigator.pop(ctx);
                      },
                      child: const Text('Use Color', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _gradientSlider({
    required String label,
    required double value,
    required Gradient gradient,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Container(
            height: 24,
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 20,
                activeTrackColor: Colors.transparent,
                inactiveTrackColor: Colors.transparent,
                thumbColor: Colors.white,
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
              ),
              child: Slider(value: value.clamp(0, 1), onChanged: onChanged),
            ),
          ),
        ],
      ),
    );
  }

  IconData _toolIcon(DrawToolType t) {
    switch (t) {
      case DrawToolType.pen: return Icons.edit_rounded;
      case DrawToolType.marker: return Icons.brush_rounded;
      case DrawToolType.calligraphy: return Icons.gesture_rounded;
      case DrawToolType.neon: return Icons.auto_awesome_rounded;
      case DrawToolType.spray: return Icons.grain_rounded;
      case DrawToolType.rainbow: return Icons.looks_rounded;
      case DrawToolType.pixel: return Icons.grid_view_rounded;
      case DrawToolType.dashed: return Icons.linear_scale_rounded;
      case DrawToolType.crayon: return Icons.draw_rounded;
      case DrawToolType.eraser: return Icons.auto_fix_high_rounded;
      case DrawToolType.fill: return Icons.format_color_fill_rounded;
      case DrawToolType.eyedropper: return Icons.colorize_rounded;
      case DrawToolType.line: return Icons.show_chart_rounded;
      case DrawToolType.arrow: return Icons.arrow_outward_rounded;
      case DrawToolType.rect: return Icons.crop_square_rounded;
      case DrawToolType.roundedRect: return Icons.rounded_corner_rounded;
      case DrawToolType.circle: return Icons.circle_outlined;
      case DrawToolType.triangle: return Icons.change_history_rounded;
      case DrawToolType.star: return Icons.star_outline_rounded;
      case DrawToolType.heart: return Icons.favorite_border_rounded;
      case DrawToolType.bubble: return Icons.chat_bubble_outline_rounded;
      case DrawToolType.stamp: return Icons.emoji_emotions_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final brushes = [
      DrawToolType.pen,
      DrawToolType.neon,
      DrawToolType.marker,
      DrawToolType.calligraphy,
      DrawToolType.spray,
      DrawToolType.rainbow,
      DrawToolType.crayon,
      DrawToolType.pixel,
      DrawToolType.dashed,
      DrawToolType.fill,
      DrawToolType.eraser,
      DrawToolType.eyedropper,
    ];
    final shapes = [
      DrawToolType.line,
      DrawToolType.arrow,
      DrawToolType.rect,
      DrawToolType.roundedRect,
      DrawToolType.circle,
      DrawToolType.triangle,
      DrawToolType.star,
      DrawToolType.heart,
      DrawToolType.bubble,
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF161B31),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2B355C)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top strip: Colors + Color Studio + Quick Undo/Redo/Clear/Zoom
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 30,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      GestureDetector(
                        onTap: _openColorStudio,
                        child: Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SweepGradient(
                              colors: [
                                Colors.red,
                                Colors.yellow,
                                Colors.green,
                                Colors.cyan,
                                Colors.blue,
                                Colors.purple,
                                Colors.red,
                              ],
                            ),
                          ),
                          child: const Icon(Icons.tune_rounded, size: 15, color: Colors.white),
                        ),
                      ),
                      ..._recent.map((c) {
                        final sel = widget.settings.color.toARGB32() == c.toARGB32();
                        return GestureDetector(
                          onTap: () => _pickColor(c),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            width: sel ? 28 : 24,
                            height: sel ? 28 : 24,
                            margin: const EdgeInsets.only(right: 6, top: 1, bottom: 1),
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: sel ? const Color(0xFFFFC847) : Colors.white30,
                                width: sel ? 2.5 : 1,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              _miniBtn(Icons.undo_rounded, 'Undo', () {
                widget.controller.undo();
                NativeBridge.playSound('undo');
                NativeBridge.hapticLight();
              }),
              _miniBtn(Icons.redo_rounded, 'Redo', () {
                widget.controller.redo();
                NativeBridge.hapticLight();
              }),
              if (widget.onToggleZoom != null)
                _miniBtn(
                  widget.zoomEnabled ? Icons.zoom_in_map_rounded : Icons.zoom_in_rounded,
                  'Zoom',
                  widget.onToggleZoom!,
                  active: widget.zoomEnabled,
                ),
              _miniBtn(Icons.delete_outline_rounded, 'Clear', () {
                widget.controller.clear();
                NativeBridge.hapticMedium();
              }, color: const Color(0xFFFF6B81)),
            ],
          ),
          const SizedBox(height: 6),

          // Category tabs + Brush size preview slider
          Row(
            children: [
              _catTab('Brush', 0),
              _catTab('Shape', 1),
              _catTab('Stamp', 2),
              _catTab('FX', 3),
              const SizedBox(width: 6),
              // Size preview dot
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Container(
                  width: widget.settings.size.clamp(4, 20),
                  height: widget.settings.size.clamp(4, 20),
                  decoration: BoxDecoration(
                    color: widget.settings.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white38, width: 0.7),
                  ),
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    activeTrackColor: const Color(0xFF2EE6D6),
                    inactiveTrackColor: Colors.white12,
                    thumbColor: Colors.white,
                  ),
                  child: Slider(
                    min: 2,
                    max: 40,
                    value: widget.settings.size.clamp(2, 40),
                    onChanged: (v) {
                      widget.settings.size = v;
                      widget.onSettingsChanged();
                      setState(() {});
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Active tab tool tray
          SizedBox(
            height: 50,
            child: _tab == 0
                ? ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: brushes.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final t = brushes[i];
                      final sel = widget.settings.tool == t;
                      return _toolChip(t, sel);
                    },
                  )
                : _tab == 1
                    ? ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          GestureDetector(
                            onTap: () {
                              widget.settings.filled = !widget.settings.filled;
                              NativeBridge.hapticSelect();
                              widget.onSettingsChanged();
                              setState(() {});
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: widget.settings.filled ? const Color(0xFFFFC847) : Colors.white10,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                widget.settings.filled ? 'FILLED' : 'OUTLINE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: widget.settings.filled ? Colors.black : Colors.white70,
                                ),
                              ),
                            ),
                          ),
                          ...shapes.map((t) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: _toolChip(t, widget.settings.tool == t),
                              )),
                        ],
                      )
                    : _tab == 2
                        ? ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: StampType.values.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 6),
                            itemBuilder: (_, i) {
                              final st = StampType.values[i];
                              final sel = widget.settings.tool == DrawToolType.stamp &&
                                  widget.settings.stamp == st;
                              return GestureDetector(
                                onTap: () {
                                  widget.settings.tool = DrawToolType.stamp;
                                  widget.settings.stamp = st;
                                  NativeBridge.hapticSelect();
                                  widget.onSettingsChanged();
                                  setState(() {});
                                },
                                child: Container(
                                  width: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: sel ? const Color(0xFF9B6DFF) : Colors.white10,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: sel ? Colors.white : Colors.transparent),
                                  ),
                                  child: Text(st.emoji, style: const TextStyle(fontSize: 22)),
                                ),
                              );
                            },
                          )
                        : ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              ...SymmetryMode.values.map((m) {
                                final sel = widget.settings.symmetry == m;
                                return GestureDetector(
                                  onTap: () {
                                    widget.settings.symmetry = m;
                                    NativeBridge.hapticSelect();
                                    widget.onSettingsChanged();
                                    setState(() {});
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: BoxDecoration(
                                      color: sel ? const Color(0xFF2EE6D6) : Colors.white10,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '${m.symbol} ${m.label}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: sel ? Colors.black : Colors.white,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              _fxToggle('Grid', widget.settings.showGrid, () {
                                widget.settings.showGrid = !widget.settings.showGrid;
                                widget.onSettingsChanged();
                                setState(() {});
                              }),
                              _fxToggle('Pressure', widget.settings.pressureAware, () {
                                widget.settings.pressureAware = !widget.settings.pressureAware;
                                widget.onSettingsChanged();
                                setState(() {});
                              }),
                              if (widget.showBackdropPicker)
                                ...CanvasBackdrop.values.map((b) {
                                  final sel = widget.controller.backdrop == b;
                                  return GestureDetector(
                                    onTap: () {
                                      widget.controller.setBackdrop(b);
                                      if (b.isDark && widget.settings.color == const Color(0xFF111827)) {
                                        _pickColor(const Color(0xFF2EE6D6));
                                      }
                                      NativeBridge.hapticSelect();
                                      setState(() {});
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9),
                                      margin: const EdgeInsets.only(right: 6),
                                      decoration: BoxDecoration(
                                        color: b.bg,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: sel ? const Color(0xFFFFC847) : Colors.white30,
                                          width: sel ? 2.5 : 1,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        b.label,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: b.isDark ? Colors.white : Colors.black87,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                            ],
                          ),
          ),
        ],
      ),
    );
  }

  Widget _fxToggle(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFF5C77) : Colors.white10,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
      ),
    );
  }

  Widget _toolChip(DrawToolType t, bool sel) {
    return GestureDetector(
      onTap: () {
        widget.settings.tool = t;
        NativeBridge.hapticSelect();
        widget.onSettingsChanged();
        setState(() {});
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 52,
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFFF5C77) : const Color(0xFF21294A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: sel ? Colors.white70 : Colors.transparent),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_toolIcon(t), size: 19, color: Colors.white),
            Text(
              t.label,
              maxLines: 1,
              style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _catTab(String label, int index) {
    final sel = _tab == index;
    return GestureDetector(
      onTap: () {
        setState(() => _tab = index);
        NativeBridge.hapticSelect();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        margin: const EdgeInsets.only(right: 4),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFF9B6DFF) : Colors.white10,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: sel ? Colors.white : Colors.white70,
          ),
        ),
      ),
    );
  }

  Widget _miniBtn(IconData icon, String tip, VoidCallback onTap, {bool active = false, Color? color}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(5),
        margin: const EdgeInsets.only(left: 2),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF2EE6D6).withValues(alpha: 0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: active ? const Color(0xFF2EE6D6) : (color ?? Colors.white70)),
      ),
    );
  }
}
