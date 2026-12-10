import 'package:material_ui/material_ui.dart';

enum _DragRegion { square, hue, alpha }

/// Flutter port of the Android `CustomColorPickerView` with a modern, compact
/// Material 3 aesthetic.
///
/// Draws three interactive regions:
///  1. Saturation / Value panel (white -> pure hue, overlaid with black)
///  2. Vertical hue spectrum capsule bar
///  3. Horizontal alpha capsule bar over a clipped checkerboard pattern
///
/// Dragging locks onto the initial region until release for smooth edge/corner
/// control, updating HSV/alpha and reporting the packed ARGB color.
class CustomColorPickerView extends StatefulWidget {
  static const double viewHeight = 210;

  final int color;
  final double height;
  final ValueChanged<int> onColorChanged;

  const CustomColorPickerView({
    super.key,
    required this.color,
    required this.onColorChanged,
    this.height = viewHeight,
  });

  @override
  CustomColorPickerViewState createState() => CustomColorPickerViewState();
}

class CustomColorPickerViewState extends State<CustomColorPickerView> {
  static const double _padding = 10;
  static const double _gap = 12;
  static const double _hueBarWidth = 22;
  static const double _alphaBarHeight = 20;

  double _hue = 0;
  double _sat = 1;
  double _val = 1;
  int _alpha = 255;
  _DragRegion? _activeRegion;

  @override
  void initState() {
    super.initState();
    _setFromColor(widget.color);
  }

  @override
  void didUpdateWidget(covariant CustomColorPickerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color && widget.color != _currentColor()) {
      _setFromColor(widget.color);
    }
  }

  /// Programmatically applies a packed ARGB color (used by the hex/smali
  /// fields). Does not fire [onColorChanged], mirroring Java `setColor`.
  void setColor(int color) {
    if (color == _currentColor()) return;
    setState(() => _setFromColor(color));
  }

  void _setFromColor(int color) {
    final hsv = HSVColor.fromColor(Color(color));
    _hue = hsv.hue;
    _sat = hsv.saturation;
    _val = hsv.value;
    _alpha = (color >> 24) & 0xFF;
  }

  int _currentColor() {
    return HSVColor.fromAHSV(_alpha / 255, _hue, _sat, _val).toColor().value;
  }

  _DragRegion? _hitTestRegion(Offset local, _PickerGeometry g) {
    const slop = 6.0;
    if (g.hueBar.inflate(slop).contains(local)) return _DragRegion.hue;
    if (g.alphaBar.inflate(slop).contains(local)) return _DragRegion.alpha;
    if (g.square.inflate(slop).contains(local)) return _DragRegion.square;
    return null;
  }

  void _onPanDown(Offset local, Size size) {
    final g = _geometry(size);
    final region = _hitTestRegion(local, g);
    if (region == null) return;
    _activeRegion = region;
    _applyDrag(local, g, region);
  }

  void _onPanUpdate(Offset local, Size size) {
    final region = _activeRegion;
    if (region == null) return;
    _applyDrag(local, _geometry(size), region);
  }

  void _onPanEnd() {
    if (_activeRegion != null) {
      setState(() => _activeRegion = null);
    }
  }

  void _applyDrag(Offset local, _PickerGeometry g, _DragRegion region) {
    switch (region) {
      case _DragRegion.square:
        _sat = _clamp((local.dx - g.square.left) / g.square.width);
        _val = 1 - _clamp((local.dy - g.square.top) / g.square.height);
        break;
      case _DragRegion.hue:
        _hue = 360 * _clamp((local.dy - g.hueBar.top) / g.hueBar.height);
        break;
      case _DragRegion.alpha:
        _alpha =
            (_clamp((local.dx - g.alphaBar.left) / g.alphaBar.width) * 255)
                .round();
        break;
    }

    final color = _currentColor();
    setState(() {});
    widget.onColorChanged(color);
  }

  static double _clamp(double value) => value.clamp(0.0, 1.0).toDouble();

  static _PickerGeometry _geometry(Size size) {
    final squareHeight = size.height - _alphaBarHeight - _gap - 2 * _padding;
    final squareWidth = size.width - _hueBarWidth - _gap - 2 * _padding;
    final square = Rect.fromLTWH(_padding, _padding, squareWidth, squareHeight);
    final hueBar = Rect.fromLTWH(
      _padding + squareWidth + _gap,
      _padding,
      _hueBarWidth,
      squareHeight,
    );
    final alphaBar = Rect.fromLTWH(
      _padding,
      _padding + squareHeight + _gap,
      squareWidth + _gap + _hueBarWidth,
      _alphaBarHeight,
    );
    return _PickerGeometry(square, hueBar, alphaBar);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, widget.height);
        return SizedBox(
          width: double.infinity,
          height: widget.height,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (details) => _onPanDown(details.localPosition, size),
            onPanUpdate: (details) => _onPanUpdate(details.localPosition, size),
            onPanEnd: (_) => _onPanEnd(),
            onPanCancel: _onPanEnd,
            child: CustomPaint(
              size: size,
              painter: _ColorPickerPainter(
                hue: _hue,
                sat: _sat,
                val: _val,
                alpha: _alpha,
                activeRegion: _activeRegion,
                outline: colorScheme.outlineVariant,
                surfaceVariant: colorScheme.surfaceContainerHighest,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PickerGeometry {
  final Rect square;
  final Rect hueBar;
  final Rect alphaBar;

  const _PickerGeometry(this.square, this.hueBar, this.alphaBar);
}

class _ColorPickerPainter extends CustomPainter {
  final double hue;
  final double sat;
  final double val;
  final int alpha;
  final _DragRegion? activeRegion;
  final Color outline;
  final Color surfaceVariant;

  const _ColorPickerPainter({
    required this.hue,
    required this.sat,
    required this.val,
    required this.alpha,
    required this.activeRegion,
    required this.outline,
    required this.surfaceVariant,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final g = CustomColorPickerViewState._geometry(size);
    final square = g.square;
    final hueBar = g.hueBar;
    final alphaBar = g.alphaBar;
    if (square.width <= 0 || square.height <= 0) return;

    final squareRRect =
        RRect.fromRectAndRadius(square, const Radius.circular(14));
    final hueRRect = RRect.fromRectAndRadius(
      hueBar,
      Radius.circular(hueBar.width / 2),
    );
    final alphaRRect = RRect.fromRectAndRadius(
      alphaBar,
      Radius.circular(alphaBar.height / 2),
    );

    // 1. Saturation / Value rounded panel.
    final pureHue = HSVColor.fromAHSV(1, hue, 1, 1).toColor();
    canvas.save();
    canvas.clipRRect(squareRRect);
    canvas.drawRect(
      square,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Colors.white, pureHue],
        ).createShader(square),
    );
    canvas.drawRect(
      square,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black],
        ).createShader(square),
    );
    canvas.restore();

    // 2. Vertical hue spectrum capsule bar.
    canvas.save();
    canvas.clipRRect(hueRRect);
    canvas.drawRect(
      hueBar,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFF0000),
            Color(0xFFFFFF00),
            Color(0xFF00FF00),
            Color(0xFF00FFFF),
            Color(0xFF0000FF),
            Color(0xFFFF00FF),
            Color(0xFFFF0000),
          ],
        ).createShader(hueBar),
    );
    canvas.restore();

    // 3. Horizontal alpha capsule bar over a clipped checkerboard.
    final opaque = HSVColor.fromAHSV(1, hue, sat, val).toColor();
    canvas.save();
    canvas.clipRRect(alphaRRect);
    _drawCheckerboard(
      canvas,
      alphaBar,
      light: surfaceVariant,
      dark: outline.withAlpha(90),
    );
    canvas.drawRect(
      alphaBar,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [opaque.withAlpha(0), opaque],
        ).createShader(alphaBar),
    );
    canvas.restore();

    // 4. Subtle borders.
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = outline.withAlpha(140);
    canvas.drawRRect(squareRRect, border);
    canvas.drawRRect(hueRRect, border);
    canvas.drawRRect(alphaRRect, border);

    // 5. Floating, color-filled draggable thumbs.
    _drawThumb(
      canvas,
      Offset(
        square.left + sat * square.width,
        square.top + (1 - val) * square.height,
      ),
      fillColor: opaque,
      isActive: activeRegion == _DragRegion.square,
    );
    _drawThumb(
      canvas,
      Offset(hueBar.center.dx, hueBar.top + (hue / 360) * hueBar.height),
      fillColor: pureHue,
      isActive: activeRegion == _DragRegion.hue,
    );
    _drawThumb(
      canvas,
      Offset(
        alphaBar.left + (alpha / 255) * alphaBar.width,
        alphaBar.center.dy,
      ),
      fillColor: opaque.withAlpha(alpha),
      isActive: activeRegion == _DragRegion.alpha,
    );
  }

  void _drawThumb(
    Canvas canvas,
    Offset center, {
    required Color fillColor,
    required bool isActive,
  }) {
    final radius = isActive ? 10.5 : 8.5;

    if (isActive) {
      canvas.drawCircle(
        center,
        radius + 4,
        Paint()..color = fillColor.withAlpha(65),
      );
    }

    canvas.drawCircle(
      center + const Offset(0, 1.5),
      radius + 0.5,
      Paint()
        ..color = Colors.black.withAlpha(75)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    canvas.drawCircle(center, radius, Paint()..color = Colors.white);
    canvas.drawCircle(center, radius - 2.5, Paint()..color = fillColor);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.black.withAlpha(45),
    );
  }

  @override
  bool shouldRepaint(covariant _ColorPickerPainter old) {
    return old.hue != hue ||
        old.sat != sat ||
        old.val != val ||
        old.alpha != alpha ||
        old.activeRegion != activeRegion ||
        old.outline != outline ||
        old.surfaceVariant != surfaceVariant;
  }
}

void _drawCheckerboard(
  Canvas canvas,
  Rect rect, {
  required Color light,
  required Color dark,
  double tile = 6.0,
}) {
  canvas.drawRect(rect, Paint()..color = light);
  final darkPaint = Paint()..color = dark;
  final rows = (rect.height / tile).ceil();
  final cols = (rect.width / tile).ceil();
  for (int row = 0; row < rows; row++) {
    for (int col = 0; col < cols; col++) {
      if ((row + col).isOdd) {
        canvas.drawRect(
          Rect.fromLTWH(
            rect.left + col * tile,
            rect.top + row * tile,
            tile,
            tile,
          ),
          darkPaint,
        );
      }
    }
  }
}

/// Rounded checkerboard-backed color swatch for transparent/opaque previews.
class CheckerboardSwatch extends StatelessWidget {
  final Color? color;
  final double? width;
  final double? height;
  final double borderRadius;
  final Widget? emptyChild;

  const CheckerboardSwatch({
    super.key,
    required this.color,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.emptyChild,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: colorScheme.outlineVariant,
          width: 1,
        ),
        boxShadow: [
          if (color != null && ((color!.value >> 24) & 0xFF) > 0)
            BoxShadow(
              color: color!.withAlpha(55),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          (borderRadius - 1).clamp(0.0, double.infinity),
        ),
        child: CustomPaint(
          painter: _CheckerSwatchPainter(
            light: colorScheme.surfaceContainerHighest,
            dark: colorScheme.outlineVariant,
            overlay: color,
          ),
          child: color == null ? Center(child: emptyChild) : const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _CheckerSwatchPainter extends CustomPainter {
  final Color light;
  final Color dark;
  final Color? overlay;

  const _CheckerSwatchPainter({
    required this.light,
    required this.dark,
    required this.overlay,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    _drawCheckerboard(canvas, rect, light: light, dark: dark);
    if (overlay != null) {
      canvas.drawRect(rect, Paint()..color = overlay!);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerSwatchPainter old) =>
      old.light != light || old.dark != dark || old.overlay != overlay;
}
