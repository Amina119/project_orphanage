/// Saves bytes as a file in the browser's downloads.
///
/// The web version uses package:web; other platforms get a stub (the admin
/// area is web-only, so it is never called there).
library;

export 'file_download_stub.dart'
    if (dart.library.js_interop) 'file_download_web.dart';
