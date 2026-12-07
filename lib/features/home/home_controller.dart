import 'package:get/get.dart';

import '../../core/features/feature_catalog.dart';
import '../../core/features/feature_item.dart';

class HomeController extends GetxController {
  final currentNavIndex = 0.obs;
  final searchQuery = ''.obs;
  final selectedCategory = 'all'.obs;
  bool isExitDialogOpen = false;

  void changeTab(int index) {
    if (currentNavIndex.value == index) return;
    currentNavIndex.value = index;
  }

  void setCategory(String category) {
    selectedCategory.value = category;
  }

  List<String> get categories => FeatureCatalog.categories;

  List<String> get visibleCategories {
    final sel = selectedCategory.value;
    final list = sel == 'all' ? categories : categories.where((c) => c == sel).toList();
    return list.where((c) => filteredFeaturesFor(c).isNotEmpty).toList();
  }

  List<FeatureItem> featuresFor(String category) =>
      FeatureCatalog.byCategory(category);

  List<FeatureItem> filteredFeaturesFor(String category) {
    final base = featuresFor(category);
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return base;
    return base.where((f) {
      return f.title.tr.toLowerCase().contains(q) ||
          f.subtitle.tr.toLowerCase().contains(q) ||
          f.title.toLowerCase().contains(q);
    }).toList();
  }

  void openFeature(FeatureItem feature) {
    Get.toNamed(feature.route);
  }
}
