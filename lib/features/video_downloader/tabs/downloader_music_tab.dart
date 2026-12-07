import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_ui.dart';
import '../../../core/style.dart';
import '../../../routes/app_routes.dart';
import '../../home/home_controller.dart';
import '../video_downloader_controller.dart';
import '../video_model.dart';
import '../widgets/downloader_progress_dialog.dart';

const _kBlue = AppUi.brandDeep; // Color(0xFF1565C0)
final _kBracketRegex = RegExp(r'\s*\[.*?\]');
final _kParenRegex = RegExp(r'\s*\(.*?\)$');

class DownloaderMusicTab extends StatefulWidget {
  final VideoDownloaderController controller;

  const DownloaderMusicTab({super.key, required this.controller});

  @override
  State<DownloaderMusicTab> createState() => _DownloaderMusicTabState();
}

class _DownloaderMusicTabState extends State<DownloaderMusicTab> {
  static const _filters = ['All', 'MP3', 'M4A', 'Recent'];

  String _selectedChip = 'All';
  late final PageController _pageController;
  late final ScrollController _chipScrollController;
  late final List<GlobalKey> _chipKeys;
  int _navigationEpoch = 0;
  bool _isProgrammaticPageChange = false;

  VideoDownloaderController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _chipScrollController = ScrollController();
    _chipKeys = List<GlobalKey>.generate(_filters.length, (_) => GlobalKey());
  }

  @override
  void dispose() {
    _pageController.dispose();
    _chipScrollController.dispose();
    super.dispose();
  }

  void _scrollChipIntoView(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_chipScrollController.hasClients &&
          _chipScrollController.position.maxScrollExtent <= 0) {
        return;
      }
      final ctx = _chipKeys[index].currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        alignment: 0.5,
      );
    });
  }

  Future<void> _onChipTap(int index) async {
    setState(() => _selectedChip = _filters[index]);
    _scrollChipIntoView(index);
    if (!_pageController.hasClients) return;
    final page = _pageController.page ?? index.toDouble();

    final epoch = ++_navigationEpoch;
    _isProgrammaticPageChange = true;
    try {
      final rounded = page.round();
      if ((index - rounded).abs() > 1) {
        _pageController.jumpToPage(index > rounded ? index - 1 : index + 1);
      }
      await _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } finally {
      if (epoch == _navigationEpoch) {
        _isProgrammaticPageChange = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // ── Header ──────────────────────────────────────────────────────────
        _buildHeader(context, isDark),
        const SizedBox(height: 12),

        // ── Auto-Scrolling Animated Filter Chips (All, MP3, M4A, Recent) ───
        _buildFilterChips(context, isDark),
        const SizedBox(height: 12),

        // ── Music Search Bar ────────────────────────────────────────────────
        _buildSearchBar(context, isDark),
        const SizedBox(height: 12),

        // ── Swipeable Audio Tracks Pages ────────────────────────────────────
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            itemCount: _filters.length,
            onPageChanged: (index) {
              if (_isProgrammaticPageChange) return;
              setState(() => _selectedChip = _filters[index]);
              _scrollChipIntoView(index);
            },
            itemBuilder: (context, pageIndex) {
              final chip = _filters[pageIndex];
              return _KeepAliveMusicPage(
                child: RepaintBoundary(
                  child: Obx(() {
                    final query =
                        controller.musicSearchQuery.value.toLowerCase().trim();
                    final audioList = controller.downloadHistory.where((v) {
                      final isAudio = v.mediaType == 'audio' ||
                          v.savePath.endsWith('.m4a') ||
                          v.savePath.endsWith('.mp3') ||
                          v.savePath.endsWith('.opus') ||
                          v.savePath.endsWith('.wav');
                      if (!isAudio) return false;
                      if (chip == 'MP3' && !v.savePath.endsWith('.mp3')) {
                        return false;
                      }
                      if (chip == 'M4A' && !v.savePath.endsWith('.m4a')) {
                        return false;
                      }
                      if (chip == 'Recent') {
                        final cutoff =
                            DateTime.now().subtract(const Duration(days: 7));
                        if (v.downloadDate.isBefore(cutoff)) return false;
                      }
                      if (query.isNotEmpty) {
                        return v.title.toLowerCase().contains(query);
                      }
                      return true;
                    }).toList();

                    if (audioList.isEmpty) {
                      return Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.library_music_rounded,
                                size: 56,
                                color: isDark
                                    ? Colors.grey.shade700
                                    : Colors.grey.shade400,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No music files yet',
                                textAlign: TextAlign.center,
                                style: openSansSemiBold.copyWith(
                                  color: isDark ? Colors.white70 : Colors.black87,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Downloaded MP3 & audio tracks will appear here',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.grey.shade500
                                      : Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: audioList.length,
                      itemBuilder: (context, index) {
                        final audio = audioList[index];
                        return _buildAudioTrackTile(context, audio, isDark);
                      },
                    );
                  }),
                ),
              );
            },
          ),
        ),

        // ── Download More Music Action Button ───────────────────────────────
        _buildDownloadMoreMusicButton(context),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark) {
    final titleColor = isDark ? Colors.white : Colors.black87;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _kBlue.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.music_note_rounded, color: _kBlue, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'My Music',
                style: openSansBold.copyWith(color: titleColor, fontSize: 18),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Clear Music History',
            icon: Icon(Icons.delete_outline_rounded, color: isDark ? Colors.white70 : Colors.black54),
            onPressed: () {
              if (controller.downloadHistory.isEmpty) {
                Get.snackbar('My Music', 'No music history to clear');
                return;
              }
              showClearHistoryDialog(context, controller.clearHistory);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context, bool isDark) {
    return SizedBox(
      height: 38,
      child: SingleChildScrollView(
        controller: _chipScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: List.generate(_filters.length, (i) {
            final filter = _filters[i];
            final isSelected = _selectedChip == filter;
            return Padding(
              key: _chipKeys[i],
              padding: EdgeInsets.only(right: i < _filters.length - 1 ? 8 : 0),
              child: GestureDetector(
                onTap: () => _onChipTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _kBlue
                        : (isDark ? const Color(0xFF1A1F27) : Colors.white),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? _kBlue
                          : (isDark ? Colors.white12 : Colors.grey.shade300),
                    ),
                    boxShadow: isSelected
                        ? AppUi.softGlow(_kBlue, opacity: 0.28)
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      filter,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white70 : Colors.black87),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : Colors.black87;
    final hintColor = isDark ? Colors.grey.shade500 : Colors.grey.shade400;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded,
                color: isDark ? Colors.white54 : Colors.grey.shade500, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: (val) => controller.musicSearchQuery.value = val,
                style: TextStyle(color: textColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search your music...',
                  hintStyle: TextStyle(color: hintColor, fontSize: 13),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioTrackTile(BuildContext context, VideoModel audio, bool isDark) {
    final cardBg = isDark ? const Color(0xFF161B24) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.grey.shade200;
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    final cleanTitle = audio.title
        .replaceAll(_kBracketRegex, '')
        .replaceAll(_kParenRegex, '')
        .trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: AppUi.accentGradient(_kBlue),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 24),
          ),
          title: Text(
            cleanTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: openSansSemiBold.copyWith(color: titleColor, fontSize: 14),
          ),
          subtitle: Obx(() {
            final fileSize = controller.getFileSize(audio.savePath);
            return Text(
              '$fileSize • ${audio.platform.isNotEmpty ? audio.platform : "MP3 Audio"}',
              style: TextStyle(color: subtitleColor, fontSize: 11),
            );
          }),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () => controller.openMedia(audio),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _kBlue.withValues(alpha: isDark ? 0.2 : 0.12),
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: _kBlue, size: 20),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded,
                    color: isDark ? Colors.white54 : Colors.grey.shade600, size: 20),
                color: isDark ? const Color(0xFF242B35) : Colors.white,
                onSelected: (val) {
                  if (val == 'details') showMediaDetailsDialog(context, controller, audio);
                  if (val == 'share') controller.shareVideo(audio);
                  if (val == 'copy') controller.copyLink(audio);
                  if (val == 'delete') controller.deleteVideo(audio);
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'details',
                    child: Text('Track Info',
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                  ),
                  PopupMenuItem(
                    value: 'share',
                    child: Text('Share',
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                  ),
                  PopupMenuItem(
                    value: 'copy',
                    child: Text('Copy Link',
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDownloadMoreMusicButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GestureDetector(
        onTap: () {
          if (Get.currentRoute == Routes.home &&
              Get.isRegistered<HomeController>()) {
            Get.find<HomeController>().changeTab(1);
          } else {
            controller.changeTab(0);
          }
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: AppUi.accentGradient(_kBlue),
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppUi.softGlow(_kBlue, opacity: 0.35),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.download_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'Download More Music',
                style: openSansBold.copyWith(color: Colors.white, fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeepAliveMusicPage extends StatefulWidget {
  final Widget child;

  const _KeepAliveMusicPage({required this.child});

  @override
  State<_KeepAliveMusicPage> createState() => _KeepAliveMusicPageState();
}

class _KeepAliveMusicPageState extends State<_KeepAliveMusicPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
