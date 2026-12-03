import 'package:flutter/foundation.dart';
import '../models/call_user.dart';

/// Singleton service that holds real call history for the current session.
class CallHistoryService extends ChangeNotifier {
  CallHistoryService._();
  static final CallHistoryService instance = CallHistoryService._();

  final List<CallHistoryEntry> _history = [];

  List<CallHistoryEntry> get history => List.unmodifiable(_history);

  void addEntry(CallHistoryEntry entry) {
    if (_history.any((e) => e.id == entry.id)) return;
    _history.insert(0, entry);
    notifyListeners();
  }

  void clear() {
    _history.clear();
    notifyListeners();
  }
}
