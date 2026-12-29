import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../../../../core/utils/text_cleaner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/localities.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/validators/form_validators.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../engagement/data/engagement_service.dart';
import '../../../gruha_ai/presentation/providers/ai_provider.dart';
import '../providers/property_provider.dart';
import '../widgets/property_location_picker_card.dart';

/// Complete 5-step Post Property wizard matching web `/post-property`:
/// - Fixes Commercial sub-type distinct selection bug!
/// - AI description via `AiRemoteDataSource.describeListing` (never a search answer)
/// - Sends real `latitude` & `longitude` from `PropertyLocationPickerCard`!
/// - Uses live `citiesProvider` + `FormValidators` (`area >= 50`, title 4-100, desc <= 2000)!
/// - Full PG Phase 1, Plot, Commercial & Residential fields + Amenities + Custom Amenity!
/// - Photo attachment step supporting https:// URLs or local files uploaded via `/v1/uploads/images`!
class PostPropertyScreen extends ConsumerStatefulWidget {
  const PostPropertyScreen({super.key});

  @override
  ConsumerState<PostPropertyScreen> createState() => _PostPropertyScreenState();
}

class _PostPropertyScreenState extends ConsumerState<PostPropertyScreen> {
  int _step = 0; // 0..4

  // Step 1: Category & Type
  String _category = 'Residential'; // Residential | Commercial | Plots | PG
  String _purpose = 'Buy';
  String _type = 'Apartment';
  String _commercialSubtype = 'Office Space';

  // Step 2: Location & Price
  String _city = 'Hyderabad';
  final _localityC = TextEditingController();
  static const _otherArea = 'Other area in Hyderabad';
  bool _otherLocality = false;
  final _addressC = TextEditingController();
  final _priceC = TextEditingController();
  final _maintenanceC = TextEditingController();
  String _maintInterval = 'Monthly';
  final _depositC = TextEditingController();
  String _ownership = 'Freehold';
  String _availableFrom = 'Immediate';
  double _lat = 17.4401;
  double _lng = 78.3489;
  bool _pinSelected = false;

  // Step 3: Specs & Amenities
  final _areaC = TextEditingController();
  final _carpetC = TextEditingController();
  int _bhk = 2;
  int _baths = 2;
  int _balconies = 1;
  final _floorC = TextEditingController();
  final _totalFloorsC = TextEditingController();
  String _facing = 'East';
  String _furnishing = 'Semi Furnished';
  String _possession = 'Ready to Move';
  final _projectC = TextEditingController();
  final _reraC = TextEditingController();
  bool _gated = true;
  bool _pooja = false;
  bool _servant = false;
  bool _study = false;
  bool _store = false;

  // Plot fields
  final _plotLenC = TextEditingController();
  final _plotBrdC = TextEditingController();
  final _roadWidthC = TextEditingController();
  String _authority = 'HMDA';
  bool _cornerPlot = false;
  bool _boundaryWall = false;

  // Commercial fields
  String _fitout = 'Warm Shell';
  final _cabinsC = TextEditingController();
  final _meetingC = TextEditingController();

  // PG Phase 1 fields
  String _pgSharing = 'Double Sharing';
  String _pgGender = 'Unisex';
  String _noticePeriod = '1 Month';
  String _pgMeals = '3 Times Meals Included';
  final _pgCurfewC = TextEditingController();
  final _pgWeeklyMenuC = TextEditingController();
  bool _pgVisitors = true;
  bool _pgSmoking = false;

  // Amenities
  final Set<String> _amenities = {'Lift', 'Power Backup', 'Security'};
  final _customAmenityC = TextEditingController();

  // Step 4: Title & AI Description
  final _titleC = TextEditingController();
  final _descC = TextEditingController();
  bool _generatingAi = false;

  // Step 5: Photos & Submit
  final List<String> _photoEntries = [];
  bool _publishing = false;

  static const _commonAmenities = [
    'Lift', 'Power Backup', 'Security', 'CCTV', 'Gym', 'Swimming Pool',
    'Parking', 'Clubhouse', 'Park', 'Wi-Fi', 'Water Purifier', 'Intercom',
    'EV Charging', 'Laundry', 'AC', 'Geyser', 'Housekeeping',
  ];

  @override
  void dispose() {
    for (final c in [
      _localityC, _addressC, _priceC, _maintenanceC, _depositC, _areaC,
      _carpetC, _floorC, _totalFloorsC, _projectC, _reraC, _plotLenC,
      _plotBrdC, _roadWidthC, _cabinsC, _meetingC, _pgCurfewC, _pgWeeklyMenuC,
      _customAmenityC, _titleC, _descC,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _backendCategory => switch (_category) {
        'Plots' => 'Plots',
        'Commercial' => 'Commercial',
        'PG' => 'PG',
        _ => _purpose == 'Rent' ? 'Rent' : 'Buy',
      };

  List<String> get _subtypes => switch (_category) {
        'Commercial' => ['Office Space', 'Retail Shop', 'Showroom', 'Warehouse'],
        'Plots' => ['Residential Plot', 'Commercial Land'],
        'PG' => ['PG/Hostel', 'Shared Flats', 'Roommate'],
        _ => ['Apartment', 'Builder Floor', 'Independent House', 'Villa', '1RK/Studio House'],
      };

  /// Uses the list's own spelling when the area is on it.
  void _setLocality(String text) {
    final name = knownLocality(text);
    setState(() {
      _localityC.text = name;
      _otherLocality = name.isEmpty
          ? _otherLocality
          : !hyderabadLocalities.contains(name);
    });
  }

  bool _validateStep(int step) {
    if (step == 1) {
      _setLocality(_localityC.text);
      final locErr = FormValidators.validateLocality(_localityC.text);
      final priceErr = FormValidators.validatePrice(_priceC.text);
      if (locErr != null) {
        context.showToast(locErr, isError: true);
        return false;
      }
      if (priceErr != null) {
        context.showToast(priceErr, isError: true);
        return false;
      }
    } else if (step == 2) {
      final areaErr = FormValidators.validateArea(_areaC.text);
      if (areaErr != null) {
        context.showToast(areaErr, isError: true);
        return false;
      }
    } else if (step == 3) {
      final titleErr = FormValidators.validatePropertyTitle(_titleC.text);
      final descErr = FormValidators.validateDescription(_descC.text);
      if (titleErr != null) {
        context.showToast(titleErr, isError: true);
        return false;
      }
      if (descErr != null) {
        context.showToast(descErr, isError: true);
        return false;
      }
    }
    return true;
  }

  Future<void> _generateAiDescription() async {
    final loc = _localityC.text.trim().isNotEmpty ? _localityC.text.trim() : _city;
    final price = _priceC.text.trim();
    final area = _areaC.text.trim();
    final label = _category == 'Commercial' ? _commercialSubtype : _type;
    final deal = _purpose == 'Buy' ? 'Sale' : _purpose;
    final bhkText = _category == 'Residential' ? '$_bhk BHK ' : '';
    final prompt = [
      'Write a crisp, professional real estate listing description (under 150 words) for a $bhkText$label for $deal in $loc, $_city.',
      if (area.isNotEmpty) 'Area: $area sq.ft.',
      if (price.isNotEmpty) 'Price: ₹$price.',
      if (_amenities.isNotEmpty) 'Key amenities: ${_amenities.take(6).join(", ")}.',
    ].join(' ');
    setState(() => _generatingAi = true);
    try {
      final text = await ref.read(aiRemoteDataSourceProvider).describeListing(prompt);
      if (!mounted) return;
      if (_titleC.text.trim().isEmpty) {
        _titleC.text = '$bhkText$label for $deal in $loc';
      }
      _descC.text = TextCleaner.plain(text.length > 2000 ? text.substring(0, 2000) : text);
      setState(() => _generatingAi = false);
      context.showToast('AI draft generated!', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _generatingAi = false);
      context.showToast(
        e is AppException ? e.message : 'Could not generate AI description.',
        isError: true,
      );
    }
  }

  Future<void> _pickPhotos({required bool camera}) async {
    final room = 8 - _photoEntries.length;
    if (room <= 0) {
      context.showToast('Maximum 8 photos allowed', isWarning: true);
      return;
    }
    try {
      final picker = ImagePicker();
      final List<XFile> picked;
      if (camera) {
        final shot = await picker.pickImage(
            source: ImageSource.camera, maxWidth: 2000, imageQuality: 82);
        picked = [if (shot != null) shot];
      } else {
        picked = await picker.pickMultiImage(maxWidth: 2000, imageQuality: 82);
      }
      if (!mounted || picked.isEmpty) return;
      setState(() => _photoEntries.addAll(picked.take(room).map((x) => x.path)));
      if (picked.length > room) {
        context.showToast('Only the first 8 photos were added', isWarning: true);
      }
    } catch (_) {
      if (mounted) {
        context.showToast('Could not open the ${camera ? "camera" : "gallery"}',
            isError: true);
      }
    }
  }

  Future<void> _publish() async {
    final auth = ref.read(authNotifierProvider);
    if (!auth.isAuthenticated) {
      context.showToast('Sign in to publish your property', isWarning: true);
      context.push('/login');
      return;
    }
    if (!(auth.user?.isLister ?? false)) {
      context.showToast('Switch to Owner, Agent, or Builder role first', isWarning: true);
      return;
    }
    if (!_validateStep(1) || !_validateStep(2) || !_validateStep(3)) return;

    setState(() => _publishing = true);
    try {
      // Upload any local file paths first via /v1/uploads/images?kind=images.
      final finalUrls = <String>[];
      final localFiles = <File>[];
      for (final entry in _photoEntries) {
        if (entry.startsWith('http://') || entry.startsWith('https://')) {
          finalUrls.add(entry);
        } else {
          final f = File(entry);
          if (f.existsSync()) localFiles.add(f);
        }
      }
      if (localFiles.isNotEmpty) {
        final uploaded = await ref
            .read(engagementServiceProvider)
            .uploadFiles(localFiles, kind: 'images');
        finalUrls.addAll(uploaded);
      }

      final payload = <String, dynamic>{
        'title': _titleC.text.trim(),
        'type': _category == 'Commercial'
            ? 'Commercial'
            : (_category == 'Plots'
                ? (_type == 'Commercial Land' ? 'Commercial' : 'Plot')
                : (_type == 'PG/Hostel' ? 'PG' : _type)),
        if (_category == 'Commercial') 'commercialSubtype': _commercialSubtype,
        'purpose': (_category == 'PG' || _purpose == 'Lease') ? 'Rent' : (_category == 'Plots' ? 'Buy' : _purpose),
        'category': _backendCategory,
        'city': _city,
        'locality': _localityC.text.trim(),
        'address': _addressC.text.trim().isNotEmpty
            ? _addressC.text.trim()
            : '${_localityC.text.trim()}, $_city',
        'price': double.tryParse(_priceC.text.trim()) ?? 0,
        'area': double.tryParse(_areaC.text.trim()) ?? 0,
        if (_carpetC.text.trim().isNotEmpty)
          'carpetArea': double.tryParse(_carpetC.text.trim()),
        if (_category == 'Residential') ...{
          'bedrooms': _bhk,
          'bathrooms': _baths,
          'balconies': _balconies,
          'poojaRoom': _pooja,
          'servantRoom': _servant,
          'studyRoom': _study,
          'storeRoom': _store,
          'gatedSecurity': _gated,
        },
        if (_floorC.text.trim().isNotEmpty) 'floor': _floorC.text.trim(),
        if (_totalFloorsC.text.trim().isNotEmpty)
          'totalFloors': int.tryParse(_totalFloorsC.text.trim()),
        'facing': _facing,
        'furnishing': _furnishing,
        'possessionStatus': _possession,
        if (_maintenanceC.text.trim().isNotEmpty) ...{
          'maintenanceFee': double.tryParse(_maintenanceC.text.trim()),
          'maintenanceInterval': _maintInterval,
        },
        if ((_purpose == 'Rent' || _category == 'PG') && _depositC.text.trim().isNotEmpty)
          'securityDeposit': double.tryParse(_depositC.text.trim()),
        if (_purpose == 'Buy' && _category != 'PG') 'ownershipType': _ownership,
        'availableFrom': _availableFrom,
        if (_projectC.text.trim().isNotEmpty) 'projectName': _projectC.text.trim(),
        if (_reraC.text.trim().isNotEmpty) 'reraId': _reraC.text.trim(),
        if (_pinSelected) ...{
          'latitude': _lat,
          'longitude': _lng,
        },
        if (_category == 'Plots') ...{
          if (_plotLenC.text.trim().isNotEmpty)
            'plotLength': double.tryParse(_plotLenC.text.trim()),
          if (_plotBrdC.text.trim().isNotEmpty)
            'plotBreadth': double.tryParse(_plotBrdC.text.trim()),
          if (_roadWidthC.text.trim().isNotEmpty)
            'roadWidth': double.tryParse(_roadWidthC.text.trim()),
          'approvalAuthority': _authority,
          'cornerPlot': _cornerPlot,
          'boundaryWall': _boundaryWall,
        },
        if (_category == 'Commercial') ...{
          'commercialFitout': _fitout,
          if (_cabinsC.text.trim().isNotEmpty)
            'cabins': int.tryParse(_cabinsC.text.trim()),
          if (_meetingC.text.trim().isNotEmpty)
            'meetingRooms': int.tryParse(_meetingC.text.trim()),
        },
        if (_category == 'PG') ...{
          'pgRoomSharing': _pgSharing,
          'pgGender': _pgGender,
          'noticePeriod': _noticePeriod,
          'pgFoodIncluded': _pgMeals != 'Self Cooking / No Food',
          'pgMealType': _pgMeals,
          if (_pgCurfewC.text.trim().isNotEmpty) 'pgCurfewTime': _pgCurfewC.text.trim(),
          if (_pgWeeklyMenuC.text.trim().isNotEmpty)
            'pgWeeklyMenu': _pgWeeklyMenuC.text.trim(),
          'pgVisitorsAllowed': _pgVisitors,
          'pgSmokingAllowed': _pgSmoking,
        },
        'description': _descC.text.trim(),
        'amenities': _amenities.toList(),
        'imageUrls': finalUrls,
      };

      final created = await ref
          .read(propertyRemoteDataSourceProvider)
          .createProperty(payload);
      ref.invalidate(sellerPropertiesProvider);
      ref.invalidate(sellerStatsProvider);
      if (!mounted) return;
      setState(() => _publishing = false);
      context.showToast('Property submitted for verification!', isSuccess: true);
      context.pushReplacement('/properties/${created.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _publishing = false);
      context.showToast(
        e is AppException ? e.message : 'Could not publish listing.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final auth = ref.watch(authNotifierProvider);
    final cities = ref.watch(citiesProvider).valueOrNull ??
        const ['Hyderabad'];
    const labels = ['Category', 'Location', 'Specs', 'Description', 'Publish'];

    return GruhaScaffold(
      topBar: GruhaTopBar(
        title: 'Post Property',
        subtitle: 'Step ${_step + 1} of 5 · ${labels[_step]}',
      ),
      bottomBar: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          MediaQuery.paddingOf(context).bottom > 0
              ? MediaQuery.paddingOf(context).bottom + 8
              : 14,
        ),
        decoration: BoxDecoration(
          color: g.surface,
          border: Border(top: BorderSide(color: g.border)),
        ),
        child: Row(
          children: [
            if (_step > 0) ...[
              Expanded(
                child: GruhaButton(
                  label: 'Back',
                  variant: GruhaButtonVariant.outline,
                  onPressed: _publishing ? null : () => setState(() => _step--),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: GruhaButton(
                label: _step < 4 ? 'Continue' : 'Publish Property',
                variant: _step < 4
                    ? GruhaButtonVariant.primary
                    : GruhaButtonVariant.gold,
                icon: _step < 4 ? GruhaIcons.arrowRight : GruhaIcons.checkCircle,
                isLoading: _publishing,
                onPressed: _step < 4
                    ? () {
                        if (_validateStep(_step)) setState(() => _step++);
                      }
                    : _publish,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: GruhaLinearProgress(
              value: (_step + 1) / 5,
              height: 5,
              color: AppColors.steel,
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!auth.isAuthenticated)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GruhaCard(
                        color: g.accentSoft,
                        border: Border.all(color: g.accentBorder),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Sign in to publish your listing.',
                                style: context.gType.label,
                              ),
                            ),
                            GruhaButton(
                              label: 'Sign In',
                              size: GruhaButtonSize.sm,
                              expand: false,
                              onPressed: () => context.push('/login'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (!(auth.user?.isLister ?? false))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GruhaCard(
                        color: g.accentSoft,
                        border: Border.all(color: g.accentBorder),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Buyer accounts cannot post properties yet.',
                              style: context.gType.label,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: GruhaButton(
                                    label: 'Switch to Owner',
                                    size: GruhaButtonSize.sm,
                                    onPressed: () async {
                                      final ok = await ref
                                          .read(authNotifierProvider.notifier)
                                          .updateRole(UserPersona.owner);
                                      if (ok && context.mounted) {
                                        context.showToast('Switched to Owner role!',
                                            isSuccess: true);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: GruhaButton(
                                    label: 'Switch to Builder',
                                    variant: GruhaButtonVariant.outline,
                                    size: GruhaButtonSize.sm,
                                    onPressed: () async {
                                      final ok = await ref
                                          .read(authNotifierProvider.notifier)
                                          .updateRole(UserPersona.builder);
                                      if (ok && context.mounted) {
                                        context.showToast('Switched to Builder role!',
                                            isSuccess: true);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  switch (_step) {
                    0 => _buildStep1(),
                    1 => _buildStep2(cities),
                    2 => _buildStep3(),
                    3 => _buildStep4(),
                    _ => _buildStep5(),
                  },
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1() {
    final purposes = switch (_category) {
      'Commercial' => ['Buy', 'Rent', 'Lease'],
      'Plots' => ['Buy'],
      'PG' => ['Rent'],
      _ => ['Buy', 'Rent'],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Listing Category', style: context.gType.h2),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['Residential', 'Commercial', 'Plots', 'PG']
              .map(
                (c) => GruhaChip(
                  label: c,
                  selected: _category == c,
                  onTap: () => setState(() {
                    _category = c;
                    if (c == 'Plots') {
                      _purpose = 'Buy';
                      _type = 'Residential Plot';
                    } else if (c == 'PG') {
                      _purpose = 'Rent';
                      _type = 'PG/Hostel';
                    } else if (c == 'Commercial') {
                      _purpose = 'Buy';
                      _type = 'Commercial';
                    } else {
                      _purpose = 'Buy';
                      _type = 'Apartment';
                    }
                  }),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 18),
        Text('Purpose', style: context.gType.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: purposes
              .map((p) => GruhaChip(
                    label: p,
                    selected: _purpose == p,
                    onTap: () => setState(() => _purpose = p),
                  ))
              .toList(),
        ),
        const SizedBox(height: 18),
        Text('Property Type', style: context.gType.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _subtypes.map((st) {
            final selected = _category == 'Commercial'
                ? _commercialSubtype == st
                : _type == st;
            return GruhaChip(
              label: st,
              selected: selected,
              onTap: () => setState(() {
                if (_category == 'Commercial') {
                  _commercialSubtype = st;
                  _type = 'Commercial';
                } else {
                  _type = st;
                }
              }),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep2(List<String> cities) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Location & Pricing', style: context.gType.h2),
        const SizedBox(height: 12),
        GruhaDropdownField<String>(
          label: 'City',
          hint: 'Select city',
          value: cities.contains(_city) ? _city : cities.first,
          items: cities,
          itemLabel: (c) => c,
          onChanged: (c) => setState(() => _city = c),
        ),
        const SizedBox(height: 10),
        if (_city == 'Hyderabad')
          GruhaDropdownField<String>(
            label: 'Locality / Area *',
            hint: 'Select locality',
            prefixIcon: GruhaIcons.mapPin,
            value: _otherLocality
                ? _otherArea
                : (_localityC.text.isEmpty ? null : _localityC.text),
            items: const [...hyderabadLocalities, _otherArea],
            itemLabel: (l) => l,
            searchable: true,
            onChanged: (l) => setState(() {
              _otherLocality = l == _otherArea;
              _localityC.text = _otherLocality ? '' : l;
            }),
          ),
        if (_city == 'Hyderabad' && _otherLocality) const SizedBox(height: 10),
        if (_city != 'Hyderabad' || _otherLocality)
          GruhaTextField(
            controller: _localityC,
            label: _otherLocality ? 'Area name *' : 'Locality / Area *',
            hint: 'e.g. Uppal',
            prefixIcon: GruhaIcons.mapPin,
          ),
        const SizedBox(height: 10),
        GruhaTextField(
          controller: _addressC,
          label: 'Street / Building Address',
          hint: 'Optional full address',
        ),
        const SizedBox(height: 14),
        PropertyLocationPickerCard(
          city: _city,
          latitude: _lat,
          longitude: _lng,
          onLocationChanged: ({
            required latitude,
            required longitude,
            address,
            locality,
            city,
          }) {
            setState(() {
              _lat = latitude;
              _lng = longitude;
              _pinSelected = true;
              if (city != null && city.isNotEmpty) _city = city;
              if (locality != null &&
                  locality.isNotEmpty &&
                  _localityC.text.trim().isEmpty) {
                _setLocality(locality);
              }
              if (address != null &&
                  address.isNotEmpty &&
                  _addressC.text.trim().isEmpty) {
                _addressC.text = address;
              }
            });
          },
        ),
        const SizedBox(height: 14),
        GruhaTextField(
          controller: _priceC,
          label: _purpose == 'Rent' || _category == 'PG'
              ? 'Monthly Rent (INR) *'
              : 'Expected Price (INR) *',
          prefixText: '₹',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GruhaTextField(
                controller: _maintenanceC,
                label: 'Maintenance (₹)',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GruhaDropdownField<String>(
                label: 'Interval',
                hint: 'Interval',
                value: _maintInterval,
                items: const ['Monthly', 'Quarterly', 'Annually'],
                itemLabel: (x) => x,
                onChanged: (x) => setState(() => _maintInterval = x),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_purpose == 'Rent' || _category == 'PG')
          GruhaTextField(
            controller: _depositC,
            label: 'Security Deposit (₹)',
            keyboardType: TextInputType.number,
          )
        else
          GruhaDropdownField<String>(
            label: 'Ownership Type',
            hint: 'Ownership',
            value: _ownership,
            items: const [
              'Freehold',
              'Leasehold',
              'Co-operative Society',
              'Power of Attorney',
            ],
            itemLabel: (x) => x,
            onChanged: (x) => setState(() => _ownership = x),
          ),
        const SizedBox(height: 10),
        GruhaDropdownField<String>(
          label: 'Available From',
          hint: 'Select',
          value: _availableFrom,
          items: const ['Immediate', 'Within 15 Days', 'Within 30 Days', 'After 1 Month'],
          itemLabel: (x) => x,
          onChanged: (x) => setState(() => _availableFrom = x),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Specifications & Amenities', style: context.gType.h2),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GruhaTextField(
                controller: _areaC,
                label: _category == 'Plots' ? 'Plot Area (sq.ft) *' : 'Super Area (sq.ft) *',
                hint: 'Min 50',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
            ),
            if (_category != 'Plots') ...[
              const SizedBox(width: 10),
              Expanded(
                child: GruhaTextField(
                  controller: _carpetC,
                  label: 'Carpet Area',
                  hint: 'Optional',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (_category == 'Residential') ...[
          Text('Bedrooms', style: context.gType.label),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [1, 2, 3, 4, 5]
                .map((b) => GruhaChip(
                      label: b == 5 ? '5+' : '$b',
                      selected: _bhk == b,
                      onTap: () => setState(() => _bhk = b),
                    ))
                .toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GruhaDropdownField<int>(
                  label: 'Bathrooms',
                  hint: 'Baths',
                  value: _baths,
                  items: const [1, 2, 3, 4],
                  itemLabel: (b) => b == 4 ? '4+' : '$b',
                  onChanged: (v) => setState(() => _baths = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GruhaDropdownField<int>(
                  label: 'Balconies',
                  hint: 'Balc.',
                  value: _balconies,
                  items: const [0, 1, 2, 3],
                  itemLabel: (b) => b == 3 ? '3+' : '$b',
                  onChanged: (v) => setState(() => _balconies = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: GruhaTextField(controller: _floorC, label: 'Floor No.', hint: 'e.g. 4')),
              const SizedBox(width: 10),
              Expanded(child: GruhaTextField(controller: _totalFloorsC, label: 'Total Floors', hint: 'e.g. 12', keyboardType: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GruhaChip(label: 'Pooja Room', selected: _pooja, onTap: () => setState(() => _pooja = !_pooja)),
              GruhaChip(label: 'Servant Room', selected: _servant, onTap: () => setState(() => _servant = !_servant)),
              GruhaChip(label: 'Study Room', selected: _study, onTap: () => setState(() => _study = !_study)),
              GruhaChip(label: 'Store Room', selected: _store, onTap: () => setState(() => _store = !_store)),
            ],
          ),
          GruhaSwitchRow(
            title: 'Gated Community',
            value: _gated,
            onChanged: (v) => setState(() => _gated = v),
          ),
        ] else if (_category == 'Commercial') ...[
          GruhaDropdownField<String>(
            label: 'Fitout Status',
            hint: 'Select',
            value: _fitout,
            items: const ['Bare Shell', 'Warm Shell', 'Fully Furnished / Plug & Play'],
            itemLabel: (x) => x,
            onChanged: (x) => setState(() => _fitout = x),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: GruhaTextField(controller: _cabinsC, label: 'Private Cabins', keyboardType: TextInputType.number)),
              const SizedBox(width: 10),
              Expanded(child: GruhaTextField(controller: _meetingC, label: 'Meeting Rooms', keyboardType: TextInputType.number)),
            ],
          ),
        ] else if (_category == 'Plots') ...[
          Row(
            children: [
              Expanded(child: GruhaTextField(controller: _plotLenC, label: 'Length (ft)', keyboardType: TextInputType.number)),
              const SizedBox(width: 10),
              Expanded(child: GruhaTextField(controller: _plotBrdC, label: 'Breadth (ft)', keyboardType: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: GruhaTextField(controller: _roadWidthC, label: 'Road Width (ft)', keyboardType: TextInputType.number)),
              const SizedBox(width: 10),
              Expanded(
                child: GruhaDropdownField<String>(
                  label: 'Approval Authority',
                  hint: 'Select',
                  value: _authority,
                  items: const ['HMDA', 'DTCP', 'GHMC', 'RERA Approved Layout', 'Clear Title Deeds'],
                  itemLabel: (x) => x,
                  onChanged: (x) => setState(() => _authority = x),
                ),
              ),
            ],
          ),
          GruhaSwitchRow(title: 'Corner Plot', value: _cornerPlot, onChanged: (v) => setState(() => _cornerPlot = v)),
          GruhaSwitchRow(title: 'Boundary Wall Built', value: _boundaryWall, onChanged: (v) => setState(() => _boundaryWall = v)),
        ] else if (_category == 'PG') ...[
          GruhaDropdownField<String>(
            label: 'Room Sharing Type',
            hint: 'Select',
            value: _pgSharing,
            items: const ['Single Room', 'Double Sharing', 'Triple Sharing', '4+ Sharing'],
            itemLabel: (x) => x,
            onChanged: (x) => setState(() => _pgSharing = x),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GruhaDropdownField<String>(
                  label: 'Gender Preference',
                  hint: 'Select',
                  value: _pgGender,
                  items: const ['Boys Only', 'Girls Only', 'Unisex'],
                  itemLabel: (x) => x,
                  onChanged: (x) => setState(() => _pgGender = x),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GruhaDropdownField<String>(
                  label: 'Notice Period',
                  hint: 'Select',
                  value: _noticePeriod,
                  items: const ['15 Days', '1 Month', '2 Months', 'No Lock-in'],
                  itemLabel: (x) => x,
                  onChanged: (x) => setState(() => _noticePeriod = x),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GruhaDropdownField<String>(
            label: 'Food / Meals Policy',
            hint: 'Select',
            value: _pgMeals,
            items: const [
              '3 Times Meals Included',
              'Breakfast & Dinner Included',
              'Breakfast Only',
              'Self Cooking / No Food',
            ],
            itemLabel: (x) => x,
            onChanged: (x) => setState(() => _pgMeals = x),
          ),
          const SizedBox(height: 10),
          GruhaTextField(controller: _pgCurfewC, label: 'Gate / Curfew Time', hint: 'e.g. No curfew / 11 PM'),
          const SizedBox(height: 10),
          GruhaTextField(controller: _pgWeeklyMenuC, label: 'Weekly Menu (optional)', minLines: 2, maxLines: 3),
          GruhaSwitchRow(title: 'Visitors Allowed', value: _pgVisitors, onChanged: (v) => setState(() => _pgVisitors = v)),
          GruhaSwitchRow(title: 'Smoking Allowed', value: _pgSmoking, onChanged: (v) => setState(() => _pgSmoking = v)),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GruhaDropdownField<String>(
                label: 'Facing',
                hint: 'Facing',
                value: _facing,
                items: const ['East', 'North', 'West', 'South', 'North-East', 'North-West'],
                itemLabel: (x) => x,
                onChanged: (x) => setState(() => _facing = x),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GruhaDropdownField<String>(
                label: 'Furnishing',
                hint: 'Select',
                value: _furnishing,
                items: const ['Fully Furnished', 'Semi Furnished', 'Unfurnished'],
                itemLabel: (x) => x,
                onChanged: (x) => setState(() => _furnishing = x),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GruhaDropdownField<String>(
          label: 'Possession Status',
          hint: 'Select',
          value: _possession,
          items: const ['Ready to Move', 'Under Construction', 'Immediate'],
          itemLabel: (x) => x,
          onChanged: (x) => setState(() => _possession = x),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: GruhaTextField(controller: _projectC, label: 'Project / PG Name')),
            const SizedBox(width: 10),
            Expanded(child: GruhaTextField(controller: _reraC, label: 'RERA ID (optional)')),
          ],
        ),
        const SizedBox(height: 14),
        Text('Amenities (${_amenities.length})', style: context.gType.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: {..._commonAmenities, ..._amenities}
              .map((a) => GruhaChip(
                    label: a,
                    selected: _amenities.contains(a),
                    onTap: () => setState(() {
                      if (_amenities.contains(a)) {
                        _amenities.remove(a);
                      } else {
                        _amenities.add(a);
                      }
                    }),
                  ))
              .toList(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GruhaTextField(
                controller: _customAmenityC,
                hint: 'Add custom amenity…',
              ),
            ),
            const SizedBox(width: 8),
            GruhaButton(
              label: 'Add',
              size: GruhaButtonSize.sm,
              expand: false,
              onPressed: () {
                final v = _customAmenityC.text.trim();
                if (v.isEmpty) return;
                setState(() {
                  _amenities.add(v);
                  _customAmenityC.clear();
                });
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Title & AI Description', style: context.gType.h2),
        const SizedBox(height: 6),
        Text(
          'Let Gruha AI draft a polished buyer-ready listing description for you.',
          style: context.gType.subtext,
        ),
        const SizedBox(height: 12),
        GruhaButton(
          label: 'Generate with Gruha AI',
          variant: GruhaButtonVariant.gold,
          icon: GruhaIcons.sparkles,
          isLoading: _generatingAi,
          onPressed: _generateAiDescription,
        ),
        const SizedBox(height: 14),
        GruhaTextField(
          controller: _titleC,
          label: 'Listing Title * (4–100 chars)',
          hint: 'e.g. Spacious 3 BHK Corner Flat in Kokapet',
          maxLength: 100,
        ),
        const SizedBox(height: 12),
        GruhaTextField(
          controller: _descC,
          label: 'Property Description * (max 2,000 chars)',
          hint: 'Describe layout, ventilation, nearby schools, IT hubs…',
          minLines: 5,
          maxLines: 9,
          maxLength: 2000,
        ),
      ],
    );
  }

  Widget _buildStep5() {
    final price = double.tryParse(_priceC.text.trim()) ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Photos & Preview', style: context.gType.h2),
        const SizedBox(height: 4),
        Text('Add up to 8 clear photos. The first one is the cover.',
            style: context.gType.caption),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GruhaButton(
                label: 'Gallery',
                icon: GruhaIcons.image,
                variant: GruhaButtonVariant.outline,
                onPressed: () => _pickPhotos(camera: false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GruhaButton(
                label: 'Camera',
                icon: GruhaIcons.camera,
                variant: GruhaButtonVariant.outline,
                onPressed: () => _pickPhotos(camera: true),
              ),
            ),
          ],
        ),
        if (_photoEntries.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _photoEntries
                .map(
                  (path) => Semantics(
                    button: true,
                    label: 'Remove photo',
                    child: GestureDetector(
                      onTap: () => setState(() => _photoEntries.remove(path)),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: GruhaRadius.mdAll,
                            child: Image.file(
                              File(path),
                              width: 76,
                              height: 76,
                              fit: BoxFit.cover,
                              cacheWidth: 228,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: context.gruha.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(3),
                                child: GruhaIcon(GruhaIcons.close,
                                    size: 11, color: context.gruha.onPrimary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 16),
        GruhaCard(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GruhaBadge(
                label: '$_backendCategory · ${_category == "Commercial" ? _commercialSubtype : _type}',
                tone: GruhaBadgeTone.gold,
              ),
              const SizedBox(height: 8),
              Text(
                _titleC.text.trim().isNotEmpty ? _titleC.text.trim() : 'Untitled Listing',
                style: context.gType.h2,
              ),
              const SizedBox(height: 4),
              Text(
                '${_localityC.text.trim()}, $_city',
                style: context.gType.subtext,
              ),
              const SizedBox(height: 10),
              Text(
                CurrencyFormatter.formatFull(price),
                style: context.gType.display.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 6),
              Text(
                '${_areaC.text.trim()} sq.ft · ${_amenities.length} amenities · ${_photoEntries.length} photos · ${_pinSelected ? "Map pinned" : "Locality only"}',
                style: context.gType.caption,
              ),
              const SizedBox(height: 10),
              Text(
                'Our team checks every listing before it goes live.',
                style: context.gType.caption.copyWith(color: AppColors.steel),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
