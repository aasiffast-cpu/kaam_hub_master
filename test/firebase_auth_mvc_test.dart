import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kaamhub/app/app.dart';
import 'package:kaamhub/app/routes.dart';
import 'package:kaamhub/controllers/auth_controller.dart';
import 'package:kaamhub/models/user_role.dart';
import 'package:kaamhub/services/auth_notifier.dart';
import 'package:kaamhub/services/firebase_email_auth_service.dart';
import 'package:kaamhub/services/local_session_service.dart';
import 'package:kaamhub/services/mock_auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
  });

  group('Assignment 03 - MVC/GetX AuthController & Local Persistence Tests', () {
    test('Registration validates inputs, creates account, and persists session locally', () async {
      final service = FirebaseEmailAuthService();
      final notifier = AuthNotifier(authService: service);
      final controller = AuthController(
        authService: service,
        authNotifier: notifier,
      );
      controller.onInit();

      // Mismatched confirm password fails validation
      final badUser = await controller.register(
        fullName: 'Muhammad Ali',
        email: 'ali@comsats.edu.pk',
        password: 'password123',
        confirmPassword: 'differentPassword',
      );
      expect(badUser, isNull);
      expect(controller.errorMessage.value, contains('do not match'));

      // Valid registration succeeds and persists session in SharedPreferences
      final user = await controller.register(
        fullName: 'Muhammad Ali',
        email: 'ali@comsats.edu.pk',
        password: 'password123',
        confirmPassword: 'password123',
      );
      expect(user, isNotNull);
      expect(user!.name, 'Muhammad Ali');
      expect(user.email, 'ali@comsats.edu.pk');
      expect(controller.isAuthenticated, isTrue);

      final session = LocalSessionService();
      expect(await session.isLoggedIn(), isTrue);
      expect(await session.getSavedToken(), isNotNull);
      final cached = await session.getSavedUser();
      expect(cached?.email, 'ali@comsats.edu.pk');

      // Logout clears session completely
      await controller.logout();
      expect(controller.isAuthenticated, isFalse);
      expect(await session.isLoggedIn(), isFalse);
      expect(await session.getSavedToken(), isNull);
      expect(await session.getSavedUser(), isNull);

      // Login restores session & offline profile
      final loggedIn = await controller.login(
        email: 'ali@comsats.edu.pk',
        password: 'password123',
      );
      expect(loggedIn, isNotNull);
      expect(await session.isLoggedIn(), isTrue);

      // Simulate fresh app restart restoring persisted offline session
      final restored = await controller.restoreSession();
      expect(restored?.email, 'ali@comsats.edu.pk');

      // Email verification check updates verified state
      final verified = await controller.checkEmailVerification();
      expect(verified, isTrue);
      expect(controller.isEmailVerified, isTrue);

      // Forgot password succeeds for registered email
      final resetOk = await controller.forgotPassword('ali@comsats.edu.pk');
      expect(resetOk, isTrue);
    });

    testWidgets('Login screen navigates to Forgot Password and Dashboard on login', (
      WidgetTester tester,
    ) async {
      final mockAuth = MockAuthService();
      await mockAuth.registerWithEmail(
        fullName: 'Rashid Ali',
        email: 'rashid@comsats.edu.pk',
        password: 'secret123',
        initialRole: UserRole.worker,
      );
      await mockAuth.signOut();

      final authNotifier = AuthNotifier(authService: mockAuth);

      await tester.pumpWidget(
        KaamHubApp(
          authNotifier: authNotifier,
          initialRoute: AppRoutes.login,
        ),
      );
      await tester.pumpAndSettle();

      // Forgot Password navigation works
      expect(find.text('Forgot Password?'), findsOneWidget);
      await tester.ensureVisible(find.text('Forgot Password?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forgot Password?'));
      await tester.pumpAndSettle();
      expect(find.text('Forgot Your Password?'), findsOneWidget);
      expect(find.text('Send Password Reset Link'), findsOneWidget);

      await tester.ensureVisible(find.text('Back to Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to Login'));
      await tester.pumpAndSettle();

      // Enter registered Email & Password and log in
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'rashid@comsats.edu.pk',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret123',
      );
      await tester.ensureVisible(find.text('Log In'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      // Redirected to Worker Dashboard
      expect(authNotifier.isAuthenticated, isTrue);
      expect(find.text('Active Jobs'), findsOneWidget);
    });

    testWidgets('SignUp screen validates Full Name, Email, Password, Confirm Password', (
      WidgetTester tester,
    ) async {
      final mockAuth = MockAuthService();
      final authNotifier = AuthNotifier(authService: mockAuth);

      await tester.pumpWidget(
        KaamHubApp(
          authNotifier: authNotifier,
          initialRoute: AppRoutes.signUp,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);

      // Submit empty form triggers field validators
      await tester.ensureVisible(find.text('Create Account & Verify Email'));
      await tester.tap(find.text('Create Account & Verify Email'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your full name'), findsOneWidget);
      expect(find.text('Please enter your email address'), findsOneWidget);
    });
  });
}
