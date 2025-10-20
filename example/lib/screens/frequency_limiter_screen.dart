import 'package:flutter/material.dart';
import 'package:int_admob/int_admob.dart';

class FrequencyLimiterScreen extends StatefulWidget {
  const FrequencyLimiterScreen({Key? key}) : super(key: key);

  @override
  State<FrequencyLimiterScreen> createState() => _FrequencyLimiterScreenState();
}

class _FrequencyLimiterScreenState extends State<FrequencyLimiterScreen> {
  final AdLogger _logger = AdLogger.instance;
  final InterstitialFrequencyLimiter _frequencyLimiter = InterstitialFrequencyLimiter.instance;

  int _interstitialAttempts = 0;
  int _rewardedAttempts = 0;
  int _blockedInterstitialAttempts = 0;
  int _blockedRewardedAttempts = 0;
  bool _isLoading = false;
  String _lastMessage = '';
  Duration _customInterval = const Duration(seconds: 15);

  @override
  void initState() {
    super.initState();
    _updateMessage('Ready to test frequency limiter');
  }

  /// Tenta exibir um anúncio interstitial
  Future<void> _showInterstitial() async {
    setState(() {
      _interstitialAttempts++;
      _isLoading = true;
    });

    _logger.info('Attempting to show interstitial ad (attempt #$_interstitialAttempts)');
    _updateMessage('Attempting to show interstitial...');

    try {
      final success = await AdManager.instance.showInterstitial(
        onDismissed: () {
          _logger.info('Interstitial ad dismissed');
          _updateMessage('Interstitial ad dismissed');
          setState(() {
            _isLoading = false;
          });
        },
        onFailed: (error) {
          _logger.error('Failed to show interstitial ad: $error');
          setState(() {
            _isLoading = false;
          });

          // Verifica se foi bloqueado pelo limite de frequência
          if (error.code == 'FREQUENCY_LIMIT') {
            setState(() {
              _blockedInterstitialAttempts++;
            });
            _updateMessage('Blocked by frequency limit!');
          } else {
            _updateMessage('Failed to show interstitial: ${error.message}');
          }
        },
      );

      if (!success) {
        setState(() {
          _isLoading = false;
        });
        _updateMessage('Failed to show interstitial ad');
      }
    } catch (e) {
      _logger.error('Exception showing interstitial ad: $e');
      setState(() {
        _isLoading = false;
      });
      _updateMessage('Exception: $e');
    }
  }

  /// Tenta exibir um anúncio premiado
  Future<void> _showRewarded() async {
    setState(() {
      _rewardedAttempts++;
      _isLoading = true;
    });

    _logger.info('Attempting to show rewarded ad (attempt #$_rewardedAttempts)');
    _updateMessage('Attempting to show rewarded...');

    try {
      final success = await AdManager.instance.showRewardedInterstitial(
        onRewarded: (reward) {
          _logger.info('User earned reward: ${reward.amount} ${reward.type}');
          setState(() {
            _isLoading = false;
          });
          _updateMessage('You earned ${reward.amount} ${reward.type}!');
          _showRewardDialog(reward);
        },
        onDismissed: () {
          _logger.info('Rewarded ad dismissed');
          _updateMessage('Rewarded ad dismissed');
          setState(() {
            _isLoading = false;
          });
        },
        onFailed: (error) {
          _logger.error('Failed to show rewarded ad: $error');
          setState(() {
            _isLoading = false;
          });

          // Verifica se foi bloqueado pelo limite de frequência
          if (error.code == 'FREQUENCY_LIMIT') {
            setState(() {
              _blockedRewardedAttempts++;
            });
            _updateMessage('Blocked by frequency limit!');
          } else {
            _updateMessage('Failed to show rewarded: ${error.message}');
          }
        },
      );

      if (!success) {
        setState(() {
          _isLoading = false;
        });
        _updateMessage('Failed to show rewarded ad');
      }
    } catch (e) {
      _logger.error('Exception showing rewarded ad: $e');
      setState(() {
        _isLoading = false;
      });
      _updateMessage('Exception: $e');
    }
  }

  /// Força a exibição de um anúncio (ignora o limite de frequência)
  Future<void> _forceShowInterstitial() async {
    _logger.info('Force showing interstitial ad');
    _updateMessage('Force showing interstitial...');

    try {
      final success = await AdManager.instance.showInterstitial(
        onDismissed: () {
          _logger.info('Force displayed interstitial ad dismissed');
          _updateMessage('Force displayed interstitial ad dismissed');
          setState(() {
            _isLoading = false;
          });
        },
        onFailed: (error) {
          _logger.error('Failed to force show interstitial ad: $error');
          setState(() {
            _isLoading = false;
          });
          _updateMessage('Failed to force show interstitial: ${error.message}');
        },
      );

      if (!success) {
        setState(() {
          _isLoading = false;
        });
        _updateMessage('Failed to force show interstitial ad');
      }
    } catch (e) {
      _logger.error('Exception force showing interstitial ad: $e');
      setState(() {
        _isLoading = false;
      });
      _updateMessage('Exception: $e');
    }
  }

  /// Atualiza a mensagem
  void _updateMessage(String message) {
    setState(() {
      _lastMessage = message;
    });
  }

  /// Exibe diálogo de recompensa
  void _showRewardDialog(RewardItem reward) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Congratulations!'),
        content: Text('You earned ${reward.amount} ${reward.type}!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Claim'),
          ),
        ],
      ),
    );
  }

  /// Exibe diálogo de configuração
  void _showConfigDialog() {
    final controller = TextEditingController(text: _customInterval.inSeconds.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Configure Frequency Limiter'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Set the minimum interval between ads (in seconds):'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Seconds',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final seconds = int.tryParse(controller.text);
              if (seconds != null && seconds > 0) {
                setState(() {
                  _customInterval = Duration(seconds: seconds);
                });
                _frequencyLimiter.setInterstitialInterval(_customInterval);
                _frequencyLimiter.setRewardedInterval(_customInterval);
                _updateMessage('Interval set to ${seconds} seconds');
              }
              Navigator.of(context).pop();
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  /// Reseta o estado do limitador de frequência
  void _resetFrequencyLimiter() {
    _frequencyLimiter.reset();
    setState(() {
      _interstitialAttempts = 0;
      _rewardedAttempts = 0;
      _blockedInterstitialAttempts = 0;
      _blockedRewardedAttempts = 0;
      _lastMessage = '';
    });
    _updateMessage('Frequency limiter reset');
  }

  /// Exibe o relatório de debug
  void _showDebugReport() {
    final report = _frequencyLimiter.getDebugReport();
    _logger.debug(report);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Frequency Limiter Debug Report'),
        content: SingleChildScrollView(
          child: SelectableText(
            report,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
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
        title: const Text('Frequency Limiter'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: _showDebugReport,
            tooltip: 'Debug Report',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Mensagem de status
            Card(
              color: _lastMessage.isNotEmpty ? Colors.purple.shade50 : null,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  _lastMessage.isEmpty ? 'Ready to test frequency limiter' : _lastMessage,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: _lastMessage.isNotEmpty ? FontWeight.bold : null,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Estatísticas em tempo real
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Real-time Statistics',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text('Interstitial Attempts: $_interstitialAttempts'),
                    Text('Blocked Interstitial: $_blockedInterstitialAttempts'),
                    Text('Time Until Next Interstitial: ${interstitialRemaining}s'),
                    const SizedBox(height: 8),
                    Text('Rewarded Attempts: $_rewardedAttempts'),
                    Text('Blocked Rewarded: $_blockedRewardedAttempts'),
                    Text('Time Until Next Rewarded: ${rewardedRemaining}s'),
                    const SizedBox(height: 8),
                    Text('Current Interval: ${_customInterval.inSeconds} seconds'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Botões de ação
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Actions',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _showInterstitial,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Show Interstitial'),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _showRewarded,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      child: const Text('Show Rewarded'),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _forceShowInterstitial,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      child: const Text('Force Show Interstitial'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _showConfigDialog,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Configure'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _resetFrequencyLimiter,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Reset'),
                          ),
                        ),
                      ],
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
                    const Text(
                      'Information',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'This screen demonstrates the frequency limiter for interstitial ads. '
                      'Ads can only be shown once within the configured time window. '
                      'Multiple attempts within this window will be blocked.',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Current interval: ${_customInterval.inSeconds} seconds',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Try clicking "Show Interstitial" multiple times quickly to see the frequency limiter in action!',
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
