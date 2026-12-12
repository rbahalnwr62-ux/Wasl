import 'dart:async';
import 'dart:io';

import 'package:video_trimmer/video_trimmer.dart';

import 'timeline_models.dart';

/// Result of exporting one selected source segment through the native
/// video_trimmer engine. It never modifies the original source file.
class VideoExportResult {
  const VideoExportResult({required this.file, required this.durationMs});

  final File file;
  final int durationMs;
}

class VideoExportService {
  const VideoExportService();

  Future<VideoExportResult> exportSingleClip({
    required Trimmer trimmer,
    required TimelineClip clip,
    Duration timeout = const Duration(minutes: 15),
  }) async {
    clip.validate();
    if (!clip.enabled) {
      throw StateError('لا يمكن تصدير مقطع معطّل');
    }
    if (clip.speed != 1) {
      throw UnsupportedError('تغيير سرعة المقطع غير مدعوم في محرك التصدير الحالي');
    }
    if (!await File(clip.sourcePath).exists()) {
      throw FileSystemException('ملف الفيديو الأصلي غير موجود', clip.sourcePath);
    }
    if (!trimmer.isVideoInitialized) {
      throw StateError('لم يتم تحميل الفيديو في محرك المعاينة');
    }

    final completer = Completer<String?>();
    await trimmer.saveTrimmedVideo(
      startValue: clip.sourceInMs.toDouble(),
      endValue: clip.sourceOutMs.toDouble(),
      storageDir: StorageDir.applicationDocumentsDirectory,
      videoFolderName: 'NOVA Studio',
      videoFileName: 'nova_${DateTime.now().microsecondsSinceEpoch}',
      onSave: (path) {
        if (!completer.isCompleted) completer.complete(path);
      },
    );

    final path = await completer.future.timeout(timeout);
    if (path == null || path.trim().isEmpty) {
      throw StateError('لم يُرجع محرك الفيديو ملفًا ناتجًا');
    }
    final output = File(path);
    if (!await output.exists()) {
      throw FileSystemException('لم يتم إنشاء ملف الفيديو الناتج', path);
    }
    final size = await output.length();
    if (size == 0) {
      throw FileSystemException('ملف الفيديو الناتج فارغ', path);
    }

    return VideoExportResult(file: output, durationMs: clip.durationMs);
  }
}
