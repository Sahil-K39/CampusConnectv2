import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../../core/theme/brand_tokens.dart';
import '../../shared/widgets/listing_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenListings,
    required this.onOpenListingDetail,
    required this.onOpenSaved,
    required this.onOpenCampusBot,
    required this.onOpenAuth,
    required this.onOpenPartners,
    required this.onOpenMovers,
    required this.onOpenRentals,
  });

  final void Function({String? category, String? search}) onOpenListings;
  final ValueChanged<String> onOpenListingDetail;
  final VoidCallback onOpenSaved;
  final VoidCallback onOpenCampusBot;
  final VoidCallback onOpenAuth;
  final VoidCallback onOpenPartners;
  final VoidCallback onOpenMovers;
  final VoidCallback onOpenRentals;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadHome();
  }

  Future<_HomeData> _loadHome() async {
    final repository = context.read<AppController>().repository;
    final featured = await repository.fetchListings(featured: true, limit: 6);
    final offers = await repository.fetchPartnerOffers();
    return _HomeData(
      featured: featured.listings,
      offers: offers.take(6).toList(),
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _loadHome();
    });
    await _future;
  }

  Future<void> _toggleSaved(Listing listing) async {
    final controller = context.read<AppController>();
    final messenger = ScaffoldMessenger.of(context);

    if (!controller.isSignedIn) {
      widget.onOpenAuth();
      return;
    }

    try {
      final saved = await controller.toggleSaved(listing.id);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(saved ? 'Saved ${listing.name}.' : 'Removed ${listing.name} from saved.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quickCategories = CategoryCatalog.categories.take(6).toList();
    final isSignedIn = context.select<AppController, bool>((controller) => controller.isSignedIn);
    final firstName = context.select<AppController, String?>(
      (controller) => controller.user?.name.split(' ').first,
    );

    return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            cacheExtent: 1200,
            physics: const AlwaysScrollableScrollPhysics(),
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
                    Text(
                      isSignedIn
                          ? 'Welcome back, ${firstName ?? ''}'
                          : 'Find student housing faster',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isSignedIn
                          ? 'Your mobile app is synced with the same CampusConnect account, saved listings, and backend data you use on the web.'
                          : 'Browse hostel, PG, flats, food, laundry, transport, and more from the same backend that powers your web app.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => widget.onOpenListings(),
                          icon: const Icon(Icons.travel_explore_rounded),
                          label: const Text('Browse listings'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: widget.onOpenCampusBot,
                          icon: const Icon(Icons.auto_awesome_rounded),
                          label: const Text('Ask CampusBot'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: isSignedIn ? widget.onOpenSaved : widget.onOpenAuth,
                          icon: Icon(
                            isSignedIn
                                ? Icons.bookmark_rounded
                                : Icons.login_rounded,
                          ),
                          label: Text(isSignedIn ? 'Saved' : 'Sign in'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const _SectionHeading(
                title: 'Explore services',
                subtitle: 'Tap a category to jump straight into the live listings feed.',
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: quickCategories.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 132,
                ),
                itemBuilder: (context, index) {
                  final category = quickCategories[index];
                  return _CategoryCard(
                    category: category,
                    onTap: () => widget.onOpenListings(category: category.id),
                  );
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => widget.onOpenListings(),
                icon: const Icon(Icons.grid_view_rounded),
                label: const Text('Browse all categories'),
              ),
              const SizedBox(height: 24),
              const _SectionHeading(
                title: 'Beyond housing',
                subtitle: 'These dedicated mobile screens mirror the extra discovery pages from the web app.',
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _JumpCard(
                      title: 'Partner offers',
                      subtitle: 'Laundry, WiFi, tiffin, and coupon deals',
                      icon: Icons.card_giftcard_rounded,
                      color: const Color(0xFF0F766E),
                      onTap: widget.onOpenPartners,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _JumpCard(
                      title: 'Movers',
                      subtitle: 'Room shifting and intercity relocation help',
                      icon: Icons.local_shipping_rounded,
                      color: const Color(0xFFEA580C),
                      onTap: widget.onOpenMovers,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _WideJumpCard(
                title: 'Rentals',
                subtitle: 'Browse electronics and furniture rentals for semester living.',
                icon: Icons.devices_other_rounded,
                color: const Color(0xFF155E75),
                onTap: widget.onOpenRentals,
              ),
              const SizedBox(height: 24),
              FutureBuilder<_HomeData>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const _HomeLoadingState();
                  }

                  if (snapshot.hasError) {
                    return _ErrorCard(
                      title: 'Could not load the home feed',
                      body: snapshot.error.toString(),
                      onRetry: _refresh,
                    );
                  }

                  final data = snapshot.data;
                  if (data == null) {
                    return _ErrorCard(
                      title: 'No home data available',
                      body: 'Try refreshing to reload featured listings and partner offers.',
                      onRetry: _refresh,
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeading(
                        title: 'Featured right now',
                        subtitle: 'Live listings from the same database the web app is using.',
                      ),
                      const SizedBox(height: 14),
                      if (data.featured.isEmpty)
                        const _EmptyCard(
                          title: 'No featured listings yet',
                          body: 'New featured accommodation will appear here when available.',
                        )
                      else
                        Column(
                          children: [
                            for (final listing in data.featured) ...[
                              _SavedListingCard(
                                listing: listing,
                                onTap: () => widget.onOpenListingDetail(listing.id),
                                onToggleSaved: () => _toggleSaved(listing),
                              ),
                              if (listing != data.featured.last) const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      const SizedBox(height: 24),
                      const _SectionHeading(
                        title: 'Partner offers',
                        subtitle: 'Utilities and student services from the shared partner backend.',
                      ),
                      const SizedBox(height: 14),
                      if (data.offers.isEmpty)
                        const _EmptyCard(
                          title: 'No partner offers yet',
                          body: 'Laundry, transport, rentals, and other offers will show up here.',
                        )
                      else
                        Column(
                          children: [
                            for (final offer in data.offers) ...[
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              offer.title,
                                              style: theme.textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          Chip(
                                            label: Text(offer.discountText),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${offer.partnerName} - ${CategoryCatalog.labelOf(offer.category)}',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        offer.description,
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          color: theme.colorScheme.onSurfaceVariant,
                                          height: 1.4,
                                        ),
                                      ),
                                      if ((offer.couponCode ?? '').isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Text(
                                          'Coupon: ${offer.couponCode}',
                                          style: theme.textTheme.labelLarge?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              if (offer != data.offers.last) const SizedBox(height: 12),
                            ],
                          ],
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
    );
  }
}

class _HomeData {
  const _HomeData({
    required this.featured,
    required this.offers,
  });

  final List<Listing> featured;
  final List<PartnerOffer> offers;
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.onTap,
  });

  final CategoryInfo category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundColor: theme.colorScheme.primary,
                child: Text(
                  category.label.isEmpty ? '?' : category.label.substring(0, 1),
                ),
              ),
              const Spacer(),
              Text(
                category.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                category.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JumpCard extends StatelessWidget {
  const _JumpCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.14),
                foregroundColor: color,
                child: Icon(icon),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideJumpCard extends StatelessWidget {
  const _WideJumpCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.72)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                foregroundColor: Colors.white,
                child: Icon(icon),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.title,
    required this.body,
    required this.onRetry,
  });

  final String title;
  final String body;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(body),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeLoadingState extends StatelessWidget {
  const _HomeLoadingState();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        _SectionHeading(
          title: 'Featured right now',
          subtitle: 'Loading live listings from the CampusConnect feed.',
        ),
        SizedBox(height: 14),
        _LoadingPlaceholder(height: 250),
        SizedBox(height: 14),
        _LoadingPlaceholder(height: 250),
        SizedBox(height: 24),
        _SectionHeading(
          title: 'Partner offers',
          subtitle: 'Loading utility and student-service offers.',
        ),
        SizedBox(height: 14),
        _LoadingPlaceholder(height: 120),
      ],
    );
  }
}

class _LoadingPlaceholder extends StatelessWidget {
  const _LoadingPlaceholder({
    required this.height,
  });

  final double height;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SizedBox(
        height: height,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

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
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedListingCard extends StatelessWidget {
  const _SavedListingCard({
    required this.listing,
    required this.onTap,
    required this.onToggleSaved,
  });

  final Listing listing;
  final VoidCallback onTap;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) {
    return Selector<AppController, bool>(
      selector: (_, controller) => controller.isSaved(listing.id),
      builder: (context, saved, _) => ListingCard(
        listing: listing,
        saved: saved,
        onTap: onTap,
        onToggleSaved: onToggleSaved,
      ),
    );
  }
}
