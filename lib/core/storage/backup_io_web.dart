import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Downloads a `.json` backup file on Web / iOS Safari PWA.
Future<bool> downloadBackupFile({
  required String filename,
  required String jsonContent,
}) async {
  final bytes = utf8.encode(jsonContent);
  final blob = web.Blob(
    <JSUint8Array>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/json;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return true;
}

/// Opens a file picker on Web / iOS Safari to read a `.json` backup file.
Future<String?> pickBackupFileText() async {
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = '.json,application/json';

  final completer = Completer<String?>();
  input.onChange.first.then((_) async {
    final files = input.files;
    if (files == null || files.length == 0) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final text = await file.text().toDart;
    if (!completer.isCompleted) completer.complete(text.toDart);
  });

  input.click();
  return completer.future;
}
