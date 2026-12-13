import 'dart:convert';

import 'package:web/web.dart' as web;

const _timerStorageKey = 'spirals_active_timer_v1';

Map<String, dynamic>? loadPersistedTimerState() {
  try {
    final raw = web.window.localStorage.getItem(_timerStorageKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
  } catch (_) {}
  return null;
}

void savePersistedTimerState(Map<String, dynamic>? state) {
  try {
    if (state == null) {
      web.window.localStorage.removeItem(_timerStorageKey);
    } else {
      web.window.localStorage.setItem(_timerStorageKey, jsonEncode(state));
    }
  } catch (_) {}
}
