/// The 8 approved beginner curriculum units (product spec section 7). This is
/// a presentation-layer grouping over the existing Level/Lesson structure —
/// see `data/fake/unit_mapping.dart` for which lesson IDs belong to which
/// unit. Units are not stored per-user; there is no separate progress model
/// for a Unit yet (Stage 3 of the redesign roadmap) — a lesson's lock/complete
/// state still comes entirely from its own Level's LevelProgress.
class Unit {
  const Unit({
    required this.id,
    required this.order,
    required this.title,
    required this.description,
  });

  final String id;
  final int order;
  final String title;
  final String description;
}
