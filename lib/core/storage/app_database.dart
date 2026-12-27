import 'package:sembast/sembast.dart';

import 'db_factory_io.dart'
    if (dart.library.js_interop) 'db_factory_web.dart';

/// Opens the local offline Sembast database across Web (IndexedDB) and Native IO.
class AppDatabase {
  const AppDatabase._();

  static Future<Database> open({String dbName = 'pmpp_local.db'}) {
    return openPlatformDatabase(dbName);
  }
}
