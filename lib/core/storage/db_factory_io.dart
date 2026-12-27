import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

/// Opens a file-backed Sembast database for Android, iOS, and Desktop targets.
Future<Database> openPlatformDatabase(String dbName) async {
  final dir = await getApplicationDocumentsDirectory();
  await dir.create(recursive: true);
  final dbPath = p.join(dir.path, dbName);
  return databaseFactoryIo.openDatabase(dbPath);
}
