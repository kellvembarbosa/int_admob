# Especificações Técnicas - int_admob

## Dependências Necessárias

### pubspec.yaml
```yaml
dependencies:
  flutter:
    sdk: flutter
  google_mobile_ads: ^5.1.0
  shared_preferences: ^2.2.3
  package_info_plus: ^8.0.2

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0
  mockito: ^5.4.4
  build_runner: ^2.4.9
```

## APIs Principais

### 1. AdManager (Singleton)

```dart
class AdManager {
  static AdManager get instance;
  
  Future<void> initialize({
    required AdConfig config,
    bool enableLogging = true,
    LogLevel logLevel = LogLevel.info,
  });
  
  // Métodos de configuração
  void updateConfig(AdConfig config);
  AdConfig get config;
  
  // Métodos de pré-carregamento
  Future<void> preloadAllAds();
  Future<void> preloadBanner();
  Future<void> preloadInterstitial();
  Future<void> preloadRewardedInterstitial();
  Future<void> preloadOpenAd();
  
  // Métodos de exibição
  Future<bool> showInterstitial({
    VoidCallback? onDismissed,
    Function(AdError)? onFailed,
  });
  
  Future<bool> showRewardedInterstitial({
    Function(RewardItem)? onRewarded,
    VoidCallback? onDismissed,
    Function(AdError)? onFailed,
  });
  
  Future<bool> showOpenAd({
    VoidCallback? onDismissed,
    Function(AdError)? onFailed,
  });
  
  // Métodos de estado
  AdStatus getBannerStatus();
  AdStatus getInterstitialStatus();
  AdStatus getRewardedInterstitialStatus();
  AdStatus getOpenAdStatus();
  
  // Métodos utilitários
  void clearCache();
  Future<void> dispose();
}
```

### 2. AdConfig

```dart
class AdConfig {
  final Map<AdUnitType, String> androidIds;
  final Map<AdUnitType, String> iosIds;
  final AdEnvironment environment;
  final Duration cacheTimeout;
  final int maxRetries;
  final Duration retryDelay;
  final FrequencyControlConfig frequencyControl;
  final bool enableAutoPreload;
  final Duration interstitialShowInterval;

  AdConfig({
    required Map<AdUnitType, String> androidIds,
    required Map<AdUnitType, String> iosIds,
    this.environment = AdEnvironment.production,
    this.cacheTimeout = const Duration(hours: 1),
    this.maxRetries = 3,
    this.retryDelay = const Duration(seconds: 5),
    this.frequencyControl = const FrequencyControlConfig(),
    this.enableAutoPreload = true,
    this.interstitialShowInterval = const Duration(seconds: 30),
  })  : androidIds = Map.unmodifiable(androidIds),
        iosIds = Map.unmodifiable(iosIds);

  factory AdConfig.withDefaults({
    required AdEnvironment environment,
    Map<AdUnitType, String>? androidOverrides,
    Map<AdUnitType, String>? iosOverrides,
    Duration cacheTimeout = const Duration(hours: 1),
    int maxRetries = 3,
    Duration retryDelay = const Duration(seconds: 5),
    FrequencyControlConfig frequencyControl = const FrequencyControlConfig(),
    bool enableAutoPreload = true,
    Duration interstitialShowInterval = const Duration(seconds: 30),
  });

  String getAdUnitIdByType(AdUnitType adType, {AdPlatform? platform});

  @Deprecated('Use getAdUnitIdByType')
  String getAdUnitId(String adType);
}

class FrequencyControlConfig {
  final int maxRequestsPerMinute;
  final int maxRequestsPerHour;
  final int maxRequestsPerDay;
  final Duration backoffBaseDelay;
  final double backoffMultiplier;
  final Duration maxBackoffDelay;
  
  const FrequencyControlConfig({
    this.maxRequestsPerMinute = 5,
    this.maxRequestsPerHour = 50,
    this.maxRequestsPerDay = 500,
    this.backoffBaseDelay = const Duration(seconds: 1),
    this.backoffMultiplier = 2.0,
    this.maxBackoffDelay = const Duration(minutes: 5),
  });
}
```

### 3. Enums

```dart
enum AdSize {
  banner('BANNER', 320, 50),
  largeBanner('LARGE_BANNER', 320, 100),
  mediumRectangle('MEDIUM_RECTANGLE', 300, 250),
  fullBanner('FULL_BANNER', 468, 60),
  leaderboard('LEADERBOARD', 728, 90),
  adaptive('ADAPTIVE', null, null);
  
  const AdSize(this.name, this.width, this.height);
  final String name;
  final double? width;
  final double? height;
}

enum AdStatus {
  uninitialized,
  initializing,
  loading,
  ready,
  showing,
  failed,
  dismissed,
}

enum AdEnvironment {
  test,
  production,
}

enum LogLevel {
  debug,
  info,
  warning,
  error,
  none,
}
```

### 4. Widgets de Banner

```dart
class AdBanner extends StatefulWidget {
  final AdSize adSize;
  String? adUnitId;
  final Widget? fallbackWidget;
  final VoidCallback? onFallback;
  final Function(AdError)? onAdFailedToLoad;
  final VoidCallback? onAdLoaded;
  final bool keepAlive;
  final EdgeInsets? margin;
  final Decoration? decoration;
  
  const AdBanner({
    Key? key,
    required this.adSize,
    this.adUnitId,
    this.fallbackWidget,
    this.onFallback,
    this.onAdFailedToLoad,
    this.onAdLoaded,
    this.keepAlive = true,
    this.margin,
    this.decoration,
  }) : super(key: key);
}

class AdaptiveBanner extends StatelessWidget {
  final String? adUnitId;
  final Widget? fallbackWidget;
  final VoidCallback? onFallback;
  final Function(AdError)? onAdFailedToLoad;
  final VoidCallback? onAdLoaded;
  final BoxConstraints? constraints;
  final bool keepAlive;
  final EdgeInsets? margin;
  final Decoration? decoration;
  
  const AdaptiveBanner({
    Key? key,
    this.adUnitId,
    this.fallbackWidget,
    this.onFallback,
    this.onAdFailedToLoad,
    this.onAdLoaded,
    this.constraints,
    this.keepAlive = true,
    this.margin,
    this.decoration,
  }) : super(key: key);
}
```

### 5. Modelos de Dados

```dart
class AdResponse {
  final bool success;
  final dynamic ad;
  final AdError? error;
  final DateTime timestamp;
  
  const AdResponse({
    required this.success,
    this.ad,
    this.error,
    required this.timestamp,
  });
}

class AdError {
  final String code;
  final String message;
  final String domain;
  final AdType? adType;
  
  const AdError({
    required this.code,
    required this.message,
    required this.domain,
    this.adType,
  });
  
  @override
  String toString() => 'AdError($code): $message';
}

class RewardItem {
  final int amount;
  final String type;
  
  const RewardItem({
    required this.amount,
    required this.type,
  });
}

class AdCallback {
  final VoidCallback? onAdLoaded;
  final Function(AdError)? onAdFailedToLoad;
  final VoidCallback? onAdOpened;
  final VoidCallback? onAdClosed;
  final VoidCallback? onAdDismissed;
  final VoidCallback? onAdImpression;
  final Function(RewardItem)? onRewarded;
  final VoidCallback? onFallback;
  
  const AdCallback({
    this.onAdLoaded,
    this.onAdFailedToLoad,
    this.onAdOpened,
    this.onAdClosed,
    this.onAdDismissed,
    this.onAdImpression,
    this.onRewarded,
    this.onFallback,
  });
}
```

### 6. Sistema de Cache

```dart
class AdCache {
  static AdCache get instance;
  
  Future<void> storeAd(String key, dynamic ad, Duration timeout);
  Future<dynamic?> getAd(String key);
  Future<void> removeAd(String key);
  Future<void> clearCache();
  Future<bool> isAdValid(String key);
  Map<String, dynamic> getCacheStats();
}
```

### 7. Controle de Frequência

```dart
class FrequencyController {
  static FrequencyController get instance;
  
  Future<bool> canMakeRequest(String adType);
  void recordRequest(String adType, bool success);
  void recordImpression(String adType);
  Duration getNextRequestDelay(String adType);
  void reset();
  Map<String, dynamic> getStats();
}
```

### 8. Sistema de Logging

```dart
class AdLogger {
  static AdLogger get instance;
  
  void initialize({
    required LogLevel level,
    bool enabled = true,
  });
  
  void debug(String message, [Object? error, StackTrace? stackTrace]);
  void info(String message, [Object? error, StackTrace? stackTrace]);
  void warning(String message, [Object? error, StackTrace? stackTrace]);
  void error(String message, [Object? error, StackTrace? stackTrace]);
  
  void logAdEvent(String adType, String event, [Map<String, dynamic>? data]);
  void logPerformance(String operation, Duration duration, [Map<String, dynamic>? data]);
}
```

## IDs de Anúncios de Teste

```dart
class TestAdIds {
  static const String androidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String androidInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String androidRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const String androidRewardedInterstitial = 'ca-app-pub-3940256099942544/5354046379';
  static const String androidOpenAd = 'ca-app-pub-3940256099942544/9257395921';
  
  static const String iosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String iosInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const String iosRewarded = 'ca-app-pub-3940256099942544/1712485313';
  static const String iosRewardedInterstitial = 'ca-app-pub-3940256099942544/6978759866';
  static const String iosOpenAd = 'ca-app-pub-3940256099942544/5575463023';
}
```

## Configuração de Platform-Specific

### Android (android/app/src/main/AndroidManifest.xml)
```xml
<manifest>
  <application>
    <!-- AdMob App ID -->
    <meta-data
      android:name="com.google.android.gms.ads.APPLICATION_ID"
      android:value="ca-app-pub-xxxxxxxx~xxxxxxxx"/>
      
    <!-- Ad Activity -->
    <activity
      android:name="com.google.android.gms.ads.AdActivity"
      android:configChanges="keyboard|keyboardHidden|orientation|screenLayout|uiMode|screenSize|smallestScreenSize"
      android:theme="@android:style/Theme.Translucent.NoTitleBar"
      android:exported="false" />
  </application>
  
  <!-- Permissions -->
  <uses-permission android:name="android.permission.INTERNET" />
  <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
</manifest>
```

### iOS (ios/Runner/Info.plist)
```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-xxxxxxxx~xxxxxxxx</string>
<key>SKAdNetworkItems</key>
<array>
  <dict>
    <key>SKAdNetworkIdentifier</key>
    <string>cstr6suwn9.skadnetwork</string>
  </dict>
  <!-- Outros SKAdNetwork IDs... -->
</array>
```

## Exemplos de Uso Avançado

### Configuração Completa
```dart
await AdManager.instance.initialize(
  config: AdConfig(
    androidIds: {
      AdUnitType.banner: 'ca-app-pub-xxx/xxx',
      AdUnitType.interstitial: 'ca-app-pub-xxx/xxx',
      AdUnitType.rewarded: 'ca-app-pub-xxx/xxx',
      AdUnitType.rewardedInterstitial: 'ca-app-pub-xxx/xxx',
      AdUnitType.appOpen: 'ca-app-pub-xxx/xxx',
    },
    iosIds: {
      AdUnitType.banner: 'ca-app-pub-xxx/xxx',
      AdUnitType.interstitial: 'ca-app-pub-xxx/xxx',
      AdUnitType.rewarded: 'ca-app-pub-xxx/xxx',
      AdUnitType.rewardedInterstitial: 'ca-app-pub-xxx/xxx',
      AdUnitType.appOpen: 'ca-app-pub-xxx/xxx',
    },
    environment: AdEnvironment.test,
    cacheTimeout: Duration(minutes: 30),
    maxRetries: 5,
    retryDelay: Duration(seconds: 3),
    frequencyControl: FrequencyControlConfig(
      maxRequestsPerMinute: 3,
      maxRequestsPerHour: 30,
      backoffMultiplier: 1.5,
    ),
    enableAutoPreload: true,
  ),
  enableLogging: true,
  logLevel: LogLevel.debug,
);
```

### Banner com Configuração Avançada
```dart
AdBanner(
  adSize: AdSize.mediumRectangle,
  margin: EdgeInsets.all(16),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(8),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.1),
        blurRadius: 4,
        offset: Offset(0, 2),
      ),
    ],
  ),
  onAdLoaded: () => print('Banner carregado'),
  onAdFailedToLoad: (error) => print('Erro: $error'),
  onFallback: () => Container(
    height: 250,
    child: Center(
      child: Text('Espaço para anúncio'),
    ),
  ),
)
```

### Controle Manual de Pré-carregamento
```dart
// Pré-carregar anúncio interstitial
await AdManager.instance.preloadInterstitial();

// Verificar status
if (AdManager.instance.getInterstitialStatus() == AdStatus.ready) {
  await AdManager.instance.showInterstitial(
    onDismissed: () {
      // Navegar para próxima tela
      Navigator.pushReplacementNamed(context, '/next-screen');
    },
    onFailed: (error) {
      // Mostrar mensagem de erro ou navegar assim mesmo
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível exibir o anúncio')),
      );
      Navigator.pushReplacementNamed(context, '/next-screen');
    },
  );
} else {
  // Anúncio não está pronto, navegar diretamente
  Navigator.pushReplacementNamed(context, '/next-screen');
}
