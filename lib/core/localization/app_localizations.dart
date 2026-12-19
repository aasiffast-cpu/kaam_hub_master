import 'package:flutter/material.dart';

import 'app_locale_notifier.dart';

/// Centralized localization dictionary for KaamHub (English and Urdu).
class AppLocalizations {
  final Locale locale;

  const AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    final notifier = LocaleNotifier();
    return AppLocalizations(notifier.locale);
  }

  bool get isUrdu => locale.languageCode == 'ur';

  // ── Branding & Taglines ──────────────────────────────────────────────────
  String get appName => isUrdu ? 'کام ہب' : 'KaamHub';
  String get appTagline =>
      isUrdu ? 'قابل بھروسہ مقامی ہنر مند' : 'Verified Local Service Experts';
  String get appSubtitle => isUrdu
      ? 'تصدیق شدہ مقامی خدمات، آپ کے دروازے پر'
      : 'Verified local services, right at your door';
  String get getStarted => isUrdu ? 'شروع کریں' : 'Get started';
  String get corridorCities => isUrdu
      ? 'ساہیوال · لاہور · اوکاڑہ · ملتان · فیصل آباد'
      : 'Sahiwal · Lahore · Okara · Multan · Faisalabad';

  // ── Language Selection ───────────────────────────────────────────────────
  String get selectLanguage => isUrdu ? 'زبان منتخب کریں' : 'Select Language';
  String get chooseYourLanguage =>
      isUrdu ? 'اپنی زبان منتخب کریں' : 'Choose your language';
  String get languageSubtitle => isUrdu
      ? 'پوری ایپ انگریزی اور اردو (دائیں سے بائیں) میں بدل جاتی ہے۔'
      : 'The whole app switches between English and Urdu, including right-to-left layout.';
  String get languageNote => isUrdu
      ? 'آپ پروفائل سے کسی بھی وقت زبان تبدیل کر سکتے ہیں۔'
      : 'You can change language any time from Profile.';
  String get english => 'English';
  String get urdu => 'اردو';

  // ── User Roles ───────────────────────────────────────────────────────────
  String get roleCustomer => isUrdu ? 'گاہک' : 'Customer';
  String get roleWorker => isUrdu ? 'ورکر / ہنرمند' : 'Worker';
  String get roleAdmin => isUrdu ? 'انتظامیہ' : 'Administrator';
  String get howWillYouUse =>
      isUrdu ? 'آپ کام ہب کیسے استعمال کریں گے؟' : 'How will you use KaamHub?';
  String get needAService =>
      isUrdu ? 'مجھے سروس چاہیے' : 'I need a service';
  String get offerAService =>
      isUrdu ? 'میں سروس دیتا ہوں' : 'I offer a service';

  String get customerRoleDescription => isUrdu
      ? 'گھریلو سروسز تلاش کریں، ریٹس کا موازنہ کریں اور ماہرین بک کریں۔'
      : 'Find, compare, and book verified local service workers.';
  String get workerRoleDescription => isUrdu
      ? 'نئے کام کی درخواستیں وصول کریں اور اپنا روزگار بڑھائیں۔'
      : 'Receive job requests, manage bookings, and grow your work.';
  String get adminRoleDescription => isUrdu
      ? 'درخواستوں کی جانچ، تصدیق اور بکنگز کی نگرانی کریں۔'
      : 'Manage applications, inspect worker verifications, and supervise bookings.';

  // ── Portals & Navigation ─────────────────────────────────────────────────
  String get customerDashboard =>
      isUrdu ? 'گاہک ڈیش بورڈ' : 'Customer Dashboard';
  String get workerDashboard =>
      isUrdu ? 'سروس پرووائیڈر ڈیش بورڈ' : 'Service Provider Dashboard';
  String get adminDashboard => isUrdu ? 'ایڈمن ڈیش بورڈ' : 'Admin Dashboard';

  // ── Home & Discovery ─────────────────────────────────────────────────────
  String get greeting => isUrdu ? 'السلام علیکم' : 'Assalam o Alaikum';
  String get searchHint => isUrdu
      ? 'الیکٹریشن، پلمبر تلاش کریں'
      : 'Search electrician, plumber…';
  String get emergency247 => isUrdu ? '24/7 ایمرجنسی' : '24/7 Emergency';
  String get needUrgentHelp =>
      isUrdu ? 'فوری مدد چاہیے؟' : 'Need urgent help?';
  String get emergencyEta => isUrdu
      ? 'تقریباً 30 منٹ میں تصدیق شدہ ماہر'
      : 'A verified worker in about 30 minutes';
  String get requestAction => isUrdu ? 'درخواست' : 'Request';
  String get services => isUrdu ? 'سروسز' : 'Services';
  String get allServices => isUrdu ? 'تمام سروسز' : 'All services';
  String get seeAll => isUrdu ? 'سب دیکھیں' : 'See all';
  String get topRatedNearYou =>
      isUrdu ? 'آپ کے قریب بہترین' : 'Top rated near you';
  String get guaranteeTitle =>
      isUrdu ? '7 دن کی سروس گارنٹی' : '7-day service guarantee';
  String get guaranteeSubtitle => isUrdu
      ? 'مطمئن نہیں؟ ہم مفت دوبارہ ماہر بھیجتے ہیں۔'
      : 'Not happy? We send a worker back, free.';

  // ── Bottom Nav Tabs ──────────────────────────────────────────────────────
  String get navHome => isUrdu ? 'ہوم' : 'Home';
  String get navMap => isUrdu ? 'نقشہ' : 'Map';
  String get navBookings => isUrdu ? 'بکنگز' : 'Bookings';
  String get navChat => isUrdu ? 'چیٹ' : 'Chat';
  String get navProfile => isUrdu ? 'پروفائل' : 'Profile';
  String get navJobs => isUrdu ? 'کام' : 'Jobs';
  String get navEarnings => isUrdu ? 'کمائی' : 'Earnings';

  // ── Auth & Common Actions ────────────────────────────────────────────────
  String get logIn => isUrdu ? 'لاگ اِن' : 'Log In';
  String get signUp => isUrdu ? 'سائن اپ' : 'Sign Up';
  String get signOut => isUrdu ? 'لاگ آؤٹ' : 'Log out';
  String get continueText => isUrdu ? 'جاری رکھیں' : 'Continue';
  String get cancel => isUrdu ? 'منسوخ' : 'Cancel';
  String get tryAgain => isUrdu ? 'دوبارہ کوشش کریں' : 'Try Again';
  String get save => isUrdu ? 'محفوظ کریں' : 'Save';
  String get search =>
      isUrdu ? 'سروس یا ہنرمند تلاش کریں...' : 'Search services or workers...';
  String get myBookings => isUrdu ? 'میری بکنگز' : 'My bookings';
  String get chats => isUrdu ? 'چیٹس' : 'Chats';
  String get profile => isUrdu ? 'پروفائل' : 'Profile';
  String get notifications => isUrdu ? 'اطلاعات' : 'Notifications';

  // ── Currency & Location ──────────────────────────────────────────────────
  String get currencyPkr => isUrdu ? 'روپے' : 'PKR';
  String get selectCity => isUrdu ? 'شہر منتخب کریں' : 'Select City';
  String get verified => isUrdu ? 'تصدیق شدہ' : 'Verified';

  // ── Service Categories ───────────────────────────────────────────────────
  String get catPlumber => isUrdu ? 'پلمبر' : 'Plumber';
  String get catElectrician => isUrdu ? 'الیکٹریشن' : 'Electrician';
  String get catAcRepair => isUrdu ? 'اے سی مرمت' : 'AC repair';
  String get catCarpenter => isUrdu ? 'کارپینٹر' : 'Carpenter';
  String get catPainter => isUrdu ? 'پینٹر' : 'Painter';
  String get catCleaning => isUrdu ? 'صفائی' : 'Cleaning';
  String get catMistri => isUrdu ? 'راج مستری' : 'Mason';
  String get catAppliances => isUrdu ? 'ایپلائنسز' : 'Appliances';
  String get catCarWasher => isUrdu ? 'کار واشر' : 'Car Washer';
  String get catMechanic => isUrdu ? 'مکینک' : 'Mechanic';
}
