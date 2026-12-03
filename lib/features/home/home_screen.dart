import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:remixicon/remixicon.dart';

import '../../core/app_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/features/feature_item.dart';
import '../../core/style.dart';
import '../../core/widgets/liquid_nav_bar.dart';
import '../../core/widgets/smooth_tab_body.dart';
import '../../routes/app_routes.dart';
import '../user_profile/user_profile_controller.dart';
import '../user_profile/user_profile_model.dart';
import '../user_profile/user_profile_screen.dart';
import '../video_downloader/tabs/downloader_home_tab.dart';
import '../video_downloader/tabs/downloader_music_tab.dart';
import '../video_downloader/video_downloader_controller.dart';
import 'home_controller.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  void _ensureDownloaderController() {
    if (!Get.isRegistered<VideoDownloaderController>()) {
      Get.put(VideoDownloaderController(), permanent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensureDownloaderController();
    final downloaderController = Get.find<VideoDownloaderController>();
    final scheme = Theme.of(context).colorScheme;
    final tabs = [
      _buildHomeHubTab(context, scheme),
      DownloaderHomeTab(controller: downloaderController),
      DownloaderMusicTab(controller: downloaderController),
      const UserProfileScreen(showBackButton: false),
    ];

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Main Body with Pre-warmed Smooth Tab Transitions ──────────────
            Expanded(
              child: Obx(
                () => SmoothTabBody(
                  currentIndex: controller.currentNavIndex.value,
                  prewarmIndices: const [1],
                  children: tabs,
                ),
              ),
            ),

            // ── Water Drop Liquid Bottom Navigation Bar ─────────────────────
            _buildBottomNavigationBar(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeHubTab(BuildContext context, ColorScheme scheme) {
    return CustomScrollView(
      physics: const ClampingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'app_name'.tr,
                        style: openSansExtraBold.copyWith(
                          fontSize: 26,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'tagline'.tr,
                        style: openSansRegular.copyWith(
                          fontSize: 13,
                          color: scheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Profile',
                  onPressed: () => Get.toNamed(Routes.userProfile),
                  icon: const _ProfileAvatar(),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: const _WelcomeCard(),
          ),
        ),

        // ── Feature Categories with 2-Column Grid Layouts ───────────────────
        for (final category in controller.categories) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    category.tr,
                    style: openSansBold.copyWith(
                      fontSize: 16,
                      color: scheme.onSurface,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${controller.featuresFor(category).length} tools',
                      style: openSansSemiBold.copyWith(
                        fontSize: 11,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.15,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final feature = controller.featuresFor(category)[index];
                  return _FeatureGridCard(
                    feature: feature,
                    onTap: () => controller.openFeature(feature),
                  );
                },
                childCount: controller.featuresFor(category).length,
              ),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg = isDark ? const Color(0xFF131822) : Colors.white;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Obx(() {
          final current = controller.currentNavIndex.value;
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: LiquidNavBar(
              backgroundColor: navBg,
              waterDropColor: AppUi.brandDeep,
              inactiveIconColor: isDark
                  ? Colors.white54
                  : AppUi.brandDeep.withValues(alpha: 0.65),
              contentHeight: 49.0,
              bottomPadding: 14.0,
              iconSize: 25.0,
              selectedIndex: current,
              onItemSelected: controller.changeTab,
              items: const [
                LiquidNavItem(
                  filledIcon: Remix.home_5_fill,
                  outlinedIcon: Remix.home_5_line,
                ),
                LiquidNavItem(
                  filledIcon: Remix.download_2_fill,
                  outlinedIcon: Remix.download_2_line,
                ),
                LiquidNavItem(
                  filledIcon: Remix.music_2_fill,
                  outlinedIcon: Remix.music_2_line,
                ),
                LiquidNavItem(
                  filledIcon: Remix.settings_4_fill,
                  outlinedIcon: Remix.settings_4_line,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppUi.brandHero,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppUi.softGlow(AppUi.brandBlue, opacity: 0.32),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -28,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 28,
            bottom: -36,
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 12,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'ALL-IN-ONE TOOLKIT',
                        style: openSansBold.copyWith(
                          color: Colors.white,
                          fontSize: 10,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'welcome_title'.tr,
                  style: openSansExtraBold.copyWith(
                    color: Colors.white,
                    fontSize: 19,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'welcome_body'.tr,
                  style: openSansRegular.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fade(duration: 320.ms)
        .scale(begin: const Offset(0.97, 0.97), duration: 320.ms)
        .shimmer(duration: 1400.ms, color: Colors.white24);
  }
}

class _FeatureGridCard extends StatelessWidget {
  final FeatureItem feature;
  final VoidCallback onTap;

  const _FeatureGridCard({required this.feature, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: scheme.outline.withValues(alpha: isDark ? 0.12 : 0.08),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: AppUi.accentGradient(feature.color),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: AppUi.softGlow(feature.color, opacity: 0.35),
                      ),
                      child: Center(
                        child: FaIcon(feature.icon, size: 18, color: Colors.white),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: feature.color.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_outward_rounded,
                        size: 15,
                        color: feature.color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feature.title.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: openSansBold.copyWith(
                        fontSize: 14,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      feature.subtitle.tr,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: openSansRegular.copyWith(
                        fontSize: 11,
                        height: 1.3,
                        color: scheme.onSurface.withValues(alpha: 0.58),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    )
        .animate()
        .fade(duration: 280.ms)
        .scale(begin: const Offset(0.96, 0.96), duration: 280.ms);
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar();

  @override
  Widget build(BuildContext context) {
    if (Get.isRegistered<UserProfileController>()) {
      final profileController = Get.find<UserProfileController>();
      return Obx(() {
        final profile = profileController.profile.value;
        final imgFile = profileController.profileImageFile;
        return _buildAvatar(imgFile, profile.name);
      });
    }

    UserProfileModel? profile;
    try {
      if (Hive.isBoxOpen(AppConstants.boxUserProfile)) {
        final box = Hive.box<UserProfileModel>(AppConstants.boxUserProfile);
        if (box.isNotEmpty) profile = box.getAt(0);
      }
    } catch (_) {}

    final imgPath = profile?.imagePath;
    final imgFile =
        imgPath != null && File(imgPath).existsSync() ? File(imgPath) : null;
    return _buildAvatar(imgFile, profile?.name ?? '');
  }

  Widget _buildAvatar(File? imgFile, String name) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppUi.accentGradient(AppUi.brandBlue),
        boxShadow: AppUi.softGlow(AppUi.brandBlue, opacity: 0.25),
      ),
      child: CircleAvatar(
        radius: 17,
        backgroundColor: const Color(0xFF141923),
        backgroundImage: imgFile != null ? FileImage(imgFile) : null,
        child: imgFile == null
            ? Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'U',
                style: openSansBold.copyWith(color: Colors.white, fontSize: 13),
              )
            : null,
      ),
    );
  }
}
