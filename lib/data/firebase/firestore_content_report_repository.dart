import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/content_report.dart';
import '../repositories/content_report_repository.dart';
import 'firestore_paths.dart';

class FirestoreContentReportRepository implements ContentReportRepository {
  FirestoreContentReportRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Future<void> submit(ContentReport report) async {
    // Auto-ID document: reports are never read back by ID from the app, and
    // grouping likely duplicates for review is an internal/reviewer-side
    // concern (spec section 9), not something the client needs to compute.
    await _firestore.collection(FirestorePaths.contentReports).add(report.toMap());
  }
}
