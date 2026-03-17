import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/models/app_models.dart';
import '../../../core/theme/brand_tokens.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../listings/presentation/listing_detail_screen.dart';
import '../../shared/widgets/listing_card.dart';

enum _RentalTab { electronics, furniture }

class RentalsScreen extends StatefulWidget {
  const RentalsScreen({super.key});

  @override
  State<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends State<RentalsScreen> {
  static const _electronicsSuggestions = <String>[
    'Laptop',
    'Printer',
    'Monitor',
    'Headphones',
    'Tablet',
  ];

  static const _furnitureSuggestions = <String>[
    'Study table',
    'Bed',
    'Wardrobe',
    'Fridge',
    'Washing machine',
  ];

  final _searchController = TextEditingController();

  _RentalTab _tab = _RentalTab.electronics;
  bool _loading = true;
  String? _error;
  List<Listing> _electronics = const [];
  List<Listing> _furniture = const [];

  @override
  void initState() {
    super.initState();
    _loadRentals();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRentals() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<ListingPage>([
        context.read<AppController>().repository.fetchListings(
              category: 'rental_electronics',
              limit: 30,
            ),
        context.read<AppController>().repository.fetchListings(
              category: 'rental_furniture',
              limit: 30,
            ),
      ]);

      if (!mounted) return;
      setState(() {
        _electronics = results[0].listings;
        _furniture = results[1].listings;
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

  Future<void> _openAuth() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
    );
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _toggleSaved(Listing listing) async {
    final controller = context.read<AppController>();
    if (!controller.isSignedIn) {
      await _openAuth();
      return;
    }

    try {
      final saved = await controller.toggleSaved(listing.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(saved ? 'Saved ${listing.name}.' : 'Removed ${listing.name} from saved.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _openDetail(Listing listing) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListingDetailScreen(listingId: listing.id),
      ),
    );
    if (!mounted) return;
    setState(() {});
  }

  List<Listing> get _activeListings => switch (_tab) {
        _RentalTab.electronics => _electronics,
        _RentalTab.furniture => _furniture,
      };

  List<String> get _suggestions => switch (_tab) {
        _RentalTab.electronics => _electronicsSuggestions,
        _RentalTab.furniture => _furnitureSuggestions,
      };

  List<Listing> get _filteredListings {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _activeListings;

    return _activeListings.where((listing) {
      final haystack = [
        listing.name,
        listing.description,
        listing.address,
        ...listing.amenities,
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AppController>(
      builder: (context, controller, _) {
        final listings = _filteredListings;

        return Scaffold(
          appBar: AppBar(title: const Text('Rentals')),
          body: RefreshIndicator(
            onRefresh: _loadRentals,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: BrandTokens.coolGradient,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rent instead of buying',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Find electronics and furniture rentals near campus with the same listings, owner tools, and booking flows already available on the web app.',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.92),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: const [
                          _HeroTag(label: 'Flexible duration'),
                          _HeroTag(label: 'Budget-friendly'),
                          _HeroTag(label: 'Owner-listed items'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SegmentedButton<_RentalTab>(
                  segments: const [
                    ButtonSegment<_RentalTab>(
                      value: _RentalTab.electronics,
                      icon: Icon(Icons.devices_other_rounded),
                      label: Text('Electronics'),
                    ),
                    ButtonSegment<_RentalTab>(
                      value: _RentalTab.furniture,
                      icon: Icon(Icons.chair_alt_rounded),
                      label: Text('Furniture'),
                    ),
                  ],
                  selected: <_RentalTab>{_tab},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _tab = selection.first;
                      _searchController.clear();
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: _tab == _RentalTab.electronics
                        ? 'Search laptop, printer, monitor...'
                        : 'Search bed, study table, fridge...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final suggestion in _suggestions)
                      ActionChip(
                        label: Text(suggestion),
                        onPressed: () {
                          _searchController.text = suggestion;
                          setState(() {});
                        },
                      ),
                    if (_searchController.text.isNotEmpty)
                      ActionChip(
                        label: const Text('Clear'),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 80),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Could not load rentals',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          Text(_error!),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: _loadRentals,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  SizedBox(
                    height: 124,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _BenefitCard(
                          icon: Icons.currency_rupee_rounded,
                          title: 'Save upfront cost',
                          body: 'Rent for a semester instead of buying gear or furniture at once.',
                        ),
                        const SizedBox(width: 12),
                        _BenefitCard(
                          icon: Icons.local_shipping_rounded,
                          title: 'Easier moving',
                          body: 'Choose portable rentals when you may relocate between hostels or flats.',
                        ),
                        const SizedBox(width: 12),
                        _BenefitCard(
                          icon: Icons.workspace_premium_rounded,
                          title: 'Shared backend',
                          body: 'Bookings, owner listings, and pricing stay in sync with the web app.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '${listings.length} ${_tab == _RentalTab.electronics ? 'electronics' : 'furniture'} item${listings.length == 1 ? '' : 's'} available',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (listings.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No rentals match this search',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Try another keyword or switch to the other rental tab to browse more listings.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final listing in listings) ...[
                          ListingCard(
                            listing: listing,
                            saved: controller.isSaved(listing.id),
                            onTap: () => _openDetail(listing),
                            onToggleSaved: () => _toggleSaved(listing),
                          ),
                          if (listing != listings.last) const SizedBox(height: 14),
                        ],
                      ],
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroTag extends StatelessWidget {
  const _HeroTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundColor: theme.colorScheme.primary,
                child: Icon(icon),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                body,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
