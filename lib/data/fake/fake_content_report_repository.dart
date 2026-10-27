import '../../models/content_report.dart';
import '../repositories/content_report_repository.dart';

/// In-memory stand-in for offline dev (`USE_FIREBASE=false`). Reports are
/// only kept for the process lifetime and inspectable via [submitted] —
/// there is no real "read" path in the product (see the repository
/// interface doc), so this is deliberately not persisted to disk.
class FakeContentReportRepository implements ContentReportRepository {
  final List<ContentReport> submitted = [];

  @override
  Future<void> submit(ContentReport report) async {
    submitted.add(report);
  }
}
