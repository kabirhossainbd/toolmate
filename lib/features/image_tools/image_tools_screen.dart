import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_ui.dart';
import '../../core/style.dart';
import '../../core/widgets/app_motion.dart';
import 'image_tools_controller.dart';

class ImageToolsScreen extends GetView<ImageToolsController> {
  const ImageToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppUi.gradientScaffold(
      context: context,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: Text('Image Studio Pro', style: openSansBold.copyWith(fontSize: 18)),
        actions: [
          Obx(() {
            if (controller.originalFile.value == null) {
              return const SizedBox.shrink();
            }
            return IconButton(
              tooltip: 'Reset edits',
              onPressed: controller.resetTransforms,
              icon: const Icon(Icons.restart_alt_rounded),
            );
          }),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final original = controller.originalFile.value;
          final compressed = controller.compressedFile.value;
          final working = controller.isWorking.value;
          final quality = controller.quality.value;
          final maxWidth = controller.maxWidth.value;
          final fmt = controller.outputFormat.value;
          final isPng = fmt == ImageOutputFormat.png;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Source Picker Card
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
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            gradient: AppUi.accentGradient(AppUi.brandEmerald),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.auto_fix_high_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Compress, Resize & Edit',
                                style: openSansBold.copyWith(fontSize: 15),
                              ),
                              Text(
                                'Runs fast offline on background thread',
                                style: openSansRegular.copyWith(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.white60
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: working
                                ? null
                                : () => controller.pickImage(
                                      source: ImageSource.gallery,
                                    ),
                            icon: const Icon(Icons.photo_library_rounded, size: 18),
                            label: const Text('Gallery'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: working
                                ? null
                                : () => controller.pickImage(
                                      source: ImageSource.camera,
                                    ),
                            icon: const Icon(Icons.camera_alt_rounded, size: 18),
                            label: const Text('Camera'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (original != null) ...[
                const SizedBox(height: 14),

                // Controls Panel: Format, Resize, Quality, Transform
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppUi.cardSurface(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppUi.cardBorder(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Output Format
                      Row(
                        children: [
                          Text(
                            'Format',
                            style: openSansBold.copyWith(fontSize: 13.5),
                          ),
                          const Spacer(),
                          _SegmentChip(
                            label: 'JPG',
                            selected: !isPng,
                            color: AppUi.brandEmerald,
                            onTap: () =>
                                controller.outputFormat.value = ImageOutputFormat.jpg,
                          ),
                          const SizedBox(width: 8),
                          _SegmentChip(
                            label: 'PNG',
                            selected: isPng,
                            color: AppUi.brandEmerald,
                            onTap: () =>
                                controller.outputFormat.value = ImageOutputFormat.png,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Max Width Resize Presets
                      Text(
                        'Resize Width',
                        style: openSansBold.copyWith(fontSize: 13.5),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final opt in const [
                            (w: 0, label: 'Original'),
                            (w: 1920, label: '1920px'),
                            (w: 1280, label: '1280px'),
                            (w: 800, label: '800px'),
                          ])
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 3),
                                child: _SegmentChip(
                                  label: opt.label,
                                  selected: maxWidth == opt.w,
                                  color: AppUi.brandBlue,
                                  onTap: () => controller.maxWidth.value = opt.w,
                                ),
                              ),
                            ),
                        ],
                      ),

                      if (!isPng) ...[
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Quality',
                              style: openSansBold.copyWith(fontSize: 13.5),
                            ),
                            Text(
                              '$quality%',
                              style: openSansNumeric.copyWith(
                                fontSize: 13.5,
                                color: AppUi.brandEmerald,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: quality.toDouble(),
                          min: 15,
                          max: 100,
                          divisions: 17,
                          activeColor: AppUi.brandEmerald,
                          onChanged: (v) =>
                              controller.quality.value = v.round(),
                        ),
                        Row(
                          children: [
                            for (final q in const [
                              (v: 85, title: '85%', sub: 'High'),
                              (v: 70, title: '70%', sub: 'Medium'),
                              (v: 45, title: '45%', sub: 'Small'),
                              (v: 25, title: '25%', sub: 'Tiny'),
                            ])
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: _QualityPresetChip(
                                    title: q.title,
                                    subtitle: q.sub,
                                    selected: quality == q.v,
                                    color: AppUi.brandEmerald,
                                    onTap: () => controller.quality.value = q.v,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 14),
                      Text(
                        'Transform & Filter',
                        style: openSansBold.copyWith(fontSize: 13.5),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _ActionToggleChip(
                              icon: Icons.rotate_90_degrees_cw_rounded,
                              label:
                                  'Rotate ${controller.rotationQuarterTurns.value * 90}°',
                              active: controller.rotationQuarterTurns.value != 0,
                              onTap: controller.rotateRight,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionToggleChip(
                              icon: Icons.flip_rounded,
                              label: 'Flip H',
                              active: controller.flipHorizontal.value,
                              onTap: controller.toggleFlip,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionToggleChip(
                              icon: Icons.filter_b_and_w_rounded,
                              label: 'B&W',
                              active: controller.grayscale.value,
                              onTap: controller.toggleGrayscale,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppUi.brandEmerald,
                          ),
                          onPressed: working ? null : () => controller.compress(),
                          icon: const Icon(Icons.bolt_rounded),
                          label: Text(
                            isPng
                                ? 'Export Optimized PNG'
                                : 'Apply & Compress ($quality%)',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (working) ...[
                  const SizedBox(height: 22),
                  const Center(
                    child: AppOrbitalLoader(
                      color: AppUi.brandEmerald,
                      icon: Icons.auto_fix_high_rounded,
                      label: 'Processing image...',
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                _PreviewCard(
                  title: 'Original',
                  sizeLabel: controller.originalWidth.value > 0
                      ? '${controller.originalWidth.value}×${controller.originalHeight.value} • ${controller.formatSize(controller.originalBytes.value)}'
                      : controller.formatSize(controller.originalBytes.value),
                  child: Image.file(original, fit: BoxFit.cover, height: 170),
                ).animate().fadeIn(duration: 220.ms),
              ],

              if (compressed != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: AppUi.accentGradient(AppUi.brandEmerald),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: AppUi.softGlow(AppUi.brandEmerald, opacity: 0.25),
                  ),
                  child: Row(
                    children: [
                      AppLiquidCircularProgress(
                        progress:
                            (controller.savingsPercent / 100).clamp(0.0, 1.0),
                        size: 92,
                        color: Colors.white,
                        subtitle: 'Saved',
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Output Ready',
                              style: openSansBold.copyWith(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${controller.formatSize(controller.originalBytes.value)} → ${controller.formatSize(controller.compressedBytes.value)}',
                              style: openSansNumeric.copyWith(
                                color: Colors.white.withValues(alpha: 0.94),
                                fontSize: 13.5,
                              ),
                            ),
                            if (controller.outputWidth.value > 0) ...[
                              const SizedBox(height: 3),
                              Text(
                                '${controller.outputWidth.value}×${controller.outputHeight.value} • ${isPng ? "PNG" : "JPG"}',
                                style: openSansMedium.copyWith(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 240.ms).scale(begin: const Offset(0.96, 0.96)),
                const SizedBox(height: 12),
                _PreviewCard(
                  title: 'Processed Preview',
                  sizeLabel: controller.formatSize(controller.compressedBytes.value),
                  child: Image.file(compressed, fit: BoxFit.cover, height: 185),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                        ),
                        onPressed: working ? null : controller.saveResult,
                        icon: const Icon(Icons.save_alt_rounded, size: 18),
                        label: const Text(
                          'Save Photo',
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                        ),
                        onPressed: working ? null : controller.shareResult,
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text(
                          'Share',
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              if (controller.savedPath.value.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  controller.savedPath.value,
                  style: openSansMedium.copyWith(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}

class _QualityPresetChip extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _QualityPresetChip({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppScaleTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? color
              : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              style: openSansNumeric.copyWith(
                fontSize: 12.5,
                color: selected
                    ? Colors.white
                    : (isDark ? Colors.white : Colors.black87),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: openSansMedium.copyWith(
                fontSize: 10.5,
                color: selected
                    ? Colors.white.withValues(alpha: 0.9)
                    : (isDark ? Colors.white60 : Colors.grey.shade600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _SegmentChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppScaleTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color
              : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: openSansSemiBold.copyWith(
            fontSize: 11,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.black87),
          ),
        ),
      ),
    );
  }
}

class _ActionToggleChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ActionToggleChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppScaleTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: active
              ? AppUi.brandIndigo.withValues(alpha: isDark ? 0.25 : 0.12)
              : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: active ? AppUi.brandIndigo : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: active
                  ? AppUi.brandIndigo
                  : (isDark ? Colors.white70 : Colors.black87),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: openSansSemiBold.copyWith(
                  fontSize: 11,
                  color: active
                      ? AppUi.brandIndigo
                      : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final String title;
  final String sizeLabel;
  final Widget child;

  const _PreviewCard({
    required this.title,
    required this.sizeLabel,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppUi.cardSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        side: BorderSide(color: AppUi.cardBorder(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Text(title, style: openSansSemiBold),
                const Spacer(),
                Text(
                  sizeLabel,
                  style: openSansNumeric.copyWith(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}
