class AppConfig {
  static const appName = 'Tenggo';

  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api',
  );

  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  static const premiumMonthlyProductId = String.fromEnvironment(
    'PREMIUM_MONTHLY_PRODUCT_ID',
    defaultValue: 'tenggo_premium_monthly',
  );

  static const premiumYearlyProductId = String.fromEnvironment(
    'PREMIUM_YEARLY_PRODUCT_ID',
    defaultValue: 'tenggo_premium_yearly',
  );

  static const admobBannerAdUnitId = String.fromEnvironment(
    'ADMOB_BANNER_AD_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/6300978111',
  );

  static const admobInterstitialAdUnitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_AD_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );

  static const interstitialCooldownMinutes = int.fromEnvironment(
    'INTERSTITIAL_COOLDOWN_MINUTES',
    defaultValue: 4,
  );
}
