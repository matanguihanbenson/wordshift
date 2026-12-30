import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// D-073: the web build loads its drawing engine from the app's own folder, not
/// from Flutter's gstatic CDN, so the app starts with no request to another
/// host.
void main() {
  test('D-073 · the web bootstrap points CanvasKit at the app folder', () {
    final File bootstrap = File('web/flutter_bootstrap.js');
    expect(bootstrap.existsSync(), isTrue);
    final String source = bootstrap.readAsStringSync();

    // The loader needs both tokens: the loader library and the build config.
    expect(source, contains('{{flutter_js}}'));
    expect(source, contains('{{flutter_build_config}}'));
    // CanvasKit is read from "canvaskit/" in the built web output.
    expect(source, contains('canvasKitBaseUrl: "canvaskit/"'));
    // No other host in the template: the engine stays on the device.
    expect(source, isNot(contains('http://')));
    expect(source, isNot(contains('https://')));
    expect(source, isNot(contains('gstatic')));
    // index.html still starts the app through this bootstrap.
    expect(
      File('web/index.html').readAsStringSync(),
      contains('<script src="flutter_bootstrap.js" async></script>'),
    );
  });

  test('D-073 · the built web output carries the engine files, when built', () {
    final File builtBootstrap = File('build/web/flutter_bootstrap.js');
    if (!builtBootstrap.existsSync()) {
      // A fresh checkout has no build output; the source check above always
      // runs. Run `flutter build web --release` to let this half run too.
      return;
    }
    // The variants the loader picks from: full, Chromium and webparagraph.
    for (final String file in <String>[
      'canvaskit.js',
      'canvaskit.wasm',
      'chromium/canvaskit.js',
      'chromium/canvaskit.wasm',
      'webparagraph/canvaskit.js',
      'webparagraph/canvaskit.wasm',
    ]) {
      expect(
        File('build/web/canvaskit/$file').existsSync(),
        isTrue,
        reason: 'build/web/canvaskit/$file must ship with the built app',
      );
    }
    // A build older than the template still carries the previously generated
    // bootstrap, so the local-path check runs only after a build (the build
    // copies the template into flutter_bootstrap.js with the tokens filled in).
    final DateTime template =
        File('web/flutter_bootstrap.js').lastModifiedSync();
    if (!builtBootstrap.lastModifiedSync().isAfter(template)) {
      return;
    }
    expect(
      builtBootstrap.readAsStringSync(),
      contains('canvasKitBaseUrl: "canvaskit/"'),
    );
  });
}
