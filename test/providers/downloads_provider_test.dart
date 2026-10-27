import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/data/fake/fake_content_repository.dart';
import 'package:learn_ateso/data/local/local_download_repository.dart';
import 'package:learn_ateso/providers/downloads_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('downloadLevel records a verified size and marks the level downloaded', () async {
    final contentRepo = FakeContentRepository();
    final downloadRepo = LocalDownloadRepository();
    final provider = DownloadsProvider(contentRepo, downloadRepo);
    final level = (await contentRepo.getLevels()).first;

    await provider.downloadLevel(level);

    expect(provider.downloadedLevelIds, contains(level.id));
    expect(provider.didFail(level.id), isFalse);
    expect(provider.sizeBytesFor(level.id), greaterThan(0));
    expect(provider.totalSizeBytes, provider.sizeBytesFor(level.id));
  });

  test('cancelDownload before the fetch completes leaves nothing downloaded', () async {
    final contentRepo = FakeContentRepository();
    final downloadRepo = LocalDownloadRepository();
    final provider = DownloadsProvider(contentRepo, downloadRepo);
    final level = (await contentRepo.getLevels()).first;

    final future = provider.downloadLevel(level);
    provider.cancelDownload(level.id);
    await future;

    expect(provider.downloadedLevelIds, isEmpty);
    expect(await downloadRepo.getDownloadedLevelIds(), isEmpty);
    expect(provider.isDownloading(level.id), isFalse);
  });

  test('removeDownload clears the level from the total size', () async {
    final contentRepo = FakeContentRepository();
    final downloadRepo = LocalDownloadRepository();
    final provider = DownloadsProvider(contentRepo, downloadRepo);
    final level = (await contentRepo.getLevels()).first;

    await provider.downloadLevel(level);
    expect(provider.totalSizeBytes, greaterThan(0));

    await provider.removeDownload(level.id);

    expect(provider.totalSizeBytes, 0);
    expect(provider.sizeBytesFor(level.id), isNull);
  });
}
