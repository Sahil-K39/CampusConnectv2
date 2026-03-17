import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/brand_tokens.dart';
import '../../admin/presentation/admin_panel_screen.dart';
import '../../alerts/presentation/price_alerts_screen.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../bookings/presentation/my_bookings_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../owner/presentation/owner_dashboard_screen.dart';
import '../../relocation/presentation/relocation_checklist_screen.dart';
import '../../roommates/presentation/roommate_finder_screen.dart';
import '../../shared/widgets/auth_required_card.dart';
import '../../subscription/presentation/subscription_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.onOpenListings,
    required this.onOpenSaved,
    required this.onOpenCampusBot,
    required this.onOpenPartners,
    required this.onOpenMovers,
    required this.onOpenRentals,
  });

  final VoidCallback onOpenListings;
  final VoidCallback onOpenSaved;
  final VoidCallback onOpenCampusBot;
  final VoidCallback onOpenPartners;
  final VoidCallback onOpenMovers;
  final VoidCallback onOpenRentals;

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, controller, _) {
        final messenger = ScaffoldMessenger.of(context);

        Future<void> redetectConnection() async {
          messenger.showSnackBar(
            const SnackBar(content: Text('Checking backend connection...')),
          );

          try {
            final baseUrl = await controller.redetectApiBaseUrl();
            if (!context.mounted) return;
            messenger.showSnackBar(
              SnackBar(content: Text('Connected to $baseUrl')),
            );
          } catch (error) {
            if (!context.mounted) return;
            messenger.showSnackBar(
              SnackBar(content: Text(error.toString())),
            );
          }
        }

        Future<void> editConnection() async {
          final urlController = TextEditingController(text: controller.apiBaseUrl);
          final submittedUrl = await showDialog<String>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Backend URL'),
              content: TextField(
                controller: urlController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'http://192.168.x.x:5000/api',
                  border: OutlineInputBorder(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(urlController.text.trim()),
                  child: const Text('Save'),
                ),
              ],
            ),
          );
          urlController.dispose();

          if (submittedUrl == null || submittedUrl.trim().isEmpty) return;

          try {
            final baseUrl = await controller.useCustomApiBaseUrl(submittedUrl);
            if (!context.mounted) return;
            messenger.showSnackBar(
              SnackBar(content: Text('Connected to $baseUrl')),
            );
          } catch (error) {
            if (!context.mounted) return;
            messenger.showSnackBar(
              SnackBar(content: Text(error.toString())),
            );
          }
        }

        if (!controller.isSignedIn) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              AuthRequiredCard(
                title: 'Sign in to sync your account',
                body: 'Profile, saved listings, booking history, notifications, and owner or admin tools all depend on the same CampusConnect account used in the web app.',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                  );
                },
              ),
              const SizedBox(height: 16),
              const _DemoCard(),
              const SizedBox(height: 16),
              _ConnectionCard(
                currentBaseUrl: controller.apiBaseUrl,
                onAutoDetect: redetectConnection,
                onEditUrl: editConnection,
              ),
              const SizedBox(height: 16),
              _QuickActionsCard(
                onOpenListings: onOpenListings,
                onOpenSaved: onOpenSaved,
                onOpenCampusBot: onOpenCampusBot,
              ),
              const SizedBox(height: 16),
              _ActionSection(
                title: 'Explore campus services',
                actions: [
                  _ActionItem(
                    icon: Icons.card_giftcard_rounded,
                    title: 'Partner offers',
                    subtitle: 'Coupons and student deals from laundry, mess, WiFi, and more',
                    onTap: onOpenPartners,
                  ),
                  _ActionItem(
                    icon: Icons.local_shipping_rounded,
                    title: 'Movers & packers',
                    subtitle: 'Room shifting, packing help, and relocation providers',
                    onTap: onOpenMovers,
                  ),
                  _ActionItem(
                    icon: Icons.devices_other_rounded,
                    title: 'Rentals',
                    subtitle: 'Electronics and furniture rental listings',
                    onTap: onOpenRentals,
                  ),
                ],
              ),
            ],
          );
        }

        final user = controller.user!;
        final theme = Theme.of(context);

        void openPage(Widget child) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => child),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: BrandTokens.heroGradient,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    foregroundColor: Colors.white,
                    child: Text(
                      user.name.isEmpty ? '?' : user.name.substring(0, 1).toUpperCase(),
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    user.email,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text(user.role.toUpperCase())),
                      if ((user.authProvider ?? '').isNotEmpty)
                        Chip(label: Text('Auth: ${user.authProvider}')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _QuickActionsCard(
              onOpenListings: onOpenListings,
              onOpenSaved: onOpenSaved,
              onOpenCampusBot: onOpenCampusBot,
            ),
            const SizedBox(height: 16),
            _ActionSection(
              title: 'Explore campus services',
              actions: [
                _ActionItem(
                  icon: Icons.card_giftcard_rounded,
                  title: 'Partner offers',
                  subtitle: 'Coupons and student deals from laundry, mess, WiFi, and more',
                  onTap: onOpenPartners,
                ),
                _ActionItem(
                  icon: Icons.local_shipping_rounded,
                  title: 'Movers & packers',
                  subtitle: 'Room shifting, packing help, and relocation providers',
                  onTap: onOpenMovers,
                ),
                _ActionItem(
                  icon: Icons.devices_other_rounded,
                  title: 'Rentals',
                  subtitle: 'Electronics and furniture rental listings',
                  onTap: onOpenRentals,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _ActionSection(
              title: 'Student tools',
              actions: [
                _ActionItem(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notifications',
                  subtitle: 'Booking updates, admin broadcasts, and alert matches',
                  onTap: () => openPage(const NotificationsScreen()),
                ),
                _ActionItem(
                  icon: Icons.event_note_rounded,
                  title: 'My bookings',
                  subtitle: 'Track your visit requests and cancellations',
                  onTap: () => openPage(const MyBookingsScreen()),
                ),
                _ActionItem(
                  icon: Icons.add_alert_rounded,
                  title: 'Price alerts',
                  subtitle: 'Create budget alerts synced with the backend',
                  onTap: () => openPage(const PriceAlertsScreen()),
                ),
                _ActionItem(
                  icon: Icons.people_alt_rounded,
                  title: 'Roommate finder',
                  subtitle: 'Match with compatible students using shared preferences',
                  onTap: () => openPage(const RoommateFinderScreen()),
                ),
                _ActionItem(
                  icon: Icons.checklist_rounded,
                  title: 'Relocation checklist',
                  subtitle: 'Generate an AI moving checklist for your city or campus',
                  onTap: () => openPage(
                    RelocationChecklistScreen(repository: controller.repository),
                  ),
                ),
                _ActionItem(
                  icon: Icons.workspace_premium_rounded,
                  title: 'Subscriptions',
                  subtitle: 'Manage student or owner plans',
                  onTap: () => openPage(const SubscriptionScreen()),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _ActionSection(
              title: controller.isOwner || controller.isAdmin ? 'Owner tools' : 'Creator tools',
              actions: [
                _ActionItem(
                  icon: controller.isOwner || controller.isAdmin
                      ? Icons.storefront_rounded
                      : Icons.workspace_premium_rounded,
                  title: controller.isOwner || controller.isAdmin
                      ? 'Owner dashboard'
                      : 'Become an owner',
                  subtitle: controller.isOwner || controller.isAdmin
                      ? 'Manage listings, bookings, renewals, and analytics'
                      : 'Activate an owner plan to publish and manage listings',
                  onTap: () => openPage(
                    controller.isOwner || controller.isAdmin
                        ? const OwnerDashboardScreen()
                        : const SubscriptionScreen(),
                  ),
                ),
              ],
            ),
            if (controller.isAdmin) ...[
              const SizedBox(height: 16),
              _ActionSection(
                title: 'Admin tools',
                actions: [
                  _ActionItem(
                    icon: Icons.admin_panel_settings_outlined,
                    title: 'Admin panel',
                    subtitle: 'Manage users, listings, partner offers, and broadcasts',
                    onTap: () => openPage(const AdminPanelScreen()),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            _ConnectionCard(
              currentBaseUrl: controller.apiBaseUrl,
              onAutoDetect: redetectConnection,
              onEditUrl: editConnection,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Session',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: () async {
                          await controller.logout();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Signed out successfully.')),
                          );
                        },
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Sign out'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({
    required this.onOpenListings,
    required this.onOpenSaved,
    required this.onOpenCampusBot,
  });

  final VoidCallback onOpenListings;
  final VoidCallback onOpenSaved;
  final VoidCallback onOpenCampusBot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick actions',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.tonalIcon(
                  onPressed: onOpenListings,
                  icon: const Icon(Icons.travel_explore_rounded),
                  label: const Text('Browse'),
                ),
                FilledButton.tonalIcon(
                  onPressed: onOpenSaved,
                  icon: const Icon(Icons.bookmark_rounded),
                  label: const Text('Saved'),
                ),
                FilledButton.tonalIcon(
                  onPressed: onOpenCampusBot,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('CampusBot'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({
    required this.currentBaseUrl,
    required this.onAutoDetect,
    required this.onEditUrl,
  });

  final String currentBaseUrl;
  final Future<void> Function() onAutoDetect;
  final Future<void> Function() onEditUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Connection',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text(
              'Current backend: $currentBaseUrl',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppConfig.usbDebugHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppConfig.wifiHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    onAutoDetect();
                  },
                  icon: const Icon(Icons.sync_rounded),
                  label: const Text('Auto-detect'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    onEditUrl();
                  },
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('Set URL'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionSection extends StatelessWidget {
  const _ActionSection({
    required this.title,
    required this.actions,
  });

  final String title;
  final List<_ActionItem> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            for (final action in actions) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Icon(action.icon)),
                title: Text(action.title),
                subtitle: Text(action.subtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: action.onTap,
              ),
              if (action != actions.last) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionItem {
  const _ActionItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _DemoCard extends StatelessWidget {
  const _DemoCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Demo accounts',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            const Text('student@campusconnect.com / Student@1234'),
            const SizedBox(height: 6),
            const Text('owner@campusconnect.com / Owner@1234'),
            const SizedBox(height: 6),
            const Text('admin@campusconnect.com / Admin@1234'),
          ],
        ),
      ),
    );
  }
}
