import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/tools/qonvert/models/qonvert_category.dart';

/// All built-in categories and pure conversion math for Qonvert.
abstract final class QonvertDefinitions {
  /// Maps ISO 3166-1 alpha-2 country codes to supported currency codes.
  static const Map<String, String> countryToCurrency = {
    'PH': 'PHP',
    'US': 'USD',
    'GB': 'GBP',
    'JP': 'JPY',
    'SG': 'SGD',
    'AU': 'AUD',
    'CA': 'CAD',
    'CH': 'CHF',
    'CN': 'CNY',
    'HK': 'HKD',
    'IN': 'INR',
    'KR': 'KRW',
    'MX': 'MXN',
    'NZ': 'NZD',
    'TH': 'THB',
    // Eurozone countries
    'AT': 'EUR',
    'BE': 'EUR',
    'CY': 'EUR',
    'DE': 'EUR',
    'EE': 'EUR',
    'ES': 'EUR',
    'FI': 'EUR',
    'FR': 'EUR',
    'GR': 'EUR',
    'HR': 'EUR',
    'IE': 'EUR',
    'IT': 'EUR',
    'LT': 'EUR',
    'LU': 'EUR',
    'LV': 'EUR',
    'MT': 'EUR',
    'NL': 'EUR',
    'PT': 'EUR',
    'SI': 'EUR',
    'SK': 'EUR',
  };

  /// Built-in approximate rates relative to 1 USD (used offline or before live fetch).
  static const Map<String, double> fallbackUsdRates = {
    'USD': 1.0,
    'EUR': 0.92,
    'GBP': 0.79,
    'JPY': 155.0,
    'PHP': 58.0,
    'SGD': 1.34,
    'AUD': 1.53,
    'CAD': 1.38,
    'CHF': 0.89,
    'CNY': 7.24,
    'HKD': 7.78,
    'INR': 84.0,
    'KRW': 1380.0,
    'MXN': 20.0,
    'NZD': 1.67,
    'THB': 34.5,
  };

  /// Resolves the best matching currency code for a device country code.
  static String resolveCurrencyForCountry(String? countryCode) {
    if (countryCode == null || countryCode.isEmpty) return 'USD';
    return countryToCurrency[countryCode.toUpperCase()] ?? 'USD';
  }

  /// Returns currency units ordered with [localCurrency] first, followed by
  /// USD (or EUR when local is USD) so the user's region is prioritized.
  static List<QonvertUnit> prioritizedCurrencyUnits(String localCurrency) {
    final currencyCat = categories.firstWhere((c) => c.isCurrency);
    final units = List<QonvertUnit>.from(currencyCat.units);
    final secondary = localCurrency == 'USD' ? 'EUR' : 'USD';
    units.sort((a, b) {
      if (a.code == localCurrency) return -1;
      if (b.code == localCurrency) return 1;
      if (a.code == secondary) return -1;
      if (b.code == secondary) return 1;
      return 0;
    });
    return units;
  }

  static const List<QonvertCategory> categories = [
    QonvertCategory(
      id: 'currency',
      label: 'Currency',
      icon: Icons.currency_exchange_rounded,
      isCurrency: true,
      units: [
        QonvertUnit(code: 'USD', name: 'US Dollar', symbol: r'$', factorToBase: 1.0),
        QonvertUnit(code: 'EUR', name: 'Euro', symbol: '€', factorToBase: 0.92),
        QonvertUnit(code: 'GBP', name: 'British Pound', symbol: '£', factorToBase: 0.79),
        QonvertUnit(code: 'JPY', name: 'Japanese Yen', symbol: '¥', factorToBase: 155.0),
        QonvertUnit(code: 'PHP', name: 'Philippine Peso', symbol: '₱', factorToBase: 58.0),
        QonvertUnit(code: 'SGD', name: 'Singapore Dollar', symbol: r'S$', factorToBase: 1.34),
        QonvertUnit(code: 'AUD', name: 'Australian Dollar', symbol: r'A$', factorToBase: 1.53),
        QonvertUnit(code: 'CAD', name: 'Canadian Dollar', symbol: r'C$', factorToBase: 1.38),
        QonvertUnit(code: 'CHF', name: 'Swiss Franc', symbol: 'CHF', factorToBase: 0.89),
        QonvertUnit(code: 'CNY', name: 'Chinese Yuan', symbol: '¥', factorToBase: 7.24),
        QonvertUnit(code: 'HKD', name: 'Hong Kong Dollar', symbol: r'HK$', factorToBase: 7.78),
        QonvertUnit(code: 'INR', name: 'Indian Rupee', symbol: '₹', factorToBase: 84.0),
        QonvertUnit(code: 'KRW', name: 'South Korean Won', symbol: '₩', factorToBase: 1380.0),
        QonvertUnit(code: 'MXN', name: 'Mexican Peso', symbol: r'MX$', factorToBase: 20.0),
        QonvertUnit(code: 'NZD', name: 'New Zealand Dollar', symbol: r'NZ$', factorToBase: 1.67),
        QonvertUnit(code: 'THB', name: 'Thai Baht', symbol: '฿', factorToBase: 34.5),
      ],
    ),
    QonvertCategory(
      id: 'length',
      label: 'Length',
      icon: Icons.straighten_rounded,
      units: [
        QonvertUnit(code: 'm', name: 'Meter', symbol: 'm', factorToBase: 1.0),
        QonvertUnit(code: 'km', name: 'Kilometer', symbol: 'km', factorToBase: 1000.0),
        QonvertUnit(code: 'cm', name: 'Centimeter', symbol: 'cm', factorToBase: 0.01),
        QonvertUnit(code: 'mm', name: 'Millimeter', symbol: 'mm', factorToBase: 0.001),
        QonvertUnit(code: 'in', name: 'Inch', symbol: 'in', factorToBase: 0.0254),
        QonvertUnit(code: 'ft', name: 'Foot', symbol: 'ft', factorToBase: 0.3048),
        QonvertUnit(code: 'yd', name: 'Yard', symbol: 'yd', factorToBase: 0.9144),
        QonvertUnit(code: 'mi', name: 'Mile', symbol: 'mi', factorToBase: 1609.344),
        QonvertUnit(code: 'nmi', name: 'Nautical Mile', symbol: 'nmi', factorToBase: 1852.0),
      ],
    ),
    QonvertCategory(
      id: 'weight',
      label: 'Weight',
      icon: Icons.monitor_weight_rounded,
      units: [
        QonvertUnit(code: 'kg', name: 'Kilogram', symbol: 'kg', factorToBase: 1.0),
        QonvertUnit(code: 'g', name: 'Gram', symbol: 'g', factorToBase: 0.001),
        QonvertUnit(code: 'mg', name: 'Milligram', symbol: 'mg', factorToBase: 0.000001),
        QonvertUnit(code: 't', name: 'Metric Ton', symbol: 't', factorToBase: 1000.0),
        QonvertUnit(code: 'lb', name: 'Pound', symbol: 'lb', factorToBase: 0.45359237),
        QonvertUnit(code: 'oz', name: 'Ounce', symbol: 'oz', factorToBase: 0.028349523125),
        QonvertUnit(code: 'st', name: 'Stone', symbol: 'st', factorToBase: 6.35029318),
      ],
    ),
    QonvertCategory(
      id: 'temperature',
      label: 'Temp',
      icon: Icons.thermostat_rounded,
      isTemperature: true,
      units: [
        QonvertUnit(code: 'C', name: 'Celsius', symbol: '°C', factorToBase: 1.0),
        QonvertUnit(code: 'F', name: 'Fahrenheit', symbol: '°F', factorToBase: 1.0),
        QonvertUnit(code: 'K', name: 'Kelvin', symbol: 'K', factorToBase: 1.0),
      ],
    ),
    QonvertCategory(
      id: 'volume',
      label: 'Volume',
      icon: Icons.local_drink_rounded,
      units: [
        QonvertUnit(code: 'L', name: 'Liter', symbol: 'L', factorToBase: 1.0),
        QonvertUnit(code: 'mL', name: 'Milliliter', symbol: 'mL', factorToBase: 0.001),
        QonvertUnit(code: 'tsp', name: 'Teaspoon (US)', symbol: 'tsp', factorToBase: 0.00492892159375),
        QonvertUnit(code: 'tbsp', name: 'Tablespoon (US)', symbol: 'tbsp', factorToBase: 0.01478676478125),
        QonvertUnit(code: 'floz', name: 'Fluid Ounce (US)', symbol: 'fl oz', factorToBase: 0.0295735295625),
        QonvertUnit(code: 'cup', name: 'Cup (US)', symbol: 'cup', factorToBase: 0.2365882365),
        QonvertUnit(code: 'pt', name: 'Pint (US)', symbol: 'pt', factorToBase: 0.473176473),
        QonvertUnit(code: 'qt', name: 'Quart (US)', symbol: 'qt', factorToBase: 0.946352946),
        QonvertUnit(code: 'gal', name: 'Gallon (US)', symbol: 'gal', factorToBase: 3.785411784),
      ],
    ),
    QonvertCategory(
      id: 'speed',
      label: 'Speed',
      icon: Icons.speed_rounded,
      units: [
        QonvertUnit(code: 'kmh', name: 'km/h', symbol: 'km/h', factorToBase: 1.0 / 3.6),
        QonvertUnit(code: 'mph', name: 'mph', symbol: 'mph', factorToBase: 0.44704),
        QonvertUnit(code: 'ms', name: 'm/s', symbol: 'm/s', factorToBase: 1.0),
        QonvertUnit(code: 'kn', name: 'Knot', symbol: 'kn', factorToBase: 0.514444444),
        QonvertUnit(code: 'fts', name: 'ft/s', symbol: 'ft/s', factorToBase: 0.3048),
      ],
    ),
    QonvertCategory(
      id: 'area',
      label: 'Area',
      icon: Icons.crop_square_rounded,
      units: [
        QonvertUnit(code: 'm2', name: 'Square Meter', symbol: 'm²', factorToBase: 1.0),
        QonvertUnit(code: 'km2', name: 'Square Kilometer', symbol: 'km²', factorToBase: 1e6),
        QonvertUnit(code: 'cm2', name: 'Square Centimeter', symbol: 'cm²', factorToBase: 1e-4),
        QonvertUnit(code: 'ha', name: 'Hectare', symbol: 'ha', factorToBase: 1e4),
        QonvertUnit(code: 'ac', name: 'Acre', symbol: 'ac', factorToBase: 4046.8564224),
        QonvertUnit(code: 'ft2', name: 'Square Foot', symbol: 'ft²', factorToBase: 0.09290304),
        QonvertUnit(code: 'yd2', name: 'Square Yard', symbol: 'yd²', factorToBase: 0.83612736),
        QonvertUnit(code: 'mi2', name: 'Square Mile', symbol: 'mi²', factorToBase: 2589988.110336),
      ],
    ),
    QonvertCategory(
      id: 'time',
      label: 'Time',
      icon: Icons.schedule_rounded,
      units: [
        QonvertUnit(code: 's', name: 'Second', symbol: 's', factorToBase: 1.0),
        QonvertUnit(code: 'ms', name: 'Millisecond', symbol: 'ms', factorToBase: 0.001),
        QonvertUnit(code: 'min', name: 'Minute', symbol: 'min', factorToBase: 60.0),
        QonvertUnit(code: 'hr', name: 'Hour', symbol: 'hr', factorToBase: 3600.0),
        QonvertUnit(code: 'day', name: 'Day', symbol: 'd', factorToBase: 86400.0),
        QonvertUnit(code: 'wk', name: 'Week', symbol: 'wk', factorToBase: 604800.0),
        QonvertUnit(code: 'mo', name: 'Month (avg)', symbol: 'mo', factorToBase: 2629800.0),
        QonvertUnit(code: 'yr', name: 'Year (avg)', symbol: 'yr', factorToBase: 31557600.0),
      ],
    ),
    QonvertCategory(
      id: 'data',
      label: 'Data',
      icon: Icons.storage_rounded,
      units: [
        QonvertUnit(code: 'MB', name: 'Megabyte (1000²)', symbol: 'MB', factorToBase: 1e6),
        QonvertUnit(code: 'GB', name: 'Gigabyte (1000³)', symbol: 'GB', factorToBase: 1e9),
        QonvertUnit(code: 'TB', name: 'Terabyte (1000⁴)', symbol: 'TB', factorToBase: 1e12),
        QonvertUnit(code: 'KB', name: 'Kilobyte (1000)', symbol: 'KB', factorToBase: 1e3),
        QonvertUnit(code: 'B', name: 'Byte', symbol: 'B', factorToBase: 1.0),
        QonvertUnit(code: 'KiB', name: 'Kibibyte (1024)', symbol: 'KiB', factorToBase: 1024.0),
        QonvertUnit(code: 'MiB', name: 'Mebibyte (1024²)', symbol: 'MiB', factorToBase: 1048576.0),
        QonvertUnit(code: 'GiB', name: 'Gibibyte (1024³)', symbol: 'GiB', factorToBase: 1073741824.0),
      ],
    ),
    QonvertCategory(
      id: 'energy',
      label: 'Energy',
      icon: Icons.bolt_rounded,
      units: [
        QonvertUnit(code: 'kcal', name: 'Kilocalorie', symbol: 'kcal', factorToBase: 4184.0),
        QonvertUnit(code: 'kJ', name: 'Kilojoule', symbol: 'kJ', factorToBase: 1000.0),
        QonvertUnit(code: 'J', name: 'Joule', symbol: 'J', factorToBase: 1.0),
        QonvertUnit(code: 'cal', name: 'Calorie', symbol: 'cal', factorToBase: 4.184),
        QonvertUnit(code: 'Wh', name: 'Watt-hour', symbol: 'Wh', factorToBase: 3600.0),
        QonvertUnit(code: 'kWh', name: 'Kilowatt-hour', symbol: 'kWh', factorToBase: 3600000.0),
        QonvertUnit(code: 'BTU', name: 'BTU', symbol: 'BTU', factorToBase: 1055.05585262),
      ],
    ),
    QonvertCategory(
      id: 'pressure',
      label: 'Pressure',
      icon: Icons.compress_rounded,
      units: [
        QonvertUnit(code: 'kPa', name: 'Kilopascal', symbol: 'kPa', factorToBase: 1000.0),
        QonvertUnit(code: 'psi', name: 'PSI', symbol: 'psi', factorToBase: 6894.757293168),
        QonvertUnit(code: 'bar', name: 'Bar', symbol: 'bar', factorToBase: 100000.0),
        QonvertUnit(code: 'atm', name: 'Atmosphere', symbol: 'atm', factorToBase: 101325.0),
        QonvertUnit(code: 'Pa', name: 'Pascal', symbol: 'Pa', factorToBase: 1.0),
        QonvertUnit(code: 'mmHg', name: 'mmHg', symbol: 'mmHg', factorToBase: 133.322387415),
      ],
    ),
    QonvertCategory(
      id: 'angle',
      label: 'Angle',
      icon: Icons.rotate_right_rounded,
      units: [
        QonvertUnit(code: 'deg', name: 'Degree', symbol: '°', factorToBase: 1.0),
        QonvertUnit(code: 'rad', name: 'Radian', symbol: 'rad', factorToBase: 57.29577951308232),
        QonvertUnit(code: 'grad', name: 'Gradian', symbol: 'grad', factorToBase: 0.9),
        QonvertUnit(code: 'turn', name: 'Turn', symbol: 'turn', factorToBase: 360.0),
      ],
    ),
    QonvertCategory(
      id: 'base',
      label: 'Base',
      icon: Icons.code_rounded,
      isNumberBase: true,
      units: [
        QonvertUnit(code: 'DEC', name: 'Decimal (Base 10)', symbol: 'DEC', factorToBase: 10),
        QonvertUnit(code: 'HEX', name: 'Hexadecimal (Base 16)', symbol: 'HEX', factorToBase: 16),
        QonvertUnit(code: 'BIN', name: 'Binary (Base 2)', symbol: 'BIN', factorToBase: 2),
        QonvertUnit(code: 'OCT', name: 'Octal (Base 8)', symbol: 'OCT', factorToBase: 8),
      ],
    ),
  ];

  /// Converts a numeric [value] between [from] and [to] within [category].
  /// For Currency, pass live [currencyRates] (units per 1 base currency) to override defaults.
  static double convertNumeric({
    required QonvertCategory category,
    required double value,
    required QonvertUnit from,
    required QonvertUnit to,
    Map<String, double>? currencyRates,
  }) {
    if (from.code == to.code) return value;

    if (category.isTemperature) {
      final celsius = switch (from.code) {
        'C' => value,
        'F' => (value - 32.0) * 5.0 / 9.0,
        'K' => value - 273.15,
        _ => value,
      };
      return switch (to.code) {
        'C' => celsius,
        'F' => celsius * 9.0 / 5.0 + 32.0,
        'K' => celsius + 273.15,
        _ => celsius,
      };
    }

    if (category.isCurrency) {
      final rates = currencyRates ?? fallbackUsdRates;
      final fromRate = rates[from.code] ?? from.factorToBase;
      final toRate = rates[to.code] ?? to.factorToBase;
      if (fromRate == 0) return 0;
      return (value / fromRate) * toRate;
    }

    final base = value * from.factorToBase;
    return base / to.factorToBase;
  }

  /// Converts an integer string between number bases (2, 8, 10, 16).
  static String? convertBase({
    required String rawInput,
    required int fromRadix,
    required int toRadix,
  }) {
    final cleaned = rawInput
        .trim()
        .toUpperCase()
        .replaceAll(' ', '')
        .replaceFirst(RegExp(r'^0[XB]'), '');
    if (cleaned.isEmpty) return '';
    final parsed = BigInt.tryParse(cleaned, radix: fromRadix);
    if (parsed == null) return null;
    return parsed.toRadixString(toRadix).toUpperCase();
  }

  /// Formats a converted floating-point result cleanly for display.
  static String formatNumber(double value, {bool isCurrency = false}) {
    if (value.isNaN || value.isInfinite) return '—';
    if (value == 0) return '0';

    if (isCurrency) {
      final absVal = value.abs();
      if (absVal >= 1) return value.toStringAsFixed(2);
      if (absVal >= 0.01) return value.toStringAsFixed(4);
      return value.toStringAsFixed(6);
    }

    final absVal = value.abs();
    if (absVal >= 1e9 || absVal < 1e-6) {
      return value.toStringAsExponential(4);
    }

    final decimals = absVal >= 1000
        ? 2
        : absVal >= 1
        ? 4
        : 6;
    var s = value.toStringAsFixed(decimals);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s;
  }
}
