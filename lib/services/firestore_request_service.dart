import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/service_request_model.dart';

/// Production Real-Time Cloud Firestore Implementation for Service Requests.
/// Fully syncs bookings across Customer, Worker, and Admin accounts.
class FirestoreRequestService {
  static final FirestoreRequestService _instance =
      FirestoreRequestService._internal();
  factory FirestoreRequestService() => _instance;
  FirestoreRequestService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _col = 'service_requests';

  // ── Real-Time Streams ─────────────────────────────────────────────────────

  /// Real-time stream of all requests created by a specific Customer.
  Stream<List<ServiceRequestModel>> requestsForCustomerStream(
          String customerId) =>
      _db
          .collection(_col)
          .where('customerId', isEqualTo: customerId)
          .snapshots()
          .map((s) {
        final list = s.docs
            .map((d) => ServiceRequestModel.fromMap(d.data(), d.id))
            .toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  /// Real-time stream of requests assigned to or broadcast to a Worker.
  Stream<List<ServiceRequestModel>> requestsForWorkerStream(String workerId) =>
      _db.collection(_col).snapshots().map((s) {
        final list = s.docs
            .map((d) => ServiceRequestModel.fromMap(d.data(), d.id))
            .where((r) =>
                r.workerId == workerId ||
                r.status == ServiceRequestStatus.requested)
            .toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  /// Real-time stream of all requests across the system (for Admin).
  Stream<List<ServiceRequestModel>> allRequestsStream() =>
      _db.collection(_col).snapshots().map((s) {
        final list = s.docs
            .map((d) => ServiceRequestModel.fromMap(d.data(), d.id))
            .toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  // ── One-Time Queries ──────────────────────────────────────────────────────

  Future<List<ServiceRequestModel>> getRequestsForCustomer(
      String customerId) async {
    try {
      final snap = await _db
          .collection(_col)
          .where('customerId', isEqualTo: customerId)
          .get();
      final list = snap.docs
          .map((d) => ServiceRequestModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } catch (e) {
      debugPrint('[FirestoreRequestService] getRequestsForCustomer error: $e');
      return [];
    }
  }

  Future<List<ServiceRequestModel>> getRequestsForWorker(
      String workerId) async {
    try {
      final snap = await _db.collection(_col).get();
      final list = snap.docs
          .map((d) => ServiceRequestModel.fromMap(d.data(), d.id))
          .where((r) =>
              r.workerId == workerId ||
              r.status == ServiceRequestStatus.requested)
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } catch (e) {
      debugPrint('[FirestoreRequestService] getRequestsForWorker error: $e');
      return [];
    }
  }

  Future<ServiceRequestModel?> getRequest(String requestId) async {
    try {
      final doc = await _db.collection(_col).doc(requestId).get();
      if (!doc.exists || doc.data() == null) return null;
      return ServiceRequestModel.fromMap(doc.data()!, doc.id);
    } catch (e) {
      return null;
    }
  }

  Future<List<ServiceRequestModel>> getPendingRequestsForAdmin() async {
    try {
      final snap = await _db
          .collection(_col)
          .where('status', isEqualTo: 'disputed')
          .get();
      return snap.docs
          .map((d) => ServiceRequestModel.fromMap(d.data(), d.id))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<ServiceRequestModel>> getAllRequestsForAdmin() async {
    try {
      final snap = await _db.collection(_col).get();
      final list = snap.docs
          .map((d) => ServiceRequestModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } catch (e) {
      return [];
    }
  }

  // ── Mutations ────────────────────────────────────────────────────────────

  Future<void> updateStatus(
      String requestId, ServiceRequestStatus status) async {
    await _db.collection(_col).doc(requestId).set({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Create a new service booking request.
  Future<ServiceRequestModel> createRequest({
    required String customerId,
    required String customerName,
    required String serviceCategory,
    required String description,
    required String serviceAddress,
    required String cityId,
    DateTime? preferredDate,
    String? preferredTimeSlot,
    double? budgetMin,
    double? budgetMax,
    bool isQuoteBased = true,
  }) async {
    final id = 'req_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();
    final request = ServiceRequestModel(
      id: id,
      customerId: customerId,
      customerName: customerName,
      serviceCategory: serviceCategory,
      description: description,
      serviceAddress: serviceAddress,
      cityId: cityId,
      preferredDate: preferredDate,
      preferredTimeSlot: preferredTimeSlot,
      budgetMin: budgetMin,
      budgetMax: budgetMax,
      isQuoteBased: isQuoteBased,
      status: ServiceRequestStatus.requested,
      statusHistory: [
        StatusHistoryEntry(
          status: ServiceRequestStatus.requested,
          changedByUserId: customerId,
          timestamp: now,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );

    await _db.collection(_col).doc(id).set(request.toMap());
    return request;
  }

  /// Worker sends a quote.
  Future<ServiceRequestModel> sendQuote({
    required String requestId,
    required String workerId,
    required String workerName,
    required double quotedAmount,
    String? note,
  }) async {
    final req = await getRequest(requestId);
    if (req == null) throw Exception('Request not found');

    final updated = req.copyWith(
      workerId: workerId,
      workerName: workerName,
      quotedAmount: quotedAmount,
      status: ServiceRequestStatus.quoted,
      statusHistory: [
        ...req.statusHistory,
        StatusHistoryEntry(
          status: ServiceRequestStatus.quoted,
          changedByUserId: workerId,
          note: note ?? 'Rs. ${quotedAmount.toInt()} quoted',
          timestamp: DateTime.now(),
        ),
      ],
    );

    await _db.collection(_col).doc(requestId).set(updated.toMap());
    return updated;
  }

  /// Customer accepts quote.
  Future<ServiceRequestModel> acceptQuote({
    required String requestId,
    required String customerId,
  }) async {
    final req = await getRequest(requestId);
    if (req == null) throw Exception('Request not found');

    final updated = req.copyWith(
      status: ServiceRequestStatus.accepted,
      statusHistory: [
        ...req.statusHistory,
        StatusHistoryEntry(
          status: ServiceRequestStatus.accepted,
          changedByUserId: customerId,
          timestamp: DateTime.now(),
        ),
      ],
    );

    await _db.collection(_col).doc(requestId).set(updated.toMap());
    return updated;
  }

  /// Worker starts job.
  Future<ServiceRequestModel> startJob({
    required String requestId,
    required String workerId,
  }) async {
    final req = await getRequest(requestId);
    if (req == null) throw Exception('Request not found');

    final updated = req.copyWith(
      status: ServiceRequestStatus.inProgress,
      statusHistory: [
        ...req.statusHistory,
        StatusHistoryEntry(
          status: ServiceRequestStatus.inProgress,
          changedByUserId: workerId,
          timestamp: DateTime.now(),
        ),
      ],
    );

    await _db.collection(_col).doc(requestId).set(updated.toMap());
    return updated;
  }

  /// Complete job.
  Future<ServiceRequestModel> completeJob({
    required String requestId,
    required String actorId,
  }) async {
    final req = await getRequest(requestId);
    if (req == null) throw Exception('Request not found');

    final updated = req.copyWith(
      status: ServiceRequestStatus.completed,
      statusHistory: [
        ...req.statusHistory,
        StatusHistoryEntry(
          status: ServiceRequestStatus.completed,
          changedByUserId: actorId,
          timestamp: DateTime.now(),
        ),
      ],
    );

    await _db.collection(_col).doc(requestId).set(updated.toMap());
    return updated;
  }

  /// Cancel request.
  Future<ServiceRequestModel> cancelRequest({
    required String requestId,
    required String actorId,
    required String reason,
  }) async {
    final req = await getRequest(requestId);
    if (req == null) throw Exception('Request not found');

    final updated = req.copyWith(
      status: ServiceRequestStatus.cancelled,
      cancellationReason: reason,
      cancellationActorId: actorId,
      statusHistory: [
        ...req.statusHistory,
        StatusHistoryEntry(
          status: ServiceRequestStatus.cancelled,
          changedByUserId: actorId,
          note: reason,
          timestamp: DateTime.now(),
        ),
      ],
    );

    await _db.collection(_col).doc(requestId).set(updated.toMap());
    return updated;
  }

  /// Dispute request.
  Future<ServiceRequestModel> disputeRequest({
    required String requestId,
    required String actorId,
    required String reason,
  }) async {
    final req = await getRequest(requestId);
    if (req == null) throw Exception('Request not found');

    final updated = req.copyWith(
      status: ServiceRequestStatus.disputed,
      disputeReason: reason,
      statusHistory: [
        ...req.statusHistory,
        StatusHistoryEntry(
          status: ServiceRequestStatus.disputed,
          changedByUserId: actorId,
          note: reason,
          timestamp: DateTime.now(),
        ),
      ],
    );

    await _db.collection(_col).doc(requestId).set(updated.toMap());
    return updated;
  }
}
