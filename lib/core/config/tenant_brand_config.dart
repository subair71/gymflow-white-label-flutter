import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../cache/local_cache_service.dart';
import '../firebase/firestore_paths.dart';

@immutable
class TenantBrandConfig {
  final String tenantId;
  final String gymName;
  final String branchName;
  final String shiftStatus;
  final String memberIdPrefix;
  final String currencySymbol;
  final String localeCode;
  final String slug;
  final Color primaryColor;
  final Color primaryContainerColor;
  final String? logoUrl;
  final String subscriptionStatus; // trial | active | expired
  final DateTime? trialEndsAt;
  final bool isDarkMode;

  const TenantBrandConfig({
    required this.tenantId,
    required this.gymName,
    required this.branchName,
    required this.shiftStatus,
    required this.memberIdPrefix,
    required this.currencySymbol,
    required this.localeCode,
    required this.slug,
    required this.primaryColor,
    required this.primaryContainerColor,
    this.logoUrl,
    this.subscriptionStatus = 'trial',
    this.trialEndsAt,
    this.isDarkMode = false,
  });

  bool get hasActiveAccess {
    if (subscriptionStatus == 'active') return true;
    if (subscriptionStatus == 'trial') {
      if (trialEndsAt == null) return true;
      return trialEndsAt!.isAfter(DateTime.now());
    }
    return false;
  }

  TenantBrandConfig copyWith({
    String? tenantId,
    String? gymName,
    String? branchName,
    String? shiftStatus,
    String? memberIdPrefix,
    String? currencySymbol,
    String? localeCode,
    String? slug,
    Color? primaryColor,
    Color? primaryContainerColor,
    String? logoUrl,
    String? subscriptionStatus,
    DateTime? trialEndsAt,
    bool? isDarkMode,
  }) {
    return TenantBrandConfig(
      tenantId: tenantId ?? this.tenantId,
      gymName: gymName ?? this.gymName,
      branchName: branchName ?? this.branchName,
      shiftStatus: shiftStatus ?? this.shiftStatus,
      memberIdPrefix: memberIdPrefix ?? this.memberIdPrefix,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      localeCode: localeCode ?? this.localeCode,
      slug: slug ?? this.slug,
      primaryColor: primaryColor ?? this.primaryColor,
      primaryContainerColor:
          primaryContainerColor ?? this.primaryContainerColor,
      logoUrl: logoUrl ?? this.logoUrl,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      trialEndsAt: trialEndsAt ?? this.trialEndsAt,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }

  String formatMoney(num amount) {
    return '$currencySymbol${amount.toStringAsFixed(0)}';
  }

  Map<String, dynamic> toJson() => {
        'tenantId': tenantId,
        'gymName': gymName,
        'branchName': branchName,
        'shiftStatus': shiftStatus,
        'memberIdPrefix': memberIdPrefix,
        'currencySymbol': currencySymbol,
        'localeCode': localeCode,
        'slug': slug,
        'primaryColorHex': primaryColor.toARGB32(),
        'primaryContainerHex': primaryContainerColor.toARGB32(),
        'logoUrl': logoUrl,
        'subscriptionStatus': subscriptionStatus,
        'trialEndsAt': trialEndsAt?.toIso8601String(),
      };

  factory TenantBrandConfig.fromJson(Map<String, dynamic> json) {
    final primaryHex = json['primaryColorHex'] as int? ?? 0xFFA1000C;
    final containerHex = json['primaryContainerHex'] as int? ?? 0xFFC81E1E;
    final trialRaw = json['trialEndsAt'] as String?;
    return TenantBrandConfig(
      tenantId: json['tenantId'] as String? ?? 'default',
      gymName: json['gymName'] as String? ?? 'GymFlow Fitness',
      branchName: json['branchName'] as String? ?? 'Main Branch',
      shiftStatus: json['shiftStatus'] as String? ?? 'Open today',
      memberIdPrefix: json['memberIdPrefix'] as String? ?? 'GF',
      currencySymbol: json['currencySymbol'] as String? ?? 'AED ',
      localeCode: json['localeCode'] as String? ?? 'en_US',
      slug: json['slug'] as String? ?? 'gymflow',
      primaryColor: Color(primaryHex),
      primaryContainerColor: Color(containerHex),
      logoUrl: json['logoUrl'] as String?,
      subscriptionStatus: json['subscriptionStatus'] as String? ?? 'trial',
      trialEndsAt: trialRaw != null ? DateTime.tryParse(trialRaw) : null,
    );
  }

  static const ultimateFitness = TenantBrandConfig(
    tenantId: 'uf_kunnamkulam',
    gymName: 'Ultimate Fitness',
    branchName: 'Kunnamkulam Main · Thrissur Rd',
    shiftStatus: 'Morning shift',
    memberIdPrefix: 'UF',
    currencySymbol: '₹',
    localeCode: 'en_IN',
    slug: 'ultimate-fitness-kunnamkulam',
    primaryColor: Color(0xFFA1000C),
    primaryContainerColor: Color(0xFFC81E1E),
  );

  static const ironPeakDubai = TenantBrandConfig(
    tenantId: 'ip_dubai_marina',
    gymName: 'IronPeak Athletics',
    branchName: 'Dubai Marina · Tower B',
    shiftStatus: 'Evening shift',
    memberIdPrefix: 'IP',
    currencySymbol: 'AED ',
    localeCode: 'en_AE',
    slug: 'ironpeak-dubai-marina',
    primaryColor: Color(0xFF00508B),
    primaryContainerColor: Color(0xFF0069B3),
  );

  static const emeraldCore = TenantBrandConfig(
    tenantId: 'ec_kochi',
    gymName: 'Emerald Core Gym',
    branchName: 'Edappally · Kochi',
    shiftStatus: 'All-day access',
    memberIdPrefix: 'EC',
    currencySymbol: '₹',
    localeCode: 'en_IN',
    slug: 'emerald-core-kochi',
    primaryColor: Color(0xFF15803D),
    primaryContainerColor: Color(0xFF166534),
  );
}

class TenantBrandNotifier extends Notifier<TenantBrandConfig> {
  @override
  TenantBrandConfig build() {
    final activeId = LocalCacheService.instance.activeTenantId;
    if (activeId != null) {
      final cached = LocalCacheService.instance.getCachedTenantBrand(activeId);
      if (cached != null) {
        return TenantBrandConfig.fromJson(cached);
      }
    }
    return TenantBrandConfig.ultimateFitness;
  }

  void switchTenant(TenantBrandConfig config) {
    state = config.copyWith(isDarkMode: state.isDarkMode);
  }

  void toggleDarkMode(bool enabled) {
    state = state.copyWith(isDarkMode: enabled);
  }

  void updatePrimaryColor(Color color) {
    state = state.copyWith(
      primaryColor: color,
      primaryContainerColor: color.withValues(alpha: 0.85),
    );
  }

  Future<void> loadTenantFromFirestore(String tenantId) async {
    final cached = LocalCacheService.instance.getCachedTenantBrand(tenantId);
    if (cached != null) {
      state = TenantBrandConfig.fromJson(cached)
          .copyWith(isDarkMode: state.isDarkMode);
    }
    final doc = await FirebaseFirestore.instance
        .doc(FirestorePaths.tenant(tenantId))
        .get();
    final data = doc.data();
    if (data != null) {
      final config = TenantBrandConfig.fromJson({
        ...data,
        'tenantId': tenantId,
      });
      await LocalCacheService.instance.setActiveTenantId(tenantId);
      await LocalCacheService.instance
          .cacheTenantBrand(tenantId, config.toJson());
      state = config.copyWith(isDarkMode: state.isDarkMode);
    }
  }

  Future<void> saveCustomBrand(TenantBrandConfig updated) async {
    state = updated.copyWith(isDarkMode: state.isDarkMode);
    await LocalCacheService.instance.setActiveTenantId(updated.tenantId);
    await LocalCacheService.instance
        .cacheTenantBrand(updated.tenantId, updated.toJson());
    await FirebaseFirestore.instance
        .doc(FirestorePaths.tenant(updated.tenantId))
        .set(updated.toJson(), SetOptions(merge: true));
  }
}

final tenantBrandProvider =
    NotifierProvider<TenantBrandNotifier, TenantBrandConfig>(
  TenantBrandNotifier.new,
);
