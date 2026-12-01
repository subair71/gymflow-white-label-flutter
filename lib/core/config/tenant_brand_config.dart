import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    this.isDarkMode = false,
  });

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
      primaryContainerColor: primaryContainerColor ?? this.primaryContainerColor,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }

  String formatMoney(num amount) {
    return '$currencySymbol${amount.toStringAsFixed(0)}';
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
  TenantBrandConfig build() => TenantBrandConfig.ultimateFitness;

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
}

final tenantBrandProvider =
    NotifierProvider<TenantBrandNotifier, TenantBrandConfig>(
  TenantBrandNotifier.new,
);
