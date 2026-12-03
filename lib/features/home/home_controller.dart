import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/features/feature_catalog.dart';
import '../../core/features/feature_item.dart';

class HomeController extends GetxController {
  final currentNavIndex = 0.obs;
  late final PageController pageController;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController();
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  void changeTab(int index) {
    currentNavIndex.value = index;
    if (pageController.hasClients) {
      pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  List<String> get categories => FeatureCatalog.categories;

  List<FeatureItem> featuresFor(String category) =>
      FeatureCatalog.byCategory(category);

  void openFeature(FeatureItem feature) {
    Get.toNamed(feature.route);
  }
}
