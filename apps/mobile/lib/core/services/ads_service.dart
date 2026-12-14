import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Advertising abstraction, prepared but **not active**.
///
/// VoiceMind ships without any ad SDK. If ads are ever introduced for Free
/// users, implement [AdsService] behind this interface. Rules:
/// * never for Pro users (Pro promises "no ads");
/// * never targeted using user content (transcripts, notes, tasks);
/// * requires consent flows (ATT on iOS, UMP/GDPR) and updated privacy labels.
abstract class AdsService {
  bool get isActive;

  /// Whether an ad slot may be shown for a user with [isPro].
  bool canShowAds({required bool isPro});
}

class NoAdsService implements AdsService {
  const NoAdsService();

  @override
  bool get isActive => false;

  @override
  bool canShowAds({required bool isPro}) => false;
}

final adsServiceProvider = Provider<AdsService>((ref) => const NoAdsService());
