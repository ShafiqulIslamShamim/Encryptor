import 'package:material_ui/material_ui.dart';

import '../../services/converters/color_converters.dart';
import '../../widgets/custom_color_picker_view.dart';

/// Flutter port of Java `ColorPickerDialogFragment` + `dialog_color_picker.xml`,
/// redesigned as a compact, modern Material 3 color selector dialog.
///
/// Shows the HSV/alpha picker, old/new checkerboard previews, two-way synced
/// HEX and smali (`0x/-0x`) text fields, and Cancel/OK actions.
class ColorPickerDialog extends StatefulWidget {
  final int initialColor;

  const ColorPickerDialog({super.key, required this.initialColor});

  static Future<int?> show(BuildContext context, {required int initialColor}) {
    return showDialog<int>(
      context: context,
      builder: (_) => ColorPickerDialog(initialColor: initialColor),
    );
  }

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  final GlobalKey<CustomColorPickerViewState> _pickerKey =
      GlobalKey<CustomColorPickerViewState>();
  final TextEditingController _hexController = TextEditingController();
  final TextEditingController _smaliController = TextEditingController();

  late int _initial;
  late int _selected;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _initial = widget.initialColor & 0xFFFFFFFF;
    _selected = _initial;
    _syncControllers(_initial);
    _hexController.addListener(_onHexChanged);
    _smaliController.addListener(_onSmaliChanged);
  }

  @override
  void dispose() {
    _hexController.dispose();
    _smaliController.dispose();
    super.dispose();
  }

  static String _formatHex(int color) =>
      ColorConverters.formatArgbHex(color, uppercase: true);

  void _syncControllers(
    int color, {
    bool updateHex = true,
    bool updateSmali = true,
  }) {
    _syncing = true;
    final hex = _formatHex(color);
    if (updateHex && _hexController.text.toUpperCase() != hex) {
      _hexController.text = hex;
    }
    if (updateSmali) {
      final smali = ColorConverters.colorToSmaliHex(hex);
      if (_smaliController.text.toLowerCase() != smali.toLowerCase()) {
        _smaliController.text = smali;
      }
    }
    _syncing = false;
  }

  void _onPickerChanged(int color) {
    if (_syncing) return;
    setState(() => _selected = color);
    _syncControllers(color);
  }

  void _onHexChanged() {
    if (_syncing) return;
    final parsed = ColorConverters.parseColor(
      ColorConverters.normalizeHex(_hexController.text),
    );
    if (parsed == null) return;

    final color = parsed & 0xFFFFFFFF;
    setState(() => _selected = color);
    _pickerKey.currentState?.setColor(color);
    _syncControllers(color, updateHex: false);
  }

  void _onSmaliChanged() {
    if (_syncing) return;
    final hex = ColorConverters.hexNumberToArgbHex(_smaliController.text);
    if (hex == null) return;
    final parsed = ColorConverters.parseColor(hex);
    if (parsed == null) return;

    final color = parsed & 0xFFFFFFFF;
    setState(() => _selected = color);
    _pickerKey.currentState?.setColor(color);
    _syncControllers(color, updateSmali: false);
  }

  void _resetToInitial() {
    if (_selected == _initial) return;
    setState(() => _selected = _initial);
    _pickerKey.currentState?.setColor(_initial);
    _syncControllers(_initial);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final r = ColorConverters.red(_selected);
    final g = ColorConverters.green(_selected);
    final b = ColorConverters.blue(_selected);
    final alphaPct = (ColorConverters.alpha(_selected) * 100 / 255).round();
    final hasChanged = _selected != _initial;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: colorScheme.surfaceContainerLow,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Compact Header
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.palette_rounded,
                      color: colorScheme.onPrimaryContainer,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Color',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          'RGB($r, $g, $b) · $alphaPct% alpha',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasChanged)
                    IconButton(
                      onPressed: _resetToInitial,
                      tooltip: 'Reset to initial',
                      icon: const Icon(Icons.restart_alt_rounded, size: 20),
                      style: IconButton.styleFrom(
                        foregroundColor: colorScheme.onSurfaceVariant,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // HSV + Alpha Interactive Canvas
              CustomColorPickerView(
                key: _pickerKey,
                color: _initial,
                onColorChanged: _onPickerChanged,
              ),
              const SizedBox(height: 8),

              // Old -> New Comparison Strip
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withAlpha(140),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: hasChanged
                            ? 'Tap to reset to initial color'
                            : 'Initial color',
                        child: InkWell(
                          onTap: hasChanged ? _resetToInitial : null,
                          borderRadius: BorderRadius.circular(10),
                          child: CheckerboardSwatch(
                            color: Color(_initial),
                            height: 28,
                            borderRadius: 10,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Expanded(
                      child: CheckerboardSwatch(
                        color: Color(_selected),
                        height: 28,
                        borderRadius: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Side-by-Side HEX & Smali Fields
              Row(
                children: [
                  Expanded(
                    child: _buildCodeField(
                      controller: _hexController,
                      label: 'HEX',
                      hint: '#AARRGGBB',
                      colorScheme: colorScheme,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildCodeField(
                      controller: _smaliController,
                      label: 'Smali',
                      hint: '0x...',
                      colorScheme: colorScheme,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Footer Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(_selected),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('OK'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCodeField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required ColorScheme colorScheme,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(
        fontSize: 13,
        fontFamily: 'monospace',
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withAlpha(160),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
    );
  }
}
