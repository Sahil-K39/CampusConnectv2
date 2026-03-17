import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../shared/widgets/auth_required_card.dart';
import '../../subscription/presentation/subscription_screen.dart';
import 'listing_editor_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  int _tabIndex = 0;
  List<Listing> _listings = const [];
  List<BookingInfo> _bookings = const [];
  SubscriptionInfo? _subscription;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final controller = context.read<AppController>();
    if (!controller.isOwner && !controller.isAdmin) {
      setState(() {
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repository = controller.repository;
      final results = await Future.wait<dynamic>([
        repository.fetchListings(mine: true, limit: 100),
        repository.fetchMySubscription(),
        repository.fetchOwnerBookings(),
      ]);
      if (!mounted) return;
      setState(() {
        _listings = (results[0] as ListingPage).listings;
        _subscription = results[1] as SubscriptionInfo;
        _bookings = results[2] as List<BookingInfo>;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _openEditor({Listing? listing}) async {
    final result = await Navigator.of(context).push<Listing>(
      MaterialPageRoute<Listing>(
        builder: (_) => ListingEditorScreen(listing: listing),
      ),
    );
    if (result == null || !mounted) return;
    await _load();
  }

  Future<void> _confirmRemove(Listing listing) async {
    final repository = context.read<AppController>().repository;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove listing'),
        content: Text('Hide "${listing.name}" from students?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await repository.deleteListing(listing.id);
      if (!mounted) return;
      setState(() {
        _listings = _listings.map((item) {
          if (item.id != listing.id) return item;
          return Listing(
            id: item.id,
            name: item.name,
            category: item.category,
            address: item.address,
            distance: item.distance,
            priceRange: item.priceRange,
            contact: item.contact,
            amenities: item.amenities,
            rating: item.rating,
            reviewCount: item.reviewCount,
            verified: item.verified,
            image: item.image,
            description: item.description,
            isFeatured: item.isFeatured,
            isAvailable: item.isAvailable,
            availableRooms: item.availableRooms,
            subscriptionPlan: item.subscriptionPlan,
            subscriptionExpiresAt: item.subscriptionExpiresAt,
            createdBy: item.createdBy,
            sharingType: item.sharingType,
            mealsIncluded: item.mealsIncluded,
            furnished: item.furnished,
            bhk: item.bhk,
            capacity: item.capacity,
            rules: item.rules,
            has3DTour: item.has3DTour,
            tourUrl: item.tourUrl,
            mediaUrls: item.mediaUrls,
            videoUrls: item.videoUrls,
            monthlyPackage: item.monthlyPackage,
            perMealRate: item.perMealRate,
            mealsPerDay: item.mealsPerDay,
            viewCount: item.viewCount,
            contactClicks: item.contactClicks,
            bookingEnabled: item.bookingEnabled,
            bookingPrice: item.bookingPrice,
            bookingSlots: item.bookingSlots,
            rentalDeposit: item.rentalDeposit,
            rentalDuration: item.rentalDuration,
            itemCondition: item.itemCondition,
            isActive: false,
          );
        }).toList();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _renewListing(Listing listing) async {
    final repository = context.read<AppController>().repository;
    final messenger = ScaffoldMessenger.of(context);
    final plan = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Renew ${listing.name}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.layers_outlined),
                title: const Text('Normal plan'),
                subtitle: const Text('Standard visibility and one more month'),
                onTap: () => Navigator.of(context).pop('normal'),
              ),
              ListTile(
                leading: const Icon(Icons.star_rounded),
                title: const Text('Special plan'),
                subtitle: const Text('Featured visibility and one more month'),
                onTap: () => Navigator.of(context).pop('special'),
              ),
            ],
          ),
        ),
      ),
    );

    if (plan == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final updated = await repository.subscribeListing(listing.id, plan);
      if (!context.mounted) return;
      setState(() {
        _listings = _listings.map((item) => item.id == updated.id ? updated : item).toList();
      });
      messenger.showSnackBar(
        SnackBar(content: Text('${listing.name} renewed on the $plan plan.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _showAnalytics(Listing listing) async {
    final navigator = Navigator.of(context);
    final repository = context.read<AppController>().repository;
    final messenger = ScaffoldMessenger.of(context);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final analytics = await repository.fetchListingAnalytics(listing.id);
      if (!mounted) return;
      navigator.pop();
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(listing.name),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total views: ${analytics.totalViews}'),
                  const SizedBox(height: 6),
                  Text('Contact clicks: ${analytics.totalContacts}'),
                  const SizedBox(height: 16),
                  for (final point in analytics.daily) ...[
                    Row(
                      children: [
                        SizedBox(width: 92, child: Text(point.date)),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: analytics.totalViews == 0 ? 0 : point.views / analytics.totalViews,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text('${point.views}'),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _updateBookingStatus(BookingInfo booking, String status) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final updated = await context.read<AppController>().repository.updateBookingStatus(
            bookingId: booking.id,
            status: status,
          );
      if (!mounted) return;
      setState(() {
        _bookings = _bookings.map((item) => item.id == updated.id ? updated : item).toList();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final theme = Theme.of(context);
    final activeListings = _listings.where((listing) => listing.isActive != false).toList();
    final totalViews = _listings.fold<int>(0, (sum, item) => sum + (item.viewCount ?? 0));
    final totalContacts = _listings.fold<int>(0, (sum, item) => sum + (item.contactClicks ?? 0));

    if (!controller.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Owner dashboard')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AuthRequiredCard(
              title: 'Sign in to manage listings',
              body: 'Owner and admin listing management lives here and stays synced with the existing CampusConnect backend.',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AuthScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    if (!controller.isOwner && !controller.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Owner dashboard')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Owner access required',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Upgrade to an owner plan to publish listings, manage bookings, and view listing analytics on mobile.',
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SubscriptionScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.workspace_premium_rounded),
                      label: const Text('Open subscriptions'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner dashboard'),
        actions: [
          IconButton(
            onPressed: _busy ? null : () => _openEditor(),
            icon: const Icon(Icons.add_business_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? ListView(
                physics: AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: 220),
                  Center(child: CircularProgressIndicator()),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF115E59), Color(0xFFEA580C)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Manage your CampusConnect inventory',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Listings, renewals, booking requests, and analytics here are powered by the same owner APIs as the web dashboard.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _StatCard(label: 'My listings', value: '${_listings.length}'),
                      _StatCard(label: 'Active', value: '${activeListings.length}'),
                      _StatCard(label: 'Views', value: '$totalViews'),
                      _StatCard(label: 'Contacts', value: '$totalContacts'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Subscription',
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const SubscriptionScreen(),
                                    ),
                                  );
                                },
                                child: const Text('Manage'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _subscription == null
                                ? 'Subscription details unavailable'
                                : '${_subscription!.plan} - ${_subscription!.subscriptionType ?? 'free'}',
                            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if ((_subscription?.expiresAt ?? '').isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('Valid until ${_subscription!.expiresAt}'),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          _error!,
                          style: TextStyle(color: theme.colorScheme.onErrorContainer),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment<int>(value: 0, label: Text('Listings')),
                      ButtonSegment<int>(value: 1, label: Text('Bookings')),
                    ],
                    selected: <int>{_tabIndex},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _tabIndex = selection.first;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_tabIndex == 0)
                    if (_listings.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No listings yet. Tap the add button to publish your first one.'),
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (final listing in _listings) ...[
                            _OwnerListingCard(
                              listing: listing,
                              busy: _busy,
                              onEdit: () => _openEditor(listing: listing),
                              onAnalytics: () => _showAnalytics(listing),
                              onRenew: () => _renewListing(listing),
                              onRemove: () => _confirmRemove(listing),
                            ),
                            if (listing != _listings.last) const SizedBox(height: 12),
                          ],
                        ],
                      )
                  else if (_bookings.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Incoming student booking requests will appear here.'),
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final booking in _bookings) ...[
                          _OwnerBookingCard(
                            booking: booking,
                            busy: _busy,
                            onStatusChange: _updateBookingStatus,
                          ),
                          if (booking != _bookings.last) const SizedBox(height: 12),
                        ],
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerListingCard extends StatelessWidget {
  const _OwnerListingCard({
    required this.listing,
    required this.busy,
    required this.onEdit,
    required this.onAnalytics,
    required this.onRenew,
    required this.onRemove,
  });

  final Listing listing;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onAnalytics;
  final VoidCallback onRenew;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    listing.image,
                    width: 84,
                    height: 84,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 84,
                      height: 84,
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${CategoryCatalog.labelOf(listing.category)} - ${listing.priceRange}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(label: Text(listing.isActive == false ? 'Hidden' : 'Active')),
                          if (listing.verified) const Chip(label: Text('Verified')),
                          if (listing.isFeatured) const Chip(label: Text('Featured')),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Views: ${listing.viewCount ?? 0} - Contacts: ${listing.contactClicks ?? 0}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.tonalIcon(
                  onPressed: busy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                FilledButton.tonalIcon(
                  onPressed: busy ? null : onAnalytics,
                  icon: const Icon(Icons.analytics_outlined),
                  label: const Text('Analytics'),
                ),
                FilledButton.tonalIcon(
                  onPressed: busy ? null : onRenew,
                  icon: const Icon(Icons.autorenew_rounded),
                  label: const Text('Renew'),
                ),
                FilledButton.tonalIcon(
                  onPressed: busy ? null : onRemove,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Remove'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerBookingCard extends StatelessWidget {
  const _OwnerBookingCard({
    required this.booking,
    required this.busy,
    required this.onStatusChange,
  });

  final BookingInfo booking;
  final bool busy;
  final Future<void> Function(BookingInfo booking, String status) onStatusChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.userName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Chip(label: Text(booking.status.toUpperCase())),
              ],
            ),
            const SizedBox(height: 6),
            Text('${booking.date} at ${booking.time}${(booking.slotLabel ?? '').isEmpty ? '' : ' - ${booking.slotLabel}'}'),
            const SizedBox(height: 6),
            Text(booking.userPhone),
            if ((booking.userEmail ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(booking.userEmail!),
            ],
            if ((booking.listingName ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                booking.listingName!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if ((booking.message ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                booking.message!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (booking.status == 'pending') ...[
                  FilledButton.tonalIcon(
                    onPressed: busy ? null : () => onStatusChange(booking, 'confirmed'),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('Confirm'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: busy ? null : () => onStatusChange(booking, 'cancelled'),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Decline'),
                  ),
                ],
                if (booking.status == 'confirmed')
                  FilledButton.tonalIcon(
                    onPressed: busy ? null : () => onStatusChange(booking, 'completed'),
                    icon: const Icon(Icons.task_alt_rounded),
                    label: const Text('Complete'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
