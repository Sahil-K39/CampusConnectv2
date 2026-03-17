import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../listings/presentation/listing_detail_screen.dart';
import '../../shared/widgets/auth_required_card.dart';

class PriceAlertsScreen extends StatefulWidget {
  const PriceAlertsScreen({super.key});

  @override
  State<PriceAlertsScreen> createState() => _PriceAlertsScreenState();
}

class _PriceAlertsScreenState extends State<PriceAlertsScreen> {
  final _maxPriceController = TextEditingController();
  final _locationController = TextEditingController();

  String? _selectedCategory;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<PriceAlert> _alerts = const [];
  List<AlertMatch> _matches = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _maxPriceController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final alerts = await context.read<AppController>().repository.fetchPriceAlerts();
      if (!mounted) return;
      setState(() {
        _alerts = alerts;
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

  Future<void> _createAlert() async {
    final messenger = ScaffoldMessenger.of(context);
    final maxPrice = int.tryParse(_maxPriceController.text.trim());
    if (_selectedCategory == null || maxPrice == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Select a category and enter a valid max price.')),
      );
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final alert = await context.read<AppController>().repository.createPriceAlert(
            category: _selectedCategory!,
            maxPrice: maxPrice,
            location: _locationController.text,
          );
      if (!mounted) return;
      setState(() {
        _alerts = [alert, ..._alerts];
        _selectedCategory = null;
        _maxPriceController.clear();
        _locationController.clear();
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

  Future<void> _deleteAlert(String id) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await context.read<AppController>().repository.deletePriceAlert(id);
      if (!mounted) return;
      setState(() {
        _alerts = _alerts.where((alert) => alert.id != id).toList();
        _matches = _matches.where((match) => match.alert.id != id).toList();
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

  Future<void> _checkMatches() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final matches = await context.read<AppController>().repository.checkPriceAlerts();
      if (!mounted) return;
      setState(() {
        _matches = matches;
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

    if (!controller.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Price alerts')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AuthRequiredCard(
              title: 'Sign in to create alerts',
              body: 'Price alerts are tied to your account and notify you when new listings match your budget.',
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Price alerts'),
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
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Create a new alert',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: _selectedCategory,
                            items: CategoryCatalog.categories
                                .map(
                                  (category) => DropdownMenuItem<String>(
                                    value: category.id,
                                    child: Text(category.label),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedCategory = value;
                              });
                            },
                            decoration: const InputDecoration(
                              labelText: 'Category',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _maxPriceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Max price (Rs)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _locationController,
                            decoration: const InputDecoration(
                              labelText: 'Location (optional)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _busy ? null : _createAlert,
                                  icon: const Icon(Icons.add_alert_rounded),
                                  label: const Text('Create alert'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                onPressed: _busy || _alerts.isEmpty ? null : _checkMatches,
                                icon: const Icon(Icons.search_rounded),
                                label: const Text('Check now'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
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
                  Text(
                    'Your alerts',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (_alerts.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('No active alerts yet.'),
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final alert in _alerts) ...[
                          Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              title: Text(CategoryCatalog.labelOf(alert.category)),
                              subtitle: Text(
                                'Under Rs ${alert.maxPrice}'
                                '${(alert.location ?? '').isEmpty ? '' : ' · ${alert.location}'}',
                              ),
                              trailing: IconButton(
                                onPressed: _busy ? null : () => _deleteAlert(alert.id),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ),
                          ),
                          if (alert != _alerts.last) const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  if (_matches.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Matching listings',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    for (final match in _matches) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${CategoryCatalog.labelOf(match.alert.category)} under Rs ${match.alert.maxPrice}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if ((match.alert.location ?? '').isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(match.alert.location!),
                              ],
                              const SizedBox(height: 12),
                              for (final listing in match.listings) ...[
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(listing.name),
                                  subtitle: Text(listing.priceRange),
                                  trailing: const Icon(Icons.chevron_right_rounded),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ListingDetailScreen(listingId: listing.id),
                                      ),
                                    );
                                  },
                                ),
                                if (listing != match.listings.last)
                                  const Divider(height: 1),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (match != _matches.last) const SizedBox(height: 12),
                    ],
                  ],
                ],
              ),
      ),
    );
  }
}
