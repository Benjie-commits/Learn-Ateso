import 'package:flutter/foundation.dart';

import '../data/repositories/content_repository.dart';
import '../data/repositories/download_repository.dart';
import '../models/lesson_content.dart';
import '../models/level.dart';

class DownloadsProvider extends ChangeNotifier {
  DownloadsProvider(this._contentRepository, this._downloadRepository);

  final ContentRepository _contentRepository;
  final DownloadRepository _downloadRepository;

  bool _isLoaded = false;
  Set<String> _downloadedLevelIds = {};
  final Set<String> _downloadingLevelIds = {};
  final Set<String> _cancelledLevelIds = {};
  final Set<String> _failedLevelIds = {};
  final Map<String, int> _sizeBytesByLevel = {};

  Set<String> get downloadedLevelIds => _downloadedLevelIds;
  bool isDownloading(String levelId) => _downloadingLevelIds.contains(levelId);
  bool didFail(String levelId) => _failedLevelIds.contains(levelId);
  int? sizeBytesFor(String levelId) => _sizeBytesByLevel[levelId];
  int get totalSizeBytes => _sizeBytesByLevel.values.fold(0, (a, b) => a + b);

  Future<void> load() async {
    if (_isLoaded) return;
    _isLoaded = true;
    _downloadedLevelIds = await _downloadRepository.getDownloadedLevelIds();
    for (final levelId in _downloadedLevelIds) {
      final size = await _downloadRepository.getDownloadedSizeBytes(levelId);
      if (size != null) _sizeBytesByLevel[levelId] = size;
    }
    notifyListeners();
  }

  Future<void> downloadLevel(Level level) async {
    _downloadingLevelIds.add(level.id);
    _failedLevelIds.remove(level.id);
    _cancelledLevelIds.remove(level.id);
    notifyListeners();
    try {
      final lessons = await _contentRepository.getLessonsForLevel(level.id);
      final contentByLessonId = <String, LessonContent>{};
      for (final lesson in lessons) {
        contentByLessonId[lesson.id] = await _contentRepository.getLessonContent(lesson.id);
      }

      if (_cancelledLevelIds.remove(level.id)) {
        // Nothing was persisted yet — all fetches above stayed in memory,
        // so cancelling here needs no cleanup pass of its own.
        return;
      }

      await _downloadRepository.downloadLevel(
        level: level,
        lessons: lessons,
        contentByLessonId: contentByLessonId,
      );

      // Verify before trusting the write: re-read back what was just
      // persisted and confirm every lesson actually round-trips (spec
      // section 17: "verify downloaded content before marking it available
      // offline"). A SharedPreferences write failing silently partway
      // through is unlikely but not impossible across device/OEM storage
      // implementations.
      final verifiedLessons = await _downloadRepository.getCachedLessons(level.id);
      final verified = verifiedLessons != null &&
          verifiedLessons.length == lessons.length &&
          await _allContentCached(lessons.map((l) => l.id));
      if (!verified) {
        await _downloadRepository.removeDownload(level.id);
        _failedLevelIds.add(level.id);
        return;
      }

      final size = await _downloadRepository.getDownloadedSizeBytes(level.id);
      if (size != null) _sizeBytesByLevel[level.id] = size;
      _downloadedLevelIds = {..._downloadedLevelIds, level.id};
    } catch (_) {
      _failedLevelIds.add(level.id);
      rethrow;
    } finally {
      _downloadingLevelIds.remove(level.id);
      _cancelledLevelIds.remove(level.id);
      notifyListeners();
    }
  }

  Future<bool> _allContentCached(Iterable<String> lessonIds) async {
    for (final id in lessonIds) {
      if (await _downloadRepository.getCachedLessonContent(id) == null) return false;
    }
    return true;
  }

  /// Cancels an in-progress download. Takes effect the next time the
  /// in-flight fetch loop checks in — nothing is persisted until that
  /// check passes, so cancelling never leaves a partial download on disk.
  void cancelDownload(String levelId) {
    if (!_downloadingLevelIds.contains(levelId)) return;
    _cancelledLevelIds.add(levelId);
  }

  Future<void> removeDownload(String levelId) async {
    await _downloadRepository.removeDownload(levelId);
    _downloadedLevelIds = {..._downloadedLevelIds}..remove(levelId);
    _sizeBytesByLevel.remove(levelId);
    notifyListeners();
  }
}
