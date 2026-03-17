import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/models/app_models.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../listings/presentation/listing_detail_screen.dart';
import '../../shared/widgets/auth_required_card.dart';
import '../../shared/widgets/listing_card.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();

    if (!controller.isSignedIn) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          AuthRequiredCard(
            title: 'Sign in to keep track of favorites',
            body: 'Saved listings are synced with the same backend as the web app, so your bookmarks stay with your account.',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AuthScreen(),
                ),
              );
            },
          ),
        ],
      );
    }

    return _SavedListingsView(
      key: ValueKey(controller.user?.id),
    );
  }
}

class _SavedListingsView extends StatefulWidget {
  const _SavedListingsView({super.key});

  @override
  State<_SavedListingsView> createState() => _SavedListingsViewState();
}

class _SavedListingsViewState extends State<_SavedListingsView> {
  late Future<List<Listing>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Listing>> _load() async {
    return context.read<AppController>().repository.fetchSavedListings();
  }

  Future<void> _refresh() async {
    await context.read<AppController>().refreshSaved();
    setState(() {
      _future = _load();
    });
    await _future;
  }

  Future<void> _toggleSaved(Listing listing) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      await context.read<AppController>().toggleSaved(listing.id);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Removed ${listing.name} from saved.')),
      );
      await _refresh();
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
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Listing>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return ListView(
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
                        'Could not load saved listings',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(snapshot.error.toString()),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        final listings = snapshot.data ?? const <Listing>[];

        return RefreshIndicator(
          onRefresh: _refresh,
          child: listings.isEmpty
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
                              'Nothing saved yet',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Bookmark listings from the Explore and Listings tabs, and they will show up here.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  itemCount: listings.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Text(
                        '${listings.length} saved listing${listings.length == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      );
                    }

                    final listing = listings[index - 1];
                    return ListingCard(
                      listing: listing,
                      saved: true,
                      onTap: () => _openDetail(listing),
                      onToggleSaved: () => _toggleSaved(listing),
                    );
                  },
                ),
        );
      },
    );
  }
}
