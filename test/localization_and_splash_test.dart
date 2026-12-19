import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaamhub/app/app.dart';
import 'package:kaamhub/app/routes.dart';
import 'package:kaamhub/core/localization/app_locale_notifier.dart';
import 'package:kaamhub/core/localization/app_localizations.dart';
import 'package:kaamhub/features/splash/splash_screen.dart';

void main() {
  group('Localization and RTL tests', () {
    test('LocaleNotifier toggles between English and Urdu with correct RTL direction', () {
      final notifier = LocaleNotifier();
      notifier.setLanguage('en');
      expect(notifier.isUrdu, isFalse);
      expect(notifier.textDirection, TextDirection.ltr);

      notifier.toggleLanguage();
      expect(notifier.isUrdu, isTrue);
      expect(notifier.textDirection, TextDirection.rtl);

      notifier.setLanguage('en');
      expect(notifier.isUrdu, isFalse);
    });

    test('AppLocalizations provides translated bilingual strings', () {
      final enLoc = AppLocalizations(const Locale('en'));
      expect(enLoc.appName, 'KaamHub');
      expect(enLoc.appTagline, 'Verified Local Service Experts');
      expect(enLoc.currencyPkr, 'PKR');

      final urLoc = AppLocalizations(const Locale('ur'));
      expect(urLoc.appName, 'کام ہب');
      expect(urLoc.appTagline, 'قابل بھروسہ مقامی ہنر مند');
      expect(urLoc.currencyPkr, 'روپے');
    });
  });

  group('Splash & Language Selection tests', () {
    testWidgets(
        'SplashScreen displays brand mark, navigates to LanguageSelectionScreen and switches to Urdu RTL',
        (WidgetTester tester) async {
      LocaleNotifier().setLanguage('en');

      await tester.pumpWidget(
        const KaamHubApp(initialRoute: AppRoutes.splash),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('KaamHub'), findsOneWidget);
      expect(find.text('کام ہب'), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);
      expect(find.byType(SplashScreen), findsOneWidget);

      // Tap Get started -> opens LanguageSelectionScreen (Screen 02)
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      expect(find.text('English'), findsOneWidget);
      expect(find.text('اردو'), findsOneWidget);

      // Tap Urdu language option
      await tester.tap(find.text('اردو'));
      await tester.pump();

      expect(LocaleNotifier().isUrdu, isTrue);
      expect(find.text('جاری رکھیں'), findsOneWidget);

      // Tap Continue in Urdu to navigate to RoleSelectionScreen
      await tester.tap(find.text('جاری رکھیں'));
      await tester.pumpAndSettle();

      expect(find.text('آپ کام ہب کیسے استعمال کریں گے؟'), findsOneWidget);

      // Reset locale back to English
      LocaleNotifier().setLanguage('en');
    });
  });
}
