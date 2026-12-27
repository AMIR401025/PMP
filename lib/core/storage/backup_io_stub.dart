/// Non-web fallback stub for backup file download/pick.
Future<bool> downloadBackupFile({
  required String filename,
  required String jsonContent,
}) async {
  return false;
}

Future<String?> pickBackupFileText() async {
  return null;
}
