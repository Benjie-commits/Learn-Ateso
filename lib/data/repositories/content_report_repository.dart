import '../../models/content_report.dart';

/// Submits learner-flagged content issues (product spec section 9). Write-
/// only by design from the app's side — there is no read path, matching
/// "no user-facing report-status dashboard in the first release."
abstract class ContentReportRepository {
  Future<void> submit(ContentReport report);
}
