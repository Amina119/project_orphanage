/// Not available outside the web (the admin area is web-only).
void downloadFile(
  List<int> bytes,
  String filename, {
  String mimeType = 'text/csv',
}) => throw UnsupportedError('File download is only available on the web.');
