import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/core/theme/app_theme.dart';
import 'package:learn_ateso/features/lesson_list/unit_lesson_grouping.dart';
import 'package:learn_ateso/features/lesson_list/widgets/lesson_trail.dart';
import 'package:learn_ateso/models/lesson.dart';

LessonRow _row(String id, {bool locked = false, bool completed = false}) => LessonRow(
      lesson: Lesson(id: id, levelId: 'lvl', title: 'Lesson $id', order: 0),
      levelName: 'Level 1',
      locked: locked,
      completed: completed,
    );

Widget _host(Widget child, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  testWidgets('node states are labelled distinctly for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(LessonTrail(
      rows: [
        _row('a', completed: true),
        _row('b'),
        _row('c', locked: true),
      ],
      unitId: 'u1',
      unitTitle: 'Unit 1',
      reviewPassed: false,
    )));

    // The row's tappable node merges the node label with its text, so match
    // by containment rather than equality.
    expect(find.bySemanticsLabel(RegExp('Lesson a, completed, tap to replay')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Lesson b, next lesson to do')), findsWidgets);
    expect(
      find.bySemanticsLabel(RegExp('Lesson c, locked until the previous lesson is passed')),
      findsWidgets,
    );
    semantics.dispose();
  });

  testWidgets('tapping a locked lesson explains why instead of opening it', (tester) async {
    await tester.pumpWidget(_host(LessonTrail(
      rows: [_row('a'), _row('b', locked: true)],
      unitId: 'u1',
      unitTitle: 'Unit 1',
      reviewPassed: false,
    )));

    await tester.tap(find.text('Lesson b'));
    await tester.pump();
    expect(find.textContaining('Locked — pass the previous lesson'), findsOneWidget);
  });

  testWidgets('locked milestone explains the prerequisite', (tester) async {
    await tester.pumpWidget(_host(LessonTrail(
      rows: [_row('a'), _row('b', locked: true)],
      unitId: 'u1',
      unitTitle: 'Unit 1',
      reviewPassed: false,
    )));

    await tester.tap(find.text('Unit complete'));
    await tester.pump();
    expect(find.textContaining('Finish every lesson'), findsOneWidget);
  });

  testWidgets('next-unit preview appears only once every lesson is complete', (tester) async {
    Widget trail(bool done) => _host(LessonTrail(
          rows: [_row('a', completed: done), _row('b', completed: done)],
          unitId: 'u1',
          unitTitle: 'Unit 1',
          reviewPassed: false,
          nextUnitLabel: 'Unit 2 — Next',
        ));

    await tester.pumpWidget(trail(false));
    expect(find.textContaining('Coming up next'), findsNothing);

    await tester.pumpWidget(trail(true));
    expect(find.text('Coming up next: Unit 2 — Next'), findsOneWidget);
  });

  testWidgets('renders in dark mode with no layout errors', (tester) async {
    await tester.pumpWidget(_host(
      LessonTrail(
        rows: [_row('a', completed: true), _row('b'), _row('c', locked: true)],
        unitId: 'u1',
        unitTitle: 'Unit 1',
        reviewPassed: true,
      ),
      mode: ThemeMode.dark,
    ));
    expect(tester.takeException(), isNull);
  });
}
