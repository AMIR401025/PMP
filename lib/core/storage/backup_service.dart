import 'dart:convert';

import 'package:sembast/sembast.dart';

/// Summary returned after restoring a validated JSON backup.
class BackupRestoreSummary {
  const BackupRestoreSummary({
    required this.planCount,
    required this.categoryCount,
    required this.restoredSettings,
  });

  final int planCount;
  final int categoryCount;
  final bool restoredSettings;
}

/// Versioned local JSON Backup & Restore service protecting user plans against
/// browser cache eviction or device migration.
class BackupService {
  BackupService(this._db);

  final Database _db;

  static const int currentSchemaVersion = 1;

  final StoreRef<String, Map<String, Object?>> _plansStore =
      stringMapStoreFactory.store('plans');
  final StoreRef<String, Map<String, Object?>> _categoriesStore =
      stringMapStoreFactory.store('categories');
  final StoreRef<String, Map<String, Object?>> _settingsStore =
      stringMapStoreFactory.store('settings');
  final StoreRef<String, Map<String, Object?>> _logsStore =
      stringMapStoreFactory.store('completion_logs');

  /// Exports all plans, custom categories, completion logs, and non-sensitive settings to JSON.
  /// Security PIN hashes are intentionally excluded for portability safety.
  Future<String> exportToJson({DateTime? exportedAt}) async {
    final plans = await _plansStore.find(_db);
    final categories = await _categoriesStore.find(_db);
    final settings = await _settingsStore.record('app_settings').get(_db);
    final logs = await _logsStore.find(_db);

    final payload = <String, dynamic>{
      'app': 'PMP',
      'schemaVersion': currentSchemaVersion,
      'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'categories': categories.map((r) => r.value).toList(),
      'plans': plans.map((r) => r.value).toList(),
      'completionLogs': logs.map((r) => r.value).toList(),
      'settings': ?settings,
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Validates [rawJson] strictly before atomically replacing local stores.
  /// Throws [FormatException] if invalid, leaving existing data intact.
  Future<BackupRestoreSummary> importFromJson(String rawJson) async {
    final dynamic decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      throw const FormatException('Invalid JSON backup file.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object.');
    }
    if (decoded['app'] != 'PMP' && decoded['app'] != 'PMPP') {
      throw const FormatException('Backup file does not belong to PMP.');
    }
    final version = decoded['schemaVersion'];
    if (version is! int || version < 1 || version > currentSchemaVersion) {
      throw FormatException('Unsupported backup schemaVersion: $version');
    }

    final rawCategories = decoded['categories'];
    final rawPlans = decoded['plans'];
    if (rawCategories is! List || rawPlans is! List) {
      throw const FormatException(
        'Backup must contain "categories" and "plans" arrays.',
      );
    }

    final categories = _validateRecords(rawCategories, label: 'category');
    final plans = _validateRecords(rawPlans, label: 'plan');
    final rawSettings = decoded['settings'];
    if (rawSettings != null && rawSettings is! Map<String, dynamic>) {
      throw const FormatException('Invalid "settings" object in backup.');
    }
    final rawLogs = decoded['completionLogs'];
    final logs = rawLogs is List
        ? _validateRecords(rawLogs, label: 'completionLog')
        : const <Map<String, Object?>>[];

    await _db.transaction((txn) async {
      await _categoriesStore.delete(txn);
      for (final cat in categories) {
        final id = cat['id'] as String;
        await _categoriesStore.record(id).put(txn, cat);
      }

      await _plansStore.delete(txn);
      for (final plan in plans) {
        final id = plan['id'] as String;
        await _plansStore.record(id).put(txn, plan);
      }

      await _logsStore.delete(txn);
      for (final log in logs) {
        final id = log['id'] as String;
        await _logsStore.record(id).put(txn, log);
      }

      if (rawSettings is Map<String, dynamic>) {
        await _settingsStore
            .record('app_settings')
            .put(txn, Map<String, Object?>.from(rawSettings));
      }
    });

    return BackupRestoreSummary(
      planCount: plans.length,
      categoryCount: categories.length,
      restoredSettings: rawSettings != null,
    );
  }

  List<Map<String, Object?>> _validateRecords(
    List<dynamic> list, {
    required String label,
  }) {
    final result = <Map<String, Object?>>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) {
        throw FormatException('Invalid $label entry in backup.');
      }
      final id = item['id'];
      if (id is! String || id.trim().isEmpty) {
        throw FormatException('Missing valid "id" on $label entry.');
      }
      result.add(Map<String, Object?>.from(item));
    }
    return result;
  }
}
