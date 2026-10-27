import '../../models/unit.dart';

/// Maps the 29 existing lessons (seed_data.dart) into the 8 approved
/// beginner units (product spec section 7). Built by reading the real
/// lesson titles — no content was invented to make a unit look fuller than
/// it is.
///
/// This is deliberately a pure, hand-written table rather than a derived
/// one: lesson titles/categories don't encode "unit" today, and guessing at
/// a mapping rule (e.g. by vocabulary category) would silently misplace
/// lessons whose title doesn't match their dominant category (e.g.
/// "Pronouns" is grammar-categorized vocabulary but reads as a
/// "People and descriptions" lesson). Re-verify this table by hand whenever
/// `generate_seed_data.py` changes lesson titles or adds lessons.
const List<Unit> kCurriculumUnits = [
  Unit(
    id: 'unit_1',
    order: 1,
    title: 'Greetings and politeness',
    description: 'Say hello, be polite, and exchange basic courtesies.',
  ),
  Unit(
    id: 'unit_2',
    order: 2,
    title: 'Introducing yourself',
    description: 'Share your name and a little about yourself.',
  ),
  Unit(
    id: 'unit_3',
    order: 3,
    title: 'Questions and responses',
    description: 'Ask and answer simple questions.',
  ),
  Unit(
    id: 'unit_4',
    order: 4,
    title: 'Numbers and time',
    description: 'Count, tell time, and name the days of the week.',
  ),
  Unit(
    id: 'unit_5',
    order: 5,
    title: 'People and descriptions',
    description: 'Talk about family, people, colors, and simple descriptions.',
  ),
  Unit(
    id: 'unit_6',
    order: 6,
    title: 'Everyday needs',
    description: 'Food, the body, and expressing basic needs.',
  ),
  Unit(
    id: 'unit_7',
    order: 7,
    title: 'Places and directions',
    description: 'Places, objects, and finding your way.',
  ),
  Unit(
    id: 'unit_8',
    order: 8,
    title: 'Actions and daily life',
    description: 'Common verbs, routines, and everyday sentences.',
  ),
];

/// `unitId` -> ordered lesson IDs. Every one of the 29 lessons in
/// `seed_data.dart` appears exactly once across these lists (verified by
/// `test/models/unit_mapping_test.dart`).
///
/// Known content gaps, flagged rather than silently resolved:
/// - **Unit 2 (Introducing yourself)** has no lesson of its own. The
///   vocabulary for it (name/origin phrases) exists inside "Useful Phrases"
///   (unit_1), but no lesson's primary objective is self-introduction. Left
///   empty here rather than duplicating "Useful Phrases" into two units or
///   inventing a new lesson — the UI must show this unit as a real,
///   visible content gap, not hide it or pad it.
/// - **"Weather"** (lesson_5_5) doesn't fit any unit especially well; it's
///   placed in Unit 8 as daily-life vocabulary. Soft fit, flagged here for
///   a future call rather than treated as a confident match.
const Map<String, List<String>> kUnitLessonIds = {
  'unit_1': ['lesson_1_1', 'lesson_1_2', 'lesson_1_3'],
  'unit_2': [],
  'unit_3': ['lesson_2_7'],
  'unit_4': [
    'lesson_1_5',
    'lesson_1_6',
    'lesson_2_1',
    'lesson_2_2',
    'lesson_2_8',
    'lesson_2_9',
  ],
  'unit_5': [
    'lesson_1_4',
    'lesson_3_1',
    'lesson_3_2',
    'lesson_3_3',
    'lesson_3_4',
    'lesson_3_5',
  ],
  'unit_6': ['lesson_4_1', 'lesson_4_2', 'lesson_4_3', 'lesson_4_4'],
  'unit_7': ['lesson_5_1', 'lesson_5_2', 'lesson_5_3', 'lesson_5_4'],
  'unit_8': [
    'lesson_2_3',
    'lesson_2_4',
    'lesson_2_5',
    'lesson_2_6',
    'lesson_5_5',
  ],
};
