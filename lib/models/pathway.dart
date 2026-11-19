/// The two post-foundation pathways (product spec). Unlocks for both are
/// gated on passing Unit 8's review — see `features/pathways/pathways_screen.dart`.
/// Neither pathway has any lesson content in this repo yet (no source
/// material exists for Everyday/Healthcare phrases beyond the foundation
/// units); this models the structure honestly ahead of that content.
class Pathway {
  const Pathway({required this.id, required this.title, required this.description});

  final String id;
  final String title;
  final String description;
}

const kUnlockUnitId = 'unit_8';

/// Pure unlock rule, extracted so it's directly testable without a widget
/// tree: both pathways unlock once Unit 8's review has been passed.
bool isPathwayUnlocked(bool? unit8ReviewPassed) => unit8ReviewPassed ?? false;

const kPathways = [
  Pathway(
    id: 'everyday',
    title: 'Everyday Ateso',
    description: 'Extended everyday conversation beyond the foundation units.',
  ),
  Pathway(
    id: 'healthcare',
    title: 'Healthcare Ateso',
    description: 'Clinical and hospital phrases for medical-focused learners.',
  ),
];
