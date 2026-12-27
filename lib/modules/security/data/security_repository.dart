import 'package:sembast/sembast.dart';

import '../domain/pin_hasher.dart';
import '../domain/security_config.dart';

/// Manages local PIN configuration without ever persisting plaintext PINs.
class SecurityRepository {
  SecurityRepository(this._db);

  final Database _db;
  final StoreRef<String, Map<String, Object?>> _store =
      stringMapStoreFactory.store('security');
  static const String _recordKey = 'pin_config';

  Future<SecurityConfig> loadConfig() async {
    final raw = await _store.record(_recordKey).get(_db);
    if (raw == null) return const SecurityConfig();
    return SecurityConfig.fromJson(raw);
  }

  Future<SecurityConfig> enablePin(String newPin) async {
    final salt = PinHasher.generateSalt();
    final hash = PinHasher.hashPin(pin: newPin, salt: salt);
    final config = SecurityConfig(
      isEnabled: true,
      salt: salt,
      pinHash: hash,
    );
    await _store.record(_recordKey).put(_db, config.toJson());
    return config;
  }

  Future<bool> verifyPin(String candidatePin) async {
    final config = await loadConfig();
    if (!config.isEnabled) return true;
    return PinHasher.verifyPin(
      candidatePin: candidatePin,
      salt: config.salt,
      expectedHash: config.pinHash,
    );
  }

  Future<bool> disablePin(String currentPin) async {
    final ok = await verifyPin(currentPin);
    if (!ok) return false;
    const disabled = SecurityConfig(isEnabled: false, salt: '', pinHash: '');
    await _store.record(_recordKey).put(_db, disabled.toJson());
    return true;
  }

  Future<bool> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final ok = await verifyPin(currentPin);
    if (!ok) return false;
    await enablePin(newPin);
    return true;
  }
}
