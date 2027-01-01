import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/screens/tools/qonvert/logic/qonvert_currency_service.dart';
import 'package:quibspace/screens/tools/qonvert/logic/qonvert_definitions.dart';
import 'package:quibspace/screens/tools/qonvert/models/qonvert_category.dart';

class QonvertScreen extends StatefulWidget {
  const QonvertScreen({super.key});

  @override
  State<QonvertScreen> createState() => _QonvertScreenState();
}

class _QonvertScreenState extends State<QonvertScreen> {
  final QonvertCurrencyService _currencyService = QonvertCurrencyService();
  final TextEditingController _inputController = TextEditingController(text: '1');

  int _categoryIndex = 0;
  int _fromIndex = 0;
  int _toIndex = 1;

  late final String _localCurrency;
  late final List<QonvertUnit> _currencyUnits;

  Map<String, double>? _liveRates;
  String? _ratesDate;
  String? _ratesSource;
  bool _loadingRates = false;

  QonvertCategory get _category => QonvertDefinitions.categories[_categoryIndex];
  List<QonvertUnit> get _units =>
      _category.isCurrency ? _currencyUnits : _category.units;
  QonvertUnit get _fromUnit => _units[_fromIndex];
  QonvertUnit get _toUnit => _units[_toIndex];

  @override
  void initState() {
    super.initState();
    final countryCode =
        WidgetsBinding.instance.platformDispatcher.locale.countryCode;
    _localCurrency = QonvertDefinitions.resolveCurrencyForCountry(countryCode);
    _currencyUnits = QonvertDefinitions.prioritizedCurrencyUnits(_localCurrency);
    _refreshRates();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _refreshRates() async {
    if (_loadingRates) return;
    setState(() => _loadingRates = true);
    final result = await _currencyService.fetchLatestRates(
      baseCurrency: _localCurrency,
    );
    if (!mounted) return;
    setState(() {
      _loadingRates = false;
      if (result != null) {
        _liveRates = result.rates;
        _ratesDate = result.date;
        _ratesSource = result.source;
      }
    });
  }

  void _selectCategory(int index) {
    if (index == _categoryIndex) return;
    final nextCat = QonvertDefinitions.categories[index];
    setState(() {
      _categoryIndex = index;
      _fromIndex = 0;
      _toIndex = nextCat.units.length > 1 ? 1 : 0;
      if (nextCat.isNumberBase) {
        _inputController.text = '42';
      } else if (_inputController.text.trim().isEmpty ||
          double.tryParse(_inputController.text.trim()) == null) {
        _inputController.text = '1';
      }
    });
  }

  void _swapUnits() {
    setState(() {
      final tmp = _fromIndex;
      _fromIndex = _toIndex;
      _toIndex = tmp;
    });
  }

  String _computeFormattedOutput(QonvertUnit target) {
    final raw = _inputController.text.trim();
    if (raw.isEmpty) return '—';

    if (_category.isNumberBase) {
      final out = QonvertDefinitions.convertBase(
        rawInput: raw,
        fromRadix: _fromUnit.factorToBase.round(),
        toRadix: target.factorToBase.round(),
      );
      return out == null || out.isEmpty ? 'Invalid' : out;
    }

    final parsed = double.tryParse(raw.replaceAll(',', ''));
    if (parsed == null) return '—';

    final converted = QonvertDefinitions.convertNumeric(
      category: _category,
      value: parsed,
      from: _fromUnit,
      to: target,
      currencyRates: _liveRates,
    );
    return QonvertDefinitions.formatNumber(
      converted,
      isCurrency: _category.isCurrency,
    );
  }

  Future<void> _copyText(String label, String text) async {
    if (text == '—' || text == 'Invalid' || text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied $label: $text'),
          duration: const Duration(milliseconds: 1200),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final fgPrimary = isDark
        ? AppColors.foregroundPrimaryDark
        : AppColors.foregroundPrimaryLight;
    final fgSecondary = isDark
        ? AppColors.foregroundSecondaryDark
        : AppColors.foregroundSecondaryLight;

    final resultText = _computeFormattedOutput(_toUnit);
    final isNumberBase = _category.isNumberBase;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: TitleRichText(
          onAppBar: true,
          icon: Icons.swap_horiz_rounded,
          segments: [TitleSegment.cyan('Q'), TitleSegment.foreground('onvert')],
        ),
        actions: [
          if (_category.isCurrency)
            IconButton(
              tooltip: 'Refresh exchange rates',
              onPressed: _loadingRates ? null : _refreshRates,
              icon: _loadingRates
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // Horizontally scrollable category selector
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: QonvertDefinitions.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = QonvertDefinitions.categories[index];
                  final selected = index == _categoryIndex;
                  return ChoiceChip(
                    selected: selected,
                    showCheckmark: false,
                    avatar: Icon(
                      cat.icon,
                      size: 16,
                      color: selected ? primary : fgSecondary,
                    ),
                    label: Text(cat.label),
                    onSelected: (_) => _selectCategory(index),
                  );
                },
              ),
            ),
            if (_category.isCurrency) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    _liveRates != null
                        ? Icons.cloud_done_rounded
                        : Icons.cloud_off_rounded,
                    size: 14,
                    color: _liveRates != null ? primary : fgSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _liveRates != null
                          ? 'Live $_localCurrency rates${_ratesSource != null ? ' • $_ratesSource' : ''}${_ratesDate != null && _ratesDate!.isNotEmpty ? ' • $_ratesDate' : ''}'
                          : 'Offline fallback rates (tap refresh for live)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: fgSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),

            // FROM card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        'FROM',
                        style: AppTypography.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                          color: fgSecondary,
                        ),
                      ),
                      const Spacer(),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _fromIndex,
                          isDense: true,
                          items: [
                            for (int i = 0; i < _units.length; i++)
                              DropdownMenuItem(
                                value: i,
                                child: Text(
                                  '${_units[i].code} — ${_units[i].name}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _fromIndex = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _inputController,
                    onChanged: (_) => setState(() {}),
                    keyboardType: isNumberBase
                        ? TextInputType.text
                        : TextInputType.numberWithOptions(
                            decimal: true,
                            signed: _category.isTemperature,
                          ),
                    style: AppTypography.mono(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: fgPrimary,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: isNumberBase ? 'Enter value' : '0',
                      suffixText: _category.isCurrency ? _fromUnit.code : _fromUnit.symbol,
                      suffixStyle: AppTypography.mono(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: fgSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Swap button overlapping lightly between cards
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: FilledButton.tonalIcon(
                  onPressed: _swapUnits,
                  icon: const Icon(Icons.swap_vert_rounded),
                  label: const Text('Swap'),
                ),
              ),
            ),

            // TO card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: primary.withValues(alpha: 0.45), width: 1.4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        'TO',
                        style: AppTypography.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                          color: primary,
                        ),
                      ),
                      const Spacer(),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _toIndex,
                          isDense: true,
                          items: [
                            for (int i = 0; i < _units.length; i++)
                              DropdownMenuItem(
                                value: i,
                                child: Text(
                                  '${_units[i].code} — ${_units[i].name}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _toIndex = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: SelectableText(
                          resultText,
                          style: AppTypography.mono(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0,
                            color: primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Copy result',
                        onPressed: () => _copyText(_toUnit.code, resultText),
                        icon: Icon(Icons.copy_rounded, color: primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // All conversions at a glance
            Text(
              'ALL ${_category.label.toUpperCase()} CONVERSIONS',
              style: AppTypography.mono(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: fgSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < _units.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: border),
                    _buildConversionRow(
                      unit: _units[i],
                      formatted: _computeFormattedOutput(_units[i]),
                      isSource: i == _fromIndex,
                      fgPrimary: fgPrimary,
                      fgSecondary: fgSecondary,
                      primary: primary,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversionRow({
    required QonvertUnit unit,
    required String formatted,
    required bool isSource,
    required Color fgPrimary,
    required Color fgSecondary,
    required Color primary,
  }) {
    return InkWell(
      onTap: () => _copyText(unit.code, formatted),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Text(
                unit.code,
                style: AppTypography.mono(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: isSource ? primary : fgSecondary,
                ),
              ),
            ),
            Expanded(
              child: Text(
                unit.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: fgSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                formatted,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: AppTypography.mono(
                  fontSize: 13.5,
                  fontWeight: isSource ? FontWeight.w800 : FontWeight.w600,
                  letterSpacing: 0,
                  color: isSource ? primary : fgPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
