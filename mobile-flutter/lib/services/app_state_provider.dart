import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/plan_date/models/plan_date_model.dart';
import '../models/discovery_connect_models.dart';
import 'api_client.dart';
import 'app_data_service.dart';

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
    this.rubyBalance = 0,
    this.streakDays = 0,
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
  AppStateNotifier() : super(const AppState());

  void setAuthenticated(bool v) {
    if (!v) {
      state = const AppState(isAuthenticated: false, authScreen: AuthScreen.splash);
      AppDataService.instance.reset();
      return;
    }
    state = state.copyWith(isAuthenticated: true);
    hydrateFromBackend();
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
        ApiClient.instance.listMeetups().catchError((_) => <String, dynamic>{}),
      ]);

      final feed = results[0];
      final wallet = results[1];
      final meetupsResp = results[2];

      int? newBalance;
      final wObj = wallet['wallet'];
      if (wallet['balance'] != null) {
        newBalance = int.tryParse(wallet['balance'].toString());
      } else if (wObj is Map && wObj['coin_balance'] != null) {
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

      ScheduledDateModel? latestDate;
      final meetups = meetupsResp['meetups'] ?? meetupsResp['dates'];
      if (meetups is List && meetups.isNotEmpty) {
        for (final item in meetups) {
          if (item is Map) {
            final m = Map<String, dynamic>.from(item);
            final status = (m['status'] ?? '').toString().toLowerCase();
            if (status == 'proposed' || status == 'accepted' || status == 'confirmed') {
              final dt = DateTime.tryParse(
                (m['scheduled_start_at'] ?? m['scheduled_at'] ?? '').toString(),
              );
              if (dt != null) {
                latestDate = ScheduledDateModel(
                  id: (m['id'] ?? '').toString(),
                  withUserId: (m['partner_user_id'] ?? '').toString(),
                  nickname: (m['partner_nickname'] ?? m['partner_name'] ?? 'Match').toString(),
                  avatar: (m['partner_avatar'] ?? '').toString(),
                  venue: (m['venue_name'] ?? m['venue'] ?? 'Planned Date').toString(),
                  address: (m['venue_address'] ?? m['city'] ?? '').toString(),
                  city: (m['city'] ?? '').toString(),
                  scheduledAt: dt.toLocal(),
                  activityType: (m['activity_type'] ?? m['title'] ?? 'Date').toString(),
                  dressCode: (m['dress_code'] ?? '').toString(),
                  tableReservation: (m['table_reservation'] ?? '').toString(),
                  romanticMilestone: (m['romantic_milestone'] ?? '').toString(),
                  sharedPlaylist: (m['shared_playlist'] ?? '').toString(),
                  vibeNotes: (m['vibe_notes'] ?? '').toString(),
                );
                break;
              }
            }
          }
        }
      }

      state = state.copyWith(
        rubyBalance: newBalance ?? state.rubyBalance,
        streakDays: newStreak ?? state.streakDays,
        scheduledDate: latestDate,
        clearScheduledDate: latestDate == null,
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
