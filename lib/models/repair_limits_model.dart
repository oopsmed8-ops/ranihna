// lib/models/repair_limits_model.dart

class RepairLimits {
  final int maxImages;
  final int maxVideos;
  final int maxAudios;
  final int maxFiles;

  final int imageMaxBytes;
  final int videoMaxBytes;
  final int audioMaxBytes;
  final int fileMaxBytes;

  final int serviceMaxMedia;

  const RepairLimits({
    this.maxImages = 10,
    this.maxVideos = 2,
    this.maxAudios = 2,
    this.maxFiles = 3,
    this.imageMaxBytes = 10 * 1024 * 1024,
    this.videoMaxBytes = 50 * 1024 * 1024,
    this.audioMaxBytes = 20 * 1024 * 1024,
    this.fileMaxBytes = 25 * 1024 * 1024,
    this.serviceMaxMedia = 10,
  });

  factory RepairLimits.fromJson(Map<String, dynamic> j) {
    final limits = (j['limits'] as Map?)?.cast<String, dynamic>() ?? {};
    return RepairLimits(
      maxImages: _toInt(limits['max_images'], 10),
      maxVideos: _toInt(limits['max_videos'], 2),
      maxAudios: _toInt(limits['max_audios'], 2),
      maxFiles: _toInt(limits['max_files'], 3),
      imageMaxBytes: _toInt(limits['image_max_bytes'], 10 * 1024 * 1024),
      videoMaxBytes: _toInt(limits['video_max_bytes'], 50 * 1024 * 1024),
      audioMaxBytes: _toInt(limits['audio_max_bytes'], 20 * 1024 * 1024),
      fileMaxBytes: _toInt(limits['file_max_bytes'], 25 * 1024 * 1024),
      serviceMaxMedia: _toInt(j['service_max_media'], 10),
    );
  }

  static int _toInt(dynamic v, int fallback) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  String get imageLabel => '${imageMaxBytes ~/ (1024 * 1024)} MB';
  String get videoLabel => '${videoMaxBytes ~/ (1024 * 1024)} MB';
  String get audioLabel => '${audioMaxBytes ~/ (1024 * 1024)} MB';
  String get fileLabel => '${fileMaxBytes ~/ (1024 * 1024)} MB';

  int maxBytesFor(String type) {
    switch (type) {
      case 'image':
        return imageMaxBytes;
      case 'video':
        return videoMaxBytes;
      case 'audio':
        return audioMaxBytes;
      case 'file':
      default:
        return fileMaxBytes;
    }
  }

  int maxCountFor(String type) {
    switch (type) {
      case 'image':
        return maxImages;
      case 'video':
        return maxVideos;
      case 'audio':
        return maxAudios;
      case 'file':
      default:
        return maxFiles;
    }
  }

  static const RepairLimits defaults = RepairLimits();
}