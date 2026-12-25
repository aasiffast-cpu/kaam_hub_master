import 'package:flutter_test/flutter_test.dart';
import 'package:kaamhub/core/constants/cloudinary_config.dart';
import 'package:kaamhub/services/cloud_media_storage_service.dart';

void main() {
  group('CloudinaryConfig', () {
    test('isConfigured is true with default project cloud name and preset', () {
      expect(CloudinaryConfig.isConfigured, isTrue);
      expect(CloudinaryConfig.cloudName, 'csl3fcnb');
      expect(CloudinaryConfig.uploadPreset, 'kaam_hub_master');
    });

    test('uploadUri builds expected Cloudinary endpoint', () {
      final uri = CloudinaryConfig.uploadUri(resourceType: 'image');
      expect(uri.host, 'api.cloudinary.com');
      expect(uri.path, '/v1_1/csl3fcnb/image/upload');
    });
  });

  group('MediaUploadResult', () {
    test('isRedundant is true only when both cloud URLs are present', () {
      const both = MediaUploadResult(
        primaryUrl: 'https://res.cloudinary.com/demo/image/upload/a.jpg',
        cloudinaryUrl: 'https://res.cloudinary.com/demo/image/upload/a.jpg',
        firebaseStorageUrl: 'https://firebasestorage.googleapis.com/v0/b/x/o/a.jpg',
        usedFallback: false,
      );
      expect(both.isRedundant, isTrue);

      const onlyCloudinary = MediaUploadResult(
        primaryUrl: 'https://res.cloudinary.com/demo/image/upload/a.jpg',
        cloudinaryUrl: 'https://res.cloudinary.com/demo/image/upload/a.jpg',
        usedFallback: false,
      );
      expect(onlyCloudinary.isRedundant, isFalse);

      const fallback = MediaUploadResult(
        primaryUrl: 'data:image/jpeg;base64,AAAA',
        usedFallback: true,
      );
      expect(fallback.isRedundant, isFalse);
    });

    test('toBackupMap includes both URLs and redundancy flag', () {
      const result = MediaUploadResult(
        primaryUrl: 'https://res.cloudinary.com/demo/image/upload/doc.jpg',
        cloudinaryUrl: 'https://res.cloudinary.com/demo/image/upload/doc.jpg',
        firebaseStorageUrl: 'https://firebasestorage.googleapis.com/v0/b/x/o/doc.jpg',
        usedFallback: false,
      );
      final map = result.toBackupMap(
        path: 'workers/w1/cnic_front',
        category: 'worker_document',
        ownerId: 'w1',
      );
      expect(map['isRedundant'], isTrue);
      expect(map['cloudinaryUrl'], result.cloudinaryUrl);
      expect(map['firebaseStorageUrl'], result.firebaseStorageUrl);
      expect(map['category'], 'worker_document');
    });
  });

  group('CloudMediaStorageService', () {
    test('returns remote https URL directly without re-uploading', () async {
      const sampleUrl = 'https://images.unsplash.com/photo-1540569014015-19a7be504e3a';
      final result = await CloudMediaStorageService().uploadMediaRedundant(
        path: 'workers/w1/profile',
        dataUrlOrPath: sampleUrl,
        category: 'worker_document',
        ownerId: 'w1',
      );
      expect(result.primaryUrl, sampleUrl);
      expect(result.usedFallback, isFalse);
    });

    test('falls back to original Data URI when neither cloud is available', () async {
      const dataUrl = 'data:image/jpeg;base64,/9j/4AAQ';
      final result = await CloudMediaStorageService().uploadMediaRedundant(
        path: 'workers/w1/cnic_front',
        dataUrlOrPath: dataUrl,
        category: 'worker_document',
        ownerId: 'w1',
      );
      expect(result.primaryUrl, dataUrl);
      expect(result.usedFallback, isTrue);
      expect(result.isRedundant, isFalse);
    });
  });
}
