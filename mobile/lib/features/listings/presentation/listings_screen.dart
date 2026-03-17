import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../shared/widgets/listing_card.dart';
import 'listing_detail_screen.dart';

class ListingsScreen extends StatefulWidget {
  const ListingsScreen({
    super.key,
    this.selectedCategory,
    this.searchSeed,
    this.reloadToken = 0,
  });

  final String? selectedCategory;
  final String? searchSeed;
  final int reloadToken;

  @override
  State<ListingsScreen> createState() => _ListingsScreenState();
}

class _ListingsScreenState extends State<ListingsScreen> {
  late final TextEditingController _searchController;

  String? _selectedCategory;
  bool _featuredOnly = false;
  bool _availableOnly = true;
  bool _aiSearchExpanded = false;
  bool _showingAiResults = false;
  bool _loading = true;
  String? _error;
  String? _aiQuery;
  List<Listing> _listings = const [];
  PaginationInfo? _pagination;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchSeed ?? '');
    _selectedCategory = widget.selectedCategory;
    _loadListings();
  }

  @override
  void didUpdateWidget(covariant ListingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory ||
        oldWidget.searchSeed != widget.searchSeed ||
        oldWidget.reloadToken != widget.reloadToken) {
      _selectedCategory = widget.selectedCategory;
      _searchController.text = widget.searchSeed ?? '';
      _loadListings();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadListings() async {
    setState(() {
      _loading = true;
      _error = null;
      _showingAiResults = false;
      _aiQuery = null;
    });

    try {
      final page = await context.read<AppController>().repository.fetchListings(
            category: _selectedCategory,
            search: _searchController.text.trim(),
            featured: _featuredOnly,
            available: _availableOnly,
            limit: 30,
          );
      if (!mounted) return;
      setState(() {
        _listings = page.listings;
        _pagination = page.pagination;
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

  Future<void> _runAiSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Describe what you want before starting AI search.')),
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final page = await context.read<AppController>().repository.smartSearch(query);
      if (!mounted) return;
      setState(() {
        _listings = page.listings;
        _pagination = page.pagination;
        _aiSearchExpanded = false;
        _showingAiResults = true;
        _aiQuery = query;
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
      MaterialPageRoute<void>(
        builder: (_) => const AuthScreen(),
      ),
    );
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _toggleSaved(Listing listing) async {
    final controller = context.read<AppController>();
    final messenger = ScaffoldMessenger.of(context);

    if (!controller.isSignedIn) {
      await _openAuth();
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

  Future<void> _openDetail(Listing listing) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListingDetailScreen(listingId: listing.id),
      ),
    );
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _loadListings(),
                    decoration: InputDecoration(
                      hintText: 'Search hostel, PG, food, movers...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: SizedBox(
                        width: 96,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              onPressed: _loading ? null : _runAiSearch,
                              icon: const Icon(Icons.auto_awesome_rounded),
                              tooltip: 'AI smart search',
                            ),
                            IconButton(
                              onPressed: _loading ? null : _loadListings,
                              icon: const Icon(Icons.arrow_forward_rounded),
                              tooltip: 'Search',
                            ),
                          ],
                        ),
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    margin: EdgeInsets.zero,
                    color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              setState(() {
                                _aiSearchExpanded = !_aiSearchExpanded;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: theme.colorScheme.primary,
                                    foregroundColor: theme.colorScheme.onPrimary,
                                    child: const Icon(Icons.auto_awesome_rounded, size: 18),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'AI smart search',
                                          style: theme.textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _showingAiResults
                                              ? 'Showing AI results for "$_aiQuery"'
                                              : 'Tap to open AI prompts and natural-language search',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_showingAiResults)
                                    TextButton(
                                      onPressed: _loading ? null : _loadListings,
                                      child: const Text('Clear'),
                                    ),
                                  Icon(
                                    _aiSearchExpanded
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            child: _aiSearchExpanded
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _showingAiResults
                                              ? 'Change the search text or tap a prompt below to run a new AI search.'
                                              : 'Try a natural prompt like "budget girls PG near campus with meals" or "quiet study table rental under 1000".',
                                          style: theme.textTheme.bodyMedium?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
                                            height: 1.4,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            ActionChip(
                                              label: const Text('Budget PG with meals'),
                                              onPressed: _loading
                                                  ? null
                                                  : () {
                                                      _searchController.text =
                                                          'budget PG with meals near campus';
                                                      _runAiSearch();
                                                    },
                                            ),
                                            ActionChip(
                                              label: const Text('Quiet study-friendly flat'),
                                              onPressed: _loading
                                                  ? null
                                                  : () {
                                                      _searchController.text =
                                                          'quiet study-friendly flat close to library';
                                                      _runAiSearch();
                                                    },
                                            ),
                                            ActionChip(
                                              label: const Text('Affordable room shifting'),
                                              onPressed: _loading
                                                  ? null
                                                  : () {
                                                      _searchController.text =
                                                          'affordable movers for hostel shifting';
                                                      _runAiSearch();
                                                    },
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 42,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: const Text('All'),
                            selected: _selectedCategory == null,
                            onSelected: (_) {
                              setState(() {
                                _selectedCategory = null;
                              });
                              _loadListings();
                            },
                          ),
                        ),
                        for (final category in CategoryCatalog.categories)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(category.label),
                              selected: _selectedCategory == category.id,
                              onSelected: (_) {
                                setState(() {
                                  _selectedCategory = category.id;
                                });
                                _loadListings();
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      FilterChip(
                        label: const Text('Available only'),
                        selected: _availableOnly,
                        onSelected: (value) {
                          setState(() {
                            _availableOnly = value;
                          });
                          _loadListings();
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Featured'),
                        selected: _featuredOnly,
                        onSelected: (value) {
                          setState(() {
                            _featuredOnly = value;
                          });
                          _loadListings();
                        },
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _selectedCategory = null;
                            _featuredOnly = false;
                            _availableOnly = true;
                            _searchController.clear();
                          });
                          _loadListings();
                        },
                        icon: const Icon(Icons.filter_alt_off_rounded),
                        label: const Text('Reset'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadListings,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                            children: [
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Could not load listings',
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(_error!),
                                      const SizedBox(height: 16),
                                      OutlinedButton.icon(
                                        onPressed: _loadListings,
                                        icon: const Icon(Icons.refresh_rounded),
                                        label: const Text('Retry'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : _listings.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                                children: const [
                                  Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'No listings found',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 20,
                                            ),
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            'Try another category or search term. Pull to refresh after changing backend data.',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                cacheExtent: 1600,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                                itemCount: _listings.length + 1,
                                separatorBuilder: (_, __) => const SizedBox(height: 14),
                                itemBuilder: (context, index) {
                                  if (index == 0) {
                                    final summary = _pagination == null
                                        ? '${_listings.length} listings'
                                        : '${_pagination!.total} results - showing ${_listings.length}';
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 2),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (_showingAiResults)
                                            Padding(
                                              padding: const EdgeInsets.only(bottom: 6),
                                              child: Text(
                                                'AI results for "$_aiQuery"',
                                                style: theme.textTheme.labelLarge?.copyWith(
                                                  color: theme.colorScheme.primary,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          Text(
                                            summary,
                                            style: theme.textTheme.bodyMedium?.copyWith(
                                              color: theme.colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }

                                  final listing = _listings[index - 1];
                                  return _SavedListingResultCard(
                                    listing: listing,
                                    onTap: () => _openDetail(listing),
                                    onToggleSaved: () => _toggleSaved(listing),
                                  );
                                },
                              ),
              ),
            ),
          ],
    );
  }
}

class _SavedListingResultCard extends StatelessWidget {
  const _SavedListingResultCard({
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
