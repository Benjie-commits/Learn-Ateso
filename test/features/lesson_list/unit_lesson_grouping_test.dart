import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/features/lesson_list/unit_lesson_grouping.dart';
import 'package:learn_ateso/models/lesson.dart';
import 'package:learn_ateso/models/level.dart';
import 'package:learn_ateso/models/puzzle.dart';
import 'package:learn_ateso/providers/level_list_provider.dart';

LevelViewModel _vm({
  required String id,
  required int order,
  bool locked = false,
  Set<String> completedLessonIds = const {},
}) {
  return LevelViewModel(
    level: Level(id: id, name: 'Level $order', order: order, puzzle: const Puzzle(id: 'p', totalPieces: 4)),
    locked: locked,
    completedLessonIds: completedLessonIds,
    totalLessonCount: 2,
    revealedPuzzlePositions: const {},
  );
}

void main() {
  group('groupLessonsByUnit', () {
    test('locks a lesson whose level is locked, regardless of unit', () {
      final groups = groupLessonsByUnit(
        levelViewModels: [_vm(id: 'level_1', order: 1, locked: true)],
        lessonsByLevel: {
          'level_1': [const Lesson(id: 'lesson_1_1', levelId: 'level_1', title: 'Greetings 1', order: 1)],
        },
      );
      final unit1 = groups.firstWhere((g) => g.unit.id == 'unit_1');
      expect(unit1.rows.single.locked, isTrue);
    });

    test('locks a lesson whose previous lesson in the same level is incomplete', () {
      final groups = groupLessonsByUnit(
        levelViewModels: [_vm(id: 'level_1', order: 1)],
        lessonsByLevel: {
          'level_1': [
            const Lesson(id: 'lesson_1_1', levelId: 'level_1', title: 'Greetings 1', order: 1),
            const Lesson(id: 'lesson_1_2', levelId: 'level_1', title: 'Greetings 2', order: 2),
          ],
        },
      );
      final unit1 = groups.firstWhere((g) => g.unit.id == 'unit_1');
      final greetings1 = unit1.rows.firstWhere((r) => r.lesson.id == 'lesson_1_1');
      final greetings2 = unit1.rows.firstWhere((r) => r.lesson.id == 'lesson_1_2');
      expect(greetings1.locked, isFalse);
      expect(greetings2.locked, isTrue);
    });

    test('unlocks the second lesson once the first is completed', () {
      final groups = groupLessonsByUnit(
        levelViewModels: [_vm(id: 'level_1', order: 1, completedLessonIds: {'lesson_1_1'})],
        lessonsByLevel: {
          'level_1': [
            const Lesson(id: 'lesson_1_1', levelId: 'level_1', title: 'Greetings 1', order: 1),
            const Lesson(id: 'lesson_1_2', levelId: 'level_1', title: 'Greetings 2', order: 2),
          ],
        },
      );
      final unit1 = groups.firstWhere((g) => g.unit.id == 'unit_1');
      final greetings2 = unit1.rows.firstWhere((r) => r.lesson.id == 'lesson_1_2');
      expect(greetings2.locked, isFalse);
    });

    test('returns all 8 units even when no lessons are loaded', () {
      final groups = groupLessonsByUnit(levelViewModels: const [], lessonsByLevel: const {});
      expect(groups.length, 8);
      expect(groups.every((g) => g.rows.isEmpty), isTrue);
    });
  });
}
