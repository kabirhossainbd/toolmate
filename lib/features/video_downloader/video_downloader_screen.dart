import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:video_thumbnail_gen/video_thumbnail_gen.dart';

import '../../core/app_ui.dart';
import '../../core/style.dart';
import 'social_media_service.dart';
import 'video_downloader_controller.dart';
import 'video_model.dart';

// ─── Brand colors (constant) ──────────────────────────────────────────────────
const _kBlue = AppUi.brandDeep;

class VideoDownloaderScreen extends GetView<VideoDownloaderController> {
  const VideoDownloaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppUi.gradientScaffold(
      context: context,
      appBar: _buildAppBar(context),
      extendBodyBehindAppBar: false,
      body: Column(
        children: [
          _buildTabBar(context),
          Expanded(
            child: TabBarView(
              controller: controller.tabController,
              children: [
                _InsertLinkTab(controller: controller),
                _DownloadedTab(controller: controller),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark ? Colors.white : Colors.black87;
    final titleColor = isDark ? Colors.white : Colors.black87;

    return AppBar(
      elevation: 0,
      leadingWidth: 0,
      leading: const SizedBox(),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: iconColor, size: 20),
            onPressed: () => Get.back(),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: AppUi.accentGradient(_kBlue),
              borderRadius: BorderRadius.circular(10),
              boxShadow: AppUi.softGlow(_kBlue, opacity: 0.35),
            ),
            child:
                const Icon(Icons.download_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 8),
          Text(
            'Video Downloader',
            style: openSansBold.copyWith(
              color: titleColor,
              fontSize: 15,
            ),
          ),
        ],
      ),
      centerTitle: false,
      actions: [
        // Container(
        //   margin: const EdgeInsets.only(right: 12),
        //   padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        //   decoration: BoxDecoration(
        //     gradient: const LinearGradient(
        //       colors: [Color(0xFFFF8F00), Color(0xFFFFB300)],
        //     ),
        //     borderRadius: BorderRadius.circular(20),
        //   ),
        //   child: Row(
        //     children: [
        //       const Icon(Icons.diamond_rounded, color: Colors.white, size: 14),
        //       const SizedBox(width: 4),
        //       Text(
        //         'Sale 60%',
        //         style: openSansBold.copyWith(color: Colors.white, fontSize: 12),
        //       ),
        //     ],
        //   ),
        // ),
      ],
    );
  }

  Widget _buildTabBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tabBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final dividerColor =
        isDark ? Colors.white12 : Colors.grey.shade200;

    return Container(
      decoration: BoxDecoration(
        color: tabBg,
        border: Border(
          bottom: BorderSide(color: dividerColor, width: 1),
        ),
      ),
      child: TabBar(
        controller: controller.tabController,
        labelColor: _kBlue,
        unselectedLabelColor: isDark ? Colors.grey.shade400 : Colors.grey,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        unselectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w400, fontSize: 15),
        indicatorColor: _kBlue,
        indicatorWeight: 2.5,
        tabs: const [
          Tab(text: 'Insert link'),
          Tab(text: 'Download'),
        ],
      ),
    );
  }
}

// ─── Insert Link Tab ──────────────────────────────────────────────────────────
class _InsertLinkTab extends StatelessWidget {
  final VideoDownloaderController controller;
  const _InsertLinkTab({required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sectionBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final fieldFill = isDark ? const Color(0xFF2C2C2E) : Colors.grey.shade100;
    final hintColor = isDark ? Colors.grey.shade500 : Colors.grey.shade400;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade300;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    final dividerBg = isDark ? const Color(0xFF121212) : Colors.grey.shade100;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── URL input section ───────────────────────────────────────────────
          Container(
            color: sectionBg,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              children: [
                // TextField + Paste button
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller.textEditingController,
                        onChanged: (val) {
                          controller.urlController.value = val;
                          controller.updatePlatformFromUrl(val);
                        },
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87),
                        decoration: InputDecoration(
                          hintText:
                              'Paste YouTube, Instagram, TikTok… link',
                          hintStyle:
                              TextStyle(color: hintColor, fontSize: 13),
                          filled: true,
                          fillColor: fieldFill,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide:
                                const BorderSide(color: _kBlue, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: controller.pasteFromClipboard,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        decoration: BoxDecoration(
                          color: _kBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Paste',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SupportedPlatformsRow(controller: controller),
                const SizedBox(height: 14),

                // Download button
                Obx(() => GestureDetector(
                      onTap: (controller.urlController.value.isEmpty ||
                              controller.isFetching.value ||
                              controller.isDownloading.value)
                          ? null
                          : () => controller
                              .fetchVideoInfo(controller.urlController.value),
                      child: Container(
                        width: double.infinity,
                        padding:
                            const EdgeInsets.symmetric(vertical: 15),
                        decoration: BoxDecoration(
                          color: (controller.urlController.value.isEmpty &&
                                  !controller.isFetching.value)
                              ? (isDark
                                  ? Colors.grey.shade700
                                  : Colors.grey.shade300)
                              : _kBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (controller.isFetching.value ||
                                controller.isDownloading.value)
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            else
                              const Icon(Icons.download_rounded,
                                  color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              controller.isFetching.value
                                  ? 'Fetching...'
                                  : controller.isDownloading.value
                                      ? 'Downloading...'
                                      : 'Download',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),

                // Download progress
                Obx(() {
                  if (!controller.isDownloading.value) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: controller.downloadProgress.value,
                            backgroundColor: isDark
                                ? Colors.grey.shade700
                                : Colors.grey.shade200,
                            color: _kBlue,
                            minHeight: 6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${(controller.downloadProgress.value * 100).toStringAsFixed(0)}% Downloaded',
                          style:
                              TextStyle(color: subtitleColor, fontSize: 12),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),

          // ── Media found preview card ────────────────────────────────────────
          Obx(() {
            if (controller.currentVideo.value == null) {
              return const SizedBox.shrink();
            }
            final video = controller.currentVideo.value!;
            final selected = controller.selectedMedia.value;
            final isImage = video.isImage;
            final cardBg = isDark ? const Color(0xFF2C2C2E) : Colors.white;
            final cancelBorder =
                isDark ? Colors.white24 : Colors.grey.shade300;
            final cancelText =
                isDark ? Colors.grey.shade300 : Colors.black54;
            final items = controller.resolvedItems;

            return Column(
              children: [
                if (items.length > 1)
                  _MediaPickerStrip(
                    items: items.toList(),
                    selected: selected,
                    onSelect: controller.selectMedia,
                    isDark: isDark,
                  ),
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color:
                            isDark ? Colors.white10 : Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(
                              alpha: isDark ? 0.3 : 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2)),
                    ],
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12)),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              height: 180,
                              width: double.infinity,
                              child: _PreviewThumb(
                                thumbnailUrl: video.thumbnailUrl,
                                downloadUrl: selected?.downloadUrl ?? '',
                                isImage: isImage,
                                isDark: isDark,
                              ),
                            ),
                            if (!isImage)
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: Colors.black45,
                                  borderRadius: BorderRadius.circular(26),
                                ),
                                child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 32),
                              ),
                            Positioned(
                              left: 10,
                              top: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  [
                                    if (video.platform.isNotEmpty)
                                      video.platform,
                                    isImage ? 'Image' : 'Video',
                                  ].join(' · '),
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 11),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(video.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87)),
                            const SizedBox(height: 4),
                            Text(
                                video.platform.isNotEmpty
                                    ? video.platform
                                    : Uri.parse(video.url).host,
                                style: TextStyle(
                                    color: subtitleColor, fontSize: 12)),
                            const SizedBox(height: 12),
                            if (!isImage && selected != null) ...[
                              GestureDetector(
                                onTap: () => _showQualityBottomSheet(context, controller),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _kBlue.withValues(alpha: isDark ? 0.22 : 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: _kBlue, width: 1.2),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.tune_rounded, color: _kBlue, size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Obx(() => Text(
                                              'Quality: ${controller.selectedStream.value?.qualityLabel ?? (selected.streams.isNotEmpty ? selected.streams.first.qualityLabel : "Select Quality")}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color: isDark ? Colors.white : _kBlue,
                                              ),
                                            )),
                                      ),
                                      const Icon(Icons.keyboard_arrow_down_rounded, color: _kBlue),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: controller.clearPreview,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      decoration: BoxDecoration(
                                        border:
                                            Border.all(color: cancelBorder),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                        child: Text('Cancel',
                                            style: TextStyle(
                                                color: cancelText,
                                                fontWeight:
                                                    FontWeight.w500)),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      if (!isImage && controller.selectedStream.value == null && selected != null && selected.streams.isNotEmpty) {
                                        controller.selectedStream.value = selected.streams.first;
                                      }
                                      controller.downloadVideo();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      decoration: BoxDecoration(
                                        color: _kBlue,
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                        child: Text(
                                            isImage
                                                ? 'Save Image'
                                                : (controller.selectedStream.value?.isAudioOnly == true
                                                    ? 'Save Audio Track'
                                                    : 'Save to Gallery'),
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight:
                                                    FontWeight.w600)),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),

          // ── Divider ─────────────────────────────────────────────────────────
          Container(height: 8, color: dividerBg),

          // ── How to Download guide ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How to Download',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black87),
                ),
                const SizedBox(height: 16),
                _HowToStep(
                  number: 1,
                  text:
                      'Open YouTube, Instagram, TikTok… and copy the video link',
                ),
                const SizedBox(height: 12),
                _HowToStep(
                  number: 2,
                  text: 'Paste the link here and tap Download',
                ),
                const SizedBox(height: 12),
                _HowToStep(
                  number: 3,
                  text:
                      'Pick a video/image if there are multiple, then Save to Gallery',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SupportedPlatformsRow extends StatefulWidget {
  final VideoDownloaderController controller;
  const _SupportedPlatformsRow({required this.controller});

  @override
  State<_SupportedPlatformsRow> createState() => _SupportedPlatformsRowState();
}

class _SupportedPlatformsRowState extends State<_SupportedPlatformsRow> {
  late final List<GlobalKey> _itemKeys;
  int? _lastScrolledIndex;

  @override
  void initState() {
    super.initState();
    _itemKeys = List.generate(
      SocialMediaService.supportedPlatforms.length,
      (_) => GlobalKey(),
    );
    ever(widget.controller.detectedPlatformIndex, _onPlatformIndexChanged);
  }

  void _onPlatformIndexChanged(int index) {
    if (index < 0) {
      _lastScrolledIndex = null;
      return;
    }
    if (index == _lastScrolledIndex) return;
    _lastScrolledIndex = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _itemKeys[index].currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final platforms = SocialMediaService.supportedPlatforms;

    return Obx(() {
      final selectedIndex = widget.controller.detectedPlatformIndex.value;

      return SizedBox(
        height: 32,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: platforms.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, i) {
            final isSelected = i == selectedIndex;
            return Container(
              key: _itemKeys[i],
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? _kBlue.withValues(alpha: isDark ? 0.22 : 0.1)
                    : (isDark
                        ? const Color(0xFF2C2C2E)
                        : Colors.grey.shade100),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? _kBlue
                      : (isDark ? Colors.white12 : Colors.grey.shade300),
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Text(
                platforms[i],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? _kBlue
                      : (isDark ? Colors.grey.shade300 : Colors.black54),
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

class _MediaPickerStrip extends StatelessWidget {
  final List<ResolvedMedia> items;
  final ResolvedMedia? selected;
  final ValueChanged<ResolvedMedia> onSelect;
  final bool isDark;

  const _MediaPickerStrip({
    required this.items,
    required this.selected,
    required this.onSelect,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 86,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final item = items[i];
          final isSelected = identical(item, selected) ||
              item.downloadUrl == selected?.downloadUrl;
          return GestureDetector(
            onTap: () => onSelect(item),
            child: Container(
              width: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? _kBlue : Colors.transparent,
                  width: 2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    item.thumbnailUrl.isNotEmpty
                        ? Image.network(
                            item.thumbnailUrl,
                            fit: BoxFit.cover,
                            cacheWidth: 160,
                            cacheHeight: 160,
                            filterQuality: FilterQuality.low,
                            errorBuilder: (_, _, _) =>
                                item.kind == MediaKind.video
                                    ? _VideoFrameThumb(
                                        url: item.downloadUrl,
                                        isDark: isDark,
                                      )
                                    : _videoOrImageFallback(
                                        context: context,
                                        isDark: isDark,
                                        kind: item.kind,
                                      ),
                          )
                        : item.kind == MediaKind.video
                            ? _VideoFrameThumb(
                                url: item.downloadUrl,
                                isDark: isDark,
                              )
                            : _videoOrImageFallback(
                                context: context,
                                isDark: isDark,
                                kind: item.kind,
                              ),
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.kind == MediaKind.video ? 'VID' : 'IMG',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 9),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

Widget _videoOrImageFallback({
  required BuildContext context,
  required bool isDark,
  required MediaKind kind,
}) {
  return ColoredBox(
    color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
    child: Icon(
      kind == MediaKind.video ? Icons.videocam : Icons.image,
      color: Colors.white70,
    ),
  );
}

/// Preview image: network cover when available, otherwise first video frame.
class _PreviewThumb extends StatelessWidget {
  final String thumbnailUrl;
  final String downloadUrl;
  final bool isImage;
  final bool isDark;

  const _PreviewThumb({
    required this.thumbnailUrl,
    required this.downloadUrl,
    required this.isImage,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (thumbnailUrl.isNotEmpty) {
      return Image.network(
        thumbnailUrl,
        height: 180,
        width: double.infinity,
        fit: BoxFit.cover,
        cacheWidth: 720,
        cacheHeight: 360,
        filterQuality: FilterQuality.low,
        errorBuilder: (_, _, _) {
          if (!isImage && downloadUrl.isNotEmpty) {
            return _VideoFrameThumb(url: downloadUrl, isDark: isDark);
          }
          return _videoPlaceholder(isImage: isImage);
        },
      );
    }
    if (!isImage && downloadUrl.isNotEmpty) {
      return _VideoFrameThumb(url: downloadUrl, isDark: isDark);
    }
    return _videoPlaceholder(isImage: isImage);
  }
}

Widget _videoPlaceholder({bool isImage = false}) {
  return ColoredBox(
    color: Colors.grey.shade800,
    child: Center(
      child: Icon(
        isImage ? Icons.image_outlined : Icons.play_circle_outline_rounded,
        color: Colors.white70,
        size: 60,
      ),
    ),
  );
}

/// Still frame extracted from a remote/local video URL.
class _VideoFrameThumb extends StatefulWidget {
  final String url;
  final bool isDark;

  const _VideoFrameThumb({
    required this.url,
    required this.isDark,
  });

  @override
  State<_VideoFrameThumb> createState() => _VideoFrameThumbState();
}

class _VideoFrameThumbState extends State<_VideoFrameThumb> {
  static final _cache = <String, Uint8List?>{};
  Uint8List? _bytes;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _VideoFrameThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _bytes = null;
      _loading = true;
      _load();
    }
  }

  Future<void> _load() async {
    final url = widget.url;
    if (url.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    if (_cache.containsKey(url)) {
      if (!mounted) return;
      setState(() {
        _bytes = _cache[url];
        _loading = false;
      });
      return;
    }
    try {
      final data = await VideoThumbnail.thumbnailData(
        video: url,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 720,
        timeMs: 500,
        quality: 75,
      );
      _cache[url] = data;
      if (!mounted) return;
      setState(() {
        _bytes = data;
        _loading = false;
      });
    } catch (_) {
      _cache[url] = null;
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bytes != null) {
      return Image.memory(
        _bytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        filterQuality: FilterQuality.low,
      );
    }
    if (_loading) {
      return ColoredBox(
        color: widget.isDark ? Colors.grey.shade800 : Colors.grey.shade300,
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return _videoOrImageFallback(
      context: context,
      isDark: widget.isDark,
      kind: MediaKind.video,
    );
  }
}

// ─── Downloaded Videos Tab ───────────────────────────────────────────────────
class _DownloadedTab extends StatelessWidget {
  final VideoDownloaderController controller;
  const _DownloadedTab({required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final emptyIconColor =
        isDark ? Colors.grey.shade700 : Colors.grey.shade300;
    final emptyTextColor =
        isDark ? Colors.grey.shade400 : Colors.grey.shade500;
    final emptySubColor =
        isDark ? Colors.grey.shade600 : Colors.grey.shade400;
    final countColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Obx(() {
      if (controller.downloadHistory.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.video_library_outlined,
                  size: 72, color: emptyIconColor),
              const SizedBox(height: 16),
              Text('No downloads yet',
                  style: TextStyle(
                      color: emptyTextColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Text('Paste a social media link to save video or image',
                  style: TextStyle(color: emptySubColor, fontSize: 13)),
            ],
          ),
        );
      }

      return Column(
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${controller.downloadHistory.length} item(s)',
                  style: TextStyle(color: countColor, fontSize: 13),
                ),
                GestureDetector(
                  onTap: () {
                    Get.defaultDialog(
                      title: 'Clear All',
                      middleText: 'Remove all downloaded items?',
                      textConfirm: 'Clear All',
                      textCancel: 'Cancel',
                      confirmTextColor: Colors.white,
                      buttonColor: Colors.red,
                      onConfirm: () {
                        controller.clearHistory();
                        Get.back();
                      },
                    );
                  },
                  child: const Text('Clear all',
                      style: TextStyle(color: Colors.red, fontSize: 13)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              physics: const ClampingScrollPhysics(),
              cacheExtent: 250,
              addAutomaticKeepAlives: false,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: controller.downloadHistory.length,
              itemBuilder: (context, index) {
                final video = controller.downloadHistory[index];
                return _VideoListItem(
                  video: video,
                  controller: controller,
                );
              },
            ),
          ),
        ],
      );
    });
  }
}

// ─── Video List Item ─────────────────────────────────────────────────────────
class _VideoListItem extends StatelessWidget {
  final VideoModel video;
  final VideoDownloaderController controller;

  const _VideoListItem({required this.video, required this.controller});

  void _showOptionsBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final handleColor = isDark ? Colors.grey.shade700 : Colors.grey.shade300;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: sheetBg,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: handleColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                video.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.black87),
              ),
            ),
            const Divider(),
            _BottomSheetOption(
              icon: Icons.copy_rounded,
              label: 'Copy Link',
              onTap: () {
                Get.back();
                controller.copyLink(video);
              },
            ),
            if (!video.isImage)
              _BottomSheetOption(
                icon: Icons.play_circle_outline_rounded,
                label: 'Play now',
                onTap: () {
                  Get.back();
                  controller.openMedia(video);
                },
              )
            else
              _BottomSheetOption(
                icon: Icons.image_outlined,
                label: 'View image',
                onTap: () {
                  Get.back();
                  controller.openMedia(video);
                },
              ),
            _BottomSheetOption(
              icon: Icons.share_rounded,
              label: 'Share',
              onTap: () {
                Get.back();
                controller.shareVideo(video);
              },
            ),
            _BottomSheetOption(
              icon: Icons.delete_outline_rounded,
              label: 'Delete',
              color: Colors.red,
              onTap: () {
                Get.back();
                Get.defaultDialog(
                  title: 'Delete',
                  middleText: 'Delete "${video.title}"?',
                  textConfirm: 'Delete',
                  textCancel: 'Cancel',
                  confirmTextColor: Colors.white,
                  buttonColor: Colors.red,
                  onConfirm: () {
                    Get.back();
                    controller.deleteVideo(video);
                  },
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF2C2C2E) : Colors.white;
    final cardBorder = isDark ? Colors.white10 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final secondaryColor =
        isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    final dividerColor = isDark ? Colors.white24 : Colors.grey.shade300;
    final iconMenuColor = isDark ? Colors.grey.shade400 : Colors.black54;

    final isAudio = video.mediaType == 'audio' ||
        video.savePath.endsWith('.m4a') ||
        video.savePath.endsWith('.mp3');

    final fileSize = controller.getFileSize(video.savePath);
    final cleanTitle = video.title
        .replaceAll(RegExp(r'\s*\[.*?\]'), '')
        .replaceAll(RegExp(r'\s*\(.*?\)$'), '')
        .trim();
    final fileName = cleanTitle.length > 30
        ? '${cleanTitle.substring(0, 30)}...'
        : cleanTitle;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => controller.openMedia(video),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                // Thumbnail / play icon / audio badge
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: isAudio
                      ? Container(
                          width: 72,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2196F3), Color(0xFF1565C0)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.audiotrack_rounded,
                                  color: Colors.white, size: 20),
                              SizedBox(height: 2),
                              Text(
                                'AUDIO',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Stack(
                          alignment: Alignment.center,
                          children: [
                            _listThumb(video),
                            Container(
                              width: 72,
                              height: 52,
                              color: Colors.black26,
                              child: Icon(
                                  video.isImage
                                      ? Icons.image_outlined
                                      : Icons.play_circle_outline_rounded,
                                  color: Colors.white,
                                  size: 28),
                            ),
                          ],
                        ),
                ),
                const SizedBox(width: 12),

          // Title + size + actions
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: titleColor),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _showOptionsBottomSheet(context),
                      child: Icon(Icons.more_vert,
                          color: iconMenuColor, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      fileSize,
                      style:
                          TextStyle(color: secondaryColor, fontSize: 12),
                    ),
                    const Spacer(),
                    // Share
                    GestureDetector(
                      onTap: () => controller.shareVideo(video),
                      child: Row(
                        children: [
                          Icon(Icons.share_rounded,
                              size: 15, color: secondaryColor),
                          const SizedBox(width: 3),
                          Text('Share',
                              style: TextStyle(
                                  color: secondaryColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    Container(
                      height: 14,
                      width: 1,
                      color: dividerColor,
                      margin:
                          const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    // Delete
                    GestureDetector(
                      onTap: () {
                        Get.defaultDialog(
                          title: 'Delete',
                          middleText: 'Delete this item?',
                          textConfirm: 'Delete',
                          textCancel: 'Cancel',
                          confirmTextColor: Colors.white,
                          buttonColor: Colors.red,
                          onConfirm: () {
                            Get.back();
                            controller.deleteVideo(video);
                          },
                        );
                      },
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 15, color: Colors.red.shade400),
                          const SizedBox(width: 3),
                          Text('Delete',
                              style: TextStyle(
                                  color: Colors.red.shade400,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
          ),
        ),
      ),
    );
  }

  Widget _listThumb(VideoModel video) {
    final local = File(video.savePath);
    if (local.existsSync() && video.isImage) {
      return Image.file(
        local,
        width: 72,
        height: 52,
        fit: BoxFit.cover,
        cacheWidth: 144,
        cacheHeight: 104,
        filterQuality: FilterQuality.low,
        errorBuilder: (ctx, err, _) => _thumbPlaceholder(),
      );
    }
    if (local.existsSync() && !video.isImage) {
      return SizedBox(
        width: 72,
        height: 52,
        child: _VideoFrameThumb(url: video.savePath, isDark: true),
      );
    }
    if (video.thumbnailUrl.isNotEmpty) {
      return Image.network(
        video.thumbnailUrl,
        width: 72,
        height: 52,
        fit: BoxFit.cover,
        cacheWidth: 144,
        cacheHeight: 104,
        filterQuality: FilterQuality.low,
        errorBuilder: (ctx, err, _) => _thumbPlaceholder(),
      );
    }
    return _thumbPlaceholder();
  }

  Widget _thumbPlaceholder() {
    return Container(
      width: 72,
      height: 52,
      color: Colors.grey.shade800,
    );
  }
}

// ─── Helper Widgets ───────────────────────────────────────────────────────────
class _HowToStep extends StatelessWidget {
  final int number;
  final String text;
  const _HowToStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final circleColor =
        isDark ? Colors.grey.shade600 : Colors.grey.shade400;
    final numColor = isDark ? Colors.grey.shade300 : Colors.grey.shade700;
    final textColor = isDark ? Colors.grey.shade300 : Colors.grey.shade700;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: circleColor, width: 1.5),
          ),
          child: Center(
            child: Text(
              '$number',
              style: TextStyle(
                  color: numColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 13),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              text,
              style: TextStyle(color: textColor, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Quality Selection BottomSheet ───────────────────────────────────────────
class _QualityItemTile extends StatelessWidget {
  final StreamOption stream;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _QualityItemTile({
    required this.stream,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? _kBlue.withValues(alpha: isDark ? 0.25 : 0.1)
              : (isDark ? const Color(0xFF2C2C2E) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? _kBlue
                : (isDark ? Colors.white12 : Colors.grey.shade300),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              stream.isAudioOnly
                  ? Icons.audiotrack_rounded
                  : Icons.video_collection_rounded,
              color: isSelected
                  ? _kBlue
                  : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stream.qualityLabel,
                    style: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w600,
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  Text(
                    '${stream.container.toUpperCase()}${stream.formattedSize.isNotEmpty ? " • ${stream.formattedSize}" : ""}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected
                  ? _kBlue
                  : (isDark ? Colors.grey.shade600 : Colors.grey.shade400),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

void _showQualityBottomSheet(
    BuildContext context, VideoDownloaderController controller) {
  final media = controller.selectedMedia.value;
  if (media == null) return;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final bg = isDark ? const Color(0xFF1E1E1E) : Colors.white;

  showModalBottomSheet(
    context: context,
    backgroundColor: bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return Obx(() {
        final streams = media.streams;
        final selected = controller.selectedStream.value;

        final videoStreams = streams.where((s) => !s.isAudioOnly).toList();
        final audioStreams = streams.where((s) => s.isAudioOnly).toList();

        return Container(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.downloading_rounded, color: _kBlue),
                    const SizedBox(width: 8),
                    Text(
                      'Select Download Quality',
                      style: openSansBold.copyWith(
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (videoStreams.isNotEmpty) ...[
                  Text(
                    '🎥 Video Format & Resolution',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color:
                          isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...videoStreams.map((st) {
                    final isSel = selected == st;
                    return _QualityItemTile(
                      stream: st,
                      isSelected: isSel,
                      isDark: isDark,
                      onTap: () => controller.selectedStream.value = st,
                    );
                  }),
                  const SizedBox(height: 16),
                ],
                if (audioStreams.isNotEmpty) ...[
                  Text(
                    '🎵 Audio Extract (MP3 / M4A)',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color:
                          isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...audioStreams.map((st) {
                    final isSel = selected == st;
                    return _QualityItemTile(
                      stream: st,
                      isSelected: isSel,
                      isDark: isDark,
                      onTap: () => controller.selectedStream.value = st,
                    );
                  }),
                  const SizedBox(height: 16),
                ],
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kBlue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.download_rounded,
                        color: Colors.white),
                    label: Text(
                      selected?.isAudioOnly == true
                          ? 'Download Audio Track'
                          : 'Download (${selected?.qualityLabel ?? "Selected Quality"})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      controller.downloadVideo();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      });
    },
  );
}

class _BottomSheetOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _BottomSheetOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = color ??
        (isDark ? Colors.grey.shade200 : Colors.black87);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: defaultColor, size: 22),
            const SizedBox(width: 16),
            Text(label,
                style: TextStyle(
                    color: defaultColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
