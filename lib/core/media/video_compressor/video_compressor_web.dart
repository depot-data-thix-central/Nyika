// lib/core/media/video_compressor/video_compressor_web.dart
// Stub Web : la compression vidéo est réservée aux plateformes natives.

class VideoCompressor {
  VideoCompressor._();

  static Future<String?> process(
    String path, {
    required int maxMB,
    required bool needsCompress,
    int? trimStartMs,
    int? trimEndMs,
    void Function(double percent)? onProgress,
  }) async {
    return null;
  }
}
