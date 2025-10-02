# Expense Sharing App — Full (Flutter + Supabase)

## Setup
1. Create Supabase project → copy Project URL + anon key.
2. In Supabase **SQL Editor**, run `supabase/schema.sql` (creates tables, RLS, storage bucket + policies).
3. In this folder:
   ```bash
   flutter pub get
   flutter run      --dart-define=SUPABASE_URL=https://YOURPROJECT.supabase.co      --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
   ```

## iOS/Android Notes
- **Android**: `image_picker` works out of the box on SDK 21+.
- **iOS**: Add camera/photo usage descriptions in `ios/Runner/Info.plist`:
  ```xml
  <key>NSCameraUsageDescription</key><string>Capture receipt</string>
  <key>NSPhotoLibraryAddUsageDescription</key><string>Save receipt</string>
  <key>NSPhotoLibraryUsageDescription</key><string>Pick receipt</string>
  ```

## Features
- Email Sign up / Login (Supabase Auth)
- Groups: create/list, invite with 8-char code, join via code
- Expenses: equal split, receipt upload (Supabase Storage, private bucket `receipts`)
- Balances + Settle up (minimal cash flow)
