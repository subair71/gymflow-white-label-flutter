import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

final subscriptionServiceProvider = Provider((ref) => SubscriptionService());

class SubscriptionService {
  static const _key = String.fromEnvironment('REVENUECAT_ANDROID_KEY');
  static const entitlementId = 'pro_gym';

  Future<List<Package>> packages(String gym) async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        _key.isEmpty) {
      return [];
    }
    if (!await Purchases.isConfigured) {
      await Purchases.configure(PurchasesConfiguration(_key)..appUserID = gym);
    } else if (await Purchases.appUserID != gym) {
      await Purchases.logIn(gym);
    }
    final offering = (await Purchases.getOfferings()).current;
    return [
      if (offering?.monthly != null) offering!.monthly!,
      if (offering?.annual != null) offering!.annual!
    ];
  }

  Future<void> checkout(String gym, Package? package) async {
    if (await Purchases.appUserID != gym) {
      throw StateError('Gym account changed. Reopen subscriptions.');
    }
    if (package == null) {
      await Purchases.restorePurchases();
    } else {
      await Purchases.purchase(PurchaseParams.package(package));
    }
    await FirebaseFunctions.instance
        .httpsCallable('refreshGymSubscription')
        .call();
  }
}
