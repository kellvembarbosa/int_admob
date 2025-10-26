import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/ad_logger.dart';
import '../models/ad_error.dart';

/// Entrada de cache para um anúncio
class CacheEntry<T> {
  final T ad;
  final DateTime timestamp;
  final DateTime expiration;
  final String adType;

  CacheEntry({
    required this.ad,
    required this.timestamp,
    required this.expiration,
    required this.adType,
  });

  /// Verifica se a entrada ainda é válida
  bool get isValid => DateTime.now().isBefore(expiration);

  /// Verifica se a entrada está expirada
  bool get isExpired => !isValid;

  /// Tempo restante até a expiração
  Duration get timeToExpiration => expiration.difference(DateTime.now());

  /// Serializa a entrada para JSON
  Map<String, dynamic> toJson() {
    return {
      'ad':
          ad.toString(), // Simplificado - na prática precisaria de serialização específica
      'timestamp': timestamp.toIso8601String(),
      'expiration': expiration.toIso8601String(),
      'adType': adType,
    };
  }

  /// Cria uma entrada a partir de JSON
  factory CacheEntry.fromJson(Map<String, dynamic> json) {
    return CacheEntry(
      ad: json['ad'], // Simplificado - na prática precisaria de desserialização específica
      timestamp: DateTime.parse(json['timestamp']),
      expiration: DateTime.parse(json['expiration']),
      adType: json['adType'],
    );
  }
}

/// Sistema de cache inteligente para anúncios
class AdCache {
  static AdCache? _instance;
  static AdCache get instance => _instance ??= AdCache._internal();

  AdCache._internal() {
    _initialize();
  }

  final AdLogger _logger = AdLogger.instance;
  SharedPreferences? _prefs;
  final Map<String, CacheEntry> _memoryCache = {};
  Timer? _cleanupTimer;

  /// Inicializa o cache
  Future<void> _initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _startCleanupTimer();
      _logger.info('AdCache initialized');
    } catch (e, stackTrace) {
      _logger.logException(
        'AdCache initialization',
        e as Exception,
        stackTrace,
      );
    }
  }

  /// Inicia o timer de limpeza automática
  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(
      Duration(minutes: 5),
      (_) => _cleanupExpiredEntries(),
    );
  }

  /// Armazena um anúncio no cache
  Future<void> storeAd<T>(
    String key,
    T ad,
    Duration timeout, {
    String adType = 'unknown',
  }) async {
    try {
      final entry = CacheEntry<T>(
        ad: ad,
        timestamp: DateTime.now(),
        expiration: DateTime.now().add(timeout),
        adType: adType,
      );

      // Armazena em memória
      _memoryCache[key] = entry;

      // Armazena em SharedPreferences (se for serializável)
      if (_prefs != null && _isSerializable(ad)) {
        await _storeInPreferences(key, entry);
      }

      _logger.logCacheOperation('store', key, true);
      _logger.debug(
        'Ad cached: $key (expires in ${timeout.inMinutes} minutes)',
      );
    } catch (e, stackTrace) {
      _logger.logException('AdCache.storeAd', e as Exception, stackTrace);
      _logger.logCacheOperation('store', key, false);
    }
  }

  /// Obtém um anúncio do cache
  Future<T?> getAd<T>(String key) async {
    try {
      // Tenta obter da memória primeiro
      var entry = _memoryCache[key] as CacheEntry<T>?;

      if (entry != null) {
        if (entry.isValid) {
          _logger.logCacheOperation('get', key, true);
          _logger.debug('Ad retrieved from memory cache: $key');
          return entry.ad;
        } else {
          // Remove entrada expirada da memória
          _memoryCache.remove(key);
        }
      }

      // Tenta obter do SharedPreferences
      if (_prefs != null) {
        entry = await _getFromPreferences<T>(key);

        if (entry != null) {
          if (entry.isValid) {
            // Restaura para memória
            _memoryCache[key] = entry;
            _logger.logCacheOperation('get', key, true);
            _logger.debug('Ad retrieved from preferences cache: $key');
            return entry.ad;
          } else {
            // Remove entrada expirada do SharedPreferences
            await _removeFromPreferences(key);
          }
        }
      }

      _logger.logCacheOperation('get', key, false);
      _logger.debug('Ad not found in cache: $key');
      return null;
    } catch (e, stackTrace) {
      _logger.logException('AdCache.getAd', e as Exception, stackTrace);
      _logger.logCacheOperation('get', key, false);
      return null;
    }
  }

  /// Remove um anúncio do cache
  Future<void> removeAd(String key) async {
    try {
      _memoryCache.remove(key);

      if (_prefs != null) {
        await _removeFromPreferences(key);
      }

      _logger.logCacheOperation('remove', key, true);
      _logger.debug('Ad removed from cache: $key');
    } catch (e, stackTrace) {
      _logger.logException(
        'AdCache.removeAd',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
      _logger.logCacheOperation('remove', key, false);
    }
  }

  /// Limpa todo o cache
  Future<void> clearCache() async {
    try {
      _memoryCache.clear();

      if (_prefs != null) {
        final keys = _prefs!.getKeys().where(
          (key) => key.startsWith('admob_cache_'),
        );
        for (final key in keys) {
          await _prefs!.remove(key);
        }
      }

      _logger.info('Cache cleared completely');
    } catch (e, stackTrace) {
      _logger.logException(
        'AdCache.clearCache',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
    }
  }

  /// Verifica se um anúncio é válido no cache
  Future<bool> isAdValid(String key) async {
    try {
      // Verifica na memória primeiro
      var entry = _memoryCache[key];
      if (entry != null) {
        return entry.isValid;
      }

      // Verifica no SharedPreferences
      entry = await _getFromPreferences(key);
      return entry?.isValid ?? false;
    } catch (e, stackTrace) {
      _logger.logException(
        'AdCache.isAdValid',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
      return false;
    }
  }

  /// Obtém estatísticas do cache
  Map<String, dynamic> getCacheStats() {
    final now = DateTime.now();
    int validCount = 0;
    int expiredCount = 0;
    final Map<String, int> typeCount = {};

    for (final entry in _memoryCache.values) {
      if (entry.isValid) {
        validCount++;
      } else {
        expiredCount++;
      }

      typeCount[entry.adType] = (typeCount[entry.adType] ?? 0) + 1;
    }

    return {
      'memoryCache': {
        'total': _memoryCache.length,
        'valid': validCount,
        'expired': expiredCount,
        'byType': typeCount,
      },
      'preferencesCache': {
        'enabled': _prefs != null,
        'size':
            _prefs
                ?.getKeys()
                .where((key) => key.startsWith('admob_cache_'))
                .length ??
            0,
      },
      'cleanupTimerActive': _cleanupTimer?.isActive ?? false,
    };
  }

  /// Limpa entradas expiradas
  Future<void> _cleanupExpiredEntries() async {
    try {
      final expiredKeys = <String>[];

      // Verifica cache em memória
      for (final entry in _memoryCache.entries) {
        if (entry.value.isExpired) {
          expiredKeys.add(entry.key);
        }
      }

      // Remove entradas expiradas da memória
      for (final key in expiredKeys) {
        _memoryCache.remove(key);
        await _removeFromPreferences(key);
      }

      if (expiredKeys.isNotEmpty) {
        _logger.debug('Cleaned up ${expiredKeys.length} expired cache entries');
      }
    } catch (e, stackTrace) {
      _logger.logException(
        'AdCache._cleanupExpiredEntries',
        e as Exception,
        stackTrace,
      );
    }
  }

  /// Armazena no SharedPreferences
  Future<void> _storeInPreferences(String key, CacheEntry entry) async {
    if (_prefs == null) return;

    final json = jsonEncode(entry.toJson());
    await _prefs!.setString('admob_cache_$key', json);
  }

  /// Obtém do SharedPreferences
  Future<CacheEntry<T>?> _getFromPreferences<T>(String key) async {
    if (_prefs == null) return null;

    final json = _prefs!.getString('admob_cache_$key');
    if (json == null) return null;

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return CacheEntry<T>.fromJson(map) as CacheEntry<T>?;
    } catch (e) {
      _logger.warning('Failed to deserialize cache entry: $key');
      await _removeFromPreferences(key);
      return null;
    }
  }

  /// Remove do SharedPreferences
  Future<void> _removeFromPreferences(String key) async {
    if (_prefs == null) return;
    await _prefs!.remove('admob_cache_$key');
  }

  /// Verifica se um objeto é serializável
  bool _isSerializable(dynamic object) {
    // Simplificado - na prática precisaria de verificação mais robusta
    return object is String ||
        object is num ||
        object is bool ||
        object is Map ||
        object is List;
  }

  /// Força a limpeza de entradas expiradas
  Future<void> cleanup() async {
    await _cleanupExpiredEntries();
  }

  /// Obtém o tamanho total do cache em bytes (aproximado)
  Future<int> getCacheSize() async {
    try {
      int size = 0;

      // Calcula tamanho do cache em memória
      for (final entry in _memoryCache.values) {
        size += entry.toString().length;
      }

      // Calcula tamanho do cache em SharedPreferences
      if (_prefs != null) {
        final keys = _prefs!.getKeys().where(
          (key) => key.startsWith('admob_cache_'),
        );
        for (final key in keys) {
          final value = _prefs!.getString(key);
          if (value != null) {
            size += value.length;
          }
        }
      }

      return size;
    } catch (e, stackTrace) {
      _logger.logException('AdCache.getCacheSize', e as Exception, stackTrace);
      return 0;
    }
  }

  /// Libera recursos
  void dispose() {
    _cleanupTimer?.cancel();
    _memoryCache.clear();
    _logger.debug('AdCache disposed');
  }
}
