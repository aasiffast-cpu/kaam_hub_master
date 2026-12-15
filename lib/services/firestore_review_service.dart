import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/review_model.dart';

/// Production Real-Time Cloud Firestore Review & Rating Service.
class FirestoreReviewService {
  static final FirestoreReviewService _instance =
      FirestoreReviewService._internal();
  factory FirestoreReviewService() => _instance;
  FirestoreReviewService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _col = 'reviews';

  /// Real-time stream of all reviews left for a specific worker.
  Stream<List<ReviewModel>> reviewsForWorkerStream(String workerId) {
    if (workerId.isEmpty) return Stream.value([]);
    return _db
        .collection(_col)
        .where('workerId', isEqualTo: workerId)
        .snapshots()
        .map((s) {
      final list =
          s.docs.map((d) => ReviewModel.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Check if a review has already been submitted for a request.
  Future<bool> hasReviewed(String requestId) async {
    try {
      final snap = await _db
          .collection(_col)
          .where('requestId', isEqualTo: requestId)
          .limit(1)
          .get();
      return snap.docs.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Submit a new review after job completion.
  Future<ReviewModel> submitReview({
    required String requestId,
    required String customerId,
    required String customerName,
    required String workerId,
    required double rating,
    String? comment,
  }) async {
    final id = 'rev_${DateTime.now().millisecondsSinceEpoch}';
    final review = ReviewModel(
      id: id,
      requestId: requestId,
      customerId: customerId,
      customerName: customerName,
      workerId: workerId,
      rating: rating,
      comment: comment,
      createdAt: DateTime.now(),
    );

    await _db.collection(_col).doc(id).set(review.toMap());
    return review;
  }
}
