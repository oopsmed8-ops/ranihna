// lib/models/pending_media_model.dart

import 'dart:io';

class PendingMedia {
  final File file;
  final String mediaType;
  final String originalName;
  final int sizeBytes;
  final String? thumbnailUrl;

  String? uploadedUrl;
  bool isUploading;
  double uploadProgress;
  String? error;

  PendingMedia({
    required this.file,
    required this.mediaType,
    required this.originalName,
    required this.sizeBytes,
    this.thumbnailUrl,
    this.uploadedUrl,
    this.isUploading = false,
    this.uploadProgress = 0,
    this.error,
  });

  bool get isUploaded => uploadedUrl != null && uploadedUrl!.isNotEmpty;
  bool get hasError => error != null;

  String get sizeLabel {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get icon {
    switch (mediaType) {
      case 'image':
        return '🖼️';
      case 'video':
        return '🎥';
      case 'audio':
        return '🎤';
      case 'file':
        return '📄';
      default:
        return '📎';
    }
  }

  String get typeLabel {
    switch (mediaType) {
      case 'image':
        return 'صورة';
      case 'video':
        return 'فيديو';
      case 'audio':
        return 'صوت';
      case 'file':
        return 'ملف';
      default:
        return 'وسيط';
    }
  }

  Map<String, dynamic> toBackendJson() => {
        'media_type': mediaType,
        'file_url': uploadedUrl ?? '',
        if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
        'file_size': sizeBytes,
        if (mediaType == 'file') 'original_filename': originalName,
      };
}