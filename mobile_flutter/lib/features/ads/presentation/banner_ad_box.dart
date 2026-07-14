import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../core/config/app_config.dart';
import '../../auth/presentation/auth_controller.dart';

class BannerAdBox extends ConsumerStatefulWidget {
  const BannerAdBox({super.key});

  @override
  ConsumerState<BannerAdBox> createState() => _BannerAdBoxState();
}

class _BannerAdBoxState extends ConsumerState<BannerAdBox> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = ref.watch(authControllerProvider).isPremium;
    if (isPremium) {
      return const SizedBox.shrink();
    }

    final ad = _ad;
    if (!_loaded || ad == null) {
      return const SizedBox(height: 0);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: SizedBox(
          width: ad.size.width.toDouble(),
          height: ad.size.height.toDouble(),
          child: AdWidget(ad: ad),
        ),
      ),
    );
  }

  void _load() {
    _ad = BannerAd(
      adUnitId: AppConfig.admobBannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) {
            setState(() => _loaded = true);
          }
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
        },
      ),
    )..load();
  }
}
