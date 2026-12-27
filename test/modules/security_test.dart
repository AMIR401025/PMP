import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/modules/security/data/security_repository.dart';
import 'package:pmpp/modules/security/domain/pin_hasher.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  group('PinHasher', () {
    test('rejects invalid PIN formats and produces unique salted digests', () {
      expect(PinHasher.isValidPinFormat('1234'), isTrue);
      expect(PinHasher.isValidPinFormat('123456'), isTrue);
      expect(PinHasher.isValidPinFormat('123'), isFalse);
      expect(PinHasher.isValidPinFormat('12a4'), isFalse);

      expect(
        () => PinHasher.hashPin(pin: '12', salt: 'abc'),
        throwsArgumentError,
      );

      final salt1 = PinHasher.generateSalt();
      final salt2 = PinHasher.generateSalt();
      expect(salt1, isNot(equals(salt2)));

      final hash1 = PinHasher.hashPin(pin: '1380', salt: salt1);
      final hash2 = PinHasher.hashPin(pin: '1380', salt: salt2);
      expect(hash1, isNot(equals(hash2)));
      expect(hash1.length, 64); // SHA-256 hex length
    });
  });

  group('SecurityRepository', () {
    test('stores only salted hash (never plaintext) and verifies PIN accurately',
        () async {
      final db = await databaseFactoryMemory.openDatabase('sec_test.db');
      final repo = SecurityRepository(db);

      const secretPin = '2580';
      await repo.enablePin(secretPin);

      // Inspect raw stored record to confirm plaintext PIN is absent
      final rawRecord =
          await stringMapStoreFactory.store('security').record('pin_config').get(db);
      final serialized = jsonEncode(rawRecord);
      expect(serialized.contains(secretPin), isFalse);

      expect(await repo.verifyPin('2580'), isTrue);
      expect(await repo.verifyPin('0000'), isFalse);

      // Change PIN fails with wrong current PIN, succeeds with valid one
      expect(
        await repo.changePin(currentPin: '9999', newPin: '4321'),
        isFalse,
      );
      expect(
        await repo.changePin(currentPin: '2580', newPin: '4321'),
        isTrue,
      );
      expect(await repo.verifyPin('2580'), isFalse);
      expect(await repo.verifyPin('4321'), isTrue);

      // Disable PIN fails with wrong current PIN, succeeds with valid one
      expect(await repo.disablePin('2580'), isFalse);
      expect(await repo.disablePin('4321'), isTrue);
      final finalConfig = await repo.loadConfig();
      expect(finalConfig.isEnabled, isFalse);

      await db.close();
    });
  });
}
