import 'package:dio/dio.dart';

class QonvertCurrencyRates {
  const QonvertCurrencyRates({
    required this.baseCode,
    required this.rates,
    required this.date,
    required this.source,
  });

  /// Exchange rates relative to 1 [baseCode].
  final String baseCode;
  final Map<String, double> rates;
  final String date;
  final String source;
}

/// Fetches live exchange rates from free, open-source, keyless APIs
/// with automatic fallback across providers.
class QonvertCurrencyService {
  QonvertCurrencyService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 5),
              receiveTimeout: const Duration(seconds: 5),
            ),
          );

  final Dio _dio;

  static const _exchangeApiJsdelivrPhp =
      'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/php.min.json';
  static const _exchangeApiPagesPhp =
      'https://latest.currency-api.pages.dev/v1/currencies/php.min.json';

  /// Tries Frankfurter API (open source, MIT) first, then falls back to
  /// fawazahmed0/exchange-api (open source, public domain) via jsDelivr and
  /// Cloudflare Pages. Returns `null` if all providers are unreachable.
  Future<QonvertCurrencyRates?> fetchLatestRates({
    required String baseCurrency,
  }) async {
    final base = baseCurrency.toUpperCase();
    final lower = base.toLowerCase();
    return await _fetchFromFrankfurter(base) ??
        await _fetchFromExchangeApi(
          base: base,
          lower: lower,
          url: _exchangeApiJsdelivrPhp.replaceFirst(
            '/php.min.json',
            '/$lower.min.json',
          ),
          source: 'Exchange API (jsDelivr)',
        ) ??
        await _fetchFromExchangeApi(
          base: base,
          lower: lower,
          url: _exchangeApiPagesPhp.replaceFirst(
            '/php.min.json',
            '/$lower.min.json',
          ),
          source: 'Exchange API (Pages)',
        );
  }

  Future<QonvertCurrencyRates?> _fetchFromFrankfurter(String base) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://api.frankfurter.dev/v1/latest',
        queryParameters: {'base': base},
      );
      final data = response.data;
      if (data == null) return null;
      final rawRates = data['rates'];
      final date = data['date'];
      if (rawRates is! Map) return null;

      final rates = <String, double>{base: 1.0};
      rawRates.forEach((key, value) {
        if (key is String && value is num) {
          rates[key.toUpperCase()] = value.toDouble();
        }
      });

      if (rates.length <= 1) return null;

      return QonvertCurrencyRates(
        baseCode: base,
        rates: rates,
        date: date is String ? date : '',
        source: 'Frankfurter',
      );
    } catch (_) {
      return null;
    }
  }

  Future<QonvertCurrencyRates?> _fetchFromExchangeApi({
    required String base,
    required String lower,
    required String url,
    required String source,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(url);
      final data = response.data;
      if (data == null) return null;
      final rawRates = data[lower];
      final date = data['date'];
      if (rawRates is! Map) return null;

      final rates = <String, double>{base: 1.0};
      rawRates.forEach((key, value) {
        if (key is String && value is num) {
          rates[key.toUpperCase()] = value.toDouble();
        }
      });

      if (rates.length <= 1) return null;

      return QonvertCurrencyRates(
        baseCode: base,
        rates: rates,
        date: date is String ? date : '',
        source: source,
      );
    } catch (_) {
      return null;
    }
  }
}
