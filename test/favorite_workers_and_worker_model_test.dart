import 'package:flutter_test/flutter_test.dart';
import 'package:kaamhub/models/worker_model.dart';
import 'package:kaamhub/services/favorite_workers_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WorkerModel cnicNumber', () {
    test('serializes and deserializes cnicNumber safely', () {
      final now = DateTime(2026, 12, 25);
      final worker = WorkerModel(
        id: 'w_1',
        userId: 'u_1',
        displayName: 'Imran Ali',
        phoneNumber: '+92 300 1234567',
        profileImageUrl: 'https://example.com/p.jpg',
        serviceCategory: 'Electrician',
        city: 'Sahiwal',
        experienceYears: 5,
        startingRate: 500,
        cnicNumber: '35201-7654321-1',
        createdAt: now,
        updatedAt: now,
      );

      final map = worker.toMap();
      expect(map['cnicNumber'], '35201-7654321-1');

      final restored = WorkerModel.fromMap(map, id: 'w_1');
      expect(restored.cnicNumber, '35201-7654321-1');
    });

    test('handles legacy worker docs without cnicNumber', () {
      final restored = WorkerModel.fromMap(
        {
          'userId': 'u_2',
          'displayName': 'Bilal',
          'serviceCategory': 'Plumber',
          'city': 'Lahore',
        },
        id: 'w_2',
      );
      expect(restored.cnicNumber, isNull);
    });
  });

  group('FavoriteWorkersService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('toggles and persists favorite worker ids', () async {
      final service = FavoriteWorkersService();
      await service.ensureLoaded();

      final added = await service.toggleFavorite('w_fav_1');
      expect(added, isTrue);
      expect(service.isFavorite('w_fav_1'), isTrue);

      final removed = await service.toggleFavorite('w_fav_1');
      expect(removed, isFalse);
      expect(service.isFavorite('w_fav_1'), isFalse);
    });
  });
}
