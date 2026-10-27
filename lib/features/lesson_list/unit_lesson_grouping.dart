import '../../data/fake/unit_mapping.dart';
import '../../models/lesson.dart';
import '../../models/unit.dart';
import '../../providers/level_list_provider.dart';

/// One lesson row ready to render, with its lock/completion state already
/// resolved from its own Level's progress (lock semantics stay level-scoped
/// in this stage — see unit_mapping.dart's doc comment; units are a display
/// grouping only, not a new progression model yet).
class LessonRow {
  const LessonRow({
    required this.lesson,
    required this.levelName,
    required this.locked,
    required this.completed,
  });

  final Lesson lesson;
  final String levelName;
  final bool locked;
  final bool completed;
}

class UnitGroup {
  const UnitGroup({required this.unit, required this.rows});

  final Unit unit;
  final List<LessonRow> rows;
}

/// Pure function (no BuildContext, no I/O) so the unit grouping logic can be
/// tested directly against fake view-model/lesson data.
List<UnitGroup> groupLessonsByUnit({
  required List<LevelViewModel> levelViewModels,
  required Map<String, List<Lesson>> lessonsByLevel,
}) {
  final rowsByLessonId = <String, LessonRow>{};

  for (final vm in levelViewModels) {
    final lessons = lessonsByLevel[vm.level.id] ?? const [];
    for (var i = 0; i < lessons.length; i++) {
      final lesson = lessons[i];
      final lockedByPreviousLesson =
          i > 0 && !vm.completedLessonIds.contains(lessons[i - 1].id);
      rowsByLessonId[lesson.id] = LessonRow(
        lesson: lesson,
        levelName: vm.level.name,
        locked: vm.locked || lockedByPreviousLesson,
        completed: vm.completedLessonIds.contains(lesson.id),
      );
    }
  }

  return kCurriculumUnits.map((unit) {
    final lessonIds = kUnitLessonIds[unit.id] ?? const [];
    final rows = lessonIds
        .map((id) => rowsByLessonId[id])
        .whereType<LessonRow>()
        .toList();
    return UnitGroup(unit: unit, rows: rows);
  }).toList();
}
