import 'package:material_ui/material_ui.dart';

class QonvertUnit {
  const QonvertUnit({
    required this.code,
    required this.name,
    required this.symbol,
    required this.factorToBase,
  });

  final String code;
  final String name;
  final String symbol;

  /// Multiplier to convert 1 of this unit into the category's base unit.
  /// For Currency, this is the rate relative to 1 USD (base = USD, so rate = units per 1 USD).
  /// For Number Base, this stores the radix (2, 8, 10, 16).
  final double factorToBase;
}

class QonvertCategory {
  const QonvertCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.units,
    this.isCurrency = false,
    this.isTemperature = false,
    this.isNumberBase = false,
  });

  final String id;
  final String label;
  final IconData icon;
  final List<QonvertUnit> units;
  final bool isCurrency;
  final bool isTemperature;
  final bool isNumberBase;
}
