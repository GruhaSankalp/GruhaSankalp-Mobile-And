import 'package:flutter/widgets.dart';
import '../../../core/ui/gruha_ui.dart';
import '../../../core/utils/calculators.dart';
import '../../../core/utils/currency_formatter.dart';

/// Home buying calculators: EMI, affordability, stamp duty and area.
class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  int _tab = 0;
  String _from = 'Sq. yard (gaj)';
  String _to = 'Sq. ft';

  final _loan = TextEditingController(text: '5000000');
  final _rate = TextEditingController(text: '8.5');
  final _years = TextEditingController(text: '20');
  final _income = TextEditingController(text: '100000');
  final _existing = TextEditingController(text: '0');
  final _price = TextEditingController(text: '7500000');
  final _duty = TextEditingController(text: '5.5');
  final _registration = TextEditingController(text: '0.5');
  final _area = TextEditingController(text: '200');

  late final _all = [
    _loan, _rate, _years, _income, _existing, _price, _duty, _registration, _area,
  ];

  @override
  void initState() {
    super.initState();
    for (final c in _all) {
      c.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '').trim()) ?? 0;

  int get _termYears => _num(_years).round().clamp(0, 40);

  Widget _field(String label, TextEditingController c) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: GruhaTextField(
          label: label,
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
      );

  Widget _result(String label, String value, [List<(String, String)> rows = const []]) {
    final g = context.gruha;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: g.subtle, borderRadius: GruhaRadius.lgAll),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.gType.subtext),
          const SizedBox(height: 2),
          Text(value, style: context.gType.h1),
          for (final (k, v) in rows) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Text(k, style: context.gType.subtext)),
                const SizedBox(width: 12),
                Text(v, style: context.gType.bodyStrong),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _money(double v) => CurrencyFormatter.formatCompact(v.round());

  List<Widget> _content() {
    switch (_tab) {
      case 0:
        final months = _termYears * 12;
        final emi = Calculators.emi(_num(_loan), _num(_rate), _termYears);
        return [
          _field('Loan amount (₹)', _loan),
          _field('Interest rate (% a year)', _rate),
          _field('Loan period (years)', _years),
          _result('Monthly EMI', CurrencyFormatter.formatFull(emi.round()), [
            ('Total interest', _money(emi * months - (emi > 0 ? _num(_loan) : 0))),
            ('Total payable', _money(emi * months)),
          ]),
        ];
      case 1:
        final loan = Calculators.affordableLoan(
          monthlyIncome: _num(_income),
          existingEmi: _num(_existing),
          annualRatePct: _num(_rate),
          years: _termYears,
        );
        return [
          _field('Monthly income (₹)', _income),
          _field('Current EMIs each month (₹)', _existing),
          _field('Interest rate (% a year)', _rate),
          _field('Loan period (years)', _years),
          _result('You may be able to borrow', _money(loan), [
            ('With 20% down payment, home up to', _money(loan / 0.8)),
          ]),
          const SizedBox(height: 10),
          Text(
            'Assumes 45% of income can go to EMIs. Your bank decides the actual amount.',
            style: context.gType.subtext,
          ),
        ];
      case 2:
        final price = _num(_price);
        final duty = price * _num(_duty) / 100;
        final reg = price * _num(_registration) / 100;
        return [
          _field('Property value (₹)', _price),
          _field('Stamp duty (%)', _duty),
          _field('Registration fee (%)', _registration),
          _result('Duty and registration', _money(duty + reg), [
            ('Stamp duty', _money(duty)),
            ('Registration', _money(reg)),
            ('Total with property value', _money(price + duty + reg)),
          ]),
          const SizedBox(height: 10),
          Text(
            'Rates differ by state and change over time. Enter the current rates for your state.',
            style: context.gType.subtext,
          ),
        ];
      default:
        final units = Calculators.areaUnits.keys.toList();
        final out = Calculators.convertArea(_num(_area), _from, _to);
        return [
          _field('Area', _area),
          GruhaDropdownField<String>(
            label: 'From',
            hint: 'Unit',
            value: _from,
            items: units,
            itemLabel: (u) => u,
            onChanged: (u) => setState(() => _from = u),
          ),
          const SizedBox(height: 14),
          GruhaDropdownField<String>(
            label: 'To',
            hint: 'Unit',
            value: _to,
            items: units,
            itemLabel: (u) => u,
            onChanged: (u) => setState(() => _to = u),
          ),
          const SizedBox(height: 14),
          _result(_to, out.toStringAsFixed(out >= 100 ? 1 : 3)),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return GruhaScaffold(
      topBar: const GruhaTopBar(title: 'Calculators'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: GruhaSegmentedTabs(
              tabs: const ['EMI', 'Budget', 'Duty', 'Area'],
              activeIndex: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: ListView(
              key: ValueKey(_tab),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: _content(),
            ),
          ),
        ],
      ),
    );
  }
}
