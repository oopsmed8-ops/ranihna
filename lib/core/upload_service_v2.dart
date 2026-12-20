import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'api_client.dart';
import 'constants.dart';

class UploadResult {
  final String url;
  final String? thumbnailUrl;
  final int size;
  final String mediaType;

  UploadResult({
    required this.url,
    this.thumbnailUrl,
    required this.size,
    required this.mediaType,
  });
}

class UploadServiceV2 {
  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
    sendTimeout: const Duration(seconds: 120),
    headers: {
      'ngrok-skip-browser-warning': 'true',
      'Accept': 'application/json',
    },
  ))
    ..interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        options.headers
            .addAll(ApiClient.authHeadersFor(options.uri.toString()));
        handler.next(options);
      },
    ));

  /// رفع ملف مع progress
  static Future<UploadResult?> uploadFile({
    required File file,
    required String type, // product | ad | profile | post | video | audio
    void Function(int sent, int total)? onProgress,
  }) async {
    try {
      if (AppConstants.serverUrl.isEmpty) return null;

      final uri = Uri.parse(AppConstants.full('/api/upload'));
      final filename = file.path.split(Platform.pathSeparator).last;
      final ext = filename.toLowerCase().split('.').last;

      String mediaType = 'image';
      if (['mp4', 'mov', 'avi', 'mkv', 'webm', 'm4v', '3gp'].contains(ext)) {
        mediaType = 'video';
      } else if (['mp3', 'wav', 'm4a', 'aac', 'ogg', 'opus', 'flac', 'amr'].contains(ext)) {
        mediaType = 'audio';
      }

      final formData = FormData.fromMap({
        'type': type,
        'image': await MultipartFile.fromFile(
          file.path,
          filename: filename,
        ),
      });

      final res = await _dio.post(
        uri.toString(),
        data: formData,
        onSendProgress: onProgress,
      );

      if (res.statusCode != 200) return null;
      final data = res.data;
      if (data is! Map || data['success'] != true) return null;

      final files = data['files'] as List?;
      if (files == null || files.isEmpty) return null;

      final first = Map<String, dynamic>.from(files.first as Map);
      String url = first['url']?.toString() ?? '';
      if (url.isEmpty) return null;

      String? thumbUrl;
      if (mediaType == 'video') {
        thumbUrl = await _generateAndUploadThumbnail(file);
      }

      return UploadResult(
        url: url,
        thumbnailUrl: thumbUrl,
        size: first['size'] ?? 0,
        mediaType: mediaType,
      );
    } catch (_) {
      return null;
    }
  }

  /// توليد thumbnail للفيديو + رفعه
  static Future<String?> _generateAndUploadThumbnail(File video) async {
    try {
      final dir = await getTemporaryDirectory();
      final thumbPath = '${dir.path}/thumb_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final generated = await VideoThumbnail.thumbnailFile(
        video: video.path,
        thumbnailPath: thumbPath,
        imageFormat: ImageFormat.JPEG,
        timeMs: 1000,
        quality: 70,
        maxWidth: 480,
      );

      if (generated == null || generated.isEmpty) return null;

      final thumbFile = File(generated);
      if (!thumbFile.existsSync()) return null;

      final uri = Uri.parse(AppConstants.full('/api/upload'));
      final formData = FormData.fromMap({
        'type': 'post',
        'image': await MultipartFile.fromFile(
          thumbFile.path,
          filename: 'thumb.jpg',
        ),
      });

      final res = await _dio.post(uri.toString(), data: formData);

      thumbFile.delete().catchError((_) => thumbFile);

      if (res.statusCode != 200) return null;
      final data = res.data;
      if (data is! Map || data['success'] != true) return null;

      final files = data['files'] as List?;
      if (files == null || files.isEmpty) return null;

      return Map<String, dynamic>.from(files.first as Map)['url']?.toString();
    } catch (_) {
      return null;
    }
  }

  /// رفع متعدد بالتوازي
  static Future<List<UploadResult>> uploadMultiple({
    required List<File> files,
    required String type,
    void Function(int index, int sent, int total)? onEachProgress,
  }) async {
    final results = <UploadResult>[];

    for (var i = 0; i < files.length; i++) {
      final r = await uploadFile(
        file: files[i],
        type: type,
        onProgress: (sent, total) => onEachProgress?.call(i, sent, total),
      );
      if (r != null) results.add(r);
    }

    return results;
  }
}