import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/data/fake/fake_content_repository.dart';
import 'package:learn_ateso/data/fake/unit_mapping.dart';

void main() {
  group('unit_mapping', () {
    test('kCurriculumUnits has exactly the 8 approved units in order', () {
      expect(kCurriculumUnits.length, 8);
      for (var i = 0; i < kCurriculumUnits.length; i++) {
        expect(kCurriculumUnits[i].order, i + 1);
      }
    });

    test('kUnitLessonIds has an entry (possibly empty) for every unit', () {
      for (final unit in kCurriculumUnits) {
        expect(kUnitLessonIds.containsKey(unit.id), isTrue, reason: 'missing ${unit.id}');
      }
    });

    test('every real seeded lesson is placed in exactly one unit', () async {
      final repo = FakeContentRepository();
      final levels = await repo.getLevels();
      final allLessonIds = <String>{};
      for (final level in levels) {
        final lessons = await repo.getLessonsForLevel(level.id);
        allLessonIds.addAll(lessons.map((l) => l.id));
      }

      final mappedLessonIds = kUnitLessonIds.values.expand((ids) => ids).toList();
      final mappedSet = mappedLessonIds.toSet();

      // No duplicates across units.
      expect(mappedLessonIds.length, mappedSet.length,
          reason: 'a lesson ID appears in more than one unit');

      // Every real lesson is covered.
      expect(mappedSet, allLessonIds,
          reason: 'unit mapping and real seed data have diverged — '
              're-check kUnitLessonIds against seed_data.dart');
    });
  });
}
