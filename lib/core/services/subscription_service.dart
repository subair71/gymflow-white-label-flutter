import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../firebase/firestore_paths.dart';

final subscriptionServiceProvider = Provider<SubscriptionService>((ref) {
  return SubscriptionService(firestore: FirebaseFirestore.instance);
});

class SubscriptionService {
  SubscriptionService({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;
  static const entitlementId = 'pro_gym';

  // Pass via --dart-define=REVENUECAT_ANDROID_KEY=goog_...
  static const _androidApiKey =
      String.fromEnvironment('REVENUECAT_ANDROID_KEY', defaultValue: '');

  bool _configured = false;

  Future<void> init({required String tenantId}) async {
    if (_configured || kIsWeb || _androidApiKey.isEmpty) return;
    final config = PurchasesConfiguration(_androidApiKey)..appUserID = tenantId;
    await Purchases.configure(config);
    _configured = true;
  }

  Future<bool> hasActiveSubscription() async {
    if (!_configured || kIsWeb) return false;
    final info = await Purchases.getCustomerInfo();
    return info.entitlements.active.containsKey(entitlementId);
  }

  Future<List<Package>> fetchPackages() async {
    if (!_configured || kIsWeb) return const [];
    final offerings = await Purchases.getOfferings();
    return offerings.current?.availablePackages ?? const [];
  }

  Future<bool> purchasePackage({
    required Package package,
    required String tenantId,
  }) async {
    final result = await Purchases.purchasePackage(package);
    final active =
        result.customerInfo.entitlements.active.containsKey(entitlementId);
    if (active) {
      await _syncTenantStatus(tenantId, 'active');
    }
    return active;
  }

  Future<bool> restorePurchases({required String tenantId}) async {
    if (!_configured || kIsWeb) return false;
    final info = await Purchases.restorePurchases();
    final active = info.entitlements.active.containsKey(entitlementId);
    if (active) {
      await _syncTenantStatus(tenantId, 'active');
    }
    return active;
  }

  Future<void> _syncTenantStatus(String tenantId, String status) async {
    await _firestore.doc(FirestorePaths.tenant(tenantId)).set({
      'subscriptionStatus': status,
      'subscriptionUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
