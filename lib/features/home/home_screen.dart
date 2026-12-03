import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../core/app_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/features/feature_item.dart';
import '../../core/style.dart';
import '../../routes/app_routes.dart';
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
      Get.put(VideoDownloaderController());
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensureDownloaderController();
    final downloaderController = Get.find<VideoDownloaderController>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // ── Main Body Switcher ───────────────────────────────────────────
            Expanded(
              child: Obx(() {
                switch (controller.currentNavIndex.value) {
                  case 0:
                    return _buildHomeHubTab(context, scheme);
                  case 1:
                    return DownloaderHomeTab(controller: downloaderController);
                  case 2:
                    return DownloaderMusicTab(controller: downloaderController);
                  case 3:
                    return const UserProfileScreen();
                  default:
                    return _buildHomeHubTab(context, scheme);
                }
              }),
            ),

            // ── Glassmorphism 4-Tab Bottom Navigation Bar ───────────────────
            _buildBottomNavigationBar(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeHubTab(BuildContext context, ColorScheme scheme) {
    return CustomScrollView(
      physics: const ClampingScrollPhysics(),
      cacheExtent: 200.0,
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
                  tooltip: 'Settings',
                  onPressed: () => Get.toNamed(Routes.userProfile),
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.settings_outlined,
                      color: scheme.primary,
                      size: 20,
                    ),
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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14141A) : Colors.white,
        border: Border(
          top: BorderSide(
            color: scheme.outline.withValues(alpha: isDark ? 0.12 : 0.08),
          ),
        ),
      ),
      child: Obx(() {
        final current = controller.currentNavIndex.value;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.home_rounded, 'Home', current, scheme, isDark),
            _buildNavItem(1, Icons.download_rounded, 'Downloader', current, scheme, isDark),
            _buildNavItem(2, Icons.music_note_rounded, 'Music', current, scheme, isDark),
            _buildNavItem(3, Icons.settings_rounded, 'Settings', current, scheme, isDark),
          ],
        );
      }),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, int currentTab, ColorScheme scheme, bool isDark) {
    final isSelected = index == currentTab;
    final unselectedColor = isDark ? Colors.white38 : Colors.grey.shade500;

    return GestureDetector(
      onTap: () => controller.currentNavIndex.value = index,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? scheme.primary : unselectedColor,
            size: 22,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? scheme.primary : unselectedColor,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 3,
            width: isSelected ? 20 : 0,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppUi.brandHero,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppUi.softGlow(AppUi.brandBlue, opacity: 0.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'welcome_title'.tr,
            style: openSansBold.copyWith(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            'welcome_body'.tr,
            style: openSansRegular.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    )
        .animate()
        .fade(duration: 400.ms)
        .scale(begin: const Offset(0.97, 0.97), duration: 400.ms)
        .shimmer(duration: 1500.ms, color: Colors.white24);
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
    final cardBg = isDark ? const Color(0xFF1A1F27) : Colors.white;

    return Material(
      color: cardBg,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: scheme.outline.withValues(alpha: isDark ? 0.12 : 0.08),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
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
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: AppUi.accentGradient(feature.color),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppUi.softGlow(feature.color, opacity: 0.35),
                    ),
                    child: Center(
                      child: FaIcon(feature.icon, size: 18, color: Colors.white),
                    ),
                  ),
                  Icon(
                    Icons.arrow_outward_rounded,
                    size: 18,
                    color: feature.color,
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
                  const SizedBox(height: 2),
                  Text(
                    feature.subtitle.tr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: openSansRegular.copyWith(
                      fontSize: 11,
                      color: scheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fade(duration: 350.ms)
        .scale(begin: const Offset(0.95, 0.95), duration: 350.ms);
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar();

  @override
  Widget build(BuildContext context) {
    UserProfileModel? profile;
    try {
      final box = Hive.box<UserProfileModel>(AppConstants.boxUserProfile);
      if (box.isNotEmpty) profile = box.getAt(0);
    } catch (_) {}

    final imgPath = profile?.imagePath;
    final hasImage = imgPath != null && File(imgPath).existsSync();
    final name = profile?.name ?? '';

    return CircleAvatar(
      radius: 18,
      backgroundColor: AppUi.brandBlue,
      backgroundImage: hasImage ? FileImage(File(imgPath)) : null,
      child: !hasImage
          ? Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'U',
              style: openSansBold.copyWith(color: Colors.white, fontSize: 13),
            )
          : null,
    );
  }
}
