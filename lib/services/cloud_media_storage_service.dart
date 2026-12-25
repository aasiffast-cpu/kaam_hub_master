import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/cloudinary_config.dart';
import 'cloudinary_storage_service.dart';

/// Result of a dual-cloud redundant upload (Cloudinary + Firebase Storage).
class MediaUploadResult {
  /// Best URL to store on the primary record (prefers Cloudinary, then Firebase Storage, then fallback).
  final String primaryUrl;

  /// HTTPS URL returned by Cloudinary, if that upload succeeded.
  final String? cloudinaryUrl;

  /// HTTPS URL returned by Firebase Storage, if that upload succeeded.
  final String? firebaseStorageUrl;

  /// True if neither cloud store succeeded and the original input was kept as fallback.
  final bool usedFallback;

  const MediaUploadResult({
    required this.primaryUrl,
    this.cloudinaryUrl,
    this.firebaseStorageUrl,
    required this.usedFallback,
  });

  /// True when both Cloudinary AND Firebase Storage stored a verified copy.
  bool get isRedundant =>
      cloudinaryUrl != null && firebaseStorageUrl != null;

  Map<String, dynamic> toBackupMap({
    required String path,
    required String category,
    String? ownerId,
  }) =>
      {
        'path': path,
        'category': category,
        'ownerId': ownerId,
        'primaryUrl': primaryUrl,
        'cloudinaryUrl': cloudinaryUrl,
        'firebaseStorageUrl': firebaseStorageUrl,
        'isRedundant': isRedundant,
        'usedFallback': usedFallback,
      };
}

/// Service managing **dual-cloud redundant storage** for Worker Documents
/// (CNIC front/back, selfie, police/skill certificate), Profile Photos,
/// Job Request attachments, Guarantee Claim proof, and Chat Media.
///
/// Every Data URI upload is sent in parallel to:
/// 1. **Cloudinary** (via unsigned upload preset)
/// 2. **Firebase Cloud Storage** (`kaam-hub-master.firebasestorage.app`)
///
/// If both succeed, both HTTPS URLs are logged to Firestore `media_backups`.
/// If only one succeeds, that cloud URL is returned seamlessly.
/// If both fail or are unconfigured, the original Data URI is returned as fallback.
class CloudMediaStorageService {
  static final CloudMediaStorageService _instance =
      CloudMediaStorageService._internal();
  factory CloudMediaStorageService() => _instance;
  CloudMediaStorageService._internal();

  final CloudinaryStorageService _cloudinary = CloudinaryStorageService();

  bool get _isFirebaseActive => Firebase.apps.isNotEmpty;
  FirebaseStorage get _storage => FirebaseStorage.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Uploads a Data URI to both Cloudinary and Firebase Storage in parallel.
  /// If [dataUrlOrPath] is already an `http(s)://` URL or empty, returns it as-is.
  Future<MediaUploadResult> uploadMediaRedundant({
    required String path,
    required String dataUrlOrPath,
    required String category,
    String? ownerId,
    bool isVideo = false,
  }) async {
    final trimmed = dataUrlOrPath.trim();
    if (trimmed.isEmpty ||
        trimmed.startsWith('http://') ||
        trimmed.startsWith('https://')) {
      return MediaUploadResult(
        primaryUrl: trimmed,
        usedFallback: false,
      );
    }

    final folder = _folderFromPath(path);
    final publicId = _fileStemFromPath(path);

    final results = await Future.wait<String?>([
      _cloudinary.uploadDataUrl(
        dataUrl: trimmed,
        folder: '${CloudinaryConfig.baseFolder}/$folder',
        publicId: publicId,
        isVideo: isVideo,
      ),
      _uploadToFirebaseStorage(
        path: path,
        dataUrl: trimmed,
        isVideo: isVideo,
      ),
    ]);

    final cloudinaryUrl = results[0];
    final firebaseUrl = results[1];
    final primaryUrl = cloudinaryUrl ?? firebaseUrl ?? trimmed;
    final usedFallback = cloudinaryUrl == null && firebaseUrl == null;

    final result = MediaUploadResult(
      primaryUrl: primaryUrl,
      cloudinaryUrl: cloudinaryUrl,
      firebaseStorageUrl: firebaseUrl,
      usedFallback: usedFallback,
    );

    if (!usedFallback && _isFirebaseActive) {
      await _recordBackupMetadata(
        result: result,
        path: path,
        category: category,
        ownerId: ownerId,
      );
    }

    return result;
  }

  /// Backward-compatible wrapper returning only the primary URL.
  Future<String> uploadMedia({
    required String path,
    required String dataUrlOrPath,
    bool isVideo = false,
  }) async {
    final result = await uploadMediaRedundant(
      path: path,
      dataUrlOrPath: dataUrlOrPath,
      category: 'general',
      isVideo: isVideo,
    );
    return result.primaryUrl;
  }

  /// Uploads worker verification documents (`workers/{workerId}/{docType}`).
  Future<String> uploadWorkerDocument({
    required String workerId,
    required String docType,
    required String dataUrl,
  }) async {
    final storagePath =
        'workers/$workerId/${docType}_${DateTime.now().millisecondsSinceEpoch}';
    final result = await uploadMediaRedundant(
      path: storagePath,
      dataUrlOrPath: dataUrl,
      category: 'worker_document',
      ownerId: workerId,
    );
    return result.primaryUrl;
  }

  /// Uploads a user profile photo (`profiles/{userId}/avatar`).
  Future<String> uploadProfilePhoto({
    required String userId,
    required String dataUrl,
  }) async {
    final storagePath =
        'profiles/$userId/avatar_${DateTime.now().millisecondsSinceEpoch}';
    final result = await uploadMediaRedundant(
      path: storagePath,
      dataUrlOrPath: dataUrl,
      category: 'profile_photo',
      ownerId: userId,
    );
    return result.primaryUrl;
  }

  /// Uploads job request photo/video (`requests/{customerId}/media`).
  Future<String> uploadRequestMedia({
    required String customerId,
    required String mediaDataUrl,
    bool isVideo = false,
  }) async {
    final tag = isVideo ? 'video' : 'photo';
    final storagePath =
        'requests/$customerId/${tag}_${DateTime.now().millisecondsSinceEpoch}';
    final result = await uploadMediaRedundant(
      path: storagePath,
      dataUrlOrPath: mediaDataUrl,
      category: 'request_media',
      ownerId: customerId,
      isVideo: isVideo,
    );
    return result.primaryUrl;
  }

  /// Uploads guarantee claim proof (`claims/{requestId}/proof`).
  Future<String> uploadClaimProof({
    required String requestId,
    required String actorId,
    required String mediaDataUrl,
    bool isVideo = false,
  }) async {
    final storagePath =
        'claims/$requestId/proof_${DateTime.now().millisecondsSinceEpoch}';
    final result = await uploadMediaRedundant(
      path: storagePath,
      dataUrlOrPath: mediaDataUrl,
      category: 'claim_proof',
      ownerId: actorId,
      isVideo: isVideo,
    );
    return result.primaryUrl;
  }

  /// Uploads chat photo or video (`chats/{conversationId}/{messageId}`).
  Future<String> uploadChatMedia({
    required String conversationId,
    required String messageId,
    required String mediaDataUrl,
    String? senderId,
    bool isVideo = false,
  }) async {
    final storagePath =
        'chats/$conversationId/${messageId}_${DateTime.now().millisecondsSinceEpoch}';
    final result = await uploadMediaRedundant(
      path: storagePath,
      dataUrlOrPath: mediaDataUrl,
      category: 'chat_media',
      ownerId: senderId,
      isVideo: isVideo,
    );
    return result.primaryUrl;
  }

  Future<String?> _uploadToFirebaseStorage({
    required String path,
    required String dataUrl,
    required bool isVideo,
  }) async {
    if (!_isFirebaseActive || !dataUrl.startsWith('data:')) {
      return null;
    }

    try {
      final headerEnd = dataUrl.indexOf(',');
      if (headerEnd == -1) return null;

      final header = dataUrl.substring(5, headerEnd);
      final detectedMime = header.split(';').first.trim();
      final contentType = detectedMime.isNotEmpty
          ? detectedMime
          : (isVideo ? 'video/mp4' : 'image/jpeg');
      final bytes = base64Decode(dataUrl.substring(headerEnd + 1));

      final ref = _storage.ref().child(path);
      final metadata = SettableMetadata(contentType: contentType);
      final uploadTask = await ref.putData(bytes, metadata).timeout(
            const Duration(seconds: 30),
          );
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      debugPrint('[CloudMediaStorage] Firebase Storage uploaded: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      debugPrint('[CloudMediaStorage] Firebase Storage upload note: $e');
      return null;
    }
  }

  Future<void> _recordBackupMetadata({
    required MediaUploadResult result,
    required String path,
    required String category,
    String? ownerId,
  }) async {
    try {
      final docId = path.replaceAll('/', '_');
      await _firestore.collection('media_backups').doc(docId).set({
        ...result.toBackupMap(
          path: path,
          category: category,
          ownerId: ownerId,
        ),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Non-fatal: primary upload already succeeded.
      debugPrint('[CloudMediaStorage] Backup log note: $e');
    }
  }

  String _folderFromPath(String path) {
    final idx = path.lastIndexOf('/');
    return idx == -1 ? 'general' : path.substring(0, idx);
  }

  String _fileStemFromPath(String path) {
    final idx = path.lastIndexOf('/');
    return idx == -1 ? path : path.substring(idx + 1);
  }
}
