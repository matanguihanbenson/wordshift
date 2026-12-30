{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // Load CanvasKit from the app's own folder (D-073). Without this line the
    // loader falls back to Flutter's CDN, a network fetch at start.
    canvasKitBaseUrl: "canvaskit/",
  },
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}}
  }
});
