import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../listings/presentation/listing_detail_screen.dart';
import '../../shared/widgets/auth_required_card.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<BookingInfo> _bookings = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final bookings = await context.read<AppController>().repository.fetchMyBookings();
      if (!mounted) return;
      setState(() {
        _bookings = bookings;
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

  Future<void> _cancelBooking(BookingInfo booking) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await context.read<AppController>().repository.cancelBooking(booking.id);
      if (!mounted) return;
      setState(() {
        _bookings = _bookings
            .map(
              (entry) => entry.id == booking.id
                  ? BookingInfo(
                      id: entry.id,
                      listingId: entry.listingId,
                      date: entry.date,
                      time: entry.time,
                      userName: entry.userName,
                      userPhone: entry.userPhone,
                      status: 'cancelled',
                      listingName: entry.listingName,
                      listingCategory: entry.listingCategory,
                      listingAddress: entry.listingAddress,
                      listingImage: entry.listingImage,
                      userId: entry.userId,
                      userEmail: entry.userEmail,
                      slotLabel: entry.slotLabel,
                      message: entry.message,
                      amountPaid: entry.amountPaid,
                      createdAt: entry.createdAt,
                    )
                  : entry,
            )
            .toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking cancelled.')),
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

  Future<void> _openListing(BookingInfo booking) async {
    if (booking.listingId.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListingDetailScreen(listingId: booking.listingId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final theme = Theme.of(context);

    if (!controller.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('My bookings')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AuthRequiredCard(
              title: 'Sign in to manage bookings',
              body: 'Booking requests, confirmations, and cancellations stay synced with the same CampusConnect account you use on the web.',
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
        title: const Text('My bookings'),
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
                                'Could not load your bookings',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(_error!),
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                onPressed: _load,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : _bookings.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        children: const [
                          Card(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('You have not booked any visits yet.'),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        itemCount: _bookings.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final booking = _bookings[index];
                          final canCancel = !_busy &&
                              (booking.status == 'pending' || booking.status == 'confirmed');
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
                                          booking.listingName ?? 'CampusConnect listing',
                                          style: theme.textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      _StatusChip(status: booking.status),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if ((booking.listingCategory ?? '').isNotEmpty)
                                    Text(
                                      CategoryCatalog.labelOf(booking.listingCategory!),
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${booking.date} at ${booking.time}'
                                    '${(booking.slotLabel ?? '').isEmpty ? '' : ' - ${booking.slotLabel}'}',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Phone: ${booking.userPhone}'
                                    '${(booking.userEmail ?? '').isEmpty ? '' : ' - ${booking.userEmail}'}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  if ((booking.listingAddress ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      booking.listingAddress!,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  if ((booking.message ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        booking.message!,
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: () => _openListing(booking),
                                        icon: const Icon(Icons.open_in_new_rounded),
                                        label: const Text('Open listing'),
                                      ),
                                      const SizedBox(width: 10),
                                      if (canCancel)
                                        FilledButton.tonalIcon(
                                          onPressed: () => _cancelBooking(booking),
                                          icon: const Icon(Icons.cancel_outlined),
                                          label: const Text('Cancel'),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  Color _color() {
    switch (status) {
      case 'confirmed':
        return const Color(0xFF15803D);
      case 'completed':
        return const Color(0xFF2563EB);
      case 'cancelled':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFFD97706);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color();
    return Chip(
      backgroundColor: color.withValues(alpha: 0.12),
      label: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
