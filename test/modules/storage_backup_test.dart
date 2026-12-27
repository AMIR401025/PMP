import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/core/storage/backup_service.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  group('BackupService', () {
    test('exports and restores categories, plans, and settings accurately',
        () async {
      final sourceDb =
          await databaseFactoryMemory.openDatabase('backup_source.db');
      final categories = stringMapStoreFactory.store('categories');
      final plans = stringMapStoreFactory.store('plans');
      final settings = stringMapStoreFactory.store('settings');

      await categories.record('cat_1').put(sourceDb, {
        'id': 'cat_1',
        'nameFa': 'دانشگاه',
        'nameEn': 'University',
      });
      await plans.record('plan_1').put(sourceDb, {
        'id': 'plan_1',
        'title': 'Read Information Retrieval Ch. 1',
        'horizon': 'daily',
      });
      await settings.record('app_settings').put(sourceDb, {
        'localeCode': 'fa',
        'themeMode': 'dark',
      });

      final exported = await BackupService(sourceDb).exportToJson();
      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      expect(decoded['app'], 'PMP');
      expect(decoded['schemaVersion'], BackupService.currentSchemaVersion);

      final targetDb =
          await databaseFactoryMemory.openDatabase('backup_target.db');
      final summary = await BackupService(targetDb).importFromJson(exported);

      expect(summary.categoryCount, 1);
      expect(summary.planCount, 1);
      expect(summary.restoredSettings, isTrue);

      final restoredPlan = await plans.record('plan_1').get(targetDb);
      expect(restoredPlan?['title'], 'Read Information Retrieval Ch. 1');

      await sourceDb.close();
      await targetDb.close();
    });

    test('rejects invalid backup without wiping existing data', () async {
      final db = await databaseFactoryMemory.openDatabase('backup_guard.db');
      final plans = stringMapStoreFactory.store('plans');
      await plans.record('keep_me').put(db, {
        'id': 'keep_me',
        'title': 'Do not lose me',
      });

      final service = BackupService(db);

      await expectLater(
        () => service.importFromJson('not json at all'),
        throwsFormatException,
      );
      await expectLater(
        () => service.importFromJson('{"app":"OTHER","schemaVersion":1}'),
        throwsFormatException,
      );
      await expectLater(
        () => service.importFromJson(
          '{"app":"PMPP","schemaVersion":99,"categories":[],"plans":[]}',
        ),
        throwsFormatException,
      );

      final stillThere = await plans.record('keep_me').get(db);
      expect(stillThere?['title'], 'Do not lose me');
      await db.close();
    });
  });
}
