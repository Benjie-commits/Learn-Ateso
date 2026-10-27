import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/content_report_repository.dart';
import '../../models/content_report.dart';
import '../../providers/auth_provider.dart';

/// "Report an issue" entry point (product spec section 9) — a small icon
/// button that opens a reason/note sheet and submits a [ContentReport].
/// Works for guests and signed-in learners alike; no name or email is
/// collected.
class ReportIssueButton extends StatelessWidget {
  const ReportIssueButton({super.key, required this.contentId});

  /// Identifies the specific content item being reported — see the
  /// `ContentReport.contentId` doc for why this is a composite string
  /// rather than a real content ID today.
  final String contentId;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.flag_outlined),
      tooltip: 'Report an issue',
      onPressed: () => _openSheet(context),
    );
  }

  Future<void> _openSheet(BuildContext context) async {
    final repository = context.read<ContentReportRepository>();
    final reporterId = context.read<AuthProvider>().user?.id;
    final messenger = ScaffoldMessenger.of(context);

    final result = await showModalBottomSheet<_ReportSubmission>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ReportSheet(),
    );
    if (result == null) return;

    try {
      await repository.submit(
        ContentReport(
          contentId: contentId,
          contentVersion: 'unversioned',
          reason: result.reason,
          note: result.note.isEmpty ? null : result.note,
          reporterId: reporterId,
          submittedAt: DateTime.now(),
        ),
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Thanks — your report was submitted.')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not submit your report. Please try again.')),
      );
    }
  }
}

class _ReportSubmission {
  const _ReportSubmission(this.reason, this.note);
  final ContentReportReason reason;
  final String note;
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet();

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  ContentReportReason _reason = ContentReportReason.incorrectAnswer;
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Report an issue', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          for (final reason in ContentReportReason.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                reason == _reason ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: reason == _reason ? Theme.of(context).colorScheme.primary : null,
              ),
              title: Text(reason.label),
              onTap: () => setState(() => _reason = reason),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Optional note',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: () => Navigator.of(context)
                  .pop(_ReportSubmission(_reason, _noteController.text.trim())),
              child: const Text('Submit'),
            ),
          ),
        ],
      ),
    );
  }
}
