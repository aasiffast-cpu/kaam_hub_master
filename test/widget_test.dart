import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaamhub/app/app.dart';
import 'package:kaamhub/app/routes.dart';
import 'package:kaamhub/features/customer/worker_profile_screen.dart';
import 'package:kaamhub/features/worker/worker_document_upload_screen.dart';
import 'package:kaamhub/models/user_role.dart';
import 'package:kaamhub/models/worker_model.dart';
import 'package:kaamhub/services/auth_notifier.dart';
import 'package:kaamhub/services/mock_auth_service.dart';

void main() {
  testWidgets('KaamHub foundation test: verifies role selection & auth links', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KaamHubApp());
    await tester.pumpAndSettle();

    expect(find.text('How will you use KaamHub?'), findsOneWidget);
    expect(find.text('I need a service'), findsOneWidget);
    expect(find.text('I offer a service'), findsOneWidget);
    expect(find.text('Email Sign In'), findsOneWidget);
    expect(find.text('Admin Console'), findsOneWidget);
  });

  testWidgets('Login and Sign Up navigation test', (WidgetTester tester) async {
    await tester.pumpWidget(const KaamHubApp());
    await tester.pumpAndSettle();

    // Tap Email Sign In link
    await tester.ensureVisible(find.text('Email Sign In'));
    await tester.tap(find.text('Email Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to KaamHub'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);

    // Tap Sign Up link to switch to registration
    await tester.ensureVisible(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsWidgets);
    expect(
      find.text('Join KaamHub as a customer or service worker.'),
      findsOneWidget,
    );
  });

  testWidgets('Worker dashboard interactive test: Accept job opens active job', (
    WidgetTester tester,
  ) async {
    final mockAuth = MockAuthService();
    await mockAuth.signInWithDemoAccount(UserRole.worker);
    final authNotifier = AuthNotifier(authService: mockAuth);

    await tester.pumpWidget(
      KaamHubApp(
        authNotifier: authNotifier,
        initialRoute: AppRoutes.serviceProviderDashboard,
      ),
    );
    await tester.pumpAndSettle();

    // Verify Screen 26 Worker Home KPIs
    expect(find.text('Earned today'), findsOneWidget);
    expect(find.text('Jobs today'), findsOneWidget);

    // Switch to Jobs tab (Screen 27: New job request)
    await tester.tap(find.text('Jobs'));
    await tester.pumpAndSettle();

    expect(find.text('New job request'), findsOneWidget);
    expect(find.text('Accept job'), findsOneWidget);

    // Tap Accept job and verify transition to Screen 28 (Active job)
    await tester.ensureVisible(find.text('Accept job'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept job'));
    await tester.pumpAndSettle();

    expect(find.text('Job in progress'), findsOneWidget);
    expect(find.text('Work in progress'), findsOneWidget);
    expect(find.text('Complete job'), findsOneWidget);
  });

  testWidgets(
    'Compulsory Document Upload screen: all 4 requirements are enforced',
    (WidgetTester tester) async {
      final mockAuth = MockAuthService();
      await mockAuth.signInWithDemoAccount(UserRole.worker);
      final authNotifier = AuthNotifier(authService: mockAuth);

      await tester.pumpWidget(
        MaterialApp(
          home: WorkerDocumentUploadScreen(authNotifier: authNotifier),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Verify Screen 24 title & step subtitle
      expect(find.text('Join as a worker'), findsOneWidget);
      expect(find.text('Step 2 of 3 · Documents'), findsOneWidget);

      // 2. Verify all 4 compulsory document tiles are present
      expect(find.text('CNIC front'), findsOneWidget);
      expect(find.text('CNIC back'), findsOneWidget);
      expect(find.text('Selfie holding CNIC'), findsOneWidget);
      expect(find.text('Police / Skill cert.'), findsOneWidget);

      // 3. Attempt submitting without documents triggers validation
      final submitButton = find.text('Submit for verification');
      expect(submitButton, findsOneWidget);
      await tester.ensureVisible(submitButton);
      await tester.pumpAndSettle();
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.textContaining('upload'), findsWidgets);
    },
  );

  testWidgets(
    'Individual Worker Profile screen displays verified badges and booking CTA',
    (WidgetTester tester) async {
      final testWorker = WorkerModel(
        id: 'test_worker_1',
        userId: 'test_uid_1',
        displayName: 'Rashid Ali Ustad',
        phoneNumber: '+92 300 7654321',
        profileImageUrl: '',
        serviceCategory: 'Electrician',
        city: 'Sahiwal',
        serviceAreas: const ['Farid Town', 'Civil Lines'],
        experienceYears: 6,
        startingRate: 800,
        verificationStatus: WorkerVerificationStatus.approved,
        averageRating: 4.9,
        reviewCount: 38,
        completedJobsCount: 84,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      await tester.pumpWidget(
        MaterialApp(home: WorkerProfileScreen(initialWorker: testWorker)),
      );
      await tester.pumpAndSettle();

      // Verify worker details rendered
      expect(find.text('Rashid Ali Ustad'), findsWidgets);
      expect(find.text('Electrician · Sahiwal'), findsOneWidget);
      expect(find.text('6 yrs'), findsOneWidget);

      // Verify verified trust badges & checks
      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('Verified by KaamHub'), findsOneWidget);
      expect(find.text('CNIC checked by admin'), findsOneWidget);

      // Verify rates and sticky bottom CTAs
      expect(find.text('Visit charge Rs 800'), findsOneWidget);
      expect(find.text('Book now'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
    },
  );
}
