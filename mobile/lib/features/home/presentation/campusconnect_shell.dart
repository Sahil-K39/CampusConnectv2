import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../campusbot/presentation/campusbot_screen.dart';
import '../../listings/presentation/listing_detail_screen.dart';
import '../../listings/presentation/listings_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../partners/presentation/partners_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../saved/presentation/saved_screen.dart';
import '../../services/presentation/movers_packers_screen.dart';
import '../../services/presentation/rentals_screen.dart';
import 'home_screen.dart';

class CampusConnectShell extends StatefulWidget {
  const CampusConnectShell({super.key});

  @override
  State<CampusConnectShell> createState() => _CampusConnectShellState();
}

class _CampusConnectShellState extends State<CampusConnectShell>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  String? _selectedCategory;
  String? _selectedSearch;
  int _listingsReloadToken = 0;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshUnreadCount();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshUnreadCount();
    }
  }

  Future<bool> _openAuth([int initialTabIndex = 0]) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AuthScreen(initialTabIndex: initialTabIndex),
      ),
    );
    if (!mounted) return false;
    final didSignIn = result == true && context.read<AppController>().isSignedIn;
    setState(() {});
    await _refreshUnreadCount();
    return didSignIn;
  }

  Future<void> _openPage(Widget child) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => child),
    );
  }

  void _openListings({String? category, String? search}) {
    setState(() {
      _selectedCategory = category;
      _selectedSearch = search;
      _listingsReloadToken += 1;
      _currentIndex = 1;
    });
  }

  Future<void> _handleOpenSaved() async {
    final controller = context.read<AppController>();
    if (!controller.isSignedIn) {
      final didSignIn = await _openAuth();
      if (!mounted || !didSignIn) return;
    }

    setState(() {
      _currentIndex = 3;
    });
  }

  void _openSaved() {
    unawaited(_handleOpenSaved());
  }

  void _openCampusBot() {
    setState(() {
      _currentIndex = 2;
    });
  }

  void _openListingDetail(String listingId) {
    _openPage(ListingDetailScreen(listingId: listingId));
  }

  Future<void> _refreshUnreadCount() async {
    final controller = context.read<AppController>();
    if (!controller.isSignedIn) {
      if (!mounted) return;
      setState(() {
        _unreadCount = 0;
      });
      return;
    }

    try {
      final feed = await controller.repository.fetchNotifications();
      if (!mounted) return;
      setState(() {
        _unreadCount = feed.unreadCount;
      });
    } catch (_) {
      // Keep the shell responsive even if the notification feed fails.
    }
  }

  void _openPartners() {
    _openPage(const PartnersScreen());
  }

  void _openMovers() {
    _openPage(const MoversPackersScreen());
  }

  void _openRentals() {
    _openPage(const RentalsScreen());
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        onOpenListings: _openListings,
        onOpenListingDetail: _openListingDetail,
        onOpenSaved: _openSaved,
        onOpenCampusBot: _openCampusBot,
        onOpenAuth: () {
          unawaited(_openAuth());
        },
        onOpenPartners: _openPartners,
        onOpenMovers: _openMovers,
        onOpenRentals: _openRentals,
      ),
      ListingsScreen(
        selectedCategory: _selectedCategory,
        searchSeed: _selectedSearch,
        reloadToken: _listingsReloadToken,
      ),
      const CampusBotScreen(),
      const SavedScreen(),
      ProfileScreen(
        onOpenListings: () => _openListings(),
        onOpenSaved: _openSaved,
        onOpenCampusBot: _openCampusBot,
        onOpenPartners: _openPartners,
        onOpenMovers: _openMovers,
        onOpenRentals: _openRentals,
      ),
    ];

    final titles = [
      'CampusConnect',
      'Listings',
      'CampusBot',
      'Saved',
      'Profile',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        actions: [
          _ShellAppBarActions(
            unreadCount: _unreadCount,
            onOpenAuth: () {
              unawaited(_openAuth());
            },
            onOpenNotifications: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              ).then((_) => _refreshUnreadCount());
            },
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (value) {
          if (value == 3) {
            _openSaved();
            return;
          }

          setState(() {
            _currentIndex = value;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.travel_explore_outlined),
            selectedIcon: Icon(Icons.travel_explore_rounded),
            label: 'Listings',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome_rounded),
            label: 'CampusBot',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _ShellAppBarActions extends StatelessWidget {
  const _ShellAppBarActions({
    required this.unreadCount,
    required this.onOpenAuth,
    required this.onOpenNotifications,
  });

  final int unreadCount;
  final VoidCallback onOpenAuth;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    return Selector<AppController, ({bool isSignedIn, String firstName})>(
      selector: (_, controller) => (
        isSignedIn: controller.isSignedIn,
        firstName: controller.user?.name.split(' ').first ?? '',
      ),
      builder: (context, state, _) {
        if (!state.isSignedIn) {
          return TextButton(
            onPressed: onOpenAuth,
            child: const Text('Sign in'),
          );
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onOpenNotifications,
              icon: Badge.count(
                isLabelVisible: unreadCount > 0,
                count: unreadCount,
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Text(
                  state.firstName,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
