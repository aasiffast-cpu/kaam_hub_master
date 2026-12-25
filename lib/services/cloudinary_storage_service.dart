import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/constants/cloudinary_config.dart';

/// Uploads photos, videos, and verification documents to Cloudinary using an
/// unsigned upload preset (safe for Flutter Web & Mobile client apps).
class CloudinaryStorageService {
  static final CloudinaryStorageService _instance =
      CloudinaryStorageService._internal();
  factory CloudinaryStorageService() => _instance;
  CloudinaryStorageService._internal();

  bool get isConfigured => CloudinaryConfig.isConfigured;

  /// Uploads a Data URI (`data:image/jpeg;base64,...`) to Cloudinary and
  /// returns its HTTPS `secure_url`, or `null` if unconfigured or upload fails.
  Future<String?> uploadDataUrl({
    required String dataUrl,
    required String folder,
    String? publicId,
    bool isVideo = false,
  }) async {
    if (!isConfigured) {
      debugPrint(
        '[CloudinaryStorage] Skipped: CLOUDINARY_CLOUD_NAME / CLOUDINARY_UPLOAD_PRESET not configured.',
      );
      return null;
    }

    if (!dataUrl.startsWith('data:')) {
      return null;
    }

    try {
      final headerEnd = dataUrl.indexOf(',');
      if (headerEnd == -1) return null;

      final header = dataUrl.substring(5, headerEnd); // e.g. image/jpeg;base64
      final mimeType = header.split(';').first.trim().isNotEmpty
          ? header.split(';').first.trim()
          : (isVideo ? 'video/mp4' : 'image/jpeg');
      final base64String = dataUrl.substring(headerEnd + 1);
      final bytes = base64Decode(base64String);

      final extension = _extensionFromMime(mimeType, isVideo: isVideo);
      final resourceType = _resourceTypeFromMime(mimeType, isVideo: isVideo);
      final fileName =
          '${publicId ?? 'file_${DateTime.now().millisecondsSinceEpoch}'}.$extension';

      return await uploadBytes(
        bytes: bytes,
        fileName: fileName,
        folder: folder,
        publicId: publicId,
        resourceType: resourceType,
      );
    } catch (e) {
      debugPrint('[CloudinaryStorage] Data URI upload error: $e');
      return null;
    }
  }

  /// Uploads raw [bytes] to Cloudinary using a multipart unsigned request.
  Future<String?> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String folder,
    String? publicId,
    String resourceType = 'auto',
  }) async {
    if (!isConfigured) return null;

    try {
      final uri = CloudinaryConfig.uploadUri(resourceType: resourceType);
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = CloudinaryConfig.uploadPreset.trim()
        ..fields['folder'] = folder;

      if (publicId != null && publicId.trim().isNotEmpty) {
        request.fields['public_id'] = publicId.trim();
      }

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: fileName,
        ),
      );

      final streamed = await request.send().timeout(
            const Duration(seconds: 30),
          );
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final secureUrl = decoded['secure_url'] as String?;
        debugPrint('[CloudinaryStorage] Uploaded to: $secureUrl');
        return secureUrl;
      }

      debugPrint(
        '[CloudinaryStorage] Upload failed (${response.statusCode}): ${response.body}',
      );
      return null;
    } catch (e) {
      debugPrint('[CloudinaryStorage] Multipart upload error: $e');
      return null;
    }
  }

  String _resourceTypeFromMime(String mimeType, {required bool isVideo}) {
    final lower = mimeType.toLowerCase();
    if (isVideo || lower.startsWith('video/')) return 'video';
    if (lower.startsWith('image/')) return 'image';
    if (lower == 'application/pdf') return 'raw';
    return 'auto';
  }

  String _extensionFromMime(String mimeType, {required bool isVideo}) {
    final lower = mimeType.toLowerCase();
    if (lower.contains('png')) return 'png';
    if (lower.contains('webp')) return 'webp';
    if (lower.contains('pdf')) return 'pdf';
    if (isVideo || lower.contains('mp4')) return 'mp4';
    if (lower.contains('mov') || lower.contains('quicktime')) return 'mov';
    return 'jpg';
  }
}
