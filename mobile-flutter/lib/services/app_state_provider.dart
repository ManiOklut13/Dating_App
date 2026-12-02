import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/profiles_data.dart';
import '../features/plan_date/models/plan_date_model.dart';
import '../models/discovery_connect_models.dart';
import 'api_client.dart';

enum AuthScreen { splash, signin, onboarding }

class AppState {
  final bool isAuthenticated;
  final AuthScreen authScreen;
  final int rubyBalance;
  final int streakDays;
  final String activeSubPage;
  final bool showRubyBoostToast;
  final ScheduledDateModel? scheduledDate;
  final PlanDate? plannedDate;

  bool get hasDatePlan => scheduledDate != null || plannedDate != null;

  const AppState({
    this.isAuthenticated = false,
    this.authScreen = AuthScreen.splash,
    this.rubyBalance = 290,
    this.streakDays = 4,
    this.activeSubPage = 'discovery',
    this.showRubyBoostToast = false,
    this.scheduledDate,
    this.plannedDate,
  });

  AppState copyWith({
    bool? isAuthenticated,
    AuthScreen? authScreen,
    int? rubyBalance,
    int? streakDays,
    String? activeSubPage,
    bool? showRubyBoostToast,
    ScheduledDateModel? scheduledDate,
    PlanDate? plannedDate,
    bool clearScheduledDate = false,
    bool clearPlannedDate = false,
  }) {
    return AppState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      authScreen: authScreen ?? this.authScreen,
      rubyBalance: rubyBalance ?? this.rubyBalance,
      streakDays: streakDays ?? this.streakDays,
      activeSubPage: activeSubPage ?? this.activeSubPage,
      showRubyBoostToast: showRubyBoostToast ?? this.showRubyBoostToast,
      scheduledDate:
          clearScheduledDate ? null : (scheduledDate ?? this.scheduledDate),
      plannedDate: clearPlannedDate ? null : (plannedDate ?? this.plannedDate),
    );
  }
}

class AppStateNotifier extends StateNotifier<AppState> {
  AppStateNotifier() : super(AppState(scheduledDate: kDemoScheduledDate));

  void setAuthenticated(bool v) {
    state = state.copyWith(isAuthenticated: v);
    if (v) {
      hydrateFromBackend();
    }
  }

  void setAuthScreen(AuthScreen s) => state = state.copyWith(authScreen: s);
  void setRubyBalance(int v) => state = state.copyWith(rubyBalance: v);
  void addRubies(int v) =>
      state = state.copyWith(rubyBalance: state.rubyBalance + v);
  void setStreakDays(int v) => state = state.copyWith(streakDays: v);
  void setActiveSubPage(String v) => state = state.copyWith(activeSubPage: v);
  void setScheduledDate(ScheduledDateModel? d) => state = state.copyWith(
        scheduledDate: d,
        clearScheduledDate: d == null,
      );
  void setPlannedDate(PlanDate? p) => state = state.copyWith(
        plannedDate: p,
        clearPlannedDate: p == null,
      );
  void clearDatePlans() => state = state.copyWith(
        clearScheduledDate: true,
        clearPlannedDate: true,
      );
  void triggerDailyRubyBoost() {
    state = state.copyWith(
      rubyBalance: state.rubyBalance + 50,
      showRubyBoostToast: true,
    );
  }

  void dismissRubyBoostToast() =>
      state = state.copyWith(showRubyBoostToast: false);

  Future<void> hydrateFromBackend() async {
    try {
      final results = await Future.wait([
        ApiClient.instance.getHomeFeed().catchError((_) => <String, dynamic>{}),
        ApiClient.instance.getWallet().catchError((_) => <String, dynamic>{}),
      ]);

      final feed = results[0];
      final wallet = results[1];

      int? newBalance;
      final wObj = wallet['wallet'];
      if (wObj is Map && wObj['coin_balance'] != null) {
        newBalance = int.tryParse(wObj['coin_balance'].toString());
      } else if (feed['wallet_header'] is Map &&
          (feed['wallet_header'] as Map)['balance'] != null) {
        newBalance =
            int.tryParse((feed['wallet_header'] as Map)['balance'].toString());
      }

      int? newStreak;
      if (feed['streak'] is Map &&
          (feed['streak'] as Map)['current_days'] != null) {
        newStreak =
            int.tryParse((feed['streak'] as Map)['current_days'].toString());
      }

      state = state.copyWith(
        rubyBalance: newBalance ?? state.rubyBalance,
        streakDays: newStreak ?? state.streakDays,
      );
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> spinWheelRemote() async {
    try {
      final resp = await ApiClient.instance.spinWheel();
      final newBal = int.tryParse((resp['new_balance'] ?? '').toString());
      final newStreak = int.tryParse((resp['streak_days'] ?? '').toString());
      state = state.copyWith(
        rubyBalance: newBal ?? state.rubyBalance,
        streakDays: newStreak ?? state.streakDays,
      );
      return resp;
    } catch (_) {
      return null;
    }
  }
}

final appStateProvider = StateNotifierProvider<AppStateNotifier, AppState>(
    (ref) => AppStateNotifier());
