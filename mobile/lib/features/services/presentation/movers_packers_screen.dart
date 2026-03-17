import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/models/app_models.dart';
import '../../../core/theme/brand_tokens.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../listings/presentation/listing_detail_screen.dart';
import '../../shared/widgets/listing_card.dart';

class MoversPackersScreen extends StatefulWidget {
  const MoversPackersScreen({super.key});

  @override
  State<MoversPackersScreen> createState() => _MoversPackersScreenState();
}

class _MoversPackersScreenState extends State<MoversPackersScreen> {
  static const _tagFilters = <String>[
    'All',
    'Home shifting',
    'Intercity',
    'Budget',
    'Insurance',
    'Same day',
    'Hostel',
  ];

  final _searchController = TextEditingController();

  bool _loading = true;
  String? _error;
  String _selectedTag = 'All';
  List<Listing> _allMovers = const [];

  @override
  void initState() {
    super.initState();
    _loadMovers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMovers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final page = await context.read<AppController>().repository.fetchListings(
            category: 'movers_packers',
            limit: 50,
          );
      if (!mounted) return;
      setState(() {
        _allMovers = page.listings;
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

  bool _matchesTag(Listing listing) {
    if (_selectedTag == 'All') return true;
    final haystack = [
      listing.name,
      listing.description,
      listing.address,
      ...listing.amenities,
    ].join(' ').toLowerCase();

    switch (_selectedTag) {
      case 'Home shifting':
        return haystack.contains('home') || haystack.contains('shift');
      case 'Intercity':
        return haystack.contains('intercity') || haystack.contains('pan-india');
      case 'Budget':
        return haystack.contains('budget') || haystack.contains('student');
      case 'Insurance':
        return haystack.contains('insurance') || haystack.contains('insured');
      case 'Same day':
        return haystack.contains('same day') || haystack.contains('quick');
      case 'Hostel':
        return haystack.contains('hostel') || haystack.contains('pg');
      default:
        return true;
    }
  }

  List<Listing> get _filteredMovers {
    final query = _searchController.text.trim().toLowerCase();
    return _allMovers.where((listing) {
      final haystack = [
        listing.name,
        listing.description,
        listing.address,
        ...listing.amenities,
      ].join(' ').toLowerCase();
      final matchesSearch = query.isEmpty || haystack.contains(query);
      return matchesSearch && _matchesTag(listing);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AppController>(
      builder: (context, controller, _) {
        final movers = _filteredMovers;
        return Scaffold(
          appBar: AppBar(title: const Text('Movers & packers')),
          body: RefreshIndicator(
            onRefresh: _loadMovers,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: BrandTokens.warmGradient,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Stress-free shifting near campus',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Browse verified movers for room shifting, hostel changes, intercity relocation, and packing help from the same live listings backend as the web app.',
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
                          _PillTag(label: 'Verified providers'),
                          _PillTag(label: 'Student-friendly pricing'),
                          _PillTag(label: 'On-demand availability'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 132,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: const [
                      _HighlightCard(
                        icon: Icons.inventory_2_rounded,
                        title: 'Packing help',
                        body: 'Boxes, bubble wrap, fragile handling, and room-level packing support.',
                      ),
                      SizedBox(width: 12),
                      _HighlightCard(
                        icon: Icons.local_shipping_rounded,
                        title: 'Intercity moves',
                        body: 'Long-distance movement for semester breaks, internships, and relocations.',
                      ),
                      SizedBox(width: 12),
                      _HighlightCard(
                        icon: Icons.handyman_rounded,
                        title: 'Setup assistance',
                        body: 'Furniture disassembly, reassembly, and quick room setup after arrival.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search mover name, area, or service...',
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
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _tagFilters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final tag = _tagFilters[index];
                      return ChoiceChip(
                        label: Text(tag),
                        selected: _selectedTag == tag,
                        onSelected: (_) {
                          setState(() {
                            _selectedTag = tag;
                          });
                        },
                      );
                    },
                  ),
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
                            'Could not load movers',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          Text(_error!),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: _loadMovers,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  Text(
                    '${movers.length} service${movers.length == 1 ? '' : 's'} available',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (movers.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No movers match these filters',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Try another keyword or clear the service tag filter to see more results.',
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
                        for (final mover in movers) ...[
                          ListingCard(
                            listing: mover,
                            saved: controller.isSaved(mover.id),
                            onTap: () => _openDetail(mover),
                            onToggleSaved: () => _toggleSaved(mover),
                          ),
                          if (mover != movers.last) const SizedBox(height: 14),
                        ],
                      ],
                    ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Before you book',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 12),
                          const _ChecklistLine(text: 'Ask for a written quote that includes labour, transport, and packing material.'),
                          const _ChecklistLine(text: 'Check whether insurance or damage coverage is included in the price.'),
                          const _ChecklistLine(text: 'Book early around semester start or hostel move-out weeks.'),
                          const _ChecklistLine(text: 'Use the saved button to compare a few providers before calling.'),
                        ],
                      ),
                    ),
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

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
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

class _PillTag extends StatelessWidget {
  const _PillTag({required this.label});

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

class _ChecklistLine extends StatelessWidget {
  const _ChecklistLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF15803D)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
