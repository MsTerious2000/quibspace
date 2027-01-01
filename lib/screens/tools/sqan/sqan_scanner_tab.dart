import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/core/utils/context_extensions.dart';
import 'package:url_launcher/url_launcher.dart';

class _ScanRecord {
  const _ScanRecord({
    required this.value,
    required this.formatLabel,
    required this.scannedAt,
  });

  final String value;
  final String formatLabel;
  final DateTime scannedAt;

  bool get isWebUrl {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}

class SQanScannerTab extends StatefulWidget {
  const SQanScannerTab({super.key});

  @override
  State<SQanScannerTab> createState() => _SQanScannerTabState();
}

class _SQanScannerTabState extends State<SQanScannerTab>
    with WidgetsBindingObserver {
  static bool get _isScannerSupported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  static bool get _isImageScanSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  final _imagePicker = ImagePicker();
  MobileScannerController? _controller;
  final List<_ScanRecord> _history = [];
  _ScanRecord? _latest;
  bool _isPaused = false;
  bool _isAnalyzingImage = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_isScannerSupported) {
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      if (!_isPaused) controller.start();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isPaused) return;
    _handleBarcodeCapture(capture);
  }

  bool _handleBarcodeCapture(BarcodeCapture capture) {
    if (capture.barcodes.isEmpty) return false;

    final barcode = capture.barcodes.first;
    final raw = (barcode.rawValue ?? barcode.displayValue ?? '').trim();
    if (raw.isEmpty) return false;

    final record = _ScanRecord(
      value: raw,
      formatLabel: _formatName(barcode.format),
      scannedAt: DateTime.now(),
    );

    HapticFeedback.mediumImpact();
    _controller?.stop();
    if (!mounted) return true;
    setState(() {
      _isPaused = true;
      _latest = record;
      _history.removeWhere(
        (item) =>
            item.value == record.value &&
            item.formatLabel == record.formatLabel,
      );
      _history.insert(0, record);
      if (_history.length > 20) _history.removeLast();
    });
    return true;
  }

  Future<void> _scanFromImage() async {
    final controller = _controller;
    if (controller == null || _isAnalyzingImage) return;

    final XFile? file;
    try {
      file = await _imagePicker.pickImage(source: ImageSource.gallery);
    } catch (_) {
      if (mounted) {
        context.showAppSnackBar('Could not open image picker. Please try again.');
      }
      return;
    }
    if (file == null || !mounted) return;

    setState(() => _isAnalyzingImage = true);
    try {
      final capture = await controller.analyzeImage(file.path);
      if (!mounted) return;
      final found = capture != null && _handleBarcodeCapture(capture);
      if (!found) {
        context.showAppSnackBar('No QR code or barcode found in that image.');
      }
    } catch (_) {
      if (mounted) {
        context.showAppSnackBar('Could not scan that image. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isAnalyzingImage = false);
    }
  }

  Future<void> _resumeScanning() async {
    setState(() => _isPaused = false);
    await _controller?.start();
  }

  Future<void> _togglePause() async {
    if (_isPaused) {
      await _resumeScanning();
    } else {
      await _controller?.stop();
      if (mounted) setState(() => _isPaused = true);
    }
  }

  Future<void> _copyValue(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) context.showAppSnackBar('Copied to clipboard.');
  }

  Future<void> _openUrl(String value) async {
    final uri = Uri.tryParse(value.trim());
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      context.showAppSnackBar('Could not open link.');
    }
  }

  String _formatName(BarcodeFormat format) {
    return switch (format) {
      BarcodeFormat.qrCode => 'QR CODE',
      BarcodeFormat.code128 => 'CODE 128',
      BarcodeFormat.code39 => 'CODE 39',
      BarcodeFormat.code93 => 'CODE 93',
      BarcodeFormat.ean13 => 'EAN-13',
      BarcodeFormat.ean8 => 'EAN-8',
      BarcodeFormat.upcA => 'UPC-A',
      BarcodeFormat.upcE => 'UPC-E',
      BarcodeFormat.dataMatrix => 'DATA MATRIX',
      BarcodeFormat.pdf417 => 'PDF417',
      BarcodeFormat.aztec => 'AZTEC',
      BarcodeFormat.codabar => 'CODABAR',
      BarcodeFormat.itf14 => 'ITF-14',
      BarcodeFormat.itf2of5 => 'ITF',
      _ => format.name.toUpperCase(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    if (!_isScannerSupported) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.no_photography_rounded,
                size: 56,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                'Camera scanning is available on Android, iOS, macOS, and web.',
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Switch to the Generate tab to create QR codes and barcodes.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller!;
    final latest = _latest;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: controller,
                  onDetect: _onDetect,
                  errorBuilder: (context, error) {
                    return ColoredBox(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.camera_alt_outlined,
                                size: 44,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                error.errorDetails?.message ??
                                    'Unable to access camera (${error.errorCode.name}).',
                                style: theme.textTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                IgnorePointer(
                  child: CustomPaint(
                    painter: _ViewfinderPainter(accentColor: primary),
                  ),
                ),
                if (_isPaused)
                  ColoredBox(
                    color: Colors.black.withValues(alpha: 0.45),
                    child: Center(
                      child: FilledButton.icon(
                        onPressed: _resumeScanning,
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        label: const Text('Scan again'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<MobileScannerState>(
          valueListenable: controller,
          builder: (context, state, _) {
            final torchOn = state.torchState == TorchState.on;
            final torchAvailable = state.torchState != TorchState.unavailable;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  tooltip: torchOn ? 'Turn off flash' : 'Turn on flash',
                  onPressed: torchAvailable ? controller.toggleTorch : null,
                  icon: Icon(
                    torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: 'Switch camera',
                  onPressed: controller.switchCamera,
                  icon: const Icon(Icons.cameraswitch_rounded),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: _isPaused ? 'Resume scanning' : 'Pause scanning',
                  onPressed: _togglePause,
                  icon: Icon(
                    _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  ),
                ),
                if (_isImageScanSupported) ...[
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    tooltip: 'Scan from image',
                    onPressed: _isAnalyzingImage ? null : _scanFromImage,
                    icon: _isAnalyzingImage
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.photo_library_rounded),
                  ),
                ],
              ],
            );
          },
        ),
        if (latest != null) ...[
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          latest.formatLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: primary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _formatTime(latest.scannedAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    latest.value,
                    style: AppTypography.mono(
                      fontSize: 15,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _copyValue(latest.value),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copy'),
                      ),
                      if (latest.isWebUrl)
                        OutlinedButton.icon(
                          onPressed: () => _openUrl(latest.value),
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          label: const Text('Open link'),
                        ),
                      OutlinedButton.icon(
                        onPressed: _resumeScanning,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Scan again'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_history.length > 1) ...[
          const SizedBox(height: 20),
          Text('Recent scans', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          ..._history.skip(1).map(
                (item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.qr_code_rounded, color: primary),
                  title: Text(
                    item.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${item.formatLabel} · ${_formatTime(item.scannedAt)}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Copy',
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () => _copyValue(item.value),
                  ),
                  onTap: () => _copyValue(item.value),
                ),
              ),
        ],
      ],
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _ViewfinderPainter extends CustomPainter {
  const _ViewfinderPainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final boxSide = size.shortestSide * 0.68;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: boxSide,
      height: boxSide,
    );

    final overlayPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(14)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.32),
    );

    final cornerPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const length = 26.0;
    final l = rect.left;
    final r = rect.right;
    final t = rect.top;
    final b = rect.bottom;

    // Top-left
    canvas.drawLine(Offset(l, t + length), Offset(l, t), cornerPaint);
    canvas.drawLine(Offset(l, t), Offset(l + length, t), cornerPaint);
    // Top-right
    canvas.drawLine(Offset(r - length, t), Offset(r, t), cornerPaint);
    canvas.drawLine(Offset(r, t), Offset(r, t + length), cornerPaint);
    // Bottom-left
    canvas.drawLine(Offset(l, b - length), Offset(l, b), cornerPaint);
    canvas.drawLine(Offset(l, b), Offset(l + length, b), cornerPaint);
    // Bottom-right
    canvas.drawLine(Offset(r - length, b), Offset(r, b), cornerPaint);
    canvas.drawLine(Offset(r, b - length), Offset(r, b), cornerPaint);
  }

  @override
  bool shouldRepaint(_ViewfinderPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}
