import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../app_ui.dart';
import 'feature_item.dart';

/// Catalog entries use translation keys for title / subtitle / category.
class FeatureCatalog {
  FeatureCatalog._();

  static const List<FeatureItem> all = [
    FeatureItem(
      id: 'storageAnalyzer',
      title: 'storage',
      subtitle: 'storage_sub',
      icon: FontAwesomeIcons.hardDrive,
      color: AppUi.brandBlue,
      route: '/storage-analyzer',
      category: 'essentials',
    ),
    FeatureItem(
      id: 'videoDownloader',
      title: 'downloader',
      subtitle: 'downloader_sub',
      icon: FontAwesomeIcons.download,
      color: AppUi.brandPink,
      route: '/video-downloader',
      category: 'essentials',
    ),
    FeatureItem(
      id: 'notificationHistory',
      title: 'notifications',
      subtitle: 'notifications_sub',
      icon: FontAwesomeIcons.solidBell,
      color: AppUi.brandOrange,
      route: '/notification-history',
      category: 'essentials',
    ),
    FeatureItem(
      id: 'notes',
      title: 'notes',
      subtitle: 'notes_sub',
      icon: FontAwesomeIcons.noteSticky,
      color: AppUi.brandTeal,
      route: '/notes',
      category: 'utilities',
    ),
    FeatureItem(
      id: 'unitConverter',
      title: 'converter',
      subtitle: 'converter_sub',
      icon: FontAwesomeIcons.rulerCombined,
      color: AppUi.brandPurple,
      route: '/unit-converter',
      category: 'utilities',
    ),
    FeatureItem(
      id: 'clipboardManager',
      title: 'clipboard',
      subtitle: 'clipboard_sub',
      icon: FontAwesomeIcons.clipboard,
      color: AppUi.brandDeep,
      route: '/clipboard',
      category: 'utilities',
    ),
    FeatureItem(
      id: 'qrScanner',
      title: 'qr_scanner',
      subtitle: 'qr_scanner_sub',
      icon: FontAwesomeIcons.qrcode,
      color: AppUi.brandIndigo,
      route: '/qr-scanner',
      category: 'media_docs',
    ),
    FeatureItem(
      id: 'imageTools',
      title: 'image_tools',
      subtitle: 'image_tools_sub',
      icon: FontAwesomeIcons.solidImage,
      color: AppUi.brandEmerald,
      route: '/image-tools',
      category: 'media_docs',
    ),
    FeatureItem(
      id: 'pdfTools',
      title: 'pdf_tools',
      subtitle: 'pdf_tools_sub',
      icon: FontAwesomeIcons.filePdf,
      color: AppUi.brandCoral,
      route: '/pdf-tools',
      category: 'media_docs',
    ),
    FeatureItem(
      id: 'videoFrameStudio',
      title: 'video_frame_studio',
      subtitle: 'video_frame_studio_sub',
      icon: FontAwesomeIcons.film,
      color: AppUi.brandCyan,
      route: '/video-frame-studio',
      category: 'media_docs',
    ),
    FeatureItem(
      id: 'fileVault',
      title: 'file_vault',
      subtitle: 'file_vault_sub',
      icon: FontAwesomeIcons.vault,
      color: AppUi.brandPurple,
      route: '/file-vault',
      category: 'media_docs',
    ),
  ];

  static const categories = ['essentials', 'utilities', 'media_docs'];

  static List<FeatureItem> byCategory(String category) =>
      all.where((f) => f.category == category).toList();

  static FeatureItem? byId(String id) {
    for (final f in all) {
      if (f.id == id) return f;
    }
    return null;
  }
}
