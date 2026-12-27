import 'package:sembast/sembast.dart';
import 'package:pmpp/modules/settings/domain/app_settings.dart';

/// Persists [AppSettings] locally in Sembast.
class SettingsRepository {
  SettingsRepository(this._db);

  final Database _db;
  final StoreRef<String, Map<String, Object?>> _store =
      stringMapStoreFactory.store('settings');
  static const String _key = 'app_settings';

  Future<AppSettings> load() async {
    final raw = await _store.record(_key).get(_db);
    if (raw == null) return const AppSettings();
    return AppSettings.fromJson(raw);
  }

  Future<void> save(AppSettings settings) async {
    await _store.record(_key).put(_db, settings.toJson());
  }
}
