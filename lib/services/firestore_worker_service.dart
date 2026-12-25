import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/notification_model.dart';
import '../models/worker_model.dart';
import 'firestore_notification_service.dart';
import 'worker_service.dart';

/// Real Firestore implementation of [WorkerService].
/// All worker data is persisted in Firebase Cloud Firestore `workers` collection with real-time updates.
class FirestoreWorkerService implements WorkerService {
  static final FirestoreWorkerService _instance =
      FirestoreWorkerService._internal();
  factory FirestoreWorkerService() => _instance;
  FirestoreWorkerService._internal() {
    if (const bool.fromEnvironment('SEED_DEMO_WORKERS')) {
      _ensureInitialSeed();
    }
  }

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _col = 'workers';

  /// Ensures initial worker profiles are present in Cloud Firestore.
  void _ensureInitialSeed() async {
    try {
      final snap = await _db.collection(_col).limit(1).get();
      if (snap.docs.isEmpty) {
        debugPrint(
          '[FirestoreWorkerService] Seeding initial verified workers into Cloud Firestore...',
        );
        final seedWorkers = _initialSeedWorkers();
        final batch = _db.batch();
        for (final w in seedWorkers) {
          batch.set(_db.collection(_col).doc(w.id), w.toMap());
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint('[FirestoreWorkerService] Seed check note: $e');
    }
  }

  List<WorkerModel> _initialSeedWorkers() {
    final now = DateTime.now();
    return [
      WorkerModel(
        id: 'w_sahiwal_01',
        userId: 'worker_demo_001',
        displayName: 'Muhammad Usman',
        phoneNumber: '+92 333 1112233',
        profileImageUrl: 'https://images.unsplash.com/photo-1540569014015-19a7be504e3a?w=400',
        serviceCategory: 'Plumber',
        subCategories: [
          'Tap Repair',
          'Water Tank',
          'Geyser Installation',
          'Drainage',
        ],
        city: 'Sahiwal',
        serviceAreas: ['Farid Town', 'High Street', 'Scheme No. 3'],
        experienceYears: 7,
        startingRate: 800.0,
        isAvailable: true,
        verificationStatus: WorkerVerificationStatus.approved,
        averageRating: 4.9,
        reviewCount: 34,
        completedJobsCount: 42,
        createdAt: now.subtract(const Duration(days: 60)),
        updatedAt: now,
      ),
      WorkerModel(
        id: 'w_sahiwal_02',
        userId: 'worker_demo_002',
        displayName: 'Tariq Mehmood',
        phoneNumber: '+92 345 4445566',
        profileImageUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400',
        serviceCategory: 'Electrician',
        subCategories: [
          'Wiring',
          'Switches & Outlets',
          'UPS / Inverter',
          'Fan Repair',
        ],
        city: 'Sahiwal',
        serviceAreas: ['High Street', 'Faisal Hospital Area', 'College Road'],
        experienceYears: 10,
        startingRate: 1000.0,
        isAvailable: true,
        verificationStatus: WorkerVerificationStatus.approved,
        averageRating: 4.8,
        reviewCount: 52,
        completedJobsCount: 68,
        createdAt: now.subtract(const Duration(days: 90)),
        updatedAt: now,
      ),
      WorkerModel(
        id: 'w_lahore_01',
        userId: 'worker_demo_003',
        displayName: 'Ahmad Raza',
        phoneNumber: '+92 301 5556677',
        profileImageUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400',
        serviceCategory: 'Mistri / Mason',
        subCategories: [
          'Tile Work',
          'Plastering',
          'Small Wall Repairs',
          'Roofing',
        ],
        city: 'Lahore',
        serviceAreas: ['Gulberg', 'Model Town', 'DHA Phase 5'],
        experienceYears: 12,
        startingRate: 1500.0,
        isAvailable: true,
        verificationStatus: WorkerVerificationStatus.approved,
        averageRating: 5.0,
        reviewCount: 29,
        completedJobsCount: 35,
        createdAt: now.subtract(const Duration(days: 45)),
        updatedAt: now,
      ),
      WorkerModel(
        id: 'w_carwash_01',
        userId: 'worker_demo_004',
        displayName: 'Bilal Ahmed',
        phoneNumber: '+92 322 7778899',
        profileImageUrl: 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=400',
        serviceCategory: 'Car Washer',
        subCategories: [
          'Home Wash & Polish',
          'Interior Detailing',
          'Engine Bay Clean',
        ],
        city: 'Sahiwal',
        serviceAreas: ['Farid Town', 'Civil Lines', 'Canal Colony'],
        experienceYears: 5,
        startingRate: 600.0,
        isAvailable: true,
        verificationStatus: WorkerVerificationStatus.approved,
        averageRating: 4.7,
        reviewCount: 19,
        completedJobsCount: 25,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
      ),
      WorkerModel(
        id: 'w_mechanic_01',
        userId: 'worker_demo_005',
        displayName: 'Rashid Khan',
        phoneNumber: '+92 312 8889900',
        profileImageUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
        serviceCategory: 'Mechanic',
        subCategories: [
          'Oil & Filter Change',
          'Battery Replacement',
          'Brake Check',
          'Engine Tuning',
        ],
        city: 'Sahiwal',
        serviceAreas: ['High Street', 'GT Road', 'Farid Town'],
        experienceYears: 8,
        startingRate: 1200.0,
        isAvailable: true,
        verificationStatus: WorkerVerificationStatus.approved,
        averageRating: 4.9,
        reviewCount: 41,
        completedJobsCount: 50,
        createdAt: now.subtract(const Duration(days: 75)),
        updatedAt: now,
      ),
    ];
  }

  @override
  Stream<List<WorkerModel>> get workersStream => _db
      .collection(_col)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => WorkerModel.fromMap(d.data(), id: d.id))
            .toList(),
      );

  Stream<List<WorkerModel>> approvedWorkersStream({
    String? category,
    String? city,
  }) {
    Query<Map<String, dynamic>> query = _db
        .collection(_col)
        .where('verificationStatus', isEqualTo: 'approved');
    if (category != null && category.isNotEmpty) {
      query = query.where('serviceCategory', isEqualTo: category);
    }
    if (city != null && city.isNotEmpty) {
      query = query.where('city', isEqualTo: city);
    }
    return query.snapshots().map(
      (snap) => snap.docs
          .map((d) => WorkerModel.fromMap(d.data(), id: d.id))
          .toList(),
    );
  }

  @override
  Future<WorkerModel?> getWorkerById(String workerId) async {
    try {
      final doc = await _db.collection(_col).doc(workerId).get();
      if (!doc.exists || doc.data() == null) return null;
      return WorkerModel.fromMap(doc.data()!, id: doc.id);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<WorkerModel?> getWorkerByUserId(String userId) async {
    try {
      final snap = await _db
          .collection(_col)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      return WorkerModel.fromMap(
        snap.docs.first.data(),
        id: snap.docs.first.id,
      );
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<WorkerModel>> getApprovedWorkers({
    String? category,
    String? city,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _db
          .collection(_col)
          .where('verificationStatus', isEqualTo: 'approved');
      if (category != null && category.isNotEmpty) {
        query = query.where('serviceCategory', isEqualTo: category);
      }
      if (city != null && city.isNotEmpty) {
        query = query.where('city', isEqualTo: city);
      }
      final snap = await query.get();
      return snap.docs
          .map((d) => WorkerModel.fromMap(d.data(), id: d.id))
          .toList();
    } catch (e) {
      debugPrint('[FirestoreWorkerService] getApprovedWorkers error: $e');
      return [];
    }
  }

  @override
  Future<List<WorkerModel>> getPendingApplications() async {
    try {
      final snap = await _db
          .collection(_col)
          .where('verificationStatus', isEqualTo: 'pending')
          .get();
      return snap.docs
          .map((d) => WorkerModel.fromMap(d.data(), id: d.id))
          .toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> submitVerificationDocuments({
    required String workerId,
    required String profileImageUrl,
    required String cnicFrontUrl,
    required String cnicBackUrl,
    required String policeClearanceUrl,
    String? cnicNumber,
  }) async {
    final payload = <String, dynamic>{
      'profileImageUrl': profileImageUrl,
      'cnicFrontUrl': cnicFrontUrl,
      'cnicBackUrl': cnicBackUrl,
      'policeClearanceUrl': policeClearanceUrl,
      'verificationStatus': 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (cnicNumber != null && cnicNumber.trim().isNotEmpty) {
      payload['cnicNumber'] = cnicNumber.trim();
    }
    await _db.collection(_col).doc(workerId).set(
          payload,
          SetOptions(merge: true),
        );
    final doc = await _db.collection(_col).doc(workerId).get();
    final worker = doc.data();
    if (worker != null) {
      await _notifyAdmins(
        title: 'Worker application updated',
        body: '${worker['displayName'] ?? 'A worker'} resubmitted documents.',
        workerId: workerId,
      );
    }
  }

  @override
  Future<void> setVerificationStatus({
    required String workerId,
    required WorkerVerificationStatus status,
    String? rejectionReason,
  }) async {
    final workerDoc = await _db.collection(_col).doc(workerId).get();
    final Map<String, dynamic> data = {
      'verificationStatus': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (rejectionReason != null) data['rejectionReason'] = rejectionReason;
    await _db.collection(_col).doc(workerId).update(data);
    final worker = workerDoc.data();
    final userId = worker?['userId'] as String?;
    if (userId != null && userId.isNotEmpty) {
      try {
        await FirestoreNotificationService().addNotification(
          userId: userId,
          title: status == WorkerVerificationStatus.approved
              ? 'Application approved'
              : 'Application update',
          body: status == WorkerVerificationStatus.approved
              ? 'Your worker profile is approved and is now visible to customers.'
              : status == WorkerVerificationStatus.rejected
              ? 'Your worker application was declined. Please review the feedback and update your documents.'
              : 'Your worker application status was updated.',
          type: status == WorkerVerificationStatus.approved
              ? NotificationType.applicationApproved
              : NotificationType.applicationRejected,
          requestId: workerId,
        );
      } catch (e) {
        debugPrint('[FirestoreWorkerService] Worker notification failed: $e');
      }
    }
  }

  @override
  Future<WorkerModel> registerWorker(WorkerModel worker) async {
    final ref = _db.collection(_col).doc(worker.id);
    await ref.set(worker.toMap(), SetOptions(merge: true));
    await _notifyAdmins(
      title: 'New worker application',
      body:
          '${worker.displayName} applied as ${worker.serviceCategory} in ${worker.city}.',
      workerId: worker.id,
    );
    return worker;
  }

  Future<void> _notifyAdmins({
    required String title,
    required String body,
    required String workerId,
  }) async {
    try {
      final admins = await _db
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();
      await Future.wait(
        admins.docs.map((admin) {
          return FirestoreNotificationService().addNotification(
            userId: admin.id,
            title: title,
            body: body,
            type: NotificationType.applicationReceived,
            requestId: workerId,
          );
        }),
      );
    } catch (e) {
      debugPrint('[FirestoreWorkerService] Admin notification failed: $e');
    }
  }
}
