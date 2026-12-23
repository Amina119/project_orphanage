import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Creates a temporary link to an in-memory file and clicks it. The CSV
/// is fetched with the admin's token first: a plain link could not send
/// the Authorization header.
void downloadFile(
  List<int> bytes,
  String filename, {
  String mimeType = 'text/csv',
}) {
  final blob = web.Blob(
    <JSAny>[Uint8List.fromList(bytes).toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}
