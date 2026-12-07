import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';

import '../../core/app_ui.dart';
import '../../core/style.dart';
import '../../core/widgets/app_motion.dart';
import 'video_frame_studio_controller.dart';

class VideoFrameStudioScreen extends GetView<VideoFrameStudioController> {
  const VideoFrameStudioScreen({super.key});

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
        title: Text('Video Frame Studio', style: openSansBold.copyWith(fontSize: 18)),
      ),
      body: SafeArea(
        child: Obx(() {
          final file = controller.videoFile.value;
          final working = controller.isWorking.value;
          final sec = controller.targetSeconds.value;
          final extracted = controller.frames;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Picker Card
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
                            gradient: AppUi.accentGradient(AppUi.brandCyan),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.movie_filter_rounded,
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
                                file == null
                                    ? 'Extract HD Video Frames'
                                    : controller.videoName.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: openSansBold.copyWith(fontSize: 14.5),
                              ),
                              Text(
                                file == null
                                    ? 'Grab crisp JPEG stills at any timestamp'
                                    : controller.formatSize(controller.videoBytes.value),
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
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppUi.brandCyan,
                      ),
                      onPressed: working ? null : controller.pickVideo,
                      icon: const Icon(Icons.video_library_rounded, size: 18),
                      label: Text(file == null ? 'Pick Video' : 'Change Video'),
                    ),
                  ],
                ),
              ),

              if (file != null) ...[
                const SizedBox(height: 14),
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Timestamp',
                            style: openSansBold.copyWith(fontSize: 13.5),
                          ),
                          Text(
                            '${sec.toStringAsFixed(1)}s',
                            style: openSansNumeric.copyWith(
                              fontSize: 13.5,
                              color: AppUi.brandCyan,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: sec.clamp(0.0, 60.0),
                        min: 0,
                        max: 60,
                        divisions: 120,
                        activeColor: AppUi.brandCyan,
                        onChanged: (v) => controller.targetSeconds.value = v,
                      ),
                      Row(
                        children: [
                          for (final t in const [0.0, 2.0, 5.0, 10.0, 15.0])
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 3),
                                child: AppScaleTap(
                                  onTap: () => controller.targetSeconds.value = t,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 7),
                                    decoration: BoxDecoration(
                                      color: (sec - t).abs() < 0.05
                                          ? AppUi.brandCyan
                                          : (isDark
                                              ? Colors.white.withValues(alpha: 0.06)
                                              : Colors.grey.shade100),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${t.toInt()}s',
                                      textAlign: TextAlign.center,
                                      style: openSansSemiBold.copyWith(
                                        fontSize: 11.5,
                                        color: (sec - t).abs() < 0.05
                                            ? Colors.white
                                            : (isDark
                                                ? Colors.white70
                                                : Colors.black87),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppUi.brandCyan,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: working
                                  ? null
                                  : () => controller.extractSingleFrame(),
                              icon: const Icon(Icons.photo_camera_rounded, size: 17),
                              label: const Text(
                                'Grab Frame',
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
                              onPressed:
                                  working ? null : controller.extractBurstFrames,
                              icon: const Icon(Icons.burst_mode_rounded, size: 17),
                              label: const Text(
                                'Multi-Snap',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              if (working) ...[
                const SizedBox(height: 22),
                const Center(
                  child: AppOrbitalLoader(
                    color: AppUi.brandCyan,
                    icon: Icons.movie_creation_rounded,
                    label: 'Extracting video frame...',
                  ),
                ),
              ],

              if (extracted.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  'Extracted Frames (${extracted.length})',
                  style: openSansBold.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 10),
                for (final frame in extracted)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppUi.cardSurface(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppUi.cardBorder(context)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Image.memory(
                          frame.bytes,
                          height: 185,
                          fit: BoxFit.cover,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppUi.brandCyan.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  frame.timeLabel,
                                  style: openSansNumeric.copyWith(
                                    fontSize: 12,
                                    color: AppUi.brandCyan,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${(frame.bytes.length / 1024).toStringAsFixed(0)} KB',
                                style: openSansMedium.copyWith(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.white60
                                      : Colors.grey.shade600,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Save to Gallery',
                                onPressed: () => controller.saveFrame(frame),
                                icon: const Icon(Icons.save_alt_rounded, size: 20),
                              ),
                              IconButton(
                                tooltip: 'Share',
                                onPressed: () => controller.shareFrame(frame),
                                icon: const Icon(Icons.share_rounded, size: 20),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 220.ms),
              ],
            ],
          );
        }),
      ),
    );
  }
}
