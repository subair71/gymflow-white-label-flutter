# GymFlow for Android

GymFlow is a multi-tenant Flutter app for gym owners, staff, trainers and members. The Play launch flow covers gym registration with a server-timed trial, owner-managed invitations, member records, digital passes, check-ins, physical membership payments and gym branding. The owner can subscribe monthly or annually through Google Play and RevenueCat. One subscription covers one gym workspace.

The production Flutter application lives at the repository root. Run `flutter pub get` and `flutter test` there. The nested `gymflow_white_label_flutter/` directory contains an earlier prototype. Firebase Functions and emulator checks are in `functions/`.

[Android release, Firebase migration and subscription setup](PLAY_RELEASE.md)
