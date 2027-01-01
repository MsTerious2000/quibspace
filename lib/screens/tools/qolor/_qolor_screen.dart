import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/screens/tools/qolor/logic/qolor_color_math.dart';
import 'package:quibspace/screens/tools/qolor/logic/qolor_color_names.dart';
import 'package:quibspace/screens/tools/qolor/widgets/qolor_code_tile.dart';
import 'package:quibspace/screens/tools/qolor/widgets/qolor_sv_picker.dart';

class QolorScreen extends StatefulWidget {
  const QolorScreen({super.key});

  @override
  State<QolorScreen> createState() => _QolorScreenState();
}

class _QolorScreenState extends State<QolorScreen> {
  final math.Random _random = math.Random();
  late final TextEditingController _hexController;
  final FocusNode _hexFocus = FocusNode();

  // Start on QuibSpace's signature cyan.
  HSVColor _hsv = HSVColor.fromColor(const Color(0xFF06B6D4));
  bool _hexInvalid = false;

  Color get _color => _hsv.toColor();

  @override
  void initState() {
    super.initState();
    _hexController = TextEditingController(
      text: QolorColorMath.toHex(_color, includeAlpha: false),
    );
    _hexFocus.addListener(() {
      if (!_hexFocus.hasFocus) {
        _syncHexField();
      }
    });
  }

  @override
  void dispose() {
    _hexController.dispose();
    _hexFocus.dispose();
    super.dispose();
  }

  void _setHsv(HSVColor next, {bool updateHexField = true}) {
    setState(() {
      _hsv = next;
      _hexInvalid = false;
    });
    if (updateHexField && !_hexFocus.hasFocus) {
      _syncHexField();
    }
  }

  void _setColor(Color color) {
    _setHsv(HSVColor.fromColor(color));
    _syncHexField();
  }

  void _syncHexField() {
    final text = QolorColorMath.toHex(_color, includeAlpha: false);
    if (_hexController.text != text) {
      _hexController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    if (_hexInvalid) {
      setState(() => _hexInvalid = false);
    }
  }

  void _onHexChanged(String value) {
    final parsed = QolorColorMath.parseHex(value);
    if (parsed == null) {
      setState(() => _hexInvalid = value.trim().isNotEmpty);
      return;
    }
    _setHsv(HSVColor.fromColor(parsed), updateHexField: false);
  }

  void _pickRandomColor() {
    final h = _random.nextDouble() * 360.0;
    final s = 0.35 + _random.nextDouble() * 0.65;
    final v = 0.45 + _random.nextDouble() * 0.55;
    _setHsv(HSVColor.fromAHSV(_hsv.alpha, h, s, v));
    _syncHexField();
  }

  Future<void> _copyHex() async {
    final hex = QolorColorMath.toHex(_color);
    await Clipboard.setData(ClipboardData(text: hex));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied HEX: $hex'),
          duration: const Duration(milliseconds: 1200),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final fgSecondary = isDark
        ? AppColors.foregroundSecondaryDark
        : AppColors.foregroundSecondaryLight;

    final color = _color;
    final onSwatch = QolorColorMath.contrastColor(color);
    final matches = findNearestColorNames(color, count: 4);
    final bestMatch = matches.first;
    final hex = QolorColorMath.toHex(color);
    final rgb = QolorColorMath.toRgb(color);
    final hsl = QolorColorMath.toHsl(color);
    final hsv = QolorColorMath.toHsv(color);
    final cmyk = QolorColorMath.toCmyk(color);
    final oklch = QolorColorMath.toOklch(color);
    final opacityPct = (_hsv.alpha * 100).round();

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: TitleRichText(
          onAppBar: true,
          icon: Icons.color_lens_rounded,
          segments: [TitleSegment.cyan('Q'), TitleSegment.foreground('olor')],
        ),
        actions: [
          IconButton(
            tooltip: 'Random color',
            onPressed: _pickRandomColor,
            icon: const Icon(Icons.shuffle_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // Live color preview swatch + suggested name
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
                color: color,
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bestMatch.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: onSwatch,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          bestMatch.isExact
                              ? 'Exact match  •  $hex'
                              : '~${(bestMatch.similarity * 100).round()}% match  •  $hex',
                          style: AppTypography.mono(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                            color: onSwatch.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _copyHex,
                    style: FilledButton.styleFrom(
                      backgroundColor: onSwatch.withValues(alpha: 0.16),
                      foregroundColor: onSwatch,
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Interactive SV pad + Hue + Opacity sliders
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  QolorSvPicker(
                    hsv: _hsv,
                    height: 190,
                    onChanged: (next) {
                      _setHsv(next);
                      _syncHexField();
                    },
                  ),
                  const SizedBox(height: 14),
                  QolorHueSlider(
                    hue: _hsv.hue,
                    onChanged: (h) {
                      _setHsv(_hsv.withHue(h));
                      _syncHexField();
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'OPACITY',
                        style: AppTypography.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: fgSecondary,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: _hsv.alpha,
                          onChanged: (a) => _setHsv(_hsv.withAlpha(a)),
                        ),
                      ),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '$opacityPct%',
                          textAlign: TextAlign.right,
                          style: AppTypography.mono(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _hexController,
                    focusNode: _hexFocus,
                    onChanged: _onHexChanged,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                      LengthLimitingTextInputFormatter(9),
                    ],
                    style: AppTypography.mono(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Enter HEX code',
                      hintText: '#06B6D4',
                      errorText: _hexInvalid ? 'Use #RGB, #RRGGBB, or #RRGGBBAA' : null,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      prefixIcon: const Icon(Icons.tag_rounded, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Suggested color names
            Text(
              'SUGGESTED NAMES',
              style: AppTypography.mono(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: fgSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final match in matches)
                  ActionChip(
                    avatar: CircleAvatar(
                      backgroundColor: match.color,
                      radius: 10,
                    ),
                    label: Text(
                      '${match.name} ${(match.similarity * 100).round()}%',
                    ),
                    onPressed: () => _setColor(match.color),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // All common color codes
            Text(
              'COLOR CODES',
              style: AppTypography.mono(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: fgSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  QolorCodeTile(label: 'HEX', value: hex, isDark: isDark),
                  Divider(height: 1, color: border),
                  QolorCodeTile(label: 'RGB', value: rgb, isDark: isDark),
                  Divider(height: 1, color: border),
                  QolorCodeTile(label: 'HSL', value: hsl, isDark: isDark),
                  Divider(height: 1, color: border),
                  QolorCodeTile(label: 'HSV', value: hsv, isDark: isDark),
                  Divider(height: 1, color: border),
                  QolorCodeTile(label: 'CMYK', value: cmyk, isDark: isDark),
                  Divider(height: 1, color: border),
                  QolorCodeTile(label: 'OKLCH', value: oklch, isDark: isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
