# Arquitetura do Package int_admob

## Visão Geral

O package `int_admob` implementa uma solução completa para integração com Google AdMob em aplicações Flutter, seguindo uma arquitetura singleton para gerenciamento centralizado de anúncios.

## Estrutura do Package

```
lib/
├── int_admob.dart                 # Ponto de entrada principal
├── src/
│   ├── core/
│   │   ├── ad_manager.dart        # Singleton central de gerenciamento
│   │   ├── ad_config.dart         # Configurações de anúncios
│   │   ├── ad_state.dart          # Gerenciamento de estado
│   │   └── ad_logger.dart         # Sistema de logging
│   ├── enums/
│   │   ├── ad_size.dart           # Enum de tamanhos de banner
│   │   ├── ad_status.dart         # Enum de status de anúncios
│   │   └── ad_environment.dart    # Enum de ambientes
│   ├── models/
│   │   ├── ad_response.dart       # Modelo de resposta de anúncios
│   │   ├── ad_callback.dart       # Modelo de callbacks
│   │   └── ad_error.dart          # Modelo de erros
│   ├── widgets/
│   │   ├── ad_banner.dart         # Widget de banner
│   │   ├── adaptive_banner.dart   # Widget de banner adaptativo
│   │   └── fallback_widget.dart   # Widget de fallback
│   ├── services/
│   │   ├── banner_service.dart    # Serviço de banners
│   │   ├── interstitial_service.dart # Serviço de interstitial
│   │   ├── rewarded_service.dart  # Serviço de rewarded interstitial
│   │   └── open_ad_service.dart   # Serviço de Open Ads
│   └── utils/
│       ├── ad_cache.dart          # Sistema de cache
│       ├── frequency_controller.dart # Controle de frequência
│       └── exception_handler.dart  # Tratamento de exceções
```

## Arquitetura Singleton

```mermaid
graph TD
    A[AdManager Singleton] --> B[AdConfig]
    A --> C[AdState]
    A --> D[AdLogger]
    A --> E[BannerService]
    A --> F[InterstitialService]
    A --> G[RewardedService]
    A --> H[OpenAdService]
    A --> I[AdCache]
    A --> J[FrequencyController]
    
    E --> K[BannerWidget]
    F --> L[InterstitialController]
    G --> M[RewardedController]
    H --> N[OpenAdController]
```

## Fluxo de Carregamento de Anúncios

```mermaid
sequenceDiagram
    participant App as Aplicação
    participant AM as AdManager
    participant Service as AdService
    participant Cache as AdCache
    participant Google as Google AdMob
    
    App->>AM: solicitarAnuncio()
    AM->>Cache: verificarCache()
    alt Cache válido
        Cache-->>AM: retornarAnuncio()
    else Cache inválido
        AM->>Service: carregarAnuncio()
        Service->>Google: requestAd()
        Google-->>Service: adResponse
        Service->>Cache: atualizarCache()
        Service-->>AM: retornarAnuncio()
    end
    AM-->>App: anuncioPronto()
```

## Sistema de Callbacks

```mermaid
graph LR
    A[Evento do Anúncio] --> B[AdService]
    B --> C[AdCallback]
    C --> D[onAdLoaded]
    C --> E[onAdFailedToLoad]
    C --> F[onAdOpened]
    C --> G[onAdClosed]
    C --> H[onAdDismissed]
    C --> I[onRewarded]
    C --> J[onFallback]
```

## Gerenciamento de Estado

O sistema de estado acompanha o ciclo de vida dos anúncios:

- **INITIALIZING**: Anúncio sendo inicializado
- **LOADING**: Anúncio sendo carregado
- **READY**: Anúncio pronto para exibição
- **SHOWING**: Anúncio sendo exibido
- **FAILED**: Falha no carregamento/exibição
- **DISMISSED**: Anúncio fechado pelo usuário

## Configuração de IDs por Plataforma

```dart
class AdConfig {
  final Map<String, String> androidIds;
  final Map<String, String> iosIds;
  final AdEnvironment environment;
  
  // Exemplo de configuração:
  // androidIds: {
  //   'banner': 'ca-app-pub-xxx/xxx',
  //   'interstitial': 'ca-app-pub-xxx/xxx',
  //   'rewarded': 'ca-app-pub-xxx/xxx',
  //   'open_ad': 'ca-app-pub-xxx/xxx',
  // }
}
```

## Sistema de Pré-carregamento Híbrido

1. **Automático**: Anúncios básicos pré-carregados na inicialização
2. **Manual**: Métodos para pré-carregar anúncios específicos sob demanda
3. **Inteligente**: Cache automático baseado em padrões de uso

## Tratamento de Fallback

```mermaid
graph TD
    A[Solicitar Anúncio] --> B{Anúncio Disponível?}
    B -->|Sim| C[Exibir Anúncio]
    B -->|Não| D[Executar Callback de Fallback]
    D --> E{Implementação Padrão?}
    E -->|Sim| F[Esconder Espaço]
    E -->|Não| G[Executar Callback Personalizado]
```

## Controle de Frequência

Sistema para evitar sobrecarga de requisições:

- Limitação de requisições por minuto
- Backoff exponencial para falhas
- Controle por tipo de anúncio
- Configuração ajustável

## Sistema de Logging

Níveis de log configuráveis:

- **DEBUG**: Informações detalhadas para desenvolvimento
- **INFO**: Eventos importantes do ciclo de vida
- **WARNING**: Problemas não críticos
- **ERROR**: Falhas que afetam a funcionalidade

## Exemplo de Uso Básico

```dart
// Inicialização
await AdManager.instance.initialize(
  config: AdConfig(
    androidIds: {
      'banner': 'ca-app-pub-xxx/xxx',
      'interstitial': 'ca-app-pub-xxx/xxx',
      'rewarded': 'ca-app-pub-xxx/xxx',
      'open_ad': 'ca-app-pub-xxx/xxx',
    },
    iosIds: {
      'banner': 'ca-app-pub-xxx/xxx',
      'interstitial': 'ca-app-pub-xxx/xxx',
      'rewarded': 'ca-app-pub-xxx/xxx',
      'open_ad': 'ca-app-pub-xxx/xxx',
    },
    environment: AdEnvironment.production,
  ),
);

// Banner
AdBanner(
  adSize: AdSize.banner,
  onFallback: () => Container(height: 50),
)

// Interstitial
AdManager.instance.showInterstitial(
  onDismissed: () => Navigator.pop(context),
  onFailed: (error) => print('Falha: $error'),
);

// Rewarded Interstitial
AdManager.instance.showRewardedInterstitial(
  onRewarded: (reward) => print('Recompensa: $reward'),
  onDismissed: () => Navigator.pop(context),
);