# GymFlow White-Label Flutter — Backend, Caching, WhatsApp API & Screens Integration Guide

## 1. Add Dependencies
Merge the packages in `pubspec_additions.yaml` into your root `pubspec.yaml` and run:
```bash
flutter pub get
```

## 2. Configure Firebase
1. Install FlutterFire CLI if needed: `dart pub global activate flutterfire_cli`
2. Run `flutterfire configure` in the repo root to generate `lib/firebase_options.dart`.
3. Update `lib/main.dart` to call `await FirebaseInitializer.init();` before `runApp(...)`.
4. Deploy Firestore security rules and indexes:
```bash
firebase deploy --only firestore:rules,firestore:indexes
```

## 3. Deploy WhatsApp Business Cloud API Cloud Functions
1. Copy the `functions/` directory to your Firebase project root.
2. Install dependencies:
```bash
cd functions && npm install && npm run build
```
3. Set Meta WhatsApp Cloud API secrets in Firebase:
```bash
firebase functions:secrets:set WHATSAPP_TOKEN
firebase functions:secrets:set WHATSAPP_PHONE_NUMBER_ID
firebase functions:secrets:set WHATSAPP_VERIFY_TOKEN
```
4. Deploy functions:
```bash
firebase deploy --only functions
```
5. In Meta Developer Portal -> WhatsApp -> Configuration, set the Webhook URL to your deployed `whatsappWebhook` URL and use the same `WHATSAPP_VERIFY_TOKEN`.

## 4. Offline Caching & Sync
- `LocalCacheService` persists `TenantBrandConfig`, member lists, and offline QR passes in Hive.
- `SyncQueueService` listens to `connectivity_plus` and automatically flushes offline QR check-ins and payments to Firestore once connectivity returns.

## 5. Wire Remaining Screens into `app_router.dart`
Register the 5 new screens in `lib/core/router/app_router.dart`:
- `/login` -> `LoginScreen`
- `/onboarding` -> `TenantOnboardingScreen`
- `/members/new` and `/members/:id/edit` -> `AddEditMemberScreen`
- `/payments/new` -> `RecordPaymentScreen`
- `/member-portal` -> `MemberPortalScreen`
