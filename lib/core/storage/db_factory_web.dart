import 'package:sembast_web/sembast_web.dart';

/// Opens an IndexedDB-backed Sembast database for Web & iOS Safari PWA.
Future<Database> openPlatformDatabase(String dbName) {
  return databaseFactoryWeb.openDatabase(dbName);
}
