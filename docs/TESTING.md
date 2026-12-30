# Darzi Manager — Testing & acceptance

## Tests performed in development environment

Environment: Flutter 3.47.4 (Dart 3.13.3), Linux host.

| Area | Result | Method |
| --- | --- | --- |
| Static analysis | Pass | `flutter analyze --no-pub`: no issues found |
| Unit and widget tests | Pass | 15 tests, including formulas, default values, validation, models, confirmation, tab navigation, calculator prefill and landscape |
| Host SQLite schema | Pass | `python tools/verify_schema.py`: SQLite tables, indexes, search/edit, constraints, status transitions, due counts, settings, persistence and cascade deletion |
| Dart database integration | Pass | `flutter test tool_test/database_flow_test.dart`: runs actual DatabaseHelper methods through a test-only bridge backed by Python's real SQLite file |
| Android release APK | Pass | Release builds produced for arm64-v8a, armeabi-v7a and x86_64; Android APK ZIP integrity, signature and manifest metadata verified |
| UI review | Pass | Actual Flutter widget-rendered previews inspected for all eight screens and the bill summary; sample records only |

The release APK was built and structurally verified (application label, package ID, API 24 minimum, target API 36, v2 signing, three ABI builds). The native Android sqflite plugin and installation must still be checked on a real device. Host tests use a mocked platform channel (the integration test forwards real SQL to SQLite). They are not a substitute for Android lifecycle and real-device performance testing.

## Automated checks

Run in project folder:

```powershell
flutter analyze
flutter test
python tools/verify_schema.py
flutter test tool_test/database_flow_test.dart
```

The last two are optional host checks and require Python 3. The test-only bridge uses a temporary database; it cannot access the application's installed Android data.

## Real-device acceptance checklist

Use your Pixel emulator first, then a physical Android phone. The following rows are **not claimed as device-tested**.

| Test | Steps / expected result |
| --- | --- |
| Fresh installation | Open app; all three dashboard counts 0; customers/orders display empty-state messages. |
| Calculator | 1 Shalwar Kameez × Rs 800/m = 5.00 m / Rs 4,000; large size = 5.25 m; blank rate = Rs 0. |
| Customer creation | Blank name blocked; name only allowed; phone only accepts digits; negative or invalid measurements rejected. |
| Customer search/edit | Search using partial name and partial phone; edit measurement and check the profile displays updated value. |
| Create order | Transfer calculator draft; select customer; enter valid advance and a delivery date; check bill and saved Pending order. |
| Advance validation | Enter advance above total; form blocks saving with a clear message. |
| Delivery date | Try to select a past date; date picker disallows it. |
| Status flow | Mark Pending Ready, then Delivered with confirmation; check each tab and Home counts. |
| History | Open customer profile; order retains recorded amounts and current status. |
| Settings | Change Kurta cloth to 3 m and stitching to Rs 1,700; save; test calculator and a new order. Existing orders unchanged. |
| Persistence | Close and reopen the app; confirm customers, orders and settings remain. Repeat after reboot. |
| Delete | Cancel deletion to retain records; confirm deletion on a test customer, verify that their linked orders disappear. |
| Accessibility/layout | Rotate phone; test very long names, low screen width, keyboard and larger text. |
| Offline | Turn off Wi-Fi/mobile data, restart app and perform the workflow; no internet required. |
| Scale | Add realistic volume of records; verify search and list responsiveness. |

## Preview images

The images under `docs/previews/` are captures of the actual Flutter widgets rendered in the host test environment, with fictional names, amounts, and dates. They are not screenshots from a physical handset; system bars, rendering and shadows can differ by device.
