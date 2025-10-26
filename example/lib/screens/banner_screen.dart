import 'package:flutter/material.dart';
import 'package:int_admob/int_admob.dart';

class BannerScreen extends StatefulWidget {
  const BannerScreen({Key? key}) : super(key: key);

  @override
  State<BannerScreen> createState() => _BannerScreenState();
}

class _BannerScreenState extends State<BannerScreen> {
  final AdLogger _logger = AdLogger.instance;
  AdSize _selectedSize = AdSize.banner;
  bool _showFallback = false;
  bool _isLoading = false;
  int _loadCount = 0;
  int _errorCount = 0;

  @override
  void initState() {
    super.initState();
    _preloadBanners();
  }

  /// Pré-carrega os banners
  Future<void> _preloadBanners() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await AdManager.instance.preloadBanner();
      _logger.info('Banners preloaded successfully');
    } catch (e) {
      _logger.error('Failed to preload banners: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Exibe um SnackBar
  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Banner Ads'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Seção de configuração
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Banner Configuration',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),

                    // Seleção de tamanho
                    const Text('Banner Size:'),
                    const SizedBox(height: 8),
                    DropdownButton<AdSize>(
                      value: _selectedSize,
                      isExpanded: true,
                      items: AdSize.values.map((size) {
                        return DropdownMenuItem<AdSize>(
                          value: size,
                          child: Text(
                              '${size.description} (${size.width}x${size.height})'),
                        );
                      }).toList(),
                      onChanged: (size) {
                        setState(() {
                          _selectedSize = size!;
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    // Toggle de fallback
                    Row(
                      children: [
                        const Text('Show Fallback:'),
                        const Spacer(),
                        Switch(
                          value: _showFallback,
                          onChanged: (value) {
                            setState(() {
                              _showFallback = value;
                            });
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Botão de recarregar
                    ElevatedButton(
                      onPressed: _isLoading ? null : _preloadBanners,
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Reload Banners'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Seção de banner
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Banner Display',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),

                    // Banner
                    _showFallback
                        ? Container(
                            height: _selectedSize.height?.toDouble() ?? 50,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Center(
                              child: Text('Fallback Banner'),
                            ),
                          )
                        : AdBanner(
                            adSize: _selectedSize,
                            onAdLoaded: () {
                              setState(() {
                                _loadCount++;
                              });
                              _showSnackBar('Banner loaded successfully');
                            },
                            onAdFailedToLoad: (error) {
                              setState(() {
                                _errorCount++;
                              });
                              _showSnackBar(
                                  'Failed to load banner: ${error.message}');
                            },
                            onFallback: () {
                              setState(() {
                                _errorCount++;
                              });
                              _showSnackBar('Banner fallback displayed');
                            },
                          ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Seção de banner adaptativo
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Adaptive Banner',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),

                    // Banner adaptativo
                    AdaptiveBanner(
                      maxWidth: MediaQuery.of(context).size.width - 32,
                      onAdLoaded: () {
                        _showSnackBar('Adaptive banner loaded successfully');
                      },
                      onAdFailedToLoad: (error) {
                        _showSnackBar(
                            'Failed to load adaptive banner: ${error.message}');
                      },
                      onFallback: () {
                        _showSnackBar('Adaptive banner fallback displayed');
                      },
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
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text('Loaded: $_loadCount'),
                    Text('Errors: $_errorCount'),
                    Text(
                        'Success Rate: ${_loadCount + _errorCount > 0 ? ((_loadCount / (_loadCount + _errorCount)) * 100).toStringAsFixed(1) : 0}%'),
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
