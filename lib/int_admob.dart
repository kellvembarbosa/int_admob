/// IntAdmob - Package Flutter para integração com Google AdMob
///
/// Uma solução completa para integração com Google AdMob em aplicações Flutter,
/// com arquitetura singleton para gerenciamento centralizado de anúncios.
///
/// Funcionalidades:
/// - Suporte a banner, interstitial, interstitial premiado e app open ads
/// - Banners adaptativos que se ajustam dinamicamente
/// - Sistema de cache inteligente
/// - Controle de frequência para evitar sobrecarga
/// - Sistema de callbacks robusto
/// - Logging detalhado para debugging
/// - Configuração por plataforma e ambiente
/// - Mecanismo de fallback simples

// Core
export 'src/core/ad_config.dart';
export 'src/core/ad_logger.dart';

// Enums
export 'src/enums/ad_environment.dart';
export 'src/enums/ad_size.dart';
export 'src/enums/ad_status.dart';
export 'src/enums/ad_unit_type.dart';
export 'src/enums/log_level.dart';

// Models
export 'src/models/ad_callback.dart';
export 'src/models/ad_error.dart';
export 'src/models/ad_response.dart';
export 'src/models/reward_item.dart';

// Utils
export 'src/utils/ad_cache.dart';
export 'src/utils/frequency_controller.dart';
export 'src/utils/interstitial_frequency_limiter.dart';

// Services
export 'src/services/banner_service.dart';
export 'src/services/interstitial_service.dart';
export 'src/services/rewarded_service.dart';
export 'src/services/open_ad_service.dart';

// Widgets
export 'src/widgets/ad_banner.dart';
export 'src/widgets/adaptive_banner.dart';

// Main manager
export 'src/core/ad_manager.dart';
