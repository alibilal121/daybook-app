/// One place that turns the image/audio paths the API and the website send into
/// full URLs the app can load without logging in.
///
///  - `/media/...`          → https://realtime.erydu.com/media/...  (public files)
///  - `/api/media/...`      → same public file (the /api copy needs a login)
///  - `/story-covers/...`   → https://erydu.com/story-covers/...     (lives on the website)
///  - other site paths      → https://erydu.com/...
///  - `http(s)://` / `file://` stay as they are.
String? resolveMediaUrl(String? src) {
  if (src == null || src.isEmpty) return null;
  var s = src;
  if (s.startsWith('http://') || s.startsWith('https://') || s.startsWith('file://')) {
    return s.replaceFirst('realtime.erydu.com/api/media/', 'realtime.erydu.com/media/');
  }
  if (s.startsWith('/api/media/')) s = s.replaceFirst('/api/media/', '/media/');
  if (s.startsWith('/media/')) return 'https://realtime.erydu.com$s';
  if (s.startsWith('/')) return 'https://erydu.com$s';
  return s; // bundled asset name
}

bool isSvgUrl(String url) => url.toLowerCase().split('?').first.endsWith('.svg');
