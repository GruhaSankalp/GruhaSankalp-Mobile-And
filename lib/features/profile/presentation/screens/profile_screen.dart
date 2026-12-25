import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/env_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/validators/form_validators.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/main_scaffold_nav.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../engagement/data/engagement_service.dart';
import '../../../properties/presentation/providers/favorites_provider.dart';
import '../../../properties/presentation/providers/property_provider.dart';

/// Clean mobile Profile screen strictly aligned with web `dashboard/page.tsx`
/// and `Header.tsx` user menu:
/// - Guest sees sign-in card + Plans & Pricing / Guides & Blog / Help & Support
/// - Signed-in user sees profile card + 3 stats (Saved, Visits, Compare)
/// - Role-gated links match web exactly:
///     * Seller & Landlord Hub -> Owner, Builder, Admin (`Header.tsx:723`)
///     * Agent Lead Pipeline   -> Agent, Admin (`Header.tsx:734`)
///     * Enquiries             -> Owner, Agent, Builder, Admin
/// - Account Role switcher lives inside `Edit Profile` sheet (like web tab)
/// - Zero duplicates (`Post`, `Search Alerts`, `Gruha AI`, `Projects`, `Settings`)
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    TabScrollRegistry.register(3, _scrollCtrl);
  }

  @override
  void dispose() {
    TabScrollRegistry.unregister(3, _scrollCtrl);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _openEditProfile(UserEntity user) {
    showGruhaSheet(
      context,
      maxHeightFactor: 0.88,
      builder: (_) => _EditProfileSheet(user: user),
    );
  }

  void _openVerifyPhone(UserEntity user) {
    showGruhaSheet(
      context,
      builder: (_) => _VerifyPhoneSheet(initialPhone: user.phoneNumber),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final auth = ref.watch(authNotifierProvider);
    final user = auth.user;
    final favCount = ref.watch(favoritesProvider.select((s) => s.length));
    final compareCount = ref.watch(compareSetProvider.select((s) => s.length));
    final visitsCount = user != null
        ? (ref.watch(myVisitsProvider).valueOrNull?.length ?? 0)
        : 0;
    final topPad = MediaQuery.paddingOf(context).top;

    return GruhaScaffold(
      body: ListView(
        controller: _scrollCtrl,
        padding: EdgeInsets.fromLTRB(16, topPad + 12, 16, 112),
        children: [
          Row(
            children: [
              Expanded(child: Text('Profile', style: context.gType.h1)),
              GruhaIconButton(
                icon: GruhaIcons.settings,
                circle: true,
                size: 38,
                iconSize: 18,
                onPressed: () => context.push('/settings'),
                semanticLabel: 'Settings',
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (user == null)
            GruhaCard(
              elevated: true,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const GruhaAvatar(text: 'G', size: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Guest Mode', style: context.gType.h3),
                            const SizedBox(height: 2),
                            Text(
                              'Sign in to sync saved homes and scheduled visits.',
                              style: context.gType.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: GruhaButton(
                          label: 'Sign In',
                          size: GruhaButtonSize.sm,
                          onPressed: () => context.push('/login'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GruhaButton(
                          label: 'Register',
                          variant: GruhaButtonVariant.outline,
                          size: GruhaButtonSize.sm,
                          onPressed: () => context.push('/signup'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else ...[
            GruhaCard(
              elevated: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      GruhaAvatar(
                        text: user.fullName ?? user.email ?? 'U',
                        size: 50,
                        backgroundColor: g.subtle,
                        foregroundColor: g.heading,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName ?? 'Member',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.gType.h3,
                            ),
                            if (user.email != null) ...[
                              const SizedBox(height: 1),
                              Text(
                                user.email!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.gType.caption,
                              ),
                            ],
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                GruhaBadge(
                                  label: user.roleName ??
                                      user.persona.name.toUpperCase(),
                                  tone: GruhaBadgeTone.navy,
                                ),
                                if (user.phoneVerified)
                                  const GruhaBadge(
                                    label: 'Verified Phone',
                                    tone: GruhaBadgeTone.emerald,
                                    icon: GruhaIcons.checkCircle,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      GruhaIconButton(
                        icon: GruhaIcons.edit,
                        circle: true,
                        size: 36,
                        iconSize: 16,
                        semanticLabel: 'Edit Profile',
                        onPressed: () => _openEditProfile(user),
                      ),
                    ],
                  ),
                  if (!user.phoneVerified) ...[
                    const SizedBox(height: 12),
                    GruhaButton(
                      label: 'Verify Mobile Number',
                      variant: GruhaButtonVariant.gold,
                      size: GruhaButtonSize.sm,
                      icon: GruhaIcons.shieldCheck,
                      onPressed: () => _openVerifyPhone(user),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    count: favCount,
                    label: 'Saved',
                    onTap: () => context.go('/saved'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    count: visitsCount,
                    label: 'Visits',
                    onTap: () => context.push('/dashboard?tab=visits'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    count: compareCount,
                    label: 'Compare',
                    onTap: () => context.push('/compare'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text('My Activity', style: context.gType.label),
            const SizedBox(height: 8),
            GruhaCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  GruhaListRow(
                    leading: GruhaIcon(
                      GruhaIcons.calendar,
                      size: 17,
                      color: g.muted,
                    ),
                    title: 'Scheduled Visits',
                    showChevron: true,
                    onTap: () => context.push('/dashboard?tab=visits'),
                  ),
                  const GruhaDivider(),
                  GruhaListRow(
                    leading: GruhaIcon(
                      GruhaIcons.clock,
                      size: 17,
                      color: g.muted,
                    ),
                    title: 'Recently Viewed',
                    showChevron: true,
                    onTap: () => context.push('/dashboard?tab=recent'),
                  ),
                  if (user.isLister) ...[
                    const GruhaDivider(),
                    GruhaListRow(
                      leading: GruhaIcon(
                        GruhaIcons.messageSquare,
                        size: 17,
                        color: g.muted,
                      ),
                      title: 'Enquiries',
                      showChevron: true,
                      onTap: () => context.push('/dashboard?tab=enquiries'),
                    ),
                  ],
                  if (user.isSellerHubRole) ...[
                    const GruhaDivider(),
                    GruhaListRow(
                      leading: GruhaIcon(
                        GruhaIcons.building,
                        size: 17,
                        color: g.muted,
                      ),
                      title: 'Seller & Landlord Hub',
                      showChevron: true,
                      onTap: () => context.push('/seller'),
                    ),
                  ],
                  if (user.isAgentOrAdmin) ...[
                    const GruhaDivider(),
                    GruhaListRow(
                      leading: GruhaIcon(
                        GruhaIcons.users,
                        size: 17,
                        color: g.muted,
                      ),
                      title: 'Agent Lead Pipeline',
                      showChevron: true,
                      onTap: () => context.push('/agent'),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),
          Text('Account & Resources', style: context.gType.label),
          const SizedBox(height: 8),
          GruhaCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                GruhaListRow(
                  leading: GruhaIcon(GruhaIcons.scale, size: 17, color: context.gruha.muted),
                  title: 'Home loan & area calculators',
                  showChevron: true,
                  onTap: () => context.push('/tools'),
                ),
                const GruhaDivider(),
                GruhaListRow(
                  leading: const GruhaIcon(GruhaIcons.award, size: 17),
                  title: 'Plans & Pricing',
                  showChevron: true,
                  onTap: () => context.push('/pricing'),
                ),
                const GruhaDivider(),
                GruhaListRow(
                  leading: const GruhaIcon(GruhaIcons.bookOpen, size: 17),
                  title: 'Guides & Blog',
                  showChevron: true,
                  onTap: () => context.push('/blog'),
                ),
                const GruhaDivider(),
                GruhaListRow(
                  leading: const GruhaIcon(GruhaIcons.helpCircle, size: 17),
                  title: 'Help & Support',
                  showChevron: true,
                  onTap: () => context.push('/support'),
                ),
              ],
            ),
          ),

          if (user != null) ...[
            const SizedBox(height: 18),
            GruhaButton(
              label: 'Sign Out',
              variant: GruhaButtonVariant.danger,
              icon: GruhaIcons.logout,
              onPressed: () async {
                final ok = await showGruhaConfirm(
                  context,
                  title: 'Sign Out?',
                  message:
                      'You can still browse properties in Guest Mode anytime.',
                  confirmLabel: 'Sign Out',
                  destructive: true,
                );
                if (!ok) return;
                await ref.read(authNotifierProvider.notifier).signOut();
                if (context.mounted) {
                  context.showToast('Signed out', isSuccess: true);
                }
              },
            ),
          ],
          const SizedBox(height: 16),
          Center(
            child: Text(
              'GruhaSankalp v1.0.0',
              style: context.gType.caption.copyWith(color: g.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final int count;
  final String label;
  final VoidCallback onTap;

  const _StatTile({
    required this.count,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GruhaCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        children: [
          Text('$count', style: context.gType.h2),
          const SizedBox(height: 2),
          Text(label, style: context.gType.caption),
        ],
      ),
    );
  }
}

/// Mirrors web `dashboard/page.tsx` My Profile tab:
/// Account Role Switcher + Email (read-only) + Full Name + Phone + City.
class _EditProfileSheet extends ConsumerStatefulWidget {
  final UserEntity user;
  const _EditProfileSheet({required this.user});

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  static const _roles = [
    (UserPersona.buyer, 'Buyer'),
    (UserPersona.owner, 'Owner'),
    (UserPersona.agent, 'Agent'),
    (UserPersona.builder, 'Builder'),
  ];

  late final TextEditingController _emailC;
  late final TextEditingController _nameC;
  late final TextEditingController _phoneC;
  late String _city;
  String? _nameErr;
  String? _phoneErr;
  bool _switchingRole = false;

  @override
  void initState() {
    super.initState();
    final cleanPhone = widget.user.phoneNumber
        .replaceAll(RegExp(r'^\+91'), '')
        .replaceAll(RegExp(r'\D'), '');
    _emailC = TextEditingController(text: widget.user.email ?? '');
    _nameC = TextEditingController(text: widget.user.fullName ?? '');
    _phoneC = TextEditingController(
      text: cleanPhone.length > 10
          ? cleanPhone.substring(cleanPhone.length - 10)
          : cleanPhone,
    );
    _city = (widget.user.city?.isNotEmpty ?? false)
        ? widget.user.city!
        : 'Hyderabad';
  }

  @override
  void dispose() {
    _emailC.dispose();
    _nameC.dispose();
    _phoneC.dispose();
    super.dispose();
  }

  Future<void> _switchRole(UserPersona next, String label) async {
    if (_switchingRole) return;
    setState(() => _switchingRole = true);
    final ok = await ref.read(authNotifierProvider.notifier).updateRole(next);
    if (!mounted) return;
    setState(() => _switchingRole = false);
    if (ok) {
      context.showToast('Switched to $label', isSuccess: true);
    } else {
      final err = ref.read(authNotifierProvider).errorMessage;
      if (err != null) context.showToast(err, isError: true);
    }
  }

  Future<void> _save() async {
    final ne = FormValidators.validateFullName(_nameC.text);
    final pe = _phoneC.text.trim().isEmpty
        ? null
        : FormValidators.validatePhone(_phoneC.text);
    setState(() {
      _nameErr = ne;
      _phoneErr = pe;
    });
    if (ne != null || pe != null) return;

    final ok = await ref.read(authNotifierProvider.notifier).updateProfile(
          fullName: _nameC.text.trim(),
          phone: _phoneC.text.trim().isEmpty ? null : _phoneC.text.trim(),
          city: _city,
        );
    if (!mounted) return;
    if (ok) {
      context.showToast('Profile updated!', isSuccess: true);
      Navigator.of(context).pop();
    } else {
      final err = ref.read(authNotifierProvider).errorMessage;
      if (err != null) context.showToast(err, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authNotifierProvider);
    final currentPersona = auth.user?.persona ?? widget.user.persona;
    final rawCities = ref.watch(citiesProvider).valueOrNull ??
        const <String>[
          'Hyderabad',
          'Bengaluru',
          'Mumbai',
          'Pune',
          'Chennai',
          'Visakhapatnam',
        ];
    final cities = <String>[
      ...rawCities,
      if (!rawCities.contains(_city)) _city,
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('My Profile', style: context.gType.h2)),
              GruhaIconButton(
                icon: GruhaIcons.close,
                size: 32,
                iconSize: 15,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Account Role', style: context.gType.label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _roles.map((r) {
              final active = currentPersona == r.$1;
              return GruhaChip(
                label: r.$2,
                selected: active,
                onTap: (active || _switchingRole)
                    ? null
                    : () => _switchRole(r.$1, r.$2),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Text(
            'Owner, Agent and Builder roles can post properties.',
            style: context.gType.caption,
          ),
          const SizedBox(height: 14),
          const GruhaDivider(),
          const SizedBox(height: 14),
          GruhaTextField(
            label: 'Email (cannot be changed)',
            controller: _emailC,
            enabled: false,
            prefixIcon: GruhaIcons.mail,
          ),
          const SizedBox(height: 10),
          GruhaTextField(
            controller: _nameC,
            label: 'Full Name',
            prefixIcon: GruhaIcons.user,
            errorText: _nameErr,
          ),
          const SizedBox(height: 10),
          GruhaTextField(
            controller: _phoneC,
            label: 'Phone',
            prefixText: '+91',
            keyboardType: TextInputType.phone,
            errorText: _phoneErr,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
          ),
          const SizedBox(height: 10),
          GruhaDropdownField<String>(
            label: 'City',
            hint: 'Select city',
            value: _city,
            items: cities,
            itemLabel: (c) => c,
            onChanged: (c) => setState(() => _city = c),
          ),
          const SizedBox(height: 16),
          GruhaButton(
            label: 'Save Profile',
            isLoading: auth.isLoading && !_switchingRole,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

class _VerifyPhoneSheet extends ConsumerStatefulWidget {
  final String initialPhone;
  const _VerifyPhoneSheet({required this.initialPhone});

  @override
  ConsumerState<_VerifyPhoneSheet> createState() => _VerifyPhoneSheetState();
}

class _VerifyPhoneSheetState extends ConsumerState<_VerifyPhoneSheet> {
  late final TextEditingController _phoneC;
  final _otpC = TextEditingController();
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    final digits = widget.initialPhone
        .replaceAll(RegExp(r'^\+91'), '')
        .replaceAll(RegExp(r'\D'), '');
    _phoneC = TextEditingController(
      text: digits.length > 10 ? digits.substring(digits.length - 10) : digits,
    );
  }

  @override
  void dispose() {
    _phoneC.dispose();
    _otpC.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final err = FormValidators.validatePhone(_phoneC.text);
    if (err != null) {
      context.showToast(err, isError: true);
      return;
    }
    final ok = await ref
        .read(authNotifierProvider.notifier)
        .requestOtp(_phoneC.text.trim(), purpose: 'verify');
    if (!mounted) return;
    if (ok) {
      setState(() => _sent = true);
      final devCode = ref.read(authNotifierProvider).devOtpCode;
      if (EnvConfig.isDev && devCode != null) {
        context.showToast('DEV OTP: $devCode', isWarning: true);
      } else {
        context.showToast('OTP sent!', isSuccess: true);
      }
    }
  }

  Future<void> _verify() async {
    final err = FormValidators.validateOtp(_otpC.text);
    if (err != null) {
      context.showToast(err, isError: true);
      return;
    }
    final n = ref.read(authNotifierProvider.notifier);
    final token = await n.verifyOtp(_phoneC.text.trim(), _otpC.text.trim());
    if (!mounted || token == null) return;
    final ok = await n.verifyPhone(token);
    if (!mounted) return;
    if (ok) {
      context.showToast('Mobile number verified!', isSuccess: true);
      Navigator.of(context).pop();
    } else {
      final msg = ref.read(authNotifierProvider).errorMessage;
      if (msg != null) context.showToast(msg, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authNotifierProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Verify Mobile Number', style: context.gType.h2),
          const SizedBox(height: 12),
          GruhaTextField(
            controller: _phoneC,
            label: 'Mobile Number',
            prefixText: '+91',
            readOnly: _sent,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
          ),
          if (_sent) ...[
            const SizedBox(height: 12),
            if (EnvConfig.isDev && auth.devOtpCode != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'DEV OTP: ${auth.devOtpCode}',
                  style: context.gType.label
                      .copyWith(color: AppColors.warningAmber),
                ),
              ),
            GruhaOtpInput(controller: _otpC, onCompleted: (_) => _verify()),
            const SizedBox(height: 14),
            GruhaButton(
              label: 'Confirm Verification',
              variant: GruhaButtonVariant.gold,
              isLoading: auth.isLoading,
              onPressed: _verify,
            ),
          ] else ...[
            const SizedBox(height: 14),
            GruhaButton(
              label: 'Send OTP',
              isLoading: auth.isLoading,
              onPressed: _send,
            ),
          ],
        ],
      ),
    );
  }
}
