# job-platform-mobile

Flutter app (Android and iOS) of the Vietnam Job Platform, for job seekers and recruiters.
It calls the backend only through the API gateway.

## Run

Requires Flutter 3.32.8 (pinned in `mise.toml`), JDK 17 for Android, and a gateway on port 5000 (start the stack from `job-platform-infra`).

```bash
flutter pub get
flutter run          # Android 12+ or iOS 16+
```

The default gateway is `http://10.0.2.2:5000` on Android and `http://127.0.0.1:5000` elsewhere.

## Test

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test
flutter test integration_test   # needs a device and the running stack
```

## Configuration

Pass these with `--dart-define=NAME=value`.

| Name | Purpose |
| --- | --- |
| `FLUTTER_API_URL` | Gateway URL. Needed for a physical device; required and `https` in release builds |
| `ENABLE_MOCKS` | `true` falls back to mock data on network errors and 5xx. Off by default |

Release builds also need a signing key: set `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`, or fill in `android/key.properties`.

## More

- Full stack: [job-platform-infra](https://github.com/dut-pbl6-2026/job-platform-infra#readme)
- Specification: [job-platform-docs](https://github.com/dut-pbl6-2026/job-platform-docs)
- Conventions: `AGENTS.md`; release build report: `docs/release-build-test.md`
