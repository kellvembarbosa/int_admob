# IntAdmob

[![pub package](https://img.shields.io/pub/v/int_admob.svg)](https://pub.dev/packages/int_admob)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

Uma solução completa para integração com Google AdMob em aplicações Flutter, com arquitetura singleton para gerenciamento centralizado e eficiente de anúncios.

## Funcionalidades

- ✅ **Suporte a múltiplos tipos de anúncios**: Banner, Interstitial, Interstitial Premiado e App Open Ads
- ✅ **Banners adaptativos**: Ajustam-se dinamicamente ao espaço disponível
- ✅ **Arquitetura Singleton**: Gerenciamento centralizado de anúncios
- ✅ **Cache inteligente**: Reduz tempo de carregamento e melhora performance
- ✅ **Controle de frequência**: Evita sobrecarga de requisições e exibição excessiva de anúncios
- ✅ **Limitador de frequência para interstitial**: Previne exibição de anúncios mais de uma vez em um intervalo configurável
- ✅ **Sistema de callbacks robusto**: Eventos completos do ciclo de vida dos anúncios
- ✅ **Logging detalhado**: Facilita debugging e monitoramento
- ✅ **Configuração por plataforma**: IDs específicos para Android/iOS
- ✅ **Ambientes de teste/produção**: Fácil alternância entre ambientes
- ✅ **Mecanismo de fallback**: Tratamento graceful quando anúncios não estão disponíveis

## Instalação

Adicione ao seu `pubspec.yaml`:

```yaml
dependencies:
  int_admob: ^0.1.0
```

## Configuração

### 1. Android

Adicione ao `android/app/src/main/AndroidManifest.xml`:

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

### 2. iOS

Adicione ao `ios/Runner/Info.plist`:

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

## Uso Básico

### 1. Inicialização

```dart
import 'package:int_admob/int_admob.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await AdManager.instance.initialize(
    config: AdConfig(
      androidIds: {
        AdUnitType.banner: 'ca-app-pub-xxx/xxx',
        AdUnitType.interstitial: 'ca-app-pub-xxx/xxx',
        AdUnitType.rewarded: 'ca-app-pub-xxx/xxx',
        AdUnitType.appOpen: 'ca-app-pub-xxx/xxx',
      },
      iosIds: {
        AdUnitType.banner: 'ca-app-pub-xxx/xxx',
        AdUnitType.interstitial: 'ca-app-pub-xxx/xxx',
        AdUnitType.rewarded: 'ca-app-pub-xxx/xxx',
        AdUnitType.appOpen: 'ca-app-pub-xxx/xxx',
      },
      environment: AdEnvironment.production,
      enableAutoPreload: true,
      // Configura o intervalo mínimo entre anúncios interstitial (padrão: 30 segundos)
      interstitialShowInterval: const Duration(seconds: 30),
    ),
    enableLogging: true,
    logLevel: LogLevel.info,
  );
  
  runApp(MyApp());
}
```

### 2. Banner

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: YourContent()),
        AdBanner(
          adSize: AdSize.banner,
          onFallback: () => Container(
            height: 50,
            child: Text('Espaço reservado'),
          ),
        ),
      ],
    );
  }
}
```

### 3. Interstitial

```dart
void _showInterstitial() async {
  final success = await AdManager.instance.showInterstitial(
    onDismissed: () {
      Navigator.pushReplacementNamed(context, '/next-screen');
    },
    onFailed: (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível exibir o anúncio: ${error.message}')),
      );
      
      // Verifica se foi bloqueado pelo limite de frequência
      if (error.code == 'FREQUENCY_LIMIT') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Aguarde um pouco antes de exibir outro anúncio')),
        );
      }
      
      Navigator.pushReplacementNamed(context, '/next-screen');
    },
  );
  
  if (!success) {
    Navigator.pushReplacementNamed(context, '/next-screen');
  }
}
```

### 4. Interstitial Premiado

```dart
void _showRewardedAd() async {
  final success = await AdManager.instance.showRewardedInterstitial(
    onRewarded: (reward) {
      // Usuário ganhou recompensa
      _addCoins(reward.amount);
      _showMessage('Você ganhou ${reward.amount} ${reward.type}!');
    },
    onDismissed: () {
      // Anúncio fechado
    },
    onFailed: (error) {
      _showMessage('Erro ao carregar anúncio');
    },
  );
}
```

### 5. App Open Ad

```dart
class MyApp extends StatefulWidget {
  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    _showOpenAd();
  }
  
  void _showOpenAd() async {
    await AdManager.instance.showOpenAd(
      onDismissed: () {
        // App open ad fechado
      },
      onFailed: (error) {
        // Erro ao mostrar app open ad
      },
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: HomePage(),
    );
  }
}
```

## Configuração Avançada

### Controle de Frequência

#### Controle de Requisições

```dart
final config = AdConfig(
  // ... outras configurações
  frequencyControl: FrequencyControlConfig(
    maxRequestsPerMinute: 3,
    maxRequestsPerHour: 30,
    maxRequestsPerDay: 300,
    backoffBaseDelay: Duration(seconds: 2),
    backoffMultiplier: 1.5,
    maxBackoffDelay: Duration(minutes: 3),
  ),
);
```

#### Limitador de Frequência para Interstitial

```dart
// Configuração do intervalo mínimo entre anúncios
final config = AdConfig(
  // ... outras configurações
  interstitialShowInterval: Duration(seconds: 30), // Padrão: 30 segundos
);

// Uso normal (respeita o limite de frequência)
await AdManager.instance.showInterstitial();

// Verificação manual do limite
final limiter = InterstitialFrequencyLimiter.instance;
if (limiter.canShowInterstitial()) {
  await AdManager.instance.showInterstitial();
}

// Obtém o tempo restante até poder exibir novamente
final remainingTime = limiter.getInterstitialRemainingTime();
print('Tempo restante: ${remainingTime.inSeconds} segundos');

// Relatório de debug para troubleshooting
final debugReport = limiter.getDebugReport();
print(debugReport);
```

### Cache e Pré-carregamento

```dart
// Pré-carregar anúncios manualmente
await AdManager.instance.preloadAllAds();

// Pré-carregar tipo específico
await AdManager.instance.preloadInterstitial();

// Verificar status
if (AdManager.instance.getInterstitialStatus() == AdStatus.ready) {
  await AdManager.instance.showInterstitial();
}

// Limpar cache
await AdManager.instance.clearCache();
```

### Logging

```dart
// Configurar nível de log
AdLogger.instance.setLevel(LogLevel.debug);

// Log manual
AdLogger.instance.info('Mensagem informativa');
AdLogger.instance.error('Mensagem de erro');

// Estatísticas
final stats = AdManager.instance.getStats();
print('Estatísticas: $stats');
```

## IDs de Anúncios de Teste

Para desenvolvimento, você pode usar os IDs de teste:

```dart
final config = AdConfig(
  environment: AdEnvironment.test, // Usa IDs automaticamente
  // ... ou especifique manualmente
  androidIds: {
    AdUnitType.banner: TestAdIds.androidBanner,
    AdUnitType.interstitial: TestAdIds.androidInterstitial,
    AdUnitType.rewarded: TestAdIds.androidRewarded,
    AdUnitType.rewardedInterstitial: TestAdIds.androidRewardedInterstitial,
    AdUnitType.appOpen: TestAdIds.androidOpenAd,
  },
  iosIds: {
    AdUnitType.banner: TestAdIds.iosBanner,
    AdUnitType.interstitial: TestAdIds.iosInterstitial,
    AdUnitType.rewarded: TestAdIds.iosRewarded,
    AdUnitType.rewardedInterstitial: TestAdIds.iosRewardedInterstitial,
    AdUnitType.appOpen: TestAdIds.iosOpenAd,
  },
);
```

## Tamanhos de Banner

```dart
// Tamanhos padrão
AdSize.banner           // 320x50
AdSize.largeBanner      // 320x100
AdSize.mediumRectangle  // 300x250
AdSize.fullBanner       // 468x60
AdSize.leaderboard      // 728x90

// Banner adaptativo
AdSize.adaptive         // Ajusta automaticamente
```

## Monitoramento e Debug

```dart
// Verificar status dos anúncios
final bannerStatus = AdManager.instance.getBannerStatus();
final interstitialStatus = AdManager.instance.getInterstitialStatus();

// Escutar mudanças de status
AdManager.instance.getStatusStream(AdUnitType.interstitial).listen((status) {
  print('Status do interstitial: ${status.description}');
});

// Estatísticas detalhadas
final stats = AdManager.instance.getStats();
print('Cache: ${stats['cacheStats']}');
print('Frequência: ${stats['frequencyStats']}');
```

## Boas Práticas

1. **Inicialize cedo**: Chame `AdManager.instance.initialize()` o mais cedo possível
2. **Use pré-carregamento**: Habilite `enableAutoPreload` para melhor performance
3. **Trate falhas**: Sempre implemente callbacks de fallback
4. **Teste ambientes**: Use `AdEnvironment.test` durante desenvolvimento
5. **Monitore logs**: Habilite logging detalhado para debugging
6. **Respeite frequência**: Configure limites adequados para não sobrecarregar usuários

## Exemplo Completo

Veja o diretório `example/` para um aplicativo completo demonstrando todas as funcionalidades.

## Contribuição

Contribuições são bem-vindas! Por favor:

1. Fork o projeto
2. Crie uma branch para sua feature (`git checkout -b feature/amazing-feature`)
3. Commit suas mudanças (`git commit -m 'Add amazing feature'`)
4. Push para a branch (`git push origin feature/amazing-feature`)
5. Abra um Pull Request

## Licença

Este projeto está licenciado sob a Licença MIT - veja o arquivo [LICENSE](LICENSE) para detalhes.

## Suporte

- 📖 [Documentação completa](https://pub.dev/documentation/int_admob/latest/)
- 🐛 [Reportar bugs](https://github.com/example/int_admob/issues)
- 💬 [Discussões](https://github.com/example/int_admob/discussions)
- 📧 [Email de suporte](mailto:support@example.com)

## Changelog

Veja [CHANGELOG.md](CHANGELOG.md) para um histórico de mudanças.
