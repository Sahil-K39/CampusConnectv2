import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../shared/widgets/auth_required_card.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final _userSearchController = TextEditingController();
  final _listingSearchController = TextEditingController();
  final _offerTitleController = TextEditingController();
  final _offerDescriptionController = TextEditingController();
  final _offerDiscountController = TextEditingController();
  final _offerPartnerController = TextEditingController();
  final _offerCouponController = TextEditingController();
  final _broadcastTitleController = TextEditingController();
  final _broadcastMessageController = TextEditingController();

  int _section = 0;
  bool _loadingOverview = true;
  bool _loadingUsers = true;
  bool _loadingListings = true;
  bool _loadingOffers = true;
  bool _busy = false;
  String? _error;
  String? _offerCategory = 'laundry';
  String? _broadcastRole;
  String? _userRoleFilter;
  String? _listingCategoryFilter;
  bool? _listingVerifiedFilter;
  bool? _listingActiveFilter;
  int _userPage = 1;
  int _listingPage = 1;
  AdminStatsResult? _stats;
  List<AppUser> _users = const [];
  PaginationInfo? _userPagination;
  List<Listing> _listings = const [];
  PaginationInfo? _listingPagination;
  List<PartnerOffer> _offers = const [];
  String? _broadcastResult;

  @override
  void initState() {
    super.initState();
    _loadOverview();
    _loadUsers();
    _loadListings();
    _loadOffers();
  }

  @override
  void dispose() {
    _userSearchController.dispose();
    _listingSearchController.dispose();
    _offerTitleController.dispose();
    _offerDescriptionController.dispose();
    _offerDiscountController.dispose();
    _offerPartnerController.dispose();
    _offerCouponController.dispose();
    _broadcastTitleController.dispose();
    _broadcastMessageController.dispose();
    super.dispose();
  }

  Future<void> _loadOverview() async {
    setState(() {
      _loadingOverview = true;
    });
    try {
      final stats = await context.read<AppController>().repository.fetchAdminStats();
      if (!mounted) return;
      setState(() {
        _stats = stats;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingOverview = false;
        });
      }
    }
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loadingUsers = true;
    });
    try {
      final (users, pagination) = await context.read<AppController>().repository.fetchAdminUsers(
            page: _userPage,
            limit: 12,
            role: _userRoleFilter,
            search: _userSearchController.text.trim().isEmpty ? null : _userSearchController.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _users = users;
        _userPagination = pagination;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingUsers = false;
        });
      }
    }
  }

  Future<void> _loadListings() async {
    setState(() {
      _loadingListings = true;
    });
    try {
      final (listings, pagination) = await context.read<AppController>().repository.fetchAdminListings(
            page: _listingPage,
            limit: 12,
            category: _listingCategoryFilter,
            verified: _listingVerifiedFilter,
            isActive: _listingActiveFilter,
            search: _listingSearchController.text.trim().isEmpty ? null : _listingSearchController.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _listings = listings;
        _listingPagination = pagination;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingListings = false;
        });
      }
    }
  }

  Future<void> _loadOffers() async {
    setState(() {
      _loadingOffers = true;
    });
    try {
      final offers = await context.read<AppController>().repository.fetchAdminPartnerOffers();
      if (!mounted) return;
      setState(() {
        _offers = offers;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingOffers = false;
        });
      }
    }
  }

  Future<bool> _confirm(String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Confirm')),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _wrapBusy(Future<void> Function() task) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await task();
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

    if (!controller.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin panel')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AuthRequiredCard(
              title: 'Sign in to continue',
              body: 'Admin tools are tied to the same CampusConnect account and role system as the web app.',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                );
              },
            ),
          ],
        ),
      );
    }

    if (!controller.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin panel')),
        body: const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('This screen is available only for admin accounts.'))),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Admin panel')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          if (_error != null)
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_error!, style: TextStyle(color: theme.colorScheme.onErrorContainer)),
              ),
            ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final entry in const [(0, 'Overview'), (1, 'Users'), (2, 'Listings'), (3, 'Offers'), (4, 'Broadcast')])
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _section == entry.$1,
                  onSelected: (_) => setState(() => _section = entry.$1),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_section == 0) _buildOverview(theme),
          if (_section == 1) _buildUsers(theme),
          if (_section == 2) _buildListings(theme),
          if (_section == 3) _buildOffers(theme),
          if (_section == 4) _buildBroadcast(theme),
        ],
      ),
    );
  }

  Widget _buildOverview(ThemeData theme) {
    if (_loadingOverview) {
      return const Center(child: CircularProgressIndicator());
    }
    final stats = _stats;
    if (stats == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No overview data available.'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _AdminStatCard(label: 'Users', value: '${stats.stats.totalUsers}'),
            _AdminStatCard(label: 'Listings', value: '${stats.stats.totalListings}'),
            _AdminStatCard(label: 'Premium', value: '${stats.stats.premiumUsers}'),
            _AdminStatCard(label: 'Offers', value: '${stats.stats.totalOffers}'),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Category breakdown',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                for (final item in stats.categoryBreakdown) ...[
                  Row(
                    children: [
                      Expanded(child: Text(CategoryCatalog.labelOf(item.category))),
                      Text('${item.count}'),
                    ],
                  ),
                  if (item != stats.categoryBreakdown.last) const Divider(),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recent users',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                for (final user in stats.recentUsers) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(user.name),
                    subtitle: Text(user.email),
                    trailing: Chip(label: Text(user.role)),
                  ),
                  if (user != stats.recentUsers.last) const Divider(height: 1),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUsers(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                TextField(
                  controller: _userSearchController,
                  decoration: const InputDecoration(
                    labelText: 'Search users',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) {
                    _userPage = 1;
                    _loadUsers();
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _userRoleFilter,
                        items: const [
                          DropdownMenuItem<String>(value: null, child: Text('All roles')),
                          DropdownMenuItem<String>(value: 'student', child: Text('Student')),
                          DropdownMenuItem<String>(value: 'employee', child: Text('Employee')),
                          DropdownMenuItem<String>(value: 'admin', child: Text('Admin')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _userRoleFilter = value;
                            _userPage = 1;
                          });
                          _loadUsers();
                        },
                        decoration: const InputDecoration(
                          labelText: 'Role',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.tonal(
                      onPressed: _loadingUsers
                          ? null
                          : () {
                              _userPage = 1;
                              _loadUsers();
                            },
                      child: const Text('Reload'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_loadingUsers)
          const Center(child: CircularProgressIndicator())
        else if (_users.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No users match the current filters.'),
            ),
          )
        else
          Column(
            children: [
              for (final user in _users) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(user.email),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: user.role,
                                items: const [
                                  DropdownMenuItem<String>(value: 'student', child: Text('Student')),
                                  DropdownMenuItem<String>(value: 'employee', child: Text('Employee')),
                                  DropdownMenuItem<String>(value: 'admin', child: Text('Admin')),
                                ],
                                onChanged: _busy
                                    ? null
                                    : (value) {
                                        if (value == null) return;
                                        _wrapBusy(() async {
                                          final updated = await context.read<AppController>().repository.updateAdminUserRole(
                                                userId: user.id,
                                                role: value,
                                              );
                                          if (!mounted) return;
                                          setState(() {
                                            _users = _users.map((item) => item.id == updated.id ? updated : item).toList();
                                          });
                                        });
                                      },
                                decoration: const InputDecoration(
                                  labelText: 'Role',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      final confirmed = await _confirm('Delete ${user.name}?');
                                      if (!confirmed) return;
                                      await _wrapBusy(() async {
                                        await context.read<AppController>().repository.deleteAdminUser(user.id);
                                        if (!mounted) return;
                                        setState(() {
                                          _users = _users.where((item) => item.id != user.id).toList();
                                        });
                                      });
                                    },
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (user != _users.last) const SizedBox(height: 12),
              ],
              const SizedBox(height: 16),
              _Pager(
                page: _userPagination?.page ?? 1,
                totalPages: _userPagination?.totalPages ?? 1,
                onPrev: (_userPagination?.hasPrev ?? false)
                    ? () {
                        setState(() {
                          _userPage -= 1;
                        });
                        _loadUsers();
                      }
                    : null,
                onNext: (_userPagination?.hasNext ?? false)
                    ? () {
                        setState(() {
                          _userPage += 1;
                        });
                        _loadUsers();
                      }
                    : null,
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildListings(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                TextField(
                  controller: _listingSearchController,
                  decoration: const InputDecoration(
                    labelText: 'Search listings',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) {
                    _listingPage = 1;
                    _loadListings();
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _listingCategoryFilter,
                  items: [
                    const DropdownMenuItem<String>(value: null, child: Text('All categories')),
                    ...CategoryCatalog.categories.map(
                      (item) => DropdownMenuItem<String>(value: item.id, child: Text(item.label)),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _listingCategoryFilter = value;
                      _listingPage = 1;
                    });
                    _loadListings();
                  },
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _listingVerifiedFilter == null ? null : '${_listingVerifiedFilter!}',
                        items: const [
                          DropdownMenuItem<String>(value: null, child: Text('All verification')),
                          DropdownMenuItem<String>(value: 'true', child: Text('Verified')),
                          DropdownMenuItem<String>(value: 'false', child: Text('Unverified')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _listingVerifiedFilter = value == null ? null : value == 'true';
                            _listingPage = 1;
                          });
                          _loadListings();
                        },
                        decoration: const InputDecoration(
                          labelText: 'Verification',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _listingActiveFilter == null ? null : '${_listingActiveFilter!}',
                        items: const [
                          DropdownMenuItem<String>(value: null, child: Text('All status')),
                          DropdownMenuItem<String>(value: 'true', child: Text('Active')),
                          DropdownMenuItem<String>(value: 'false', child: Text('Inactive')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _listingActiveFilter = value == null ? null : value == 'true';
                            _listingPage = 1;
                          });
                          _loadListings();
                        },
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_loadingListings)
          const Center(child: CircularProgressIndicator())
        else if (_listings.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No listings match the current filters.'),
            ),
          )
        else
          Column(
            children: [
              for (final listing in _listings) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.name,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text('${CategoryCatalog.labelOf(listing.category)} - ${listing.priceRange}'),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            Chip(label: Text(listing.verified ? 'Verified' : 'Unverified')),
                            Chip(label: Text(listing.isActive == false ? 'Inactive' : 'Active')),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: _busy
                                  ? null
                                  : () {
                                      _wrapBusy(() async {
                                        final updated = await context.read<AppController>().repository.verifyAdminListing(
                                              listingId: listing.id,
                                              verified: !listing.verified,
                                            );
                                        if (!mounted) return;
                                        setState(() {
                                          _listings = _listings.map((item) => item.id == updated.id ? updated : item).toList();
                                        });
                                      });
                                    },
                              icon: const Icon(Icons.verified_outlined),
                              label: Text(listing.verified ? 'Unverify' : 'Verify'),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _busy
                                  ? null
                                  : () {
                                      _wrapBusy(() async {
                                        final updated = await context.read<AppController>().repository.toggleAdminListing(listing.id);
                                        if (!mounted) return;
                                        setState(() {
                                          _listings = _listings.map((item) => item.id == updated.id ? updated : item).toList();
                                        });
                                      });
                                    },
                              icon: const Icon(Icons.toggle_on_outlined),
                              label: Text(listing.isActive == false ? 'Activate' : 'Deactivate'),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      final confirmed = await _confirm('Delete ${listing.name}?');
                                      if (!confirmed) return;
                                      await _wrapBusy(() async {
                                        await context.read<AppController>().repository.deleteAdminListing(listing.id);
                                        if (!mounted) return;
                                        setState(() {
                                          _listings = _listings.where((item) => item.id != listing.id).toList();
                                        });
                                      });
                                    },
                              icon: const Icon(Icons.delete_outline_rounded),
                              label: const Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (listing != _listings.last) const SizedBox(height: 12),
              ],
              const SizedBox(height: 16),
              _Pager(
                page: _listingPagination?.page ?? 1,
                totalPages: _listingPagination?.totalPages ?? 1,
                onPrev: (_listingPagination?.hasPrev ?? false)
                    ? () {
                        setState(() {
                          _listingPage -= 1;
                        });
                        _loadListings();
                      }
                    : null,
                onNext: (_listingPagination?.hasNext ?? false)
                    ? () {
                        setState(() {
                          _listingPage += 1;
                        });
                        _loadListings();
                      }
                    : null,
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildOffers(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create partner offer',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _offerTitleController,
                  decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _offerPartnerController,
                  decoration: const InputDecoration(labelText: 'Partner name', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _offerDiscountController,
                  decoration: const InputDecoration(labelText: 'Discount text', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _offerCategory,
                  items: CategoryCatalog.categories
                      .map((item) => DropdownMenuItem<String>(value: item.id, child: Text(item.label)))
                      .toList(),
                  onChanged: (value) => setState(() => _offerCategory = value),
                  decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _offerCouponController,
                  decoration: const InputDecoration(labelText: 'Coupon code', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _offerDescriptionController,
                  minLines: 3,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () {
                          if (_offerTitleController.text.trim().isEmpty ||
                              _offerDiscountController.text.trim().isEmpty ||
                              _offerPartnerController.text.trim().isEmpty) {
                            setState(() {
                              _error = 'Title, discount, and partner name are required for offers.';
                            });
                            return;
                          }
                          _wrapBusy(() async {
                            final offer = await context.read<AppController>().repository.createAdminPartnerOffer({
                                  'title': _offerTitleController.text.trim(),
                                  'description': _offerDescriptionController.text.trim(),
                                  'category': _offerCategory,
                                  'discountText': _offerDiscountController.text.trim(),
                                  'partnerName': _offerPartnerController.text.trim(),
                                  'couponCode': _offerCouponController.text.trim().isEmpty
                                      ? null
                                      : _offerCouponController.text.trim(),
                                });
                            if (!mounted) return;
                            setState(() {
                              _offers = [offer, ..._offers];
                              _offerTitleController.clear();
                              _offerDescriptionController.clear();
                              _offerDiscountController.clear();
                              _offerPartnerController.clear();
                              _offerCouponController.clear();
                            });
                          });
                        },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create offer'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_loadingOffers)
          const Center(child: CircularProgressIndicator())
        else if (_offers.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No partner offers available.'),
            ),
          )
        else
          Column(
            children: [
              for (final offer in _offers) ...[
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(18),
                    title: Text(offer.title),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${offer.partnerName} - ${CategoryCatalog.labelOf(offer.category)}'),
                          const SizedBox(height: 4),
                          Text(offer.discountText),
                          if ((offer.couponCode ?? '').isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('Coupon: ${offer.couponCode}'),
                          ],
                        ],
                      ),
                    ),
                    trailing: IconButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              final confirmed = await _confirm('Deactivate ${offer.title}?');
                              if (!confirmed) return;
                              await _wrapBusy(() async {
                                await context.read<AppController>().repository.deleteAdminPartnerOffer(offer.id);
                                if (!mounted) return;
                                setState(() {
                                  _offers = _offers.where((item) => item.id != offer.id).toList();
                                });
                              });
                            },
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ),
                ),
                if (offer != _offers.last) const SizedBox(height: 12),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildBroadcast(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Broadcast notification',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _broadcastRole,
              items: const [
                DropdownMenuItem<String>(value: null, child: Text('All users')),
                DropdownMenuItem<String>(value: 'student', child: Text('Students')),
                DropdownMenuItem<String>(value: 'employee', child: Text('Employees')),
                DropdownMenuItem<String>(value: 'admin', child: Text('Admins')),
              ],
              onChanged: (value) => setState(() => _broadcastRole = value),
              decoration: const InputDecoration(labelText: 'Audience', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _broadcastTitleController,
              decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _broadcastMessageController,
              minLines: 4,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder()),
            ),
            if ((_broadcastResult ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _broadcastResult!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () {
                      if (_broadcastTitleController.text.trim().isEmpty ||
                          _broadcastMessageController.text.trim().isEmpty) {
                        setState(() {
                          _error = 'Broadcast title and message are required.';
                        });
                        return;
                      }
                      _wrapBusy(() async {
                        final result = await context.read<AppController>().repository.broadcastAdminNotification(
                              title: _broadcastTitleController.text.trim(),
                              message: _broadcastMessageController.text.trim(),
                              targetRole: _broadcastRole,
                            );
                        if (!mounted) return;
                        setState(() {
                          _broadcastResult = result;
                          _broadcastTitleController.clear();
                          _broadcastMessageController.clear();
                          _broadcastRole = null;
                        });
                      });
                    },
              icon: const Icon(Icons.send_rounded),
              label: const Text('Send broadcast'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  const _AdminStatCard({required this.label, required this.value});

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
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({
    required this.page,
    required this.totalPages,
    this.onPrev,
    this.onNext,
  });

  final int page;
  final int totalPages;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        OutlinedButton(onPressed: onPrev, child: const Text('Prev')),
        const SizedBox(width: 12),
        Text('Page $page of $totalPages'),
        const SizedBox(width: 12),
        OutlinedButton(onPressed: onNext, child: const Text('Next')),
      ],
    );
  }
}
