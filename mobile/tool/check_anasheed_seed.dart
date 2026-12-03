import 'dart:convert';
import 'dart:io';

/// Verifies that every bundled anasheed seed URL still responds and that each
/// track carries a licence. Run from `mobile/`:
///   dart run tool/check_anasheed_seed.dart
Future<void> main() async {
  final file = File('assets/data/anasheed_seed.json');
  if (!file.existsSync()) {
    stderr.writeln('Run this from mobile/: no assets/data/anasheed_seed.json');
    exitCode = 1;
    return;
  }
  final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final tracks = (decoded['tracks'] as List).cast<Map<String, dynamic>>();
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20);

  var failures = 0;
  try {
    for (final track in tracks) {
      final url = (track['url'] as String?) ?? '';
      final licence = (track['license'] as String?) ?? '';
      final label = (track['title'] as String?) ?? url;
      if (url.isEmpty || licence.isEmpty) {
        failures++;
        stdout.writeln('FAIL missing url or licence: $label');
        continue;
      }
      try {
        final request = await client.headUrl(Uri.parse(url));
        request.followRedirects = true;
        final response = await request.close().timeout(
          const Duration(seconds: 20),
        );
        await response.drain<void>();
        if (response.statusCode >= 200 && response.statusCode < 400) {
          stdout.writeln('ok ${response.statusCode} $label');
        } else {
          failures++;
          stdout.writeln('FAIL ${response.statusCode} $url');
        }
      } on Object catch (error) {
        failures++;
        stdout.writeln('FAIL $error $url');
      }
    }
  } finally {
    client.close(force: true);
  }

  if (failures > 0) {
    stderr.writeln('$failures seed track(s) failed');
    exitCode = 1;
  } else {
    stdout.writeln('all ${tracks.length} seed tracks ok');
  }
}
