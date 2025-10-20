import 'package:flutter/material.dart';
import 'package:int_admob/int_admob.dart';

class InterstitialScreen extends StatefulWidget {
  const InterstitialScreen({Key? key}) : super(key: key);

  @override
  State<InterstitialScreen> createState() => _InterstitialScreenState();
}

class _InterstitialScreenState extends State<InterstitialScreen> {
  final AdLogger _logger = AdLogger.instance;
  int _interstitialAttempts = 0;
  int _rewardedAttempts = 0;
  int _successCount = 0;
  int _errorCount = 0;
  int _blockedCount = 0;
  bool _isLoading = false;
  String _lastMessage = '';

  @override
  void initState() {
    super.initState();
    _preloadAds();
  }

  /// Pré-carrega os anúncios
  Future<void> _preloadAds() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await Future.wait([
        AdManager.instance.preloadInterstitial(),
        AdManager.instance.preloadRewardedInterstitial(),
      ]);
      _logger.info('Interstitial ads preloaded successfully');
      _updateMessage('Ads preloaded successfully');
    } catch (e) {
      _logger.error('Failed to preload interstitial ads: $e');
      _updateMessage('Failed to preload ads: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Exibe um anúncio interstitial
  Future<void> _showInterstitial() async {
    setState(() {
      _interstitialAttempts++;
      _isLoading = true;
    });

    _logger.info('Attempting to show interstitial ad (attempt #$_interstitialAttempts)');
    _updateMessage('Showing interstitial ad...');

    try {
      final success = await AdManager.instance.showInterstitial(
        onDismissed: () {
          _logger.info('Interstitial ad dismissed');
          _updateMessage('Interstitial ad dismissed');
          setState(() {
            _successCount++;
            _isLoading = false;
          });
        },
        onFailed: (error) {
          _logger.error('Failed to show interstitial ad: $error');
          setState(() {
            _errorCount++;
            _isLoading = false;
          });

          // Verifica se foi bloqueado pelo limite de frequência
          if (error.code == 'FREQUENCY_LIMIT') {
            setState(() {
              _blockedCount++;
            });
            _updateMessage('Blocked by frequency limit');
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
        _errorCount++;
        _isLoading = false;
      });
      _updateMessage('Exception: $e');
    }
  }

  /// Exibe um anúncio premiado
  Future<void> _showRewarded() async {
    setState(() {
      _rewardedAttempts++;
      _isLoading = true;
    });

    _logger.info('Attempting to show rewarded ad (attempt #$_rewardedAttempts)');
    _updateMessage('Showing rewarded ad...');

    try {
      final success = await AdManager.instance.showRewardedInterstitial(
        onRewarded: (reward) {
          _logger.info('User earned reward: ${reward.amount} ${reward.type}');
          setState(() {
            _successCount++;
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
            _errorCount++;
            _isLoading = false;
          });

          // Verifica se foi bloqueado pelo limite de frequência
          if (error.code == 'FREQUENCY_LIMIT') {
            setState(() {
              _blockedCount++;
            });
            _updateMessage('Blocked by frequency limit');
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
        _errorCount++;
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

  /// Exibe diálogo de estatísticas
  void _showStatistics() {
    final limiter = InterstitialFrequencyLimiter.instance;
    final stats = limiter.getStats();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Statistics'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Interstitial Attempts: $_interstitialAttempts'),
              Text('Rewarded Attempts: $_rewardedAttempts'),
              Text('Success: $_successCount'),
              Text('Errors: $_errorCount'),
              Text('Blocked: $_blockedCount'),
              const SizedBox(height: 16),
              const Text('Frequency Limiter:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Can Show Interstitial: ${stats['interstitial']['canShow']}'),
              Text('Remaining Time: ${stats['interstitial']['remainingTime']}s'),
              Text('Can Show Rewarded: ${stats['rewarded']['canShow']}'),
              Text('Remaining Time: ${stats['rewarded']['remainingTime']}s'),
            ],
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

  /// Reseta as estatísticas
  void _resetStatistics() {
    setState(() {
      _interstitialAttempts = 0;
      _rewardedAttempts = 0;
      _successCount = 0;
      _errorCount = 0;
      _blockedCount = 0;
      _lastMessage = '';
    });

    InterstitialFrequencyLimiter.instance.reset();
    _updateMessage('Statistics reset');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Interstitial Ads'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: _showStatistics,
            tooltip: 'Statistics',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Mensagem de status
            Card(
              color: _lastMessage.isNotEmpty ? Colors.blue.shade50 : null,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  _lastMessage.isEmpty ? 'Ready to show ads' : _lastMessage,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: _lastMessage.isNotEmpty ? FontWeight.bold : null,
                  ),
                  textAlign: TextAlign.center,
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
                        backgroundColor: Colors.orange,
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
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Show Rewarded'),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _preloadAds,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      child: const Text('Reload Ads'),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _resetStatistics,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      child: const Text('Reset Statistics'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Estatísticas
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Statistics',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text('Interstitial Attempts: $_interstitialAttempts'),
                    Text('Rewarded Attempts: $_rewardedAttempts'),
                    Text('Success: $_successCount'),
                    Text('Errors: $_errorCount'),
                    Text('Blocked: $_blockedCount'),
                    Text(
                        'Success Rate: ${_interstitialAttempts + _rewardedAttempts > 0 ? ((_successCount / (_interstitialAttempts + _rewardedAttempts)) * 100).toStringAsFixed(1) : 0}%'),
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
