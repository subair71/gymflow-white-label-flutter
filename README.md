# GymFlow for Android

GymFlow is a multi-tenant Flutter app for gym owners, staff, trainers and members. The Play launch flow covers gym registration with a server-timed trial, owner-managed invitations, member records, digital passes, check-ins, physical membership payments and gym branding. The owner can subscribe monthly or annually through Google Play and RevenueCat. One subscription covers one gym workspace.

The production Flutter application lives at the repository root. Run `flutter pub get` and `flutter test` there. The nested `gymflow_white_label_flutter/` directory contains an earlier prototype. Firebase Functions and emulator checks are in `functions/`.

[Android release, Firebase migration and subscription setup](PLAY_RELEASE.md)

### Independent branch subscriptions

Owners use **Account → My branches** to create or switch locations. Each branch has its own tenant, staff invitations, member directory, receipts and access deadline. Existing gyms keep their original tenant and RevenueCat customer ID. An additional branch starts with billing required. Opening it does not transfer the original branch's trial or paid access.

Configure the original RevenueCat offering with the existing `pro_gym` entitlement. For the second location configure the offering `gymflow_branch_2` and entitlement `pro_gym_branch_2`; use the same numbered convention for each additional slot. Each slot needs a distinct Google Play subscription product with its monthly and annual packages. Keep the original offering as the project's current offering. The owner checks out under the original gym's RevenueCat customer identity. Each entitlement activates only its assigned branch. Configure these products and test purchases on the closed-test backend before release.
