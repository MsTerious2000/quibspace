import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/utils/context_extensions.dart';

class _CodeFormat {
  const _CodeFormat({
    required this.label,
    required this.hint,
    required this.barcode,
    this.isSquare = false,
  });

  final String label;
  final String hint;
  final Barcode barcode;
  final bool isSquare;
}

class SQanGeneratorTab extends StatefulWidget {
  const SQanGeneratorTab({super.key});

  @override
  State<SQanGeneratorTab> createState() => _SQanGeneratorTabState();
}

class _SQanGeneratorTabState extends State<SQanGeneratorTab> {
  static final List<_CodeFormat> _formats = [
    _CodeFormat(
      label: 'QR Code',
      hint: 'Enter text, URL, Wi-Fi info, or any data',
      barcode: Barcode.qrCode(),
      isSquare: true,
    ),
    _CodeFormat(
      label: 'Code 128',
      hint: 'Enter ASCII text or numbers',
      barcode: Barcode.code128(),
    ),
    _CodeFormat(
      label: 'EAN-13',
      hint: 'Enter 12 or 13 digits (e.g. 590123412345)',
      barcode: Barcode.ean13(),
    ),
    _CodeFormat(
      label: 'EAN-8',
      hint: 'Enter 7 or 8 digits (e.g. 9638507)',
      barcode: Barcode.ean8(),
    ),
    _CodeFormat(
      label: 'UPC-A',
      hint: 'Enter 11 or 12 digits (e.g. 03600029145)',
      barcode: Barcode.upcA(),
    ),
    _CodeFormat(
      label: 'Code 39',
      hint: 'Enter uppercase letters, digits, or - . \$ / + % space',
      barcode: Barcode.code39(),
    ),
    _CodeFormat(
      label: 'Aztec',
      hint: 'Enter text or data',
      barcode: Barcode.aztec(),
      isSquare: true,
    ),
    _CodeFormat(
      label: 'Data Matrix',
      hint: 'Enter text or data',
      barcode: Barcode.dataMatrix(),
      isSquare: true,
    ),
    _CodeFormat(
      label: 'PDF417',
      hint: 'Enter text or data',
      barcode: Barcode.pdf417(),
    ),
  ];

  final _controller = TextEditingController();
  int _selectedIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _copyValue() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) context.showAppSnackBar('Copied value to clipboard.');
  }

  void _clear() {
    _controller.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final format = _formats[_selectedIndex];
    final data = _controller.text.trim();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Format', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(_formats.length, (index) {
            final item = _formats[index];
            return ChoiceChip(
              label: Text(item.label),
              selected: _selectedIndex == index,
              onSelected: (_) => setState(() => _selectedIndex = index),
            );
          }),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          maxLines: format.isSquare ? 3 : 1,
          decoration: InputDecoration(
            labelText: 'Content',
            hintText: format.hint,
            border: const OutlineInputBorder(),
            suffixIcon: data.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: _clear,
                  ),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outline),
          ),
          child: data.isEmpty
              ? SizedBox(
                  height: 180,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 56,
                          color: Colors.black26,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Enter content above to generate a code.',
                          style: TextStyle(color: Colors.black54),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: BarcodeWidget(
                    barcode: format.barcode,
                    data: data,
                    width: format.isSquare ? 220 : 280,
                    height: format.isSquare ? 220 : 120,
                    color: Colors.black,
                    backgroundColor: Colors.white,
                    errorBuilder: (context, error) => SizedBox(
                      height: 120,
                      child: Center(
                        child: Text(
                          'Invalid ${format.label} data:\n$error',
                          style: TextStyle(color: primary == AppColors.primaryDark ? Colors.red.shade700 : scheme.error),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        if (data.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _copyValue,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy value'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _clear,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Clear'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
