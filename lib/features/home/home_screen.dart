import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:remixicon/remixicon.dart';

import '../../core/app_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/features/feature_catalog.dart';
import '../../core/features/feature_item.dart';
import '../../core/style.dart';
import '../../core/widgets/app_motion.dart';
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

  Future<void> _confirmExitApp(BuildContext context) async {
    if (controller.isExitDialogOpen) return;
    controller.isExitDialogOpen = true;
    try {
      final shouldExit = await AppConfirmDialog.show(
        context,
        title: 'exit_title'.tr,
        message: 'exit_message'.tr,
        icon: Icons.exit_to_app_rounded,
        accentColor: AppUi.brandDeep,
        confirmLabel: 'exit'.tr,
        cancelLabel: 'stay'.tr,
      );
      if (shouldExit) {
        await SystemNavigator.pop();
      }
    } finally {
      controller.isExitDialogOpen = false;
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (controller.currentNavIndex.value != 0) {
          controller.changeTab(0);
          return;
        }
        await _confirmExitApp(context);
      },
      child: Scaffold(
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
                    prewarmIndices: const [],
                    children: tabs,
                  ),
                ),
              ),

              // ── Water Drop Liquid Bottom Navigation Bar ─────────────────────
              _buildBottomNavigationBar(context),
            ],
          ),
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
            child: _WelcomeCard(
              onQuickQrTap: () => Get.toNamed(Routes.qrScanner),
              onQuickDownloadsTap: () => controller.changeTab(1),
            ),
          ),
        ),

        // ── Quick Search & Category Pills ───────────────────────────────────
        SliverToBoxAdapter(
          child: _buildSearchAndCategoryBar(context, scheme),
        ),

        // ── Feature Categories with 2-Column Grid Layouts ───────────────────
        ..._buildFilteredCategorySlivers(context, scheme),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  Widget _buildSearchAndCategoryBar(BuildContext context, ColorScheme scheme) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filterKeys = ['all', ...controller.categories];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            decoration: BoxDecoration(
              color: AppUi.cardSurface(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppUi.cardBorder(context)),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: scheme.onSurface.withValues(alpha: 0.48),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    onChanged: (v) => controller.searchQuery.value = v,
                    style: openSansRegular.copyWith(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Search tools, converters, scanners...',
                      hintStyle: openSansRegular.copyWith(
                        fontSize: 13,
                        color: scheme.onSurface.withValues(alpha: 0.45),
                      ),
                      filled: false,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                      isDense: true,
                    ),
                  ),
                ),
                Obx(() {
                  if (controller.searchQuery.value.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return GestureDetector(
                    onTap: () => controller.searchQuery.value = '',
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 36,
          child: Obx(() {
            final selected = controller.selectedCategory.value;
            return ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: filterKeys.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final key = filterKeys[index];
                final active = selected == key;
                final label = key == 'all' ? 'All Tools' : key.tr;
                return AppScaleTap(
                  onTap: () => controller.setCategory(key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: active ? AppUi.brandDeep : AppUi.cardSurface(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: active
                            ? AppUi.brandDeep
                            : AppUi.cardBorder(context),
                      ),
                      boxShadow: active
                          ? AppUi.softGlow(AppUi.brandDeep, opacity: 0.25)
                          : null,
                    ),
                    child: Text(
                      label,
                      style: openSansSemiBold.copyWith(
                        fontSize: 12,
                        color: active
                            ? Colors.white
                            : scheme.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                );
              },
            );
          }),
        ),
      ],
    );
  }

  List<Widget> _buildFilteredCategorySlivers(
    BuildContext context,
    ColorScheme scheme,
  ) {
    return [
      SliverToBoxAdapter(
        child: Obx(() {
          final visible = controller.visibleCategories;
          if (visible.isEmpty) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 36, 20, 24),
              child: Column(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 46,
                    color: scheme.onSurface.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No matching tools found',
                    style: openSansSemiBold.copyWith(
                      fontSize: 15,
                      color: scheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final category in visible) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${controller.filteredFeaturesFor(category).length} tools',
                          style: openSansSemiBold.copyWith(
                            fontSize: 11,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.filteredFeaturesFor(category).length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.15,
                    ),
                    itemBuilder: (context, index) {
                      final feature =
                          controller.filteredFeaturesFor(category)[index];
                      return _FeatureGridCard(
                        feature: feature,
                        onTap: () => controller.openFeature(feature),
                      );
                    },
                  ),
                ),
              ],
            ],
          );
        }),
      ),
    ];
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
  final VoidCallback onQuickQrTap;
  final VoidCallback onQuickDownloadsTap;

  const _WelcomeCard({
    required this.onQuickQrTap,
    required this.onQuickDownloadsTap,
  });

  @override
  Widget build(BuildContext context) {
    final totalTools = FeatureCatalog.all.length;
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
                Row(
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
                            '$totalTools TOOLS • OFFLINE READY',
                            style: openSansBold.copyWith(
                              color: Colors.white,
                              fontSize: 10,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeroQuickPill(
                      icon: Icons.download_rounded,
                      label: 'Media Saver',
                      onTap: onQuickDownloadsTap,
                    ),
                    _HeroQuickPill(
                      icon: Icons.qr_code_scanner_rounded,
                      label: 'Quick QR Scan',
                      onTap: onQuickQrTap,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fade(duration: 240.ms)
        .scale(begin: const Offset(0.98, 0.98), duration: 240.ms);
  }
}

class _HeroQuickPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HeroQuickPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppScaleTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 6),
            Text(
              label,
              style: openSansSemiBold.copyWith(
                color: Colors.white,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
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

    return AppScaleTap(
      onTap: onTap,
      child: Container(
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
      ),
    )
        .animate()
        .fade(duration: 240.ms)
        .scale(begin: const Offset(0.96, 0.96), duration: 240.ms);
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
