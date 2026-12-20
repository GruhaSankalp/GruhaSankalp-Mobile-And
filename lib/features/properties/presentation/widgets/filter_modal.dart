import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/repositories/property_repository.dart';
import '../providers/property_provider.dart';

/// Custom-UI Filter modal wired to live backend cities & localities.
class FilterModal extends ConsumerStatefulWidget {
  final PropertyFilterCriteria initialFilter;
  final ValueChanged<PropertyFilterCriteria> onApply;

  const FilterModal({
    super.key,
    required this.initialFilter,
    required this.onApply,
  });

  static Future<void> show(
    BuildContext context, {
    required PropertyFilterCriteria current,
    required ValueChanged<PropertyFilterCriteria> onApply,
  }) {
    return showGruhaSheet(
      context,
      maxHeightFactor: 0.9,
      builder: (_) => FilterModal(initialFilter: current, onApply: onApply),
    );
  }

  @override
  ConsumerState<FilterModal> createState() => _FilterModalState();
}

class _FilterModalState extends ConsumerState<FilterModal> {
  static const _categories = ['Buy', 'Rent', 'Commercial', 'Plots', 'PG'];
  static const _types = [
    'Apartment',
    'Villa',
    'Independent House',
    'Builder Floor',
    '1RK/Studio House',
    'Plot',
    'Commercial',
    'PG',
    'Shared Flats',
    'Roommate',
  ];
  static const _sorts = [
    ('recommended', 'Recommended'),
    ('newest', 'Newest'),
    ('price-low', 'Price: Low'),
    ('price-high', 'Price: High'),
    ('area', 'Area'),
  ];
  static const _furnishings = ['Fully Furnished', 'Semi Furnished', 'Unfurnished'];
  static const _pgGenders = ['Boys Only', 'Girls Only', 'Unisex'];
  static const _pgSharing = ['Single Room', 'Double Sharing', 'Triple Sharing', '4+ Sharing'];

  late String? _category;
  late String? _city;
  late String? _locality;
  late String? _type;
  late int? _bhk;
  late String? _furnishing;
  late String? _sort;
  late bool _verifiedOnly;
  late bool _dealsOnly;
  late bool _reraOnly;
  late bool _directOwnerOnly;
  late double _minPrice;
  late double _maxPrice;
  late double _minScore;
  late String? _pgGender;
  late String? _pgRoomSharing;
  late bool _pgFoodIncluded;

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilter;
    _category = f.category;
    _city = f.city;
    _locality = f.locality;
    _type = f.propertyType;
    _bhk = f.bedrooms ?? f.minBhk;
    _furnishing = f.furnishing;
    _sort = f.sort ?? 'recommended';
    _verifiedOnly = f.verifiedOnly ?? false;
    _dealsOnly = f.dealsOnly ?? false;
    _reraOnly = f.reraOnly ?? false;
    _directOwnerOnly = f.directOwnerOnly ?? false;
    _minPrice = (f.minPrice ?? 0).toDouble();
    final defaultMax = _isRentScale ? 200000.0 : 50000000.0;
    _maxPrice = (f.maxPrice ?? defaultMax).toDouble().clamp(0, defaultMax);
    _minScore = (f.minCadastralScore ?? 0).toDouble();
    _pgGender = f.pgGender;
    _pgRoomSharing = f.pgRoomSharing;
    _pgFoodIncluded = f.pgFoodIncluded ?? false;
  }

  bool get _isRentScale => _category == 'Rent' || _category == 'PG';
  double get _budgetMax => _isRentScale ? 200000.0 : 50000000.0;

  void _reset() {
    setState(() {
      _category = null;
      _city = null;
      _locality = null;
      _type = null;
      _bhk = null;
      _furnishing = null;
      _sort = 'recommended';
      _verifiedOnly = false;
      _dealsOnly = false;
      _reraOnly = false;
      _directOwnerOnly = false;
      _minPrice = 0;
      _maxPrice = 50000000;
      _minScore = 0;
      _pgGender = null;
      _pgRoomSharing = null;
      _pgFoodIncluded = false;
    });
  }

  void _apply() {
    final maxBound = _budgetMax;
    widget.onApply(
      PropertyFilterCriteria(
        query: widget.initialFilter.query,
        category: _category,
        purpose: _category == 'Rent' || _category == 'PG'
            ? 'Rent'
            : (_category == 'Buy' || _category == 'Plots' ? 'Buy' : null),
        city: _city == 'All' ? null : _city,
        locality: _locality == 'All' ? null : _locality,
        propertyType: _type,
        bedrooms: _bhk != null && _bhk! < 5 ? _bhk : null,
        minBhk: _bhk == 5 ? 5 : null,
        minPrice: _minPrice > 0 ? _minPrice.round() : null,
        maxPrice: _maxPrice < maxBound ? _maxPrice.round() : null,
        furnishing: _furnishing,
        sort: _sort,
        verifiedOnly: _verifiedOnly ? true : null,
        dealsOnly: _dealsOnly ? true : null,
        reraOnly: _reraOnly ? true : null,
        directOwnerOnly: _directOwnerOnly ? true : null,
        minCadastralScore: _minScore > 0 ? _minScore.round() : null,
        pgGender: _pgGender,
        pgRoomSharing: _pgRoomSharing,
        pgFoodIncluded: _pgFoodIncluded ? true : null,
        page: 1,
        pageSize: widget.initialFilter.pageSize ?? 12,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cities = <String>[
      'All',
      ...(ref.watch(citiesProvider).valueOrNull ??
          const <String>[
            'Hyderabad',
            'Bengaluru',
            'Mumbai',
            'Pune',
            'Chennai',
            'Visakhapatnam',
          ]),
    ];
    final localities = (_city != null && _city != 'All')
        ? <String>[
            'All',
            ...(ref.watch(localitiesProvider(_city!)).valueOrNull ??
                const <String>[]),
          ]
        : const <String>[];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
          child: Row(
            children: [
              Expanded(child: Text('Filters', style: context.gType.h2)),
              GruhaButton(
                label: 'Reset',
                variant: GruhaButtonVariant.ghost,
                size: GruhaButtonSize.sm,
                expand: false,
                onPressed: _reset,
              ),
              const SizedBox(width: 4),
              GruhaIconButton(
                icon: GruhaIcons.close,
                size: 32,
                iconSize: 15,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const GruhaDivider(),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Category', style: context.gType.label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _categories
                      .map((c) => GruhaChip(
                            label: c,
                            selected: _category == c,
                            onTap: () => setState(() {
                              _category = _category == c ? null : c;
                              _minPrice = 0;
                              _maxPrice = _budgetMax;
                            }),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GruhaDropdownField<String>(
                        label: 'City',
                        hint: 'All cities',
                        value: _city ?? 'All',
                        items: cities,
                        itemLabel: (c) => c,
                        onChanged: (c) => setState(() {
                          _city = c == 'All' ? null : c;
                          _locality = null;
                        }),
                      ),
                    ),
                    if (localities.length > 1) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: GruhaDropdownField<String>(
                          label: 'Locality',
                          hint: 'All areas',
                          value: _locality ?? 'All',
                          items: localities,
                          itemLabel: (c) => c,
                          searchable: true,
                          onChanged: (l) => setState(
                            () => _locality = l == 'All' ? null : l,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                Text('Sort by', style: context.gType.label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _sorts
                      .map((s) => GruhaChip(
                            label: s.$2,
                            selected: _sort == s.$1,
                            onTap: () => setState(() => _sort = s.$1),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Budget Range', style: context.gType.label),
                    Text(
                      '${CurrencyFormatter.formatCompact(_minPrice)} – ${_maxPrice >= _budgetMax ? "Any" : CurrencyFormatter.formatCompact(_maxPrice)}',
                      style: context.gType.caption.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                GruhaRangeSlider(
                  start: _minPrice.clamp(0, _budgetMax),
                  end: _maxPrice.clamp(0, _budgetMax),
                  min: 0,
                  max: _budgetMax,
                  divisions: 20,
                  onChanged: (s, e) => setState(() {
                    _minPrice = s;
                    _maxPrice = e;
                  }),
                ),
                const SizedBox(height: 12),
                Text('Property Type', style: context.gType.label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _types
                      .map((t) => GruhaChip(
                            label: t,
                            selected: _type == t,
                            onTap: () => setState(() => _type = _type == t ? null : t),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                Text('Bedrooms (BHK)', style: context.gType.label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [1, 2, 3, 4, 5]
                      .map((b) => GruhaChip(
                            label: b == 5 ? '5+ BHK' : '$b BHK',
                            selected: _bhk == b,
                            onTap: () => setState(() => _bhk = _bhk == b ? null : b),
                          ))
                      .toList(),
                ),
                if (_category == 'PG') ...[
                  const SizedBox(height: 16),
                  Text('PG Gender Preference', style: context.gType.label),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _pgGenders
                        .map((g) => GruhaChip(
                              label: g,
                              selected: _pgGender == g,
                              onTap: () => setState(() => _pgGender = _pgGender == g ? null : g),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  Text('Sharing Type', style: context.gType.label),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _pgSharing
                        .map((s) => GruhaChip(
                              label: s,
                              selected: _pgRoomSharing == s,
                              onTap: () => setState(
                                () => _pgRoomSharing = _pgRoomSharing == s ? null : s,
                              ),
                            ))
                        .toList(),
                  ),
                  GruhaSwitchRow(
                    title: 'Food / Meals Included',
                    value: _pgFoodIncluded,
                    onChanged: (v) => setState(() => _pgFoodIncluded = v),
                  ),
                ],
                const SizedBox(height: 16),
                Text('Furnishing', style: context.gType.label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _furnishings
                      .map((f) => GruhaChip(
                            label: f,
                            selected: _furnishing == f,
                            onTap: () => setState(() => _furnishing = _furnishing == f ? null : f),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Min Trust Score', style: context.gType.label),
                    Text('${_minScore.round()}%', style: context.gType.caption),
                  ],
                ),
                GruhaSlider(
                  value: _minScore,
                  min: 0,
                  max: 100,
                  divisions: 10,
                  onChanged: (v) => setState(() => _minScore = v),
                ),
                const GruhaDivider(spacing: 8),
                GruhaSwitchRow(
                  title: 'Verified Properties Only',
                  subtitle: 'Show listings cleared through verification',
                  value: _verifiedOnly,
                  onChanged: (v) => setState(() => _verifiedOnly = v),
                ),
                GruhaSwitchRow(
                  title: 'Exclusive Deals Only',
                  subtitle: 'Special discounted owner & builder offers',
                  value: _dealsOnly,
                  onChanged: (v) => setState(() => _dealsOnly = v),
                ),
                GruhaSwitchRow(
                  title: 'RERA Registered Only',
                  value: _reraOnly,
                  onChanged: (v) => setState(() => _reraOnly = v),
                ),
                GruhaSwitchRow(
                  title: 'Direct Owner Listings',
                  value: _directOwnerOnly,
                  onChanged: (v) => setState(() => _directOwnerOnly = v),
                ),
              ],
            ),
          ),
        ),
        const GruhaDivider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: GruhaButton(
            label: 'Apply Filters',
            icon: GruhaIcons.check,
            onPressed: _apply,
          ),
        ),
      ],
    );
  }
}
