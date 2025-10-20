# IntAdmob Example

Este é um projeto de exemplo que demonstra como usar o pacote IntAdmob para integração com Google AdMob em aplicações Flutter.

## Funcionalidades Demonstradas

- ✅ **Banners**: Exibição de banners padrão e adaptativos
- ✅ **Interstitial**: Anúncios interstitial com controle de frequência
- ✅ **Rewarded**: Anúncios premiado com sistema de recompensas
- ✅ **Frequency Limiter**: Controle de frequência de exibição de anúncios
- ✅ **Estatísticas**: Monitoramento em tempo real do desempenho dos anúncios
- ✅ **Logging**: Sistema de logging detalhado para debugging

## Como Executar

### Pré-requisitos

- Flutter SDK (>= 2.17.0)
- Android Studio ou VS Code com plugins Flutter
- Dispositivo Android ou iOS para testes

### Passos

1. **Clone o repositório**:
   ```bash
   git clone https://github.com/your-repo/int_admob.git
   cd int_admob/example
   ```

2. **Instale as dependências**:
   ```bash
   flutter pub get
   ```

3. **Execute o aplicativo**:
   ```bash
   flutter run
   ```

## Screens do Aplicativo

### 1. Tela Principal
- Navegação para todas as funcionalidades
- Banner de exemplo na tela inicial
- Acesso às estatísticas globais

### 2. Banner Screen
- Demonstração de banners em diferentes tamanhos
- Banner adaptativo com ajuste automático
- Toggle para exibir fallback customizado
- Estatísticas de carregamento

### 3. Interstitial Screen
- Exibição de anúncios interstitial
- Exibição de anúncios premiado
- Estatísticas em tempo real
- Contador de tentativas e sucessos

### 4. Frequency Limiter Screen
- Demonstração do limitador de frequência
- Configuração de intervalo personalizado
- Relatório de debug detalhado
- Teste de múltiplas tentativas rápidas

## Configuração de Anúncios

O aplicativo usa IDs de anúncios de teste do Google AdMob:

### Android
- **Banner**: `ca-app-pub-3940256099942544/6300978111`
- **Interstitial**: `ca-app-pub-3940256099942544/1033173712`
- **Rewarded**: `ca-app-pub-3940256099942544/5224354917`
- **Rewarded Interstitial**: `ca-app-pub-3940256099942544/6978759866`
- **App Open**: `ca-app-pub-3940256099942544/9257395921`

### iOS
- **Banner**: `ca-app-pub-3940256099942544/2934735716`
- **Interstitial**: `ca-app-pub-3940256099942544/4411468910`
- **Rewarded**: `ca-app-pub-3940256099942544/1712485313`
- **Rewarded Interstitial**: `ca-app-pub-3940256099942544/6978759866`
- **App Open**: `ca-app-pub-3940256099942544/5575463023`

## Configuração do Frequency Limiter

O limitador de frequência está configurado com um intervalo de 15 segundos entre exibições de anúncios:

```dart
AdConfig(
  // ... outras configurações
  interstitialShowInterval: Duration(seconds: 15),
)
```

## Testando o Frequency Limiter

1. Navegue para a tela "Frequency Limiter"
2. Clique em "Show Interstitial" múltiplas vezes rapidamente
3. Observe que apenas a primeira tentativa exibe o anúncio
4. As tentativas subsequentes são bloqueadas até o intervalo de 15 segundos passar
5. Use "Force Show Interstitial" para ignorar o limite de frequência

## Logs e Debugging

O aplicativo inclui logging detalhado que pode ser visualizado no console:

```bash
flutter logs
```

Para ver o relatório de debug do limitador de frequência:
1. Na tela "Frequency Limiter", clique no ícone de bug no AppBar
2. Ou acesse as estatísticas gerais na tela principal

## Estrutura do Projeto

```
example/
├── lib/
│   ├── main.dart                 # Ponto de entrada
│   ├── screens/                  # Telas do aplicativo
│   │   ├── home_screen.dart
│   │   ├── banner_screen.dart
│   │   ├── interstitial_screen.dart
│   │   └── frequency_limiter_screen.dart
│   └── frequency_limiter_example.dart  # Exemplo adicional
├── android/
│   └── app/src/main/AndroidManifest.xml  # Configuração Android
├── ios/
│   └── Runner/Info.plist        # Configuração iOS
├── pubspec.yaml                 # Dependências
└── README.md                    # Este arquivo
```

## Personalização

Você pode personalizar o aplicativo exemplo modificando:

- **IDs de anúncios**: Em `lib/main.dart`
- **Intervalo do frequency limiter**: Em `lib/main.dart` ou na tela de configuração
- **UI/UX**: Modifique os widgets em `lib/screens/`

## Troubleshooting

### Anúncios não aparecem
1. Verifique se os IDs de anúncios estão corretos
2. Certifique-se de que o dispositivo está conectado à internet
3. Verifique os logs para mensagens de erro
4. Em modo de debug, pode levar alguns segundos para os anúncios carregarem

### Frequency limiter não está funcionando
1. Verifique se o intervalo está configurado corretamente
2. Use o relatório de debug para verificar o estado atual
3. Tente resetar o limitador de frequência

### Erros de compilação
1. Execute `flutter clean` e `flutter pub get`
2. Verifique se todas as dependências estão atualizadas
3. Certifique-se de estar usando uma versão compatível do Flutter

## Contribuição

Contribuições são bem-vindas! Por favor:

1. Fork o projeto
2. Crie uma branch para sua feature
3. Commit suas mudanças
4. Abra um Pull Request

## Licença

Este projeto de exemplo está licenciado sob a Licença MIT.