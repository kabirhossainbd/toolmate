import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;

import '../../core/app_ui.dart';
import '../../core/style.dart';
import '../../core/widgets/app_motion.dart';
import 'pdf_tools_controller.dart';

class PdfToolsScreen extends GetView<PdfToolsController> {
  const PdfToolsScreen({super.key});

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
        title: Text('PDF Studio Pro', style: openSansBold.copyWith(fontSize: 18)),
        actions: [
          Obx(() {
            if (controller.activeMode.value == 0 &&
                controller.images.isNotEmpty) {
              return IconButton(
                tooltip: 'Clear Pages',
                onPressed: controller.clearImages,
                icon: const Icon(Icons.clear_all_rounded),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final mode = controller.activeMode.value;
          final working = controller.isWorking.value;
          final saved = controller.savedPdfs;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Mode Toggle
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppUi.cardSurface(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppUi.cardBorder(context)),
                ),
                child: Row(
                  children: [
                    _ModeTabButton(
                      icon: Icons.photo_library_rounded,
                      label: 'Photos → PDF',
                      selected: mode == 0,
                      onTap: () => controller.activeMode.value = 0,
                    ),
                    const SizedBox(width: 6),
                    _ModeTabButton(
                      icon: Icons.article_rounded,
                      label: 'Text → PDF',
                      selected: mode == 1,
                      onTap: () => controller.activeMode.value = 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Options Card (Title, Page Size, Margins, Page Numbers)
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
                    TextField(
                      onChanged: (v) => controller.customTitle.value = v,
                      decoration: InputDecoration(
                        labelText: mode == 0
                            ? 'Document Filename (optional)'
                            : 'Document Heading / Filename',
                        hintText: 'e.g. Study Notes or Receipt Scan',
                        prefixIcon: const Icon(Icons.drive_file_rename_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Page Size', style: openSansBold.copyWith(fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final entry in const [
                          (v: PdfPagePreset.a4, label: 'A4'),
                          (v: PdfPagePreset.letter, label: 'Letter'),
                          (v: PdfPagePreset.fit, label: 'Fit Image'),
                        ])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: _OptionChip(
                                label: entry.label,
                                selected: controller.pagePreset.value == entry.v,
                                onTap: () => controller.pagePreset.value = entry.v,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Margins', style: openSansBold.copyWith(fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final entry in const [
                          (v: PdfMarginPreset.none, label: 'None'),
                          (v: PdfMarginPreset.standard, label: 'Standard'),
                          (v: PdfMarginPreset.wide, label: 'Wide'),
                        ])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: _OptionChip(
                                label: entry.label,
                                selected: controller.marginPreset.value == entry.v,
                                onTap: () =>
                                    controller.marginPreset.value = entry.v,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Show page numbers',
                        style: openSansSemiBold.copyWith(fontSize: 13.5),
                      ),
                      value: controller.includePageNumbers.value,
                      activeTrackColor: AppUi.brandCoral,
                      onChanged: (v) =>
                          controller.includePageNumbers.value = v,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              if (mode == 0) ...[
                // Photo Picker + Page Grid
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppUi.brandCoral,
                        ),
                        onPressed: working ? null : controller.pickImages,
                        icon: const Icon(Icons.photo_library_rounded, size: 18),
                        label: const Text('Add Photos'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: working ? null : controller.captureImage,
                        icon: const Icon(Icons.camera_alt_rounded, size: 18),
                        label: const Text('Camera Scan'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (working)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: AppOrbitalLoader(
                        color: AppUi.brandCoral,
                        icon: Icons.picture_as_pdf_rounded,
                        label: 'Generating PDF...',
                      ),
                    ),
                  )
                else if (controller.images.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppUi.cardSurface(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppUi.cardBorder(context)),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.collections_outlined,
                          size: 42,
                          color: isDark ? Colors.white38 : Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add photos to build a multi-page PDF',
                          style: openSansSemiBold.copyWith(fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Reorder pages with arrows before exporting',
                          style: openSansRegular.copyWith(
                            fontSize: 12,
                            color: isDark ? Colors.white54 : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.images.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.9,
                    ),
                    itemBuilder: (context, index) {
                      final file = controller.images[index];
                      return Container(
                        decoration: BoxDecoration(
                          color: AppUi.cardSurface(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppUi.cardBorder(context)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(file, fit: BoxFit.cover),
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Page ${index + 1}',
                                  style: openSansBold.copyWith(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 6,
                              right: 6,
                              child: GestureDetector(
                                onTap: () => controller.removeImage(index),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 6,
                              right: 6,
                              bottom: 6,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _MiniPageMoveButton(
                                    icon: Icons.chevron_left_rounded,
                                    enabled: index > 0,
                                    onTap: () => controller.moveImageLeft(index),
                                  ),
                                  _MiniPageMoveButton(
                                    icon: Icons.chevron_right_rounded,
                                    enabled: index < controller.images.length - 1,
                                    onTap: () => controller.moveImageRight(index),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ] else ...[
                // Text -> PDF Composer
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppUi.cardSurface(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppUi.cardBorder(context)),
                  ),
                  child: TextField(
                    minLines: 7,
                    maxLines: 14,
                    onChanged: (v) => controller.textBody.value = v,
                    decoration: const InputDecoration(
                      hintText:
                          'Write or paste paragraphs here to export cleanly as a formatted PDF...',
                      border: InputBorder.none,
                      filled: false,
                    ),
                  ),
                ),
                if (working)
                  const Padding(
                    padding: EdgeInsets.only(top: 18),
                    child: Center(
                      child: AppOrbitalLoader(
                        color: AppUi.brandCoral,
                        icon: Icons.picture_as_pdf_rounded,
                        label: 'Formatting PDF document...',
                      ),
                    ),
                  ),
              ],

              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                      ),
                      onPressed: working ? null : controller.buildPdf,
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: const Text(
                        'Save PDF',
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppUi.brandCoral,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                      ),
                      onPressed: working ? null : controller.buildAndShare,
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: const Text(
                        'Build & Share',
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ],
              ),

              if (saved.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(
                  'Saved PDFs (${saved.length})',
                  style: openSansBold.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 10),
                for (final file in saved)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SavedPdfTile(
                      file: file,
                      sizeText: controller.formatSize(file.lengthSync()),
                      onShare: () => controller.sharePdf(file),
                      onDelete: () async {
                        final ok = await AppConfirmDialog.show(
                          context,
                          title: 'Delete PDF?',
                          message:
                              '“${p.basename(file.path)}” will be removed permanently.',
                          icon: Icons.delete_outline_rounded,
                          confirmLabel: 'Delete',
                          isDestructive: true,
                        );
                        if (ok) await controller.deleteSavedPdf(file);
                      },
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

class _ModeTabButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTabButton({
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
            color: selected ? AppUi.brandCoral : Colors.transparent,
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

class _OptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppScaleTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppUi.brandCoral
              : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: openSansSemiBold.copyWith(
            fontSize: 11.5,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.black87),
          ),
        ),
      ),
    );
  }
}

class _MiniPageMoveButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _MiniPageMoveButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.3,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
      ),
    );
  }
}

class _SavedPdfTile extends StatelessWidget {
  final File file;
  final String sizeText;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  const _SavedPdfTile({
    required this.file,
    required this.sizeText,
    required this.onShare,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppUi.cardSurface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppUi.cardBorder(context)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppUi.brandCoral.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.picture_as_pdf_rounded,
            color: AppUi.brandCoral,
            size: 20,
          ),
        ),
        title: Text(
          p.basename(file.path),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: openSansSemiBold.copyWith(fontSize: 13.5),
        ),
        subtitle: Text(
          sizeText,
          style: openSansNumeric.copyWith(
            fontSize: 11.5,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Share PDF',
              onPressed: onShare,
              icon: const Icon(Icons.share_rounded, size: 20),
            ),
            IconButton(
              tooltip: 'Delete PDF',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
