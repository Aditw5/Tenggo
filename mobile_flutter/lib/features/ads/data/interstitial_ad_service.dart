import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../core/config/app_config.dart';

final interstitialAdServiceProvider = Provider<InterstitialAdService>((ref) {
  return InterstitialAdService();
});

class InterstitialAdService {
  static DateTime? _lastShownAt;
  bool _loading = false;

  Future<void> maybeShow({required bool isPremium}) async {
    if (isPremium || _loading || !_cooldownPassed) {
      return;
    }

    _loading = true;
    await InterstitialAd.load(
      adUnitId: AppConfig.admobInterstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _lastShownAt = DateTime.now();
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
            onAdFailedToShowFullScreenContent: (ad, _) => ad.dispose(),
          );
          ad.show();
        },
        onAdFailedToLoad: (_) {
          _loading = false;
        },
      ),
    );
  }

  bool get _cooldownPassed {
    final lastShownAt = _lastShownAt;
    if (lastShownAt == null) {
      return true;
    }
    return DateTime.now().difference(lastShownAt) >=
        const Duration(minutes: AppConfig.interstitialCooldownMinutes);
  }
}
