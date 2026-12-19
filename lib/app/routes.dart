import 'package:flutter/material.dart';

import '../features/admin/admin_categories_screen.dart';
import '../features/admin/admin_cities_screen.dart';
import '../features/admin/admin_dashboard_placeholder.dart';
import '../features/admin/admin_document_inspection_screen.dart';
import '../features/admin/admin_requests_screen.dart';
import '../features/admin/admin_sign_in_screen.dart';
import '../features/admin/admin_users_screen.dart';
import '../features/admin/admin_verification_queue_screen.dart';
import '../features/auth/admin_access_guard.dart';
import '../features/auth/email_verification_guard.dart';
import '../features/auth/email_verification_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/otp_verification_screen.dart';
import '../features/auth/phone_sign_in_screen.dart';
import '../features/auth/profile_screen.dart';
import '../features/auth/profile_setup_screen.dart';
import '../features/auth/role_selection_screen.dart';
import '../features/auth/sign_up_screen.dart';
import '../features/auth/welcome_auth_screen.dart';
import '../features/customer/all_services_screen.dart';
import '../features/customer/chat_list_screen.dart';
import '../features/customer/chat_screen.dart';
import '../features/customer/create_request_screen.dart';
import '../features/customer/customer_dashboard_screen.dart';
import '../features/customer/emergency_mode_screen.dart';
import '../features/customer/guarantee_claim_screen.dart';
import '../features/customer/request_detail_screen.dart';
import '../features/customer/review_screen.dart';
import '../features/customer/select_location_screen.dart';
import '../features/customer/worker_profile_screen.dart';
import '../features/customer/workers_list_screen.dart';
import '../features/onboarding/language_selection_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/shared/ai_chatbot_screen.dart';
import '../features/shared/help_center_screen.dart';
import '../features/shared/notifications_screen.dart';
import '../features/shared/report_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/worker/service_provider_dashboard_screen.dart';
import '../features/worker/worker_active_job_screen.dart';
import '../features/worker/worker_application_status_screen.dart';
import '../features/worker/worker_document_upload_screen.dart';
import '../features/worker/worker_job_request_screen.dart';
import '../models/service_request_model.dart';
import '../models/user_role.dart';
import '../models/worker_model.dart';
import '../services/auth_notifier.dart';

/// Centralized named route identifiers and route generator for KaamHub.
class AppRoutes {
  AppRoutes._();

  // ── Core ─────────────────────────────────────────────────────────────────
  static const String splash = '/splash';
  static const String initial = '/';
  static const String language = '/language';
  static const String onboarding = '/onboarding';
  static const String welcome = '/welcome';
  static const String roleSelection = '/role_selection';

  // ── Auth ─────────────────────────────────────────────────────────────────
  static const String login = '/login';
  static const String signUp = '/signup';
  static const String forgotPassword = '/forgot_password';
  static const String phoneSignIn = '/sign_in';
  static const String otpVerification = '/verify_otp';
  static const String verifyEmail = '/verify_email';
  static const String profileSetup = '/profile_setup';
  static const String profile = '/profile';

  // ── Customer ──────────────────────────────────────────────────────────────
  static const String customerHome = '/customer/home';
  static const String customerDashboard = '/customer/dashboard';
  static const String allServices = '/customer/all_services';
  static const String workersList = '/customer/workers_list';
  static const String createRequest = '/customer/create_request';
  static const String requestDetail = '/customer/request_detail';
  static const String emergencyMode = '/customer/emergency';
  static const String guaranteeClaim = '/customer/guarantee_claim';
  static const String chatList = '/customer/chats';
  static const String chatConversation = '/customer/chat';
  static const String reviewScreen = '/customer/review';
  static const String mapLocation = '/map_location';
  static const String workerProfile = '/worker_profile';

  // ── Worker ────────────────────────────────────────────────────────────────
  static const String workerDashboard = '/worker/dashboard';
  static const String serviceProviderDashboard = '/worker/service_provider_dashboard';
  static const String workerDocumentUpload = '/worker/upload_documents';
  static const String workerApplicationStatus = '/worker/application_status';
  static const String workerJobRequest = '/worker/job_request';
  static const String workerActiveJob = '/worker/active_job';

  // ── Shared ────────────────────────────────────────────────────────────────
  static const String notifications = '/notifications';
  static const String helpCenter = '/help_center';
  static const String reportUser = '/report_user';
  static const String aiChatbot = '/ai_chatbot';

  // ── Admin ─────────────────────────────────────────────────────────────────
  static const String adminSignIn = '/admin/sign_in';
  static const String adminDashboard = '/admin/dashboard';
  static const String adminVerifyQueue = '/admin/verify_queue';
  static const String adminDocInspect = '/admin/doc_inspect';
  static const String adminCategories = '/admin/categories';
  static const String adminCities = '/admin/cities';
  static const String adminRequests = '/admin/requests';
  static const String adminUsers = '/admin/users';

  /// Generates the requested route dynamically, applying security guards.
  static Route<dynamic> onGenerateRoute(
    RouteSettings settings,
    AuthNotifier authNotifier,
  ) {
    switch (settings.name) {
      // Splash
      case splash:
        return MaterialPageRoute(
          builder: (_) => SplashScreen(authNotifier: authNotifier),
          settings: settings,
        );

      // Language selection
      case language:
        return MaterialPageRoute(
          builder: (_) => const LanguageSelectionScreen(),
          settings: settings,
        );

      // Onboarding Walkthrough
      case onboarding:
        return MaterialPageRoute(
          builder: (_) => OnboardingScreen(authNotifier: authNotifier),
          settings: settings,
        );

      // Clean Auth Gateway (Login / Sign Up choice)
      case welcome:
        return MaterialPageRoute(
          builder: (_) => WelcomeAuthScreen(authNotifier: authNotifier),
          settings: settings,
        );

      // Initial → role selection
      case initial:
      case roleSelection:
        return MaterialPageRoute(
          builder: (_) => RoleSelectionScreen(authNotifier: authNotifier),
          settings: settings,
        );

      // Auth
      case login:
        return MaterialPageRoute(
          builder: (_) => LoginScreen(authNotifier: authNotifier),
          settings: settings,
        );

      case signUp:
        return MaterialPageRoute(
          builder: (_) => SignUpScreen(authNotifier: authNotifier),
          settings: settings,
        );

      case forgotPassword:
        return MaterialPageRoute(
          builder: (_) => ForgotPasswordScreen(authNotifier: authNotifier),
          settings: settings,
        );

      case phoneSignIn:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => PhoneSignInScreen(
            authNotifier: authNotifier,
            initialRole: args['role'] as UserRole? ?? UserRole.customer,
          ),
          settings: settings,
        );

      case otpVerification:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => OtpVerificationScreen(
            authNotifier: authNotifier,
            verificationId: args['verificationId'] as String? ?? 'demo_id',
            phoneNumber:
                args['phoneNumber'] as String? ?? '+92 300 1234567',
            name: args['name'] as String?,
            initialRole: args['role'] as UserRole? ?? UserRole.customer,
          ),
          settings: settings,
        );

      case verifyEmail:
        return MaterialPageRoute(
          builder: (_) => EmailVerificationScreen(authNotifier: authNotifier),
          settings: settings,
        );

      case profileSetup:
        return MaterialPageRoute(
          builder: (_) => ProfileSetupScreen(authNotifier: authNotifier),
          settings: settings,
        );

      case profile:
        return MaterialPageRoute(
          builder: (_) => ProfileScreen(authNotifier: authNotifier),
          settings: settings,
        );

      // Customer
      case customerHome:
      case customerDashboard:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        final tabIndex = args['tabIndex'] as int? ?? 0;
        return MaterialPageRoute(
          builder: (_) => EmailVerificationGuard(
            authNotifier: authNotifier,
            child: CustomerDashboardScreen(
              authNotifier: authNotifier,
              initialTabIndex: tabIndex,
            ),
          ),
          settings: settings,
        );

      case allServices:
        return MaterialPageRoute(
          builder: (_) => const AllServicesScreen(),
          settings: settings,
        );

      case workersList:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => WorkersListScreen(
            initialCategory: args['category'] as String?,
            initialQuery: args['query'] as String?,
          ),
          settings: settings,
        );

      case createRequest:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => CreateRequestScreen(
            authNotifier: authNotifier,
            preselectedCategory: args['category'] as String?,
            worker: args['worker'] as WorkerModel?,
          ),
          settings: settings,
        );

      case requestDetail:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => RequestDetailScreen(
            requestId: args['requestId'] as String? ?? '',
            authNotifier: authNotifier,
            isWorkerView: args['isWorkerView'] as bool? ?? false,
          ),
          settings: settings,
        );

      case emergencyMode:
        return MaterialPageRoute(
          builder: (_) => EmergencyModeScreen(authNotifier: authNotifier),
          settings: settings,
        );

      case guaranteeClaim:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => GuaranteeClaimScreen(
            requestId: args['requestId'] as String?,
            workerName: args['workerName'] as String?,
            serviceTitle: args['serviceTitle'] as String?,
            authNotifier: authNotifier,
          ),
          settings: settings,
        );

      case chatList:
        return MaterialPageRoute(
          builder: (_) => ChatListScreen(authNotifier: authNotifier),
          settings: settings,
        );

      case chatConversation:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => ChatScreen(
            conversationId: args['conversationId'] as String? ?? '',
            otherPartyName: args['otherPartyName'] as String? ?? 'Chat',
            authNotifier: authNotifier,
          ),
          settings: settings,
        );

      case reviewScreen:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => ReviewScreen(
            requestId: args['requestId'] as String? ?? '',
            workerId: args['workerId'] as String? ?? '',
            workerName: args['workerName'] as String? ?? 'Provider',
            authNotifier: authNotifier,
          ),
          settings: settings,
        );

      case mapLocation:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) =>
              SelectLocationScreen(initialCityId: args['cityId'] as String?),
          settings: settings,
        );

      case workerProfile:
        WorkerModel? worker;
        String? workerId;
        if (settings.arguments is WorkerModel) {
          worker = settings.arguments as WorkerModel;
        } else if (settings.arguments is String) {
          workerId = settings.arguments as String;
        }
        return MaterialPageRoute(
          builder: (_) => WorkerProfileScreen(
            initialWorker: worker,
            workerId: workerId,
            authNotifier: authNotifier,
          ),
          settings: settings,
        );

      // Worker
      case workerDashboard:
      case serviceProviderDashboard:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        final tabIndex = args['tabIndex'] as int? ?? 0;
        return MaterialPageRoute(
          builder: (_) => EmailVerificationGuard(
            authNotifier: authNotifier,
            child: ServiceProviderDashboardScreen(
              authNotifier: authNotifier,
              initialTabIndex: tabIndex,
            ),
          ),
          settings: settings,
        );

      case workerDocumentUpload:
        return MaterialPageRoute(
          builder: (_) => WorkerDocumentUploadScreen(
            authNotifier: authNotifier,
            existingWorker: settings.arguments is WorkerModel
                ? settings.arguments as WorkerModel
                : null,
          ),
          settings: settings,
        );

      case workerApplicationStatus:
        return MaterialPageRoute(
          builder: (_) => WorkerApplicationStatusScreen(
            worker: settings.arguments is WorkerModel
                ? settings.arguments as WorkerModel
                : null,
            authNotifier: authNotifier,
          ),
          settings: settings,
        );

      case workerJobRequest:
        return MaterialPageRoute(
          builder: (_) => WorkerJobRequestScreen(
            request: settings.arguments is ServiceRequestModel
                ? settings.arguments as ServiceRequestModel
                : null,
            authNotifier: authNotifier,
          ),
          settings: settings,
        );

      case workerActiveJob:
        return MaterialPageRoute(
          builder: (_) => WorkerActiveJobScreen(
            request: settings.arguments is ServiceRequestModel
                ? settings.arguments as ServiceRequestModel
                : null,
            authNotifier: authNotifier,
          ),
          settings: settings,
        );

      // Shared
      case notifications:
        return MaterialPageRoute(
          builder: (_) => NotificationsScreen(authNotifier: authNotifier),
          settings: settings,
        );

      case helpCenter:
        return MaterialPageRoute(
          builder: (_) => const HelpCenterScreen(),
          settings: settings,
        );

      case reportUser:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => ReportScreen(
            reportedUserId: args['reportedUserId'] as String? ?? '',
            reportedUserName: args['reportedUserName'] as String? ?? 'User',
            conversationId: args['conversationId'] as String?,
            requestId: args['requestId'] as String?,
            authNotifier: authNotifier,
          ),
          settings: settings,
        );

      case aiChatbot:
        return MaterialPageRoute(
          builder: (_) => const AIChatbotScreen(),
          settings: settings,
        );

      // Admin
      case adminSignIn:
        return MaterialPageRoute(
          builder: (_) => AdminSignInScreen(authNotifier: authNotifier),
          settings: settings,
        );

      case adminDashboard:
        return MaterialPageRoute(
          builder: (_) => AdminAccessGuard(
            authNotifier: authNotifier,
            child: AdminDashboardScreen(authNotifier: authNotifier),
          ),
          settings: settings,
        );

      case adminVerifyQueue:
        return MaterialPageRoute(
          builder: (_) => AdminAccessGuard(
            authNotifier: authNotifier,
            child: AdminVerificationQueueScreen(authNotifier: authNotifier),
          ),
          settings: settings,
        );

      case adminDocInspect:
        return MaterialPageRoute(
          builder: (_) => AdminAccessGuard(
            authNotifier: authNotifier,
            child: AdminDocumentInspectionScreen(
              worker: settings.arguments is WorkerModel
                  ? settings.arguments as WorkerModel
                  : null,
              authNotifier: authNotifier,
            ),
          ),
          settings: settings,
        );

      case adminCategories:
        return MaterialPageRoute(
          builder: (_) => AdminAccessGuard(
            authNotifier: authNotifier,
            child: const AdminCategoriesScreen(),
          ),
          settings: settings,
        );

      case adminCities:
        return MaterialPageRoute(
          builder: (_) => AdminAccessGuard(
            authNotifier: authNotifier,
            child: const AdminCitiesScreen(),
          ),
          settings: settings,
        );

      case adminRequests:
        return MaterialPageRoute(
          builder: (_) => AdminAccessGuard(
            authNotifier: authNotifier,
            child: AdminRequestsScreen(authNotifier: authNotifier),
          ),
          settings: settings,
        );

      case adminUsers:
        return MaterialPageRoute(
          builder: (_) => AdminAccessGuard(
            authNotifier: authNotifier,
            child: AdminUsersScreen(authNotifier: authNotifier),
          ),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Route Not Found')),
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}
