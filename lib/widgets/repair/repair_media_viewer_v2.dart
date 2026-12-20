// lib/widgets/repair/repair_media_viewer_v2.dart

import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';

/// ============================================================
/// RepairMediaViewerV2 — عارض مرفقات طلبات الصيانة
/// ============================================================
class RepairMediaViewerV2 extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final int initialIndex;
  final String title;

  const RepairMediaViewerV2({
    super.key,
    required this.items,
    this.initialIndex = 0,
    this.title = '',
  });

  @override
  State<RepairMediaViewerV2> createState() => _RepairMediaViewerV2State();
}

class _RepairMediaViewerV2State extends State<RepairMediaViewerV2> {
  late final PageController _pageCtrl;
  late int _currentIndex;
  bool _busy = false;

  VideoPlayerController? _videoCtrl;
  AudioPlayer? _audioPlayer;

  bool _videoReady = false;
  bool _audioPlaying = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(
      0,
      (widget.items.length - 1).clamp(0, 999),
    );
    _pageCtrl = PageController(initialPage: _currentIndex);
    _setupCurrentMedia();
  }

  @override
  void dispose() {
    _videoCtrl?.dispose();
    _audioPlayer?.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // Helpers
  // ============================================================
  ColorScheme get _cs => Theme.of(context).colorScheme;

  Map<String, dynamic> get _current {
    if (widget.items.isEmpty) return {};
    final i = _currentIndex.clamp(0, widget.items.length - 1);
    return widget.items[i];
  }

  String get _currentUrl => _current['file_url']?.toString() ?? '';
  String get _currentType => _current['media_type']?.toString() ?? 'file';

  String get _currentName {
    final n = _current['original_filename']?.toString();
    if (n != null && n.trim().isNotEmpty) return n;
    return _currentUrl.split('/').last;
  }

  int get _currentSize {
    final s = _current['file_size'];
    if (s is num) return s.toInt();
    return int.tryParse('$s') ?? 0;
  }

  // ============================================================
  // Media setup
  // ============================================================
  Future<void> _setupCurrentMedia() async {
    await _disposeVideo();
    await _disposeAudio();

    final type = _currentType;

    if (type == 'video') {
      await _initVideo();
    } else if (type == 'audio') {
      await _initAudio();
    }

    if (mounted) setState(() {});
  }

  Future<void> _disposeVideo() async {
    final c = _videoCtrl;
    _videoCtrl = null;
    _videoReady = false;
    if (c != null) {
      try {
        await c.pause();
        await c.dispose();
      } catch (_) {}
    }
  }

  Future<void> _disposeAudio() async {
    final p = _audioPlayer;
    _audioPlayer = null;
    _audioPlaying = false;
    if (p != null) {
      try {
        await p.stop();
        await p.dispose();
      } catch (_) {}
    }
  }

  Future<void> _initVideo() async {
    if (_currentUrl.isEmpty) return;
    try {
      final c = VideoPlayerController.networkUrl(Uri.parse(_currentUrl));
      await c.initialize();
      await c.setLooping(true);
      if (!mounted) {
        await c.dispose();
        return;
      }
      _videoCtrl = c;
      _videoReady = true;
    } catch (_) {
      _videoReady = false;
    }
  }

  Future<void> _initAudio() async {
    if (_currentUrl.isEmpty) return;
    try {
      final p = AudioPlayer();
      _audioPlayer = p;
      p.onPlayerStateChanged.listen((state) {
        if (!mounted) return;
        setState(() => _audioPlaying = state == PlayerState.playing);
      });
      p.onPlayerComplete.listen((_) {
        if (!mounted) return;
        setState(() => _audioPlaying = false);
      });
    } catch (_) {
      _audioPlayer = null;
    }
  }

  // ============================================================
  // Actions
  // ============================================================
  Future<File?> _downloadToTemp() async {
    if (_currentUrl.isEmpty) return null;
    try {
      final dir = await getTemporaryDirectory();
      final name = _currentName.isNotEmpty
          ? _currentName
          : 'file_${DateTime.now().millisecondsSinceEpoch}';
      final path = '${dir.path}/$name';

      final res = await Dio().download(
        _currentUrl,
        path,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 3),
        ),
      );

      if (res.statusCode == 200) {
        final f = File(path);
        if (await f.exists()) return f;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveToGallery() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.lightImpact();

    try {
      if (!await Gal.hasAccess()) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          _snack(
            AppStrings.t(
              'نحتاج إذن الوصول إلى المعرض',
              'Gallery access is required',
              'Accès à la galerie requis',
            ),
            isError: true,
          );
          return;
        }
      }

      final file = await _downloadToTemp();
      if (file == null) {
        _snack(
          AppStrings.t(
            'فشل تحميل الملف',
            'Download failed',
            'Échec du téléchargement',
          ),
          isError: true,
        );
        return;
      }

      final type = _currentType;
      if (type == 'image') {
        await Gal.putImage(file.path, album: 'Rani Hna');
      } else if (type == 'video') {
        await Gal.putVideo(file.path, album: 'Rani Hna');
      } else {
        _snack(
          AppStrings.t(
            'هذا النوع لا يُحفظ في المعرض',
            'This type cannot be saved to gallery',
            'Ce type ne peut être enregistré',
          ),
          isError: true,
        );
        return;
      }

      _snack(
        AppStrings.t(
          'تم الحفظ في المعرض',
          'Saved to gallery',
          'Enregistré dans la galerie',
        ),
        isError: false,
      );
    } catch (_) {
      _snack(
        AppStrings.t('فشل الحفظ', 'Save failed', 'Échec de l\'enregistrement'),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveToDownloads() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.lightImpact();

    try {
      final dir =
          await getDownloadsDirectory() ??
          await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();

      final targetDir = Directory('${dir.path}/Rani Hna');
      await targetDir.create(recursive: true);

      final name = _currentName.isNotEmpty
          ? _currentName
          : 'file_${DateTime.now().millisecondsSinceEpoch}';
      final path = '${targetDir.path}/$name';

      final res = await Dio().download(
        _currentUrl,
        path,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 3),
        ),
      );

      if (res.statusCode == 200) {
        _snack(
          AppStrings.t(
            'تم الحفظ في التنزيلات',
            'Saved to downloads',
            'Enregistré dans les téléchargements',
          ),
          isError: false,
        );
      } else {
        _snack(
          AppStrings.t(
            'فشل الحفظ',
            'Save failed',
            'Échec de l\'enregistrement',
          ),
          isError: true,
        );
      }
    } catch (_) {
      _snack(
        AppStrings.t('فشل الحفظ', 'Save failed', 'Échec de l\'enregistrement'),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);

    try {
      final file = await _downloadToTemp();
      if (file != null) {
        await Share.shareXFiles([
          XFile(file.path),
        ], text: AppStrings.t('من Rani Hna', 'From Rani Hna', 'De Rani Hna'));
      } else {
        await Share.share(_currentUrl, subject: 'Rani Hna');
      }
    } catch (_) {
      _snack(
        AppStrings.t('تعذرت المشاركة', 'Sharing failed', 'Partage échoué'),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openExternally() async {
    try {
      final uri = Uri.tryParse(_currentUrl);
      if (uri == null) return;
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _snack(
          AppStrings.t('تعذر الفتح', 'Could not open', 'Impossible d\'ouvrir'),
          isError: true,
        );
      }
    } catch (_) {}
  }

  void _snack(String msg, {required bool isError}) {
    if (!mounted) return;
    final cs = _cs;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? cs.error : cs.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return Directionality(
        textDirection: AppLocaleController.instance.direction,
        child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(
              widget.title.isEmpty
                  ? AppStrings.t('المرفقات', 'Attachments', 'Pièces jointes')
                  : widget.title,
            ),
          ),
          body: Center(
            child: Text(
              AppStrings.t(
                'لا توجد مرفقات',
                'No attachments',
                'Aucune pièce jointe',
              ),
              style: const TextStyle(color: Colors.white70),
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black.withValues(alpha: 0.85),
          foregroundColor: Colors.white,
          elevation: 0,
          title: Row(
            children: [
              Expanded(
                child: Text(
                  widget.title.isEmpty
                      ? AppStrings.t(
                          'المرفقات',
                          'Attachments',
                          'Pièces jointes',
                        )
                      : widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (widget.items.length > 1)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_currentIndex + 1}/${widget.items.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: AppStrings.t('مشاركة', 'Share', 'Partager'),
              onPressed: _busy ? null : _share,
              icon: const Icon(Icons.share_rounded),
            ),
            IconButton(
              tooltip: AppStrings.t('حفظ', 'Save', 'Enregistrer'),
              onPressed: _busy ? null : _savePressed,
              icon: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.download_rounded),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: widget.items.length,
                onPageChanged: (i) {
                  setState(() => _currentIndex = i);
                  _setupCurrentMedia();
                },
                itemBuilder: (_, i) => _buildItem(i),
              ),
            ),
            _buildBottomBar(context),
          ],
        ),
      ),
    );
  }

  Future<void> _savePressed() async {
    final type = _currentType;
    if (type == 'image' || type == 'video') {
      await _saveToGallery();
    } else {
      await _saveToDownloads();
    }
  }

  // ============================================================
  // Items
  // ============================================================
  Widget _buildItem(int index) {
    final item = widget.items[index];
    final type = item['media_type']?.toString() ?? 'file';

    switch (type) {
      case 'image':
        return _buildImage(index);
      case 'video':
        return index == _currentIndex ? _buildVideo() : _buildLoading();
      case 'audio':
        return index == _currentIndex ? _buildAudio() : _buildLoading();
      case 'file':
      default:
        return _buildFile(item);
    }
  }

  Widget _buildLoading() => const Center(
    child: SizedBox(
      width: 32,
      height: 32,
      child: CircularProgressIndicator(color: Colors.white),
    ),
  );

  Widget _buildImage(int index) {
    final url = widget.items[index]['file_url']?.toString() ?? '';
    return InteractiveViewer(
      minScale: 0.8,
      maxScale: 5.0,
      child: Center(
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.contain,
          placeholder: (_, __) => const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
          errorWidget: (_, __, ___) => const Center(
            child: Icon(
              Icons.broken_image_rounded,
              color: Colors.white54,
              size: 80,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideo() {
    if (!_videoReady || _videoCtrl == null) {
      return _buildLoading();
    }
    return Center(
      child: GestureDetector(
        onTap: _toggleVideo,
        child: AspectRatio(
          aspectRatio: _videoCtrl!.value.aspectRatio,
          child: Stack(
            alignment: Alignment.center,
            children: [
              VideoPlayer(_videoCtrl!),
              if (!_videoCtrl!.value.isPlaying)
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 44,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleVideo() async {
    if (_videoCtrl == null) return;
    if (_videoCtrl!.value.isPlaying) {
      await _videoCtrl!.pause();
    } else {
      await _videoCtrl!.play();
    }
    if (mounted) setState(() {});
  }

  Widget _buildAudio() {
    final cs = _cs;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final audioColor = isDark ? const Color(0xFFFFB74D) : AppColors.warning;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    audioColor.withValues(alpha: 0.22),
                    audioColor.withValues(alpha: 0.08),
                  ],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: audioColor.withValues(alpha: 0.25),
                    blurRadius: 30,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: Icon(
                Icons.audiotrack_rounded,
                color: audioColor,
                size: 70,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _currentName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _formatSize(_currentSize),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 30),
            GestureDetector(
              onTap: _toggleAudio,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: audioColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: audioColor.withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  _audioPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: isDark ? Colors.black : Colors.white,
                  size: 44,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleAudio() async {
    final player = _audioPlayer;
    if (player == null) return;

    if (_audioPlaying) {
      await player.pause();
    } else {
      try {
        await player.play(UrlSource(_currentUrl));
      } catch (_) {
        _snack(
          AppStrings.t(
            'تعذر تشغيل التسجيل',
            'Could not play recording',
            'Lecture impossible',
          ),
          isError: true,
        );
      }
    }
    if (mounted) setState(() {});
  }

  Widget _buildFile(Map<String, dynamic> item) {
    final name = item['original_filename']?.toString() ?? _currentName;
    final size = item['file_size'];
    final sizeInt = size is num ? size.toInt() : int.tryParse('$size') ?? 0;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.description_rounded,
                  color: AppColors.info,
                  size: 52,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                name,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _formatSize(sizeInt),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _openExternally,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(AppStrings.t('فتح', 'Open', 'Ouvrir')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _busy ? null : _saveToDownloads,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(AppStrings.t('حفظ', 'Save', 'Enregistrer')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.info,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Bottom Bar
  // ============================================================
  Widget _buildBottomBar(BuildContext context) {
    if (widget.items.length <= 1) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.85)),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.items.length, (i) {
            final active = i == _currentIndex;
            return GestureDetector(
              onTap: () {
                _pageCtrl.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.repair
                      : Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ============================================================
  String _formatSize(int bytes) {
    if (bytes <= 0) return '—';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
