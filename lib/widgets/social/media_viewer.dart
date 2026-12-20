import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../models/post_model.dart';
import '../../core/app_strings.dart';
import '../../core/app_locale.dart';
import '../../theme/app_radius.dart';

class MediaViewer extends StatelessWidget {
  final PostMedia media;
  final double height;

  const MediaViewer({super.key, required this.media, this.height = 220});

  @override
  Widget build(BuildContext context) {
    if (media.isImage) {
      return _ImagePreview(media: media, height: height);
    }
    if (media.isVideo) {
      return _VideoPreview(media: media, height: height);
    }
    return _AudioPreview(media: media);
  }
}

// ============================================================
// Image Preview
// ============================================================
class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.media, required this.height});
  final PostMedia media;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openImage(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: media.fileUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: cs.surfaceContainerHighest,
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cs.primary,
                      ),
                    ),
                  ),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: cs.surfaceContainerHighest,
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: cs.onSurfaceVariant,
                    size: 40,
                  ),
                ),
              ),
              Positioned(
                left: 9,
                bottom: 9,
                child: _MiniBadge(
                  icon: Icons.zoom_in_rounded,
                  label: AppStrings.t('فتح', 'Open', 'Ouvrir'),
                  cs: cs,
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openImage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FullscreenMediaScreen(media: media)),
    );
  }
}

// ============================================================
// Video Preview
// ============================================================
class _VideoPreview extends StatefulWidget {
  const _VideoPreview({required this.media, required this.height});
  final PostMedia media;
  final double height;

  @override
  State<_VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<_VideoPreview> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _loading = false;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    if (_loading || _ready) return;
    setState(() => _loading = true);
    try {
      final c = VideoPlayerController.networkUrl(
        Uri.parse(widget.media.fileUrl),
      );
      await c.initialize();
      await c.setLooping(true);
      if (!mounted) {
        await c.dispose();
        return;
      }
      _controller = c;
      setState(() {
        _ready = true;
        _loading = false;
      });
      await c.play();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle() async {
    if (!_ready) {
      await _init();
      return;
    }
    final c = _controller!;
    if (c.value.isPlaying) {
      await c.pause();
    } else {
      await c.play();
    }
    if (mounted) setState(() {});
  }

  void _openFullscreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FullscreenMediaScreen(media: widget.media),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final thumb = widget.media.thumbnailUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_ready && _controller != null)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              )
            else if (thumb != null && thumb.isNotEmpty)
              CachedNetworkImage(imageUrl: thumb, fit: BoxFit.cover)
            else
              Container(color: Colors.black87),

            if (!_ready || !_controller!.value.isPlaying)
              Center(
                child: Material(
                  color: Colors.black.withValues(alpha: 0.60),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _toggle,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: _loading
                          ? const SizedBox(
                              width: 30,
                              height: 30,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 34,
                            ),
                    ),
                  ),
                ),
              ),

            Positioned(
              top: 9,
              left: 9,
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _openFullscreen,
                  child: const Padding(
                    padding: EdgeInsets.all(9),
                    child: Icon(
                      Icons.fullscreen_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),

            if (widget.media.durationSeconds > 0)
              Positioned(
                bottom: 8,
                right: 8,
                child: _MiniBadge(
                  icon: Icons.videocam_rounded,
                  label: _formatDuration(widget.media.durationSeconds),
                  cs: cs,
                  isDark: isDark,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

// ============================================================
// Fullscreen Media Screen
// ============================================================
class FullscreenMediaScreen extends StatefulWidget {
  const FullscreenMediaScreen({super.key, required this.media});
  final PostMedia media;

  @override
  State<FullscreenMediaScreen> createState() => _FullscreenMediaScreenState();
}

class _FullscreenMediaScreenState extends State<FullscreenMediaScreen> {
  VideoPlayerController? _video;
  bool _ready = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.media.isVideo) _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final c = VideoPlayerController.networkUrl(
        Uri.parse(widget.media.fileUrl),
      );
      await c.initialize();
      await c.setLooping(true);
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _video = c;
        _ready = true;
      });
      await c.play();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _ready = false);
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  Future<File?> _download() async {
    if (_busy) return null;
    setState(() => _busy = true);

    try {
      final response = await http.get(Uri.parse(widget.media.fileUrl));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final dir = await getApplicationDocumentsDirectory();
      final mediaDir = Directory('${dir.path}/RaniHna/Media');
      await mediaDir.create(recursive: true);

      final extension = _extension(
        widget.media.fileUrl,
        widget.media.isVideo ? 'mp4' : 'jpg',
      );
      final file = File(
        '${mediaDir.path}/post_${widget.media.id}_${DateTime.now().millisecondsSinceEpoch}.$extension',
      );
      await file.writeAsBytes(response.bodyBytes, flush: true);
      return file;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _extension(String url, String fallback) {
    final clean = url.split('?').first;
    final dot = clean.lastIndexOf('.');
    if (dot == -1 || dot == clean.length - 1) return fallback;
    final ext = clean.substring(dot + 1).toLowerCase();
    if (ext.length > 5) return fallback;
    return ext;
  }

  Future<void> _save() async {
    try {
      final file = await _download();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            file == null
                ? AppStrings.t(
                    'تعذر حفظ الملف',
                    'Could not save the file',
                    'Impossible d\'enregistrer',
                  )
                : AppStrings.t(
                    'تم حفظ الملف في Rani Hna/Media',
                    'Saved in Rani Hna/Media',
                    'Enregistré dans Rani Hna/Media',
                  ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t(
              'تعذر تنزيل الوسائط. تحقق من الاتصال.',
              'Could not download. Check your connection.',
              'Impossible de télécharger. Vérifiez la connexion.',
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _share() async {
    try {
      final file = await _download();
      if (file != null) {
        await Share.shareXFiles([XFile(file.path)], text: 'Rani Hna');
      } else {
        await Share.share(widget.media.fileUrl, subject: 'Rani Hna');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.t(
                'تعذرت المشاركة',
                'Could not share',
                'Impossible de partager',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isImage = widget.media.isImage;

    return Directionality(
      textDirection: AppLocaleController.instance.direction,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            isImage
                ? AppStrings.t('الصورة', 'Image', 'Image')
                : AppStrings.t('الفيديو', 'Video', 'Vidéo'),
          ),
          actions: [
            IconButton(
              tooltip: AppStrings.t('حفظ', 'Save', 'Enregistrer'),
              onPressed: _busy ? null : _save,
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
            IconButton(
              tooltip: AppStrings.t('مشاركة', 'Share', 'Partager'),
              onPressed: _busy ? null : _share,
              icon: const Icon(Icons.share_rounded),
            ),
          ],
        ),
        body: isImage ? _imageBody() : _videoBody(),
      ),
    );
  }

  Widget _imageBody() {
    return Center(
      child: InteractiveViewer(
        minScale: 0.8,
        maxScale: 5.0,
        panEnabled: true,
        boundaryMargin: const EdgeInsets.all(40),
        child: CachedNetworkImage(
          imageUrl: widget.media.fileUrl,
          fit: BoxFit.contain,
          placeholder: (_, __) => const CircularProgressIndicator(),
          errorWidget: (_, __, ___) => const Icon(
            Icons.broken_image_outlined,
            color: Colors.white54,
            size: 60,
          ),
        ),
      ),
    );
  }

  Widget _videoBody() {
    if (!_ready || _video == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return Center(
      child: GestureDetector(
        onTap: () async {
          final c = _video!;
          if (c.value.isPlaying) {
            await c.pause();
          } else {
            await c.play();
          }
          if (mounted) setState(() {});
        },
        child: AspectRatio(
          aspectRatio: _video!.value.aspectRatio,
          child: VideoPlayer(_video!),
        ),
      ),
    );
  }
}

// ============================================================
// Mini Badge
// ============================================================
class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.icon,
    required this.label,
    required this.cs,
    required this.isDark,
  });
  final IconData icon;
  final String label;
  final ColorScheme cs;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 4),
          Flexible(child: Text(
            label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          )),
        ],
      ),
    );
  }
}

// ============================================================
// Audio Preview
// ============================================================
class _AudioPreview extends StatelessWidget {
  const _AudioPreview({required this.media});
  final PostMedia media;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        height: 70,
        padding: const EdgeInsets.all(12),
        color: cs.surfaceContainerHighest,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.audiotrack_rounded,
                color: cs.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                AppStrings.t(
                  'تسجيل صوتي',
                  'Audio recording',
                  'Enregistrement audio',
                ),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: cs.onSurface,
                ),
              ),
            ),
            Icon(Icons.play_circle_rounded, color: cs.primary, size: 32),
          ],
        ),
      ),
    );
  }
}
