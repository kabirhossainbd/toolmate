import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/app_ui.dart';
import '../../core/style.dart';
import '../../core/widgets/app_motion.dart';
import '../video_downloader/widgets/media_thumbnail_view.dart';
import 'vault_controller.dart';

class VaultScreen extends GetView<VaultController> {
  const VaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppUi.gradientScaffold(
      context: context,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: Text('Private Vault', style: openSansBold.copyWith(fontSize: 18)),
        actions: [
          Obx(() {
            if (!controller.isUnlocked.value) return const SizedBox.shrink();
            return IconButton(
              icon: const Icon(Icons.lock_outline_rounded),
              tooltip: 'Lock',
              onPressed: controller.lock,
            );
          }),
        ],
      ),
      floatingActionButton: Obx(() {
        if (!controller.isUnlocked.value) return const SizedBox.shrink();
        return FloatingActionButton(
          onPressed: () => _showImportSheet(context),
          child: const Icon(Icons.add_rounded),
        );
      }),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: AppOrbitalLoader(
                color: AppUi.brandPurple,
                icon: Icons.lock_rounded,
                label: 'Opening secure vault...',
              ),
            );
          }
          if (!controller.isUnlocked.value) {
            return _LockGate(controller: controller);
          }
          return _FileList(controller: controller);
        }),
      ),
    );
  }

  void _showImportSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppUi.brandPurple),
              title: const Text('Import Photos'),
              subtitle: const Text('Select one or multiple private images'),
              onTap: () {
                Navigator.pop(ctx);
                controller.importMultipleImages();
              },
            ),
            ListTile(
              leading: const Icon(Icons.video_library_rounded, color: AppUi.brandDeep),
              title: const Text('Import Video'),
              subtitle: const Text('Store a private video inside vault'),
              onTap: () {
                Navigator.pop(ctx);
                controller.importVideoFromGallery();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded, color: AppUi.brandTeal),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(ctx);
                controller.importFromCamera();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _LockGate extends StatefulWidget {
  final VaultController controller;

  const _LockGate({required this.controller});

  @override
  State<_LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<_LockGate> {
  final _pinCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _pinCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pin = _pinCtrl.text;
    if (!widget.controller.hasPin.value) {
      if (pin != _confirmCtrl.text) {
        Get.snackbar('Vault', 'PINs do not match');
        return;
      }
      await widget.controller.setPin(pin);
    } else {
      await widget.controller.unlock(pin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final settingUp = !widget.controller.hasPin.value;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: AppUi.accentGradient(AppUi.brandPurple),
                    borderRadius: BorderRadius.circular(AppUi.radiusMd),
                    boxShadow: AppUi.softGlow(AppUi.brandPurple),
                  ),
                  child: const Icon(Icons.lock_rounded, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 20),
                Text(
                  settingUp ? 'Set vault PIN' : 'Enter vault PIN',
                  style: openSansBold.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  settingUp
                      ? 'Choose a PIN to protect your private files.'
                      : 'Unlock to view files stored in your vault.',
                  textAlign: TextAlign.center,
                  style: openSansRegular.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.65),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _pinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'PIN',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => settingUp ? null : _submit(),
                ),
                if (settingUp) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirmCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Confirm PIN',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                ],
                if (widget.controller.errorMessage.value.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    widget.controller.errorMessage.value,
                    style: openSansMedium.copyWith(color: scheme.error),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submit,
                    child: Text(settingUp ? 'Create PIN' : 'Unlock'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _FileList extends StatelessWidget {
  final VaultController controller;

  const _FileList({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.files.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.folder_open_rounded,
                size: 56,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35),
              ),
              const SizedBox(height: 12),
              Text(
                'Vault is empty',
                style: openSansSemiBold.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap + to import private photos or videos',
                style: openSansRegular.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        itemCount: controller.files.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final file = controller.files[index];
          final rawName = file.path.split(Platform.pathSeparator).last;
          final title = controller.displayTitle(rawName);
          final size = controller.formatSize(file.lengthSync());
          final isImage = controller.isImageFile(rawName);
          final isVideo = controller.isVideoFile(rawName);

          return AppScaleTap(
            onTap: () => controller.previewMedia(file),
            child: Material(
              color: AppUi.cardSurface(context),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppUi.radiusMd),
                side: BorderSide(color: AppUi.cardBorder(context)),
              ),
              child: ListTile(
                onTap: () => controller.previewMedia(file),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(AppUi.radiusSm),
                  child: SizedBox(
                    width: 54,
                    height: 54,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (isImage || isVideo)
                          MediaThumbnailView(
                            networkUrl: '',
                            localPath: file.path,
                            isImage: isImage,
                            maxWidth: 162,
                            fallback: Container(
                              decoration: BoxDecoration(
                                gradient:
                                    AppUi.accentGradient(AppUi.brandPurple),
                              ),
                              child: Icon(
                                isVideo
                                    ? Icons.videocam_rounded
                                    : Icons.image_rounded,
                                color: Colors.white,
                              ),
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              gradient: AppUi.accentGradient(AppUi.brandPurple),
                            ),
                            child: const Icon(
                              Icons.insert_drive_file_rounded,
                              color: Colors.white,
                            ),
                          ),
                        if (isVideo)
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.52),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                title: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: openSansSemiBold.copyWith(fontSize: 13.5),
                ),
                subtitle: Text(
                  '$size • ${isVideo ? "Video" : (isImage ? "Photo" : "File")} • Tap to preview',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: openSansRegular.copyWith(
                    fontSize: 11.5,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.58),
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Download to Gallery',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      icon: const Icon(
                        Icons.download_rounded,
                        color: AppUi.brandDeep,
                        size: 20,
                      ),
                      onPressed: () => controller.downloadToGallery(file),
                    ),
                    IconButton(
                      tooltip: 'Share',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      icon: const Icon(Icons.share_rounded, size: 19),
                      onPressed: () => controller.shareFile(file),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: Theme.of(context).colorScheme.error,
                        size: 20,
                      ),
                      onPressed: () => _confirmDelete(context, file),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }

  Future<void> _confirmDelete(BuildContext context, File file) async {
    final ok = await AppConfirmDialog.show(
      context,
      title: 'Delete file?',
      message: 'This removes the file from your private vault permanently.',
      icon: Icons.delete_outline_rounded,
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (ok) await controller.deleteFile(file);
  }
}
