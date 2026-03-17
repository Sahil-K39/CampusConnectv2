import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/theme/brand_tokens.dart';
import '../data/google_auth_service.dart';

enum _AccountRole { student, owner }

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  final int initialTabIndex;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  final _loginEmailController = TextEditingController(text: 'student@campusconnect.com');
  final _loginPasswordController = TextEditingController(text: 'Student@1234');

  final _registerNameController = TextEditingController();
  final _registerEmailController = TextEditingController();
  final _registerPasswordController = TextEditingController();

  _AccountRole _registerRole = _AccountRole.student;
  bool _showLoginPassword = false;
  bool _showRegisterPassword = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _registerNameController.dispose();
    _registerEmailController.dispose();
    _registerPasswordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);

    try {
      await context.read<AppController>().login(
            email: _loginEmailController.text,
            password: _loginPasswordController.text,
          );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Signed in successfully.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);

    try {
      final controller = context.read<AppController>();
      await controller.register(
        name: _registerNameController.text,
        email: _registerEmailController.text,
        password: _registerPasswordController.text,
      );

      if (_registerRole == _AccountRole.owner) {
        await controller.promoteToOwner();
      }

      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _registerRole == _AccountRole.owner
                ? 'Owner account created successfully.'
                : 'Student account created successfully.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _continueWithGoogle() async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final controller = context.read<AppController>();

    try {
      final accessToken = await GoogleAuthService.signInForAccessToken();
      if (!mounted) return;
      await controller.loginWithGoogle(accessToken);

      if (_tabController.index == 1 && _registerRole == _AccountRole.owner) {
        await controller.promoteToOwner();
      }

      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Google sign-in completed successfully.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  void _applyDemo(_DemoAccount account) {
    _loginEmailController.text = account.email;
    _loginPasswordController.text = account.password;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AppController>(
      builder: (context, controller, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Welcome'),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: BrandTokens.heroGradient,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'The same CampusConnect, now on Android',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Sign in with your existing web account, register as a student or owner, and keep listings, saved items, subscriptions, and notifications in sync.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      tabs: const [
                        Tab(text: 'Sign in'),
                        Tab(text: 'Register'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _AuthFormCard(
                        title: 'Continue where you left off',
                        subtitle: 'Students, owners, and admins all use the shared backend login.',
                        googleEnabled: GoogleAuthService.isConfigured,
                        authBusy: controller.authBusy,
                        onGoogle: controller.authBusy ? null : _continueWithGoogle,
                        fields: [
                          _FormField(
                            label: 'Email',
                            controller: _loginEmailController,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          _FormField(
                            label: 'Password',
                            controller: _loginPasswordController,
                            obscureText: !_showLoginPassword,
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _showLoginPassword = !_showLoginPassword;
                                });
                              },
                              icon: Icon(
                                _showLoginPassword
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                              ),
                            ),
                          ),
                        ],
                        buttonLabel: controller.authBusy ? 'Signing in...' : 'Sign in',
                        enabled: !controller.authBusy,
                        onSubmit: controller.authBusy ? null : _login,
                        footer: _DemoAccounts(onSelect: _applyDemo),
                      ),
                      _AuthFormCard(
                        title: 'Create your account',
                        subtitle: 'Choose whether you are joining CampusConnect as a student or as an owner/provider.',
                        googleEnabled: GoogleAuthService.isConfigured,
                        authBusy: controller.authBusy,
                        onGoogle: controller.authBusy ? null : _continueWithGoogle,
                        roleSelector: _RoleSelector(
                          value: _registerRole,
                          onChanged: (value) {
                            setState(() {
                              _registerRole = value;
                            });
                          },
                        ),
                        roleNote: _registerRole == _AccountRole.student
                            ? 'Student accounts are free and work right away across mobile and web.'
                            : 'Owner accounts can publish listings and manage bookings after subscription activation.',
                        fields: [
                          _FormField(
                            label: _registerRole == _AccountRole.owner
                                ? 'Full name or business name'
                                : 'Full name',
                            controller: _registerNameController,
                          ),
                          _FormField(
                            label: 'Email',
                            controller: _registerEmailController,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          _FormField(
                            label: 'Password',
                            controller: _registerPasswordController,
                            obscureText: !_showRegisterPassword,
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _showRegisterPassword = !_showRegisterPassword;
                                });
                              },
                              icon: Icon(
                                _showRegisterPassword
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                              ),
                            ),
                          ),
                        ],
                        buttonLabel: controller.authBusy
                            ? 'Creating account...'
                            : _registerRole == _AccountRole.owner
                                ? 'Create owner account'
                                : 'Create student account',
                        enabled: !controller.authBusy,
                        onSubmit: controller.authBusy ? null : _register,
                        footer: _RegisterNote(role: _registerRole),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AuthFormCard extends StatelessWidget {
  const _AuthFormCard({
    required this.title,
    required this.subtitle,
    required this.googleEnabled,
    required this.authBusy,
    required this.onGoogle,
    required this.fields,
    required this.buttonLabel,
    required this.enabled,
    required this.onSubmit,
    required this.footer,
    this.roleSelector,
    this.roleNote,
  });

  final String title;
  final String subtitle;
  final bool googleEnabled;
  final bool authBusy;
  final VoidCallback? onGoogle;
  final List<_FormField> fields;
  final String buttonLabel;
  final bool enabled;
  final VoidCallback? onSubmit;
  final Widget footer;
  final Widget? roleSelector;
  final String? roleNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                if (roleSelector != null) ...[
                  const SizedBox(height: 18),
                  roleSelector!,
                ],
                if ((roleNote ?? '').isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    roleNote!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: googleEnabled && !authBusy ? onGoogle : null,
                  icon: authBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.g_mobiledata_rounded),
                  label: Text(
                    googleEnabled
                        ? 'Continue with Google'
                        : 'Google sign-in needs mobile client IDs',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Divider(color: theme.dividerColor)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        'or use email',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: theme.dividerColor)),
                  ],
                ),
                const SizedBox(height: 16),
                for (final field in fields) ...[
                  TextField(
                    controller: field.controller,
                    keyboardType: field.keyboardType,
                    obscureText: field.obscureText,
                    enabled: enabled,
                    decoration: InputDecoration(
                      labelText: field.label,
                      border: const OutlineInputBorder(),
                      suffixIcon: field.suffixIcon,
                    ),
                  ),
                  if (field != fields.last) const SizedBox(height: 14),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onSubmit,
                    child: Text(buttonLabel),
                  ),
                ),
                const SizedBox(height: 18),
                footer,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({
    required this.value,
    required this.onChanged,
  });

  final _AccountRole value;
  final ValueChanged<_AccountRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<_AccountRole>(
      segments: const [
        ButtonSegment<_AccountRole>(
          value: _AccountRole.student,
          icon: Icon(Icons.school_rounded),
          label: Text('Student'),
        ),
        ButtonSegment<_AccountRole>(
          value: _AccountRole.owner,
          icon: Icon(Icons.storefront_rounded),
          label: Text('Owner'),
        ),
      ],
      selected: <_AccountRole>{value},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts({required this.onSelect});

  final ValueChanged<_DemoAccount> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Demo accounts',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final account in _demoAccounts)
              ActionChip(
                label: Text(account.label),
                onPressed: () => onSelect(account),
              ),
          ],
        ),
      ],
    );
  }
}

class _RegisterNote extends StatelessWidget {
  const _RegisterNote({required this.role});

  final _AccountRole role;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      role == _AccountRole.student
          ? 'Student accounts unlock listings, saved items, alerts, roommates, and the same notification feed used on the web app.'
          : 'Owner accounts are promoted to the owner role right after signup so subscriptions and dashboard tools work on both mobile and web.',
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.45,
      ),
    );
  }
}

class _FormField {
  const _FormField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
}

class _DemoAccount {
  const _DemoAccount({
    required this.label,
    required this.email,
    required this.password,
  });

  final String label;
  final String email;
  final String password;
}

const _demoAccounts = <_DemoAccount>[
  _DemoAccount(
    label: 'Student demo',
    email: 'student@campusconnect.com',
    password: 'Student@1234',
  ),
  _DemoAccount(
    label: 'Owner demo',
    email: 'owner@campusconnect.com',
    password: 'Owner@1234',
  ),
  _DemoAccount(
    label: 'Admin demo',
    email: 'admin@campusconnect.com',
    password: 'Admin@1234',
  ),
];
