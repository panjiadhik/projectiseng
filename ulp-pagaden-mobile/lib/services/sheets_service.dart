import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/monitoring_models.dart';

class SheetsService {
  static const _kEndpointKey = 'ulp_pagaden_api_endpoint';
  static const _kNotesKey = 'ulp_pagaden_notes_v2';
  static const _kIntervalKey = 'ulp_pagaden_refresh_sec';
  static const _kThemeDarkKey = 'ulp_pagaden_dark_mode';

  Future<String> getEndpoint() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kEndpointKey) ?? '';
  }

  Future<void> setEndpoint(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kEndpointKey, url.trim());
  }

  Future<int> getRefreshSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kIntervalKey) ?? 60;
  }

  Future<void> setRefreshSeconds(int sec) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kIntervalKey, sec);
  }

  Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kThemeDarkKey) ?? true;
  }

  Future<void> setDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kThemeDarkKey, isDark);
  }

  /// Loads live data from configured Google Apps Script Web App or Local Bridge,
  /// falling back safely to the bundled offline snapshot.
  Future<({DashboardData data, Map<String, Map<String, KinerjaNote>>? remoteNotes, int latencyMs})> fetchDashboard() async {
    final sw = Stopwatch()..start();
    final endpoint = await getEndpoint();

    if (endpoint.startsWith('http')) {
      try {
        final sep = endpoint.contains('?') ? '&' : '?';
        final uri = Uri.parse('$endpoint${sep}_t=${DateTime.now().millisecondsSinceEpoch}');
        final res = await http.get(uri).timeout(const Duration(seconds: 20));
        if (res.statusCode == 200) {
          final jsonMap = jsonDecode(res.body) as Map<String, dynamic>;
          if (jsonMap['sheets'] != null) {
            sw.stop();
            final remoteNotes = _parseNotesMap(jsonMap['notes'] as Map<String, dynamic>?);
            return (
              data: DashboardData.fromJson(jsonMap),
              remoteNotes: remoteNotes,
              latencyMs: sw.elapsedMilliseconds,
            );
          }
        }
      } catch (_) {
        // Fallback to bundled snapshot below
      }
    }

    final bundledRaw = await rootBundle.loadString('assets/data/snapshot.json');
    final bundledJson = jsonDecode(bundledRaw) as Map<String, dynamic>;
    bundledJson['source'] = 'snapshot-mobile';
    sw.stop();
    return (
      data: DashboardData.fromJson(bundledJson),
      remoteNotes: null,
      latencyMs: sw.elapsedMilliseconds,
    );
  }

  Future<Map<String, Map<String, KinerjaNote>>> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_kNotesKey);
    if (cached != null && cached.isNotEmpty) {
      try {
        final parsed = _parseNotesMap(jsonDecode(cached) as Map<String, dynamic>);
        if (parsed != null) return parsed;
      } catch (_) {}
    }

    try {
      final raw = await rootBundle.loadString('assets/data/notes.json');
      final parsed = _parseNotesMap(jsonDecode(raw) as Map<String, dynamic>);
      if (parsed != null) return parsed;
    } catch (_) {}

    return {'kwh': {}, 'va': {}, 'pelanggan': {}};
  }

  /// Saves editable Evaluasi notes locally and syncs to Apps Script / Local Bridge if configured.
  /// Numeric spreadsheet data remains strictly Read-Only.
  Future<Map<String, Map<String, KinerjaNote>>> saveNote({
    required Map<String, Map<String, KinerjaNote>> current,
    required String kinerja,
    required String monthEn,
    required String supportUp3,
    required String lessonLearn,
    required String strategiTindakLanjut,
  }) async {
    final nowIso = DateTime.now().toIso8601String();
    final updated = {
      'kwh': Map<String, KinerjaNote>.from(current['kwh'] ?? {}),
      'va': Map<String, KinerjaNote>.from(current['va'] ?? {}),
      'pelanggan': Map<String, KinerjaNote>.from(current['pelanggan'] ?? {}),
    };
    updated[kinerja]![monthEn] = KinerjaNote(
      supportUp3: supportUp3.trim(),
      lessonLearn: lessonLearn.trim(),
      strategiTindakLanjut: strategiTindakLanjut.trim(),
      updatedAt: nowIso,
    );

    final serialized = {
      'updatedAt': nowIso,
      'byKinerja': {
        for (final k in ['kwh', 'va', 'pelanggan'])
          k: {for (final e in updated[k]!.entries) e.key: e.value.toJson()},
      },
    };

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNotesKey, jsonEncode(serialized));

    final endpoint = await getEndpoint();
    if (endpoint.startsWith('http')) {
      try {
        final postUrl = endpoint.endsWith('/api/sheets')
            ? endpoint.replaceFirst('/api/sheets', '/api/notes')
            : endpoint;
        await http
            .post(
              Uri.parse(postUrl),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'action': 'saveNotes',
                'kinerja': kinerja,
                'month': monthEn,
                'supportUp3': supportUp3.trim(),
                'lessonLearn': lessonLearn.trim(),
                'strategiTindakLanjut': strategiTindakLanjut.trim(),
              }),
            )
            .timeout(const Duration(seconds: 12));
      } catch (_) {}
    }

    return updated;
  }

  Map<String, Map<String, KinerjaNote>>? _parseNotesMap(Map<String, dynamic>? root) {
    final byK = root?['byKinerja'] as Map<String, dynamic>?;
    if (byK == null) return null;
    final out = <String, Map<String, KinerjaNote>>{'kwh': {}, 'va': {}, 'pelanggan': {}};
    for (final k in ['kwh', 'va', 'pelanggan']) {
      final kMap = byK[k] as Map<String, dynamic>?;
      if (kMap != null) {
        kMap.forEach((m, v) {
          out[k]![m] = KinerjaNote.fromJson(v as Map<String, dynamic>?);
        });
      }
    }
    return out;
  }
}
