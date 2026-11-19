import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'premium_access_service.dart';

/// Centralized AdMob helper.
///
/// Rules:
/// - If user is premium => NEVER show ads.
/// - Interstitial after submit.
/// - Rewarded before review/leaderboard.
/// - Native ad on results / competition review.
class AdMobService {
  AdMobService._();

  static final AdMobService instance = AdMobService._();

  // Your AdMob IDs
  static const String appIdAndroid = 'ca-app-pub-9517118855401927~1322159526';

  static const String resultInterstitial = 'ca-app-pub-9517118855401927/8916890152';
  static const String resultNative = 'ca-app-pub-9517118855401927/3149887726';
  static const String reviewRewarded = 'ca-app-pub-9517118855401927/5560428642';

  // Google provided TEST Ad Unit IDs (safe for development).
  static const String _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testNative = 'ca-app-pub-3940256099942544/2247696110';
  static const String _testRewarded = 'ca-app-pub-3940256099942544/5224354917';

  static String _interstitialId() => kDebugMode ? _testInterstitial : resultInterstitial;
  static String _nativeId() => kDebugMode ? _testNative : resultNative;
  static String _rewardedId() => kDebugMode ? _testRewarded : reviewRewarded;

  static const String _nativeFactoryId = 'tm_native_factory';

  bool _initialized = false;

  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;

  // Small cache to avoid hitting DB frequently.
  bool? _cachedIsPremium;
  DateTime? _premiumFetchedAt;

  Future<void> init() async {
    if (_initialized) return;
    await MobileAds.instance.initialize();
    _initialized = true;
  }

  Future<bool> _isPremium() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return false;

    final now = DateTime.now();
    if (_cachedIsPremium != null && _premiumFetchedAt != null) {
      if (now.difference(_premiumFetchedAt!).inSeconds < 30) {
        return _cachedIsPremium!;
      }
    }

    try {
      final isAdsFree = await PremiumAccessService.instance.isAdsFreeActive();
      _cachedIsPremium = isAdsFree;
      _premiumFetchedAt = now;
      return isAdsFree;
    } catch (_) {
      return false;
    }
  }

  /// Load an interstitial ad.
  Future<void> preloadInterstitial() async {
    if (kIsWeb) return;
    if (await _isPremium()) return;
    if (_interstitial != null) return;

    await init();

    final completer = Completer<void>();
    InterstitialAd.load(
      adUnitId: _interstitialId(),
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          completer.complete();
        },
        onAdFailedToLoad: (err) {
          _interstitial = null;
          completer.complete();
        },
      ),
    );
    return completer.future;
  }

  Future<void> showInterstitialIfAllowed() async {
    if (kIsWeb) return;
    if (await _isPremium()) return;

    await preloadInterstitial();
    final ad = _interstitial;
    if (ad == null) return;

    final completer = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitial = null;
        completer.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        _interstitial = null;
        completer.complete();
      },
    );
    ad.show();
    // Safety: never block navigation forever (some devices hang on ads)
    return completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () {
        try {
          ad.dispose();
        } catch (_) {}
        _interstitial = null;
      },
    );
  }

  Future<void> preloadRewarded() async {
    if (kIsWeb) return;
    if (await _isPremium()) return;
    if (_rewarded != null) return;

    await init();

    final completer = Completer<void>();
    RewardedAd.load(
      adUnitId: _rewardedId(),
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          completer.complete();
        },
        onAdFailedToLoad: (err) {
          _rewarded = null;
          completer.complete();
        },
      ),
    );
    return completer.future;
  }

  Future<void> showRewardedIfAllowed() async {
    if (kIsWeb) return;
    if (await _isPremium()) return;

    await preloadRewarded();
    final ad = _rewarded;
    if (ad == null) return;

    final completer = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewarded = null;
        completer.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        _rewarded = null;
        completer.complete();
      },
    );

    ad.show(onUserEarnedReward: (_, __) {});
    return completer.future;
  }

  /// Create a NativeAd widget. Caller should dispose the returned NativeAd.
  ///
  /// Note: requires Android native factory registered with id [_nativeFactoryId].
  Future<NativeAd?> createNativeAd({required VoidCallback onLoaded}) async {
    if (kIsWeb) return null;
    if (await _isPremium()) return null;
    await init();

    final ad = NativeAd(
      adUnitId: _nativeId(),
      factoryId: _nativeFactoryId,
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (ad) => onLoaded(),
        onAdFailedToLoad: (ad, err) {
          ad.dispose();
        },
      ),
    );
    await ad.load();
    return ad;
  }
}
