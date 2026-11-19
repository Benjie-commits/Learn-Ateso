import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/routes.dart';
import '../../../routing/route_args.dart';
import '../unit_lesson_grouping.dart';

enum _NodeState { completed, current, available, locked }

void _showHint(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// An original vertical "learning trail": lesson nodes connected by a line,
/// alternating medallion/diamond shapes, ending in a unit-completion
/// milestone badge. Deliberately not a winding horizontal path with
/// identical green circles — see the product spec's instruction not to
/// reproduce that layout. All state (completed/current/available/locked)
/// comes from the same `LessonRow` data already used by the plain list
/// view it replaces (`unit_lesson_grouping.dart`); this widget is pure
/// presentation.
class LessonTrail extends StatelessWidget {
  const LessonTrail({
    super.key,
    required this.rows,
    required this.unitId,
    required this.unitTitle,
    required this.reviewPassed,
    this.nextUnitLabel,
  });

  final List<LessonRow> rows;
  final String unitId;
  final String unitTitle;

  /// e.g. "Unit 2 — Introducing yourself"; shown as a preview once every
  /// lesson here is complete. Null for the last unit.
  final String? nextUnitLabel;

  /// Whether this unit's review has already been passed — see
  /// `UnitProgress.reviewPassed`.
  final bool reviewPassed;

  @override
  Widget build(BuildContext context) {
    final currentIndex = rows.indexWhere((r) => !r.completed && !r.locked);
    final allComplete = rows.every((r) => r.completed);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < rows.length; i++)
            _TrailNodeRow(
              row: rows[i],
              state: _stateFor(rows[i], i == currentIndex),
              diamond: i.isOdd,
              showConnectorAbove: i > 0,
              connectorFilled: i > 0 && rows[i - 1].completed,
            ),
          _MilestoneRow(
            allComplete: allComplete,
            reviewPassed: reviewPassed,
            showConnectorAbove: rows.isNotEmpty,
            connectorFilled: rows.isNotEmpty && rows.last.completed,
            onTap: allComplete
                ? () => Navigator.of(context).pushNamed(
                      Routes.unitReview,
                      arguments: UnitReviewArgs(unitId: unitId, unitTitle: unitTitle),
                    )
                : () => _showHint(context, 'Finish every lesson in this unit to unlock its review.'),
          ),
          if (allComplete && nextUnitLabel != null)
            Padding(
              padding: const EdgeInsets.only(top: 12, left: 8),
              child: Row(
                children: [
                  Icon(Icons.flag_outlined, size: 20, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Coming up next: $nextUnitLabel',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  _NodeState _stateFor(LessonRow row, bool isCurrent) {
    if (row.locked) return _NodeState.locked;
    if (row.completed) return _NodeState.completed;
    if (isCurrent) return _NodeState.current;
    return _NodeState.available;
  }
}

class _TrailNodeRow extends StatelessWidget {
  const _TrailNodeRow({
    required this.row,
    required this.state,
    required this.diamond,
    required this.showConnectorAbove,
    required this.connectorFilled,
  });

  final LessonRow row;
  final _NodeState state;
  final bool diamond;
  final bool showConnectorAbove;
  final bool connectorFilled;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final locked = state == _NodeState.locked;

    return InkWell(
      onTap: locked
          ? () => _showHint(
                context,
                'Locked — pass the previous lesson (80% or more) to unlock "${row.lesson.title}".',
              )
          : () => Navigator.of(context).pushNamed(
                Routes.lessonDetail,
                arguments: LessonFlowArgs(
                  lessonId: row.lesson.id,
                  levelId: row.lesson.levelId,
                  lessonTitle: row.lesson.title,
                ),
              ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 72,
              child: Column(
                children: [
                  _Connector(filled: connectorFilled, visible: showConnectorAbove),
                  _TrailNode(state: state, diamond: diamond, lessonTitle: row.lesson.title),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.lesson.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: locked ? colorScheme.onSurface.withValues(alpha: 0.5) : null,
                            fontWeight: state == _NodeState.current ? FontWeight.bold : null,
                          ),
                    ),
                    Text(
                      switch (state) {
                        _NodeState.completed => 'Completed · tap to replay',
                        _NodeState.current => 'Up next · ${row.levelName}',
                        _NodeState.available => row.levelName,
                        _NodeState.locked => 'Locked · finish the previous lesson',
                      },
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: locked ? 0.5 : 0.7),
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Connector extends StatelessWidget {
  const _Connector({required this.filled, required this.visible});

  final bool filled;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox(height: 10);
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: 3,
      height: 18,
      decoration: BoxDecoration(
        color: filled ? colorScheme.primary : colorScheme.outline.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _TrailNode extends StatelessWidget {
  const _TrailNode({
    required this.state,
    required this.diamond,
    required this.lessonTitle,
  });

  final _NodeState state;
  final bool diamond;
  final String lessonTitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isCurrent = state == _NodeState.current;
    final size = isCurrent ? 60.0 : 52.0;

    late final Color fill;
    late final Color iconColor;
    late final IconData icon;
    Border? border;

    switch (state) {
      case _NodeState.completed:
        fill = colorScheme.primary;
        iconColor = colorScheme.onPrimary;
        icon = Icons.check;
      case _NodeState.current:
        fill = colorScheme.secondary;
        iconColor = colorScheme.onSecondary;
        icon = Icons.play_arrow_rounded;
        border = Border.all(color: colorScheme.primary, width: 3);
      case _NodeState.available:
        fill = colorScheme.surface;
        iconColor = colorScheme.primary;
        icon = Icons.play_arrow_rounded;
        border = Border.all(color: colorScheme.primary.withValues(alpha: 0.6), width: 2);
      case _NodeState.locked:
        fill = colorScheme.outline.withValues(alpha: 0.15);
        iconColor = colorScheme.onSurface.withValues(alpha: 0.4);
        icon = Icons.lock_outline;
    }

    final content = Icon(icon, color: iconColor, size: isCurrent ? 28 : 24);

    final shape = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        border: border,
        shape: diamond ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: diamond ? BorderRadius.circular(12) : null,
        boxShadow: isCurrent
            ? [BoxShadow(color: colorScheme.secondary.withValues(alpha: 0.5), blurRadius: 10, spreadRadius: 1)]
            : null,
      ),
      child: diamond
          ? Transform.rotate(angle: -math.pi / 4, child: Center(child: content))
          : Center(child: content),
    );

    return Semantics(
      label: switch (state) {
        _NodeState.completed => '$lessonTitle, completed, tap to replay',
        _NodeState.current => '$lessonTitle, next lesson to do',
        _NodeState.available => '$lessonTitle, available',
        _NodeState.locked => '$lessonTitle, locked until the previous lesson is passed',
      },
      excludeSemantics: true,
      child: diamond ? Transform.rotate(angle: math.pi / 4, child: shape) : shape,
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    required this.allComplete,
    required this.reviewPassed,
    required this.showConnectorAbove,
    required this.connectorFilled,
    required this.onTap,
  });

  final bool allComplete;
  final bool reviewPassed;
  final bool showConnectorAbove;
  final bool connectorFilled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final label = switch ((allComplete, reviewPassed)) {
      (false, _) => 'Unit complete',
      (true, true) => 'Unit review passed ✓ · tap to retake',
      (true, false) => 'All lessons done · tap to take the unit review',
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              child: Column(
                children: [
                  _Connector(filled: connectorFilled, visible: showConnectorAbove),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: allComplete ? colorScheme.tertiary : colorScheme.outline.withValues(alpha: 0.15),
                    ),
                    child: Icon(
                      reviewPassed ? Icons.military_tech : Icons.military_tech_outlined,
                      color: allComplete ? colorScheme.onTertiary : colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: allComplete ? null : colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
