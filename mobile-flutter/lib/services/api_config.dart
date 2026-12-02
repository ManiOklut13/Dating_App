import '../config/env_config.dart';

class ApiConfig {
  /// Resolves the appropriate base URL for the current runtime environment
  /// (`http://10.0.2.2:8080` on Android emulator, `http://localhost:8080` elsewhere).
  static String get baseUrl => EnvConfig().apiBaseUrl;

  /// Resolves the Go Real-Time WebSocket URL (`ws://10.0.2.2:8081` on Android emulator).
  static String get wsBaseUrl => EnvConfig().wsBaseUrl;

  // Health
  static const String health = '/v1/health';
  static const String dbCheck = '/v1/health/db-check';
  static const String redisCheck = '/v1/health/redis-check';

  // Auth endpoints
  static const String signIn = '/v1/auth/signin';
  static const String signUp = '/v1/auth/signup';
  static const String refresh = '/v1/auth/refresh';
  static const String sendOtp = '/v1/auth/otp/send';
  static const String verifyOtp = '/v1/auth/otp/verify';
  static const String googleAuth = '/v1/auth/google';
  static const String appleAuth = '/v1/auth/apple';
  static const String forgotPassword = '/v1/auth/forgot-password';
  static const String resetPassword = '/v1/auth/reset-password';
  static const String currentUser = '/v1/auth/me';

  // Onboarding endpoints
  static const String onboardingWizard = '/v1/onboarding/wizard';
  static const String onboardingStatus = '/v1/onboarding/status';
  static const String onboardingDemographics = '/v1/onboarding/demographics';
  static const String onboardingProfile = '/v1/onboarding/profile';

  // Profile & Users endpoints
  static const String profileMe = '/v1/profile/me';
  static const String profilePhotos = '/v1/profile/photos';
  static const String verifyBiometrics = '/v1/profile/verify-biometrics';
  static const String users = '/v1/users';

  // Discovery & Home endpoints
  static const String discoveryDeck = '/v1/discovery/deck';
  static const String discoveryMap = '/v1/discovery/map';
  static const String swipes = '/v1/swipes';
  static const String swipesRevert = '/v1/swipes/revert';
  static const String homeFeed = '/v1/home/feed';
  static const String spinWheel = '/v1/home/spin-wheel';

  // Matches & Chat endpoints
  static const String matches = '/v1/matches';
  static const String likesYou = '/v1/connect/likes-you';
  static const String conversations = '/v1/conversations';
  static const String messages = '/v1/messages';
  static const String icebreakers = '/v1/icebreakers';
  static const String incomingRequests = '/v1/chats/requests/incoming';
  static const String outgoingRequests = '/v1/chats/requests/outgoing';

  // Dates & Meetup endpoints
  static const String datesPlan = '/v1/dates/plan';
  static const String dates = '/v1/dates';
  static const String meetupSchedule = '/v1/meetup/schedule';
  static const String meetup = '/v1/meetup';

  // Calls endpoints
  static const String callsToken = '/v1/calls/token';
  static const String callsRandomMatch = '/v1/calls/random/match';
  static const String calls = '/v1/calls';

  // Wallet & Worker endpoints
  static const String wallet = '/v1/wallet';
  static const String walletPurchase = '/v1/wallet/purchase';
  static const String walletPayout = '/v1/wallet/payout';
  static const String workerVisionScan = '/v1/worker/vision-scan';
}
