import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Writes a `.json` backup file under `<dir>/backups/<filename>` and returns
/// the saved file path.
Future<File> writeBackupFileToDirectory(
  Directory baseDir, {
  required String filename,
  required String jsonContent,
}) async {
  final backupDir = Directory(p.join(baseDir.path, 'backups'));
  await backupDir.create(recursive: true);
  final file = File(p.join(backupDir.path, filename));
  return file.writeAsString(jsonContent, flush: true);
}

/// Reads the most recently modified `.json` backup file under `<dir>/backups/`.
Future<String?> readLatestBackupFromDirectory(Directory baseDir) async {
  final backupDir = Directory(p.join(baseDir.path, 'backups'));
  if (!await backupDir.exists()) return null;

  final files = await backupDir
      .list()
      .where((e) => e is File && e.path.toLowerCase().endsWith('.json'))
      .cast<File>()
      .toList();
  if (files.isEmpty) return null;

  files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
  return files.first.readAsString();
}

Future<Directory> _resolveNativeBackupBaseDir() async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final ext = await getExternalStorageDirectory();
    if (ext != null) return ext;
  }
  return getApplicationDocumentsDirectory();
}

/// Native IO implementation for Android/Desktop: saves backup JSON to app
/// storage and copies JSON to the system clipboard for easy sharing.
Future<bool> downloadBackupFile({
  required String filename,
  required String jsonContent,
}) async {
  final baseDir = await _resolveNativeBackupBaseDir();
  await writeBackupFileToDirectory(
    baseDir,
    filename: filename,
    jsonContent: jsonContent,
  );
  await Clipboard.setData(ClipboardData(text: jsonContent));
  return true;
}

/// Native IO implementation: reads the newest saved `.json` backup file in
/// app backup storage (or returns null if none exists yet).
Future<String?> pickBackupFileText() async {
  final baseDir = await _resolveNativeBackupBaseDir();
  return readLatestBackupFromDirectory(baseDir);
}
