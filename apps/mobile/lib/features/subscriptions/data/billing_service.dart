import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/config/app_config.dart';
import '../../../core/providers.dart';
import '../../../core/security/log_redactor.dart';

/// A purchasable package with the price string exactly as returned by the
/// store (already localized and in the user's currency).
class StorePackage {
  const StorePackage({
    required this.id,
    required this.period,
    required this.priceString,
    required this.productId,
    this.introOffer,
    this.native,
  });

  final String id;
  final String period; // monthly | annual
  final String priceString;
  final String productId;
  final String? introOffer; // e.g. "7-day free trial" from the store
  final Package? native;
}

enum PurchaseOutcome { success, cancelled, pending, failed, notConfigured }

abstract class BillingService {
  bool get isAvailable;
  Future<void> init(String? appUserId);
  Future<void> identify(String? appUserId);
  Future<List<StorePackage>> packages();
  Future<PurchaseOutcome> purchase(StorePackage p);
  Future<bool> restore();
  Future<String?> managementUrl();
}

final billingServiceProvider = Provider<BillingService>((ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.hasBilling) return const UnavailableBillingService();
  return RevenueCatBillingService(config);
});

/// Used when RevenueCat keys aren't configured. The paywall clearly states
/// that subscriptions are unavailable; nothing pretends to charge.
class UnavailableBillingService implements BillingService {
  const UnavailableBillingService();
  @override
  bool get isAvailable => false;
  @override
  Future<void> init(String? appUserId) async {}
  @override
  Future<void> identify(String? appUserId) async {}
  @override
  Future<List<StorePackage>> packages() async => const [];
  @override
  Future<PurchaseOutcome> purchase(StorePackage p) async =>
      PurchaseOutcome.notConfigured;
  @override
  Future<bool> restore() async => false;
  @override
  Future<String?> managementUrl() async => null;
}

class RevenueCatBillingService implements BillingService {
  RevenueCatBillingService(this.config);

  final AppConfig config;
  bool _configured = false;

  @override
  bool get isAvailable => true;

  @override
  Future<void> init(String? appUserId) async {
    if (_configured) return;
    final key = Platform.isIOS
        ? config.revenueCatAppleKey
        : config.revenueCatGoogleKey;
    if (key.isEmpty) return;
    final c = PurchasesConfiguration(key)..appUserID = appUserId;
    await Purchases.configure(c);
    _configured = true;
    if (_pendingUser case final id?) await identify(id);
  }

  String? _pendingUser;

  /// Links purchases to the Supabase user id so the server webhook can
  /// attribute them. Calls before [init] are applied once configured.
  @override
  Future<void> identify(String? appUserId) async {
    _pendingUser = appUserId;
    if (!_configured) return;
    if (appUserId == null) {
      if (!(await Purchases.isAnonymous)) await Purchases.logOut();
    } else {
      await Purchases.logIn(appUserId);
    }
  }

  @override
  Future<List<StorePackage>> packages() async {
    if (!_configured) return const [];
    final offerings = await Purchases.getOfferings();
    final current = offerings.current;
    if (current == null) return const [];
    final out = <StorePackage>[];
    for (final p in current.availablePackages) {
      final period = switch (p.packageType) {
        PackageType.monthly => 'monthly',
        PackageType.annual => 'annual',
        _ => null,
      };
      if (period == null) continue;
      final intro = p.storeProduct.introductoryPrice;
      out.add(
        StorePackage(
          id: p.identifier,
          period: period,
          priceString: p.storeProduct.priceString,
          productId: p.storeProduct.identifier,
          introOffer: intro == null
              ? null
              : '${intro.periodNumberOfUnits} ${intro.periodUnit.name.toLowerCase()} · ${intro.priceString}',
          native: p,
        ),
      );
    }
    return out;
  }

  @override
  Future<PurchaseOutcome> purchase(StorePackage p) async {
    if (!_configured || p.native == null) return PurchaseOutcome.notConfigured;
    try {
      final result = await Purchases.purchase(
        PurchaseParams.package(p.native!),
      );
      final active = result.customerInfo.entitlements.active.containsKey(
        config.entitlementId,
      );
      // Server is authoritative: ask the backend to verify with RevenueCat.
      await _syncServer();
      return active ? PurchaseOutcome.success : PurchaseOutcome.pending;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return PurchaseOutcome.cancelled;
      }
      if (code == PurchasesErrorCode.paymentPendingError) {
        return PurchaseOutcome.pending;
      }
      LogRedactor.log('purchase failed: $code');
      return PurchaseOutcome.failed;
    }
  }

  @override
  Future<bool> restore() async {
    if (!_configured) return false;
    final info = await Purchases.restorePurchases();
    await _syncServer();
    return info.entitlements.active.containsKey(config.entitlementId);
  }

  @override
  Future<String?> managementUrl() async {
    if (!_configured) return null;
    final info = await Purchases.getCustomerInfo();
    return info.managementURL;
  }

  Future<void> _syncServer() async {
    if (!config.hasBackend) return;
    try {
      await sb.Supabase.instance.client.functions.invoke('sync-subscription');
    } catch (e) {
      // Webhook will still update the entitlement; this is a fast path.
      LogRedactor.log('sync-subscription failed: $e');
    }
  }
}
