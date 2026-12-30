# Darzi Manager

**Mobile Application Development (EL-333)** · Flutter & Dart  
**Student:** M. Mohtashim Mansoor · BS Information Technology

An offline Android application that replaces a tailor's paper register. It manages customers, measurements, garment estimates, orders, delivery dates and configurable default rates. No login, internet connection or server is required to use the installed app.

## Run on your Windows computer

This project was checked using Flutter **3.47.4** and Dart **3.13.3** (Flutter 3.44+ / Dart 3.12+ required by the locked package versions).

1. Extract the ZIP. Open the `darzi_manager` folder in VS Code, not just its `lib` folder.
2. Ensure your Flutter SDK is on PATH and Android Studio's SDK is configured. Run:
   ```powershell
   flutter doctor
   flutter doctor --android-licenses
   flutter pub get
   ```
3. Launch your Android emulator (e.g., `flutter emulators --launch Pixel_7`) or connect a phone with USB debugging enabled.
4. From the project root:
   ```powershell
   flutter devices
   flutter run
   ```
   If several devices are listed, use `flutter run -d DEVICE_ID` with the ID shown by `flutter devices`.
5. For a release APK:
   ```powershell
   flutter build apk --release
   ```
   Output: `build/app/outputs/flutter-apk/app-release.apk`. The default Flutter debug signing configuration is appropriate for university demonstration, not Play Store release.

**Notes:** This is an Android project (Android 7.0 / API 24 or newer). Chrome/web is not a supported target because the specified `sqflite` database is native. Initial dependency downloads/builds may require internet, but the installed app does not.

## Main workflow

1. **Home:** view orders due today, pending and ready for pickup; create a new order or customer; open Settings.
2. **Customers:** add a customer, optionally enter phone and eight measurements (in inches); search by partial name or number, edit or delete.
3. **Calculator:** choose a garment, quantity and size. Enter the cloth rate in PKR per meter. Tap **Save as order**.
4. **New order:** select the customer; confirm the prefilled estimate; enter stitching charge, advance and delivery date; review the live bill and save.
5. **Orders:** the order starts in Pending. Tap **Mark as Ready** and then **Mark as Delivered** (confirmation required). Home counts update.
6. **Customer profile:** view the current measurement profile and all recorded orders.
7. **Settings:** change defaults per garment or restore the original values. Save to apply the change. Existing orders preserve their recorded meters and charges.

## Business rules

| Garment | Base meters per piece | Stitching per piece |
| --- | ---: | ---: |
| Shalwar Kameez | 5.00 | Rs 2,000 |
| Kurta | 2.50 | Rs 1,500 |
| Waistcoat | 1.50 | Rs 1,800 |
| Pant | 1.50 | Rs 1,200 |
| Shirt | 2.00 | Rs 1,000 |
| 3-Piece Suit | 3.50 | Rs 8,000 |

- Cloth meters = (base meters + 0.25 if large) × quantity.
- Cloth cost = meters × rate per meter.
- Total bill = cloth cost + total stitching.
- Remaining balance = total bill − advance; an advance above the bill cannot be saved.
- The default total stitching is the per-piece default × quantity; it can be overridden for an order.
- A delivery date may be today or later. Due Today excludes Delivered orders.
- Quantity must be 1–999. Phone digits only; name required; measurements optional and numeric (up to 300 inches). Amounts must be nonnegative, with at most two decimal places in the forms.
- Orders hold one garment type. Use separate orders for two garment types.
- Deleting a customer permanently deletes their associated orders too; the app displays the explicit warning and requires confirmation. Delivered status does not imply the remaining balance was paid, and does not alter the recorded advance.

Default estimates are starting values from the supplied specification, not verified tailoring standards. The shopkeeper may adjust them in Settings.

## Architecture

```text
lib/
  main.dart                    App theme and entry point
  models/
    customer.dart              Customer + measurement map
    order_model.dart           Order, totals and status rules
  db/database_helper.dart      SQLite CRUD, queries, transactions
  logic/
    cloth_calc.dart            Core formula and garment defaults
    formatters.dart            PKR, date and input formatting
  screens/
    home_shell.dart            Four-tab navigation and refresh
    home_screen.dart           Dashboard
    calculator_screen.dart     Cloth estimate
    customers_screen.dart      Searchable customer list
    customer_form_screen.dart  Add/edit measurements
    customer_detail_screen.dart Profile and history
    new_order_screen.dart      Prefilled order form and live bill
    orders_screen.dart         Status filters and transitions
    settings_screen.dart       Editable garment defaults
  widgets/                     Shared cards, forms and order tile
test/                          Unit and widget tests
tools/verify_schema.py          Host-side SQLite check
docs/                          Demo, testing report, schema and UI previews
android/                       Android native scaffold and launcher icon
```

The three app dependencies are **sqflite**, **path**, and **intl**. State uses regular StatefulWidgets / setState and Navigator.push, with IndexedStack and Material 3 NavigationBar. SQL queries use bound parameters and foreign keys with indexes.

## Test

```powershell
flutter analyze
flutter test
python tools/verify_schema.py
flutter test tool_test/database_flow_test.dart
```

The Flutter tests include formula/model/validation tests, form interaction tests, and a full mobile-layout/navigation test with a mocked SQLite platform channel. The optional Python check extracts the real table definitions from the Dart file and runs them using native SQLite. The optional Dart database flow test runs the real DatabaseHelper against a temporary SQLite file via a Python bridge. Neither is a test of Android's native sqflite plugin. Python 3 is required only for these two optional host checks. Follow `docs/TESTING.md` for the real-device acceptance checklist.

## What is intentionally out of scope?

Cloud backup/sync, multiple users, WhatsApp/SMS, printing, receipts as files, design photos and payment settlement beyond recording advance are not included in the specification. Data is kept only on the device; uninstalling or clearing app data removes the database. Do not uninstall the app on a shopkeeper's device without arranging a backup.

See `docs/DEMO_AND_VIVA.md` for your university demonstration and viva preparation.
