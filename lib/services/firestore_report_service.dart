import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/report_model.dart';

/// Production Real-Time Cloud Firestore Report & Complaint Service.
class FirestoreReportService {
  static final FirestoreReportService _instance =
      FirestoreReportService._internal();
  factory FirestoreReportService() => _instance;
  FirestoreReportService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _col = 'reports';

  /// Real-time stream of all reports for Admin.
  Stream<List<ReportModel>> get reportsStream => _db
      .collection(_col)
      .snapshots()
      .map((s) {
    final list =
        s.docs.map((d) => ReportModel.fromMap(d.data(), d.id)).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  });

  /// Fetch all reports for Admin console.
  Future<List<ReportModel>> getAllReports() async {
    try {
      final snap = await _db.collection(_col).get();
      final list =
          snap.docs.map((d) => ReportModel.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } catch (e) {
      debugPrint('[FirestoreReportService] getAllReports error: $e');
      return [];
    }
  }

  /// Submit a new complaint or report against a user/booking.
  Future<ReportModel> submitReport({
    required String reporterId,
    required String reporterName,
    required String reportedUserId,
    required String reportedUserName,
    required String reason,
    String? details,
    String? conversationId,
    String? requestId,
  }) async {
    final id = 'rep_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();
    final report = ReportModel(
      id: id,
      reporterId: reporterId,
      reporterName: reporterName,
      reportedUserId: reportedUserId,
      reportedUserName: reportedUserName,
      reason: reason,
      details: details,
      conversationId: conversationId,
      requestId: requestId,
      status: ReportStatus.pending,
      createdAt: now,
      updatedAt: now,
    );

    await _db.collection(_col).doc(id).set(report.toMap());
    return report;
  }
}
