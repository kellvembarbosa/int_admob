# IDs de Anúncios de Teste do Google AdMob

Este documento contém os IDs de anúncios de teste oficiais do Google AdMob para uso em ambiente de desenvolvimento.

## IDs de Anúncios

### Android

| Tipo de Anúncio | ID de Teste |
|----------------|-------------|
| Banner | `ca-app-pub-3940256099942544/6300978111` |
| Interstitial | `ca-app-pub-3940256099942544/1033173712` |
| Rewarded | `ca-app-pub-3940256099942544/5224354917` |
| Rewarded Interstitial | `ca-app-pub-3940256099942544/6978759866` |
| App Open (native) | `ca-app-pub-3940256099942544/9257395921` |
| App Open (Ad Manager) | `ca-app-pub-3940256099942544/3419835294` |

### iOS

| Tipo de Anúncio | ID de Teste |
|----------------|-------------|
| Banner | `ca-app-pub-3940256099942544/2934735716` |
| Interstitial | `ca-app-pub-3940256099942544/4411468910` |
| Rewarded | `ca-app-pub-3940256099942544/1712485313` |
| Rewarded Interstitial | `ca-app-pub-3940256099942544/6978759866` |
| App Open (native) | `ca-app-pub-3940256099942544/5575463023` |
| App Open (Ad Manager) | `ca-app-pub-3940256099942544/5662855259` |

## IDs de Aplicação

### Android
- **App ID**: `ca-app-pub-3940256099942544~3347511713`

### iOS
- **App ID**: `ca-app-pub-3940256099942544~1458002511`

## Como Usar

### 1. Configuração no AndroidManifest.xml

```xml
<manifest>
    <application>
        <!-- AdMob App ID -->
        <meta-data
            android:name="com.google.android.gms.ads.APPLICATION_ID"
            android:value="ca-app-pub-3940256099942544~3347511713"/>
    </application>
</manifest>
```

### 2. Configuração no Info.plist (iOS)

```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-3940256099942544~1458002511</string>
```

### 3. Configuração no Código Flutter

```dart
await AdManager.instance.initialize(
  config: AdConfig(
    androidIds: {
      AdUnitType.banner: 'ca-app-pub-3940256099942544/6300978111',
      AdUnitType.interstitial: 'ca-app-pub-3940256099942544/1033173712',
      AdUnitType.rewarded: 'ca-app-pub-3940256099942544/5224354917',
      AdUnitType.rewardedInterstitial: 'ca-app-pub-3940256099942544/5354046379',
      AdUnitType.appOpen: 'ca-app-pub-3940256099942544/9257395921',
    },
    iosIds: {
      AdUnitType.banner: 'ca-app-pub-3940256099942544/2934735716',
      AdUnitType.interstitial: 'ca-app-pub-3940256099942544/4411468910',
      AdUnitType.rewarded: 'ca-app-pub-3940256099942544/1712485313',
      AdUnitType.rewardedInterstitial: 'ca-app-pub-3940256099942544/6978759866',
      AdUnitType.appOpen: 'ca-app-pub-3940256099942544/5575463023',
    },
    environment: AdEnvironment.test,
  ),
);
```

## Importante

1. **Use apenas em desenvolvimento**: Estes IDs são para teste apenas e não devem ser usados em produção.
2. **Não clique nos anúncios de teste**: Eles não geram receita e podem resultar em suspensão da conta se usados em produção.
3. **Substitua antes de lançar**: Certifique-se de substituir todos os IDs de teste pelos IDs de produção antes de lançar seu aplicativo.
4. **Teste em dispositivos reais**: Sempre teste anúncios em dispositivos reais, não apenas em emuladores.

## SKAdNetwork IDs

Para iOS, você também precisa configurar SKAdNetwork IDs:

```xml
<key>SKAdNetworkItems</key>
<array>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>cstr6suwn9.skadnetwork</string>
    </dict>
    <!-- ... outros SKAdNetwork IDs ... -->
</array>
```

## Referências

- [Documentação oficial do Google AdMob](https://developers.google.com/admob/flutter/test-ads)
- [Guia de testes do AdMob](https://developers.google.com/admob/android/test-ads)
- [Exemplos de código do AdMob](https://github.com/googleads/googleads-mobile-flutter)
