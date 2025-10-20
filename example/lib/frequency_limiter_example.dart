import 'package:flutter/material.dart';
import 'package:int_admob/int_admob.dart';

/// Exemplo de uso do limitador de frequência de anúncios interstitial
class FrequencyLimiterExample extends StatefulWidget {
  const FrequencyLimiterExample({Key? key}) : super(key: key);

  @override
  State<FrequencyLimiterExample> createState() => _FrequencyLimiterExampleState();
}

class _FrequencyLimiterExampleState extends State<FrequencyLimiterExample> {
  final AdLogger _logger = AdLogger.instance;
  final InterstitialFrequencyLimiter _frequencyLimiter = InterstitialFrequencyLimiter.instance;

  int _interstitialAttempts = 0;
  int _rewardedAttempts = 0;
  int _blockedInterstitialAttempts = 0;
  int _blockedRewardedAttempts = 0;

  @override
  void initState() {
    super.initState();
    _initializeAdManager();
  }

  /// Inicializa o AdManager com configuração personalizada
  Future<void> _initializeAdManager() async {
    try {
      await AdManager.instance.initialize(
        config: AdConfig(
          androidIds: {
            'banner': 'ca-app-pub-3940256099942544/6300978111',
            'interstitial': 'ca-app-pub-3940256099942544/1033173712',
            'rewarded': 'ca-app-pub-3940256099942544/5354046379',
            'open_ad': 'ca-app-pub-3940256099942544/9257395921',
          },
          iosIds: {
            'banner': 'ca-app-pub-3940256099942544/2934735716',
            'interstitial': 'ca-app-pub-3940256099942544/4411468910',
            'rewarded': 'ca-app-pub-3940256099942544/1712485313',
            'open_ad': 'ca-app-pub-3940256099942544/5575463023',
          },
          environment: AdEnvironment.test,
          // Configura o intervalo mínimo entre anúncios para 15 segundos
          interstitialShowInterval: const Duration(seconds: 15),
        ),
        enableLogging: true,
        logLevel: LogLevel.debug,
      );

      // Pré-carrega os anúncios
      await AdManager.instance.preloadInterstitial();
      await AdManager.instance.preloadRewardedInterstitial();

      _updateStats();
    } catch (e) {
      _logger.error('Failed to initialize AdManager: $e');
    }
  }

  /// Tenta exibir um anúncio interstitial
  Future<void> _showInterstitial() async {
    setState(() {
      _interstitialAttempts++;
    });

    _logger.info('Attempting to show interstitial ad (attempt #$_interstitialAttempts)');

    final success = await AdManager.instance.showInterstitial(
      onDismissed: () {
        _logger.info('Interstitial ad dismissed');
        _showSnackBar('Interstitial ad dismissed');
        _updateStats();
      },
      onFailed: (error) {
        _logger.error('Failed to show interstitial ad: $error');
        _showSnackBar('Failed to show interstitial: ${error.message}');

        // Verifica se foi bloqueado pelo limite de frequência
        if (error.code == 'FREQUENCY_LIMIT') {
          setState(() {
            _blockedInterstitialAttempts++;
          });
        }

        _updateStats();
      },
    );

    if (success) {
      _showSnackBar('Interstitial ad displayed successfully');
    }
  }

  /// Tenta exibir um anúncio premiado
  Future<void> _showRewarded() async {
    setState(() {
      _rewardedAttempts++;
    });

    _logger.info('Attempting to show rewarded ad (attempt #$_rewardedAttempts)');

    final success = await AdManager.instance.showRewardedInterstitial(
      onRewarded: (reward) {
        _logger.info('User earned reward: ${reward.amount} ${reward.type}');
        _showSnackBar('You earned ${reward.amount} ${reward.type}!');
        _updateStats();
      },
      onDismissed: () {
        _logger.info('Rewarded ad dismissed');
        _showSnackBar('Rewarded ad dismissed');
        _updateStats();
      },
      onFailed: (error) {
        _logger.error('Failed to show rewarded ad: $error');
        _showSnackBar('Failed to show rewarded: ${error.message}');

        // Verifica se foi bloqueado pelo limite de frequência
        if (error.code == 'FREQUENCY_LIMIT') {
          setState(() {
            _blockedRewardedAttempts++;
          });
        }

        _updateStats();
      },
    );

    if (success) {
      _showSnackBar('Rewarded ad displayed successfully');
    }
  }

  /// Força a exibição de um anúncio (ignora o limite de frequência)
  Future<void> _forceShowInterstitial() async {
    _logger.info('Force showing interstitial ad');

    final success = await AdManager.instance.showInterstitial(
      onDismissed: () {
        _logger.info('Force displayed interstitial ad dismissed');
        _showSnackBar('Force displayed interstitial ad dismissed');
        _updateStats();
      },
      onFailed: (error) {
        _logger.error('Failed to force show interstitial ad: $error');
        _showSnackBar('Failed to force show interstitial: ${error.message}');
        _updateStats();
      },
      // Força a exibição ignorando o limite de frequência
      // Isso é implementado internamente no AdManager
    );

    if (success) {
      _showSnackBar('Interstitial ad force displayed successfully');
    }
  }

  /// Reseta o estado do limitador de frequência
  void _resetFrequencyLimiter() {
    _frequencyLimiter.reset();
    setState(() {
      _interstitialAttempts = 0;
      _rewardedAttempts = 0;
      _blockedInterstitialAttempts = 0;
      _blockedRewardedAttempts = 0;
    });
    _showSnackBar('Frequency limiter reset');
    _updateStats();
  }

  /// Atualiza as estatísticas
  void _updateStats() {
    setState(() {});
  }

  /// Exibe um SnackBar
  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Exibe o relatório de debug do limitador de frequência
  void _showDebugReport() {
    final report = _frequencyLimiter.getDebugReport();
    _logger.debug(report);

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Frequency Limiter Debug Report'),
            content: SingleChildScrollView(child: SelectableText(report)),
            actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stats = _frequencyLimiter.getStats();
    final interstitialRemaining = stats['interstitial']['remainingTime'] as int;
    final rewardedRemaining = stats['rewarded']['remainingTime'] as int;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Frequency Limiter Example'),
        actions: [IconButton(icon: const Icon(Icons.bug_report), onPressed: _showDebugReport, tooltip: 'Show Debug Report')],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Seção de estatísticas
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Statistics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Interstitial Attempts: $_interstitialAttempts'),
                    Text('Blocked Interstitial: $_blockedInterstitialAttempts'),
                    Text('Time Until Next Interstitial: ${interstitialRemaining}s'),
                    const SizedBox(height: 8),
                    Text('Rewarded Attempts: $_rewardedAttempts'),
                    Text('Blocked Rewarded: $_blockedRewardedAttempts'),
                    Text('Time Until Next Rewarded: ${rewardedRemaining}s'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Seção de botões
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),

                    ElevatedButton(onPressed: _showInterstitial, child: const Text('Show Interstitial')),

                    const SizedBox(height: 8),

                    ElevatedButton(onPressed: _showRewarded, child: const Text('Show Rewarded')),

                    const SizedBox(height: 8),

                    ElevatedButton(
                      onPressed: _forceShowInterstitial,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                      child: const Text('Force Show Interstitial'),
                    ),

                    const SizedBox(height: 8),

                    ElevatedButton(
                      onPressed: _resetFrequencyLimiter,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text('Reset Frequency Limiter'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Informações
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text(
                      'This example demonstrates the frequency limiter for interstitial ads. '
                      'Ads can only be shown once every 15 seconds by default. '
                      'Multiple attempts within this window will be blocked.',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Current interval: ${AdManager.instance.config.interstitialShowInterval.inSeconds} seconds',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
