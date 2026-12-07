import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/app_ui.dart';
import '../../core/style.dart';
import '../../core/widgets/app_motion.dart';
import '../../routes/app_routes.dart';
import '../home/home_controller.dart';
import '../video_downloader/video_downloader_controller.dart';
import 'qr_scanner_controller.dart';

class QrScannerScreen extends GetView<QrScannerController> {
  const QrScannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _QrScannerBody(controller: controller);
  }
}

class _QrScannerBody extends StatefulWidget {
  const _QrScannerBody({required this.controller});

  final QrScannerController controller;

  @override
  State<_QrScannerBody> createState() => _QrScannerBodyState();
}

class _QrScannerBodyState extends State<_QrScannerBody>
    with SingleTickerProviderStateMixin {
  late final MobileScannerController _scanner;
  late final AnimationController _laserController;
  final GlobalKey _qrPaintKey = GlobalKey();
  final TextEditingController _genTextCtrl =
      TextEditingController(text: 'https://toolmate.app');

  @override
  void initState() {
    super.initState();
    _scanner = MobileScannerController();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _laserController.dispose();
    _scanner.dispose();
    _genTextCtrl.dispose();
    super.dispose();
  }

  void _sendUrlToDownloader(String url) {
    if (!Get.isRegistered<VideoDownloaderController>()) {
      Get.put(VideoDownloaderController(), permanent: true);
    }
    final downloader = Get.find<VideoDownloaderController>();
    downloader.onUrlChanged(url);
    downloader.changeTab(0);
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().changeTab(1);
    }
    Get.until((route) => route.settings.name == Routes.home || route.isFirst);
    downloader.fetchVideoInfo(url);
  }

  Future<void> _exportQrPng({required bool share}) async {
    try {
      final boundary =
          _qrPaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();

      final temp = await getTemporaryDirectory();
      final file = File(
        p.join(temp.path, 'toolmate_qr_${DateTime.now().millisecondsSinceEpoch}.png'),
      );
      await file.writeAsBytes(pngBytes, flush: true);

      if (share) {
        await SharePlus.instance.share(
          ShareParams(files: [XFile(file.path)], text: 'QR Code from Toolmate'),
        );
        return;
      }

      bool? saved;
      try {
        saved = await GallerySaver.saveImage(file.path, albumName: 'ToolMate')
            .timeout(const Duration(seconds: 6));
      } catch (_) {}

      Get.snackbar(
        'QR Studio',
        saved == true ? 'QR code saved to Gallery' : 'QR code saved: ${file.path}',
      );
    } catch (e) {
      Get.snackbar('QR Studio', 'Export failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return AppUi.gradientScaffold(
      context: context,
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: Text('QR & Barcode Hub', style: openSansBold.copyWith(fontSize: 18)),
        actions: [
          Obx(() {
            if (c.activeTab.value != 0) return const SizedBox.shrink();
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Flip Camera',
                  icon: const Icon(Icons.cameraswitch_rounded),
                  onPressed: () => _scanner.switchCamera(),
                ),
                IconButton(
                  tooltip: 'Torch',
                  icon: Icon(
                    c.torchOn.value
                        ? Icons.flash_on_rounded
                        : Icons.flash_off_rounded,
                    color: c.torchOn.value ? AppUi.brandAmber : null,
                  ),
                  onPressed: () async {
                    await _scanner.toggleTorch();
                    c.toggleTorch();
                  },
                ),
              ],
            );
          }),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final tab = c.activeTab.value;
          return Column(
            children: [
              // Scan | Generate Switcher
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: AppUi.cardSurface(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppUi.cardBorder(context)),
                  ),
                  child: Row(
                    children: [
                      _QrTabChip(
                        icon: Icons.qr_code_scanner_rounded,
                        label: 'Scan',
                        selected: tab == 0,
                        onTap: () => c.activeTab.value = 0,
                      ),
                      const SizedBox(width: 6),
                      _QrTabChip(
                        icon: Icons.qr_code_2_rounded,
                        label: 'Generate',
                        selected: tab == 1,
                        onTap: () => c.activeTab.value = 1,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: tab == 0
                    ? _buildScanView(context, c)
                    : _buildGeneratorView(context, c),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildScanView(BuildContext context, QrScannerController c) {
    final scheme = Theme.of(context).colorScheme;
    final result = c.lastResult.value;
    final kind = result.isEmpty ? '' : QrScannerController.classifyPayload(result);
    final wifi = result.isEmpty ? null : QrScannerController.parseWifiPayload(result);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        SizedBox(
          height: 250,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppUi.radiusLg),
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _scanner,
                  onDetect: (capture) {
                    final barcodes = capture.barcodes;
                    if (barcodes.isEmpty) return;
                    final raw = barcodes.first.rawValue;
                    if (raw != null) c.handleScan(raw);
                  },
                ),
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _laserController,
                    builder: (context, _) => CustomPaint(
                      painter: _ScannerReticlePainter(
                        progress: _laserController.value,
                        accent: AppUi.brandCyan,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            hintText: 'Paste QR or link content...',
            filled: true,
            prefixIcon: const Icon(Icons.qr_code_2_rounded),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppUi.radiusSm),
              borderSide: BorderSide.none,
            ),
          ),
          onChanged: c.setManualResult,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppUi.cardSurface(context),
            borderRadius: BorderRadius.circular(AppUi.radiusMd),
            border: Border.all(color: AppUi.cardBorder(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Scan Result', style: openSansBold.copyWith(fontSize: 14)),
                  const Spacer(),
                  if (kind.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppUi.brandIndigo.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        kind,
                        style: openSansBold.copyWith(
                          fontSize: 10.5,
                          color: AppUi.brandIndigo,
                        ),
                      ),
                    ).animate().fadeIn(),
                ],
              ),
              const SizedBox(height: 8),
              if (wifi != null) ...[
                Text(
                  'Network: ${wifi.ssid} (${wifi.security})',
                  style: openSansSemiBold.copyWith(fontSize: 13.5),
                ),
                if (wifi.password.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          'Password: ${wifi.password}',
                          style: openSansRegular.copyWith(fontSize: 13),
                        ),
                      ),
                      TextButton(
                        onPressed: () => c.copyResult(wifi.password),
                        child: const Text('Copy Pass'),
                      ),
                    ],
                  ),
                ],
              ] else
                SelectableText(
                  result.isEmpty
                      ? 'Point camera at a QR or barcode above'
                      : result,
                  style: openSansRegular.copyWith(
                    fontSize: 13.5,
                    color: result.isEmpty
                        ? scheme.onSurface.withValues(alpha: 0.45)
                        : null,
                  ),
                ),
              const SizedBox(height: 12),
              if (result.isNotEmpty && (kind == 'URL' || kind == 'Media URL')) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppUi.brandDeep,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => c.openInBrowserOrApp(result),
                    icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                    label: const Text(
                      'Open in Browser',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (kind == 'Media URL') ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                      ),
                      onPressed: () => _sendUrlToDownloader(result),
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text(
                        'Download Media',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
              ] else if (result.isNotEmpty && kind == 'Text') ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppUi.brandDeep,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => c.openInBrowserOrApp(result),
                    icon: const Icon(Icons.travel_explore_rounded, size: 18),
                    label: const Text(
                      'Search on Google',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ] else if (result.isNotEmpty &&
                  (kind == 'Email' || kind == 'Phone')) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppUi.brandIndigo,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => c.openInBrowserOrApp(result),
                    icon: Icon(
                      kind == 'Email'
                          ? Icons.email_rounded
                          : Icons.call_rounded,
                      size: 18,
                    ),
                    label: Text(
                      kind == 'Email' ? 'Send Email' : 'Call Number',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 11,
                        ),
                      ),
                      onPressed: result.isEmpty ? null : () => c.copyResult(),
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: const Text(
                        'Copy',
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 11,
                        ),
                      ),
                      onPressed: result.isEmpty ? null : c.shareResult,
                      icon: const Icon(Icons.share_rounded, size: 17),
                      label: const Text(
                        'Share',
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Clear',
                    onPressed: result.isEmpty ? null : c.clearResult,
                    icon: const Icon(Icons.clear_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (c.history.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'Recent Scans (${c.history.length})',
                style: openSansBold.copyWith(fontSize: 14),
              ),
              const Spacer(),
              TextButton(
                onPressed: c.clearHistory,
                child: const Text('Clear'),
              ),
            ],
          ),
          for (final item in c.history.take(8))
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppUi.cardSurface(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppUi.cardBorder(context)),
              ),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppUi.brandIndigo.withValues(alpha: 0.12),
                  child: Icon(
                    item.kind == 'URL' || item.kind == 'Media URL'
                        ? Icons.link_rounded
                        : (item.kind == 'Wi-Fi'
                            ? Icons.wifi_rounded
                            : Icons.qr_code_rounded),
                    size: 16,
                    color: AppUi.brandIndigo,
                  ),
                ),
                title: Text(
                  item.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: openSansMedium.copyWith(fontSize: 13),
                ),
                subtitle: Text(item.kind, style: const TextStyle(fontSize: 11)),
                onTap: () => c.setManualResult(item.value),
                trailing: IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  onPressed: () => c.copyResult(item.value),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildGeneratorView(BuildContext context, QrScannerController c) {
    final mode = c.generateMode.value;
    final payload = c.effectiveGeneratePayload;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppUi.cardSurface(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppUi.cardBorder(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _QrTabChip(
                    icon: Icons.text_fields_rounded,
                    label: 'Text / URL',
                    selected: mode == 0,
                    onTap: () => c.generateMode.value = 0,
                  ),
                  const SizedBox(width: 8),
                  _QrTabChip(
                    icon: Icons.wifi_rounded,
                    label: 'Wi-Fi QR',
                    selected: mode == 1,
                    onTap: () => c.generateMode.value = 1,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (mode == 0)
                TextField(
                  controller: _genTextCtrl,
                  maxLines: 3,
                  onChanged: (v) => c.generateInput.value = v,
                  decoration: const InputDecoration(
                    labelText: 'URL or Text',
                    hintText: 'https://example.com',
                  ),
                )
              else ...[
                TextField(
                  onChanged: (v) => c.wifiSsid.value = v,
                  decoration: const InputDecoration(
                    labelText: 'Wi-Fi Network Name (SSID)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => c.wifiPassword.value = v,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final sec in const ['WPA', 'WEP', 'nopass'])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: AppScaleTap(
                            onTap: () => c.wifiSecurity.value = sec,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: c.wifiSecurity.value == sec
                                    ? AppUi.brandIndigo
                                    : Colors.grey.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                sec == 'nopass' ? 'Open' : sec,
                                textAlign: TextAlign.center,
                                style: openSansSemiBold.copyWith(
                                  fontSize: 11.5,
                                  color: c.wifiSecurity.value == sec
                                      ? Colors.white
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: RepaintBoundary(
            key: _qrPaintKey,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppUi.softGlow(AppUi.brandIndigo, opacity: 0.18),
              ),
              child: payload.isEmpty
                  ? SizedBox(
                      width: 210,
                      height: 210,
                      child: Center(
                        child: Text(
                          'Enter details above to preview QR',
                          textAlign: TextAlign.center,
                          style: openSansMedium.copyWith(
                            fontSize: 13,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ),
                    )
                  : CustomPaint(
                      size: const Size.square(210),
                      painter: _QrCodePainter(data: payload),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppUi.brandIndigo,
                ),
                onPressed:
                    payload.isEmpty ? null : () => _exportQrPng(share: false),
                icon: const Icon(Icons.save_alt_rounded, size: 18),
                label: const Text('Save PNG'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    payload.isEmpty ? null : () => _exportQrPng(share: true),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text('Share QR'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QrTabChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _QrTabChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: AppScaleTap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppUi.brandIndigo : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? Colors.white
                    : (isDark ? Colors.white70 : Colors.black87),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: openSansBold.copyWith(
                  fontSize: 12.5,
                  color: selected
                      ? Colors.white
                      : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QrCodePainter extends CustomPainter {
  final String data;

  const _QrCodePainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    final ops = pw.Barcode.qrCode().make(
      data,
      width: size.width,
      height: size.height,
    );
    final blackPaint = Paint()..color = const Color(0xFF0F172A);
    for (final op in ops) {
      if (op is pw.BarcodeBar && op.black) {
        canvas.drawRect(
          Rect.fromLTWH(op.left, op.top, op.width, op.height),
          blackPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrCodePainter oldDelegate) =>
      data != oldDelegate.data;
}

class _ScannerReticlePainter extends CustomPainter {
  final double progress;
  final Color accent;

  const _ScannerReticlePainter({
    required this.progress,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final frameSize = size.shortestSide * 0.64;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: frameSize,
      height: frameSize,
    );

    final overlay = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(18)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      overlay,
      Paint()..color = Colors.black.withValues(alpha: 0.36),
    );

    const cornerLen = 24.0;
    final cornerPaint = Paint()
      ..color = accent
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(rect.topLeft, rect.topLeft.translate(cornerLen, 0), cornerPaint);
    canvas.drawLine(rect.topLeft, rect.topLeft.translate(0, cornerLen), cornerPaint);
    canvas.drawLine(rect.topRight, rect.topRight.translate(-cornerLen, 0), cornerPaint);
    canvas.drawLine(rect.topRight, rect.topRight.translate(0, cornerLen), cornerPaint);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft.translate(cornerLen, 0), cornerPaint);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft.translate(0, -cornerLen), cornerPaint);
    canvas.drawLine(rect.bottomRight, rect.bottomRight.translate(-cornerLen, 0), cornerPaint);
    canvas.drawLine(rect.bottomRight, rect.bottomRight.translate(0, -cornerLen), cornerPaint);

    final y = rect.top + 10 + (rect.height - 20) * progress;
    final beamRect = Rect.fromLTWH(rect.left + 10, y - 1.5, rect.width - 20, 3);
    canvas.drawRect(
      beamRect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            accent.withValues(alpha: 0.0),
            accent,
            accent.withValues(alpha: 0.0),
          ],
        ).createShader(beamRect),
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerReticlePainter oldDelegate) =>
      progress != oldDelegate.progress || accent != oldDelegate.accent;
}
