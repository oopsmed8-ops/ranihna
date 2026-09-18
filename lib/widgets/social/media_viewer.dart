import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import '../../models/post_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';

class MediaViewer extends StatefulWidget {
  final PostMedia media;
  final double height;

  const MediaViewer({
    super.key,
    required this.media,
    this.height = 220,
  });

  @override
  State<MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<MediaViewer> {
  VideoPlayerController? _videoCtrl;
  bool _videoReady = false;
  bool _isPlaying = false;

  @override
  void dispose() {
    _videoCtrl?.dispose();
    super.dispose();
  }

  Future<void> _initVideo() async {
    if (_videoCtrl != null) return;
    try {
      _videoCtrl = VideoPlayerController.networkUrl(Uri.parse(widget.media.fileUrl));
      await _videoCtrl!.initialize();
      await _videoCtrl!.setLooping(true);
      if (!mounted) return;
      setState(() => _videoReady = true);
    } catch (_) {
      if (mounted) setState(() => _videoReady = false);
    }
  }

  void _togglePlay() async {
    if (_videoCtrl == null) {
      await _initVideo();
      if (_videoCtrl == null || !_videoReady) return;
    }
    if (_videoCtrl!.value.isPlaying) {
      await _videoCtrl!.pause();
      if (mounted) setState(() => _isPlaying = false);
    } else {
      await _videoCtrl!.play();
      if (mounted) setState(() => _isPlaying = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.media.isImage) {
      return _imageView();
    }
    if (widget.media.isVideo) {
      return _videoView();
    }
    return _audioView();
  }

  Widget _imageView() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CachedNetworkImage(
          imageUrl: widget.media.fileUrl,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
            color: AppColors.surfaceAlt,
            child: const Center(
              child: SizedBox(
                width: 22, height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          errorWidget: (_, __, ___) => Container(
            color: AppColors.surfaceAlt,
            child: const Icon(Icons.image_not_supported,
                color: AppColors.textHint, size: 40),
          ),
        ),
      ),
    );
  }

  Widget _videoView() {
    final thumb = widget.media.thumbnailUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Thumbnail أو الفيديو
            if (_videoReady && _videoCtrl != null)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoCtrl!.value.size.width,
                  height: _videoCtrl!.value.size.height,
                  child: VideoPlayer(_videoCtrl!),
                ),
              )
            else if (thumb != null && thumb.isNotEmpty)
              CachedNetworkImage(
                imageUrl: thumb,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: Colors.black87),
                errorWidget: (_, __, ___) => Container(color: Colors.black87),
              )
            else
              Container(color: Colors.black87),

            // Overlay + Play Button
            if (!_isPlaying)
              Container(
                color: Colors.black.withValues(alpha: _videoReady ? 0.0 : 0.35),
                alignment: Alignment.center,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _togglePlay,
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Icon(Icons.play_arrow_rounded,
                          color: Colors.white, size: 36),
                    ),
                  ),
                ),
              ),

            // Duration badge
            if (widget.media.durationSeconds > 0)
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _formatDuration(widget.media.durationSeconds),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),

            // Tap anywhere on video to pause/play
            if (_videoReady)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _togglePlay,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _audioView() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        height: 70,
        padding: const EdgeInsets.all(12),
        color: AppColors.surfaceAlt,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.audiotrack_rounded,
                  color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Text('تسجيل صوتي',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                  SizedBox(height: 3),
                  Text('اضغط للتشغيل',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            const Icon(Icons.play_circle_rounded,
                color: AppColors.primary, size: 32),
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