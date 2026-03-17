import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_controller.dart';
import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../shared/widgets/listing_card.dart';

class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({
    super.key,
    required this.listingId,
  });

  final String listingId;

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  bool _loading = true;
  String? _error;
  Listing? _listing;
  List<Review> _reviews = const [];
  String? _reviewSummary;
  PriceFairnessInfo? _priceFairness;
  BookingSlotsResponse? _bookingData;
  bool _busyAction = false;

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
      final repository = context.read<AppController>().repository;
      final listing = await repository.fetchListingById(widget.listingId);
      final results = await Future.wait<dynamic>([
        repository.fetchReviews(widget.listingId),
        repository.fetchReviewSummary(widget.listingId),
        repository.fetchPriceFairness(widget.listingId),
        if (listing.bookingEnabled == true) repository.fetchBookingSlots(widget.listingId),
      ]);

      if (!mounted) return;
      setState(() {
        _listing = listing;
        _reviews = results[0] as List<Review>;
        _reviewSummary = results[1] as String?;
        _priceFairness = results[2] as PriceFairnessInfo?;
        _bookingData = listing.bookingEnabled == true && results.length > 3
            ? results[3] as BookingSlotsResponse
            : null;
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

  Future<void> _toggleSaved() async {
    final listing = _listing;
    if (listing == null) return;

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

  Future<void> _callOwner() async {
    final listing = _listing;
    if (listing == null || _busyAction) return;

    setState(() {
      _busyAction = true;
    });

    try {
      await context.read<AppController>().repository.recordContactClick(listing.id);
      final phoneUri = Uri.parse('tel:${listing.contact}');
      final launched = await launchUrl(phoneUri);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the dialer.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyAction = false;
        });
      }
    }
  }

  Future<void> _openMap() async {
    final listing = _listing;
    if (listing == null) return;

    final query = Uri.encodeComponent(listing.address);
    final mapUri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    final launched = await launchUrl(mapUri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the map.')),
      );
    }
  }

  Future<void> _openTour() async {
    final listing = _listing;
    if (listing == null || (listing.tourUrl ?? '').isEmpty) return;

    final launched = await launchUrl(
      Uri.parse(listing.tourUrl!),
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the 3D tour.')),
      );
    }
  }

  Future<void> _showReviewSheet() async {
    final listing = _listing;
    if (listing == null) return;

    final controller = context.read<AppController>();
    if (!controller.isSignedIn) {
      await _openAuth();
      return;
    }

    final commentController = TextEditingController();
    var rating = 4;
    var busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              final messenger = ScaffoldMessenger.of(this.context);

              setModalState(() {
                busy = true;
              });

              try {
                await controller.repository.createReview(
                  listingId: listing.id,
                  rating: rating,
                  comment: commentController.text,
                );
                if (!mounted) return;
                Navigator.of(this.context).pop();
                messenger.showSnackBar(
                  const SnackBar(content: Text('Review posted successfully.')),
                );
                await _load();
              } catch (error) {
                if (!mounted) return;
                messenger.showSnackBar(
                  SnackBar(content: Text(error.toString())),
                );
              } finally {
                if (sheetContext.mounted) {
                  setModalState(() {
                    busy = false;
                  });
                }
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Write a review',
                    style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: rating,
                    items: List.generate(
                      5,
                      (index) => DropdownMenuItem<int>(
                        value: index + 1,
                        child: Text('${index + 1} star${index == 0 ? '' : 's'}'),
                      ),
                    ),
                    onChanged: busy
                        ? null
                        : (value) {
                            if (value == null) return;
                            setModalState(() {
                              rating = value;
                            });
                          },
                    decoration: const InputDecoration(
                      labelText: 'Rating',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: commentController,
                    enabled: !busy,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Your experience',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: busy ? null : submit,
                      child: Text(busy ? 'Posting...' : 'Post review'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    commentController.dispose();
  }

  Future<String?> _pickBookingDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return null;
    return '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
  }

  Future<String?> _pickBookingTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null) return null;
    return '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _showBookingSheet() async {
    final listing = _listing;
    final bookingData = _bookingData;
    if (listing == null || bookingData == null || listing.bookingEnabled != true) return;

    final controller = context.read<AppController>();
    if (!controller.isSignedIn) {
      await _openAuth();
      return;
    }

    final phoneController = TextEditingController();
    final messageController = TextEditingController();
    String? selectedDate;
    String? selectedTime;
    String selectedLabel = '';
    bool busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final availableSlots = bookingData.slots.where((slot) => !slot.booked).toList();
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              if (phoneController.text.trim().isEmpty) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Enter a phone number for the booking.')),
                );
                return;
              }
              if ((selectedDate ?? '').isEmpty || (selectedTime ?? '').isEmpty) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Choose a date and time first.')),
                );
                return;
              }

              setModalState(() {
                busy = true;
              });

              try {
                await controller.repository.createBooking(
                  listingId: listing.id,
                  date: selectedDate!,
                  time: selectedTime!,
                  slotLabel: selectedLabel.isEmpty ? null : selectedLabel,
                  userPhone: phoneController.text,
                  userEmail: controller.user?.email,
                  message: messageController.text,
                );
                if (!mounted) return;
                Navigator.of(this.context).pop();
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Booking request sent successfully.')),
                );
                await _load();
              } catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text(error.toString())),
                );
              } finally {
                if (sheetContext.mounted) {
                  setModalState(() {
                    busy = false;
                  });
                }
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Book a visit',
                    style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    bookingData.bookingPrice == null
                        ? 'Choose a time slot or enter a preferred date and time.'
                        : 'Booking fee: Rs ${bookingData.bookingPrice!.toStringAsFixed(0)}',
                  ),
                  if (availableSlots.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Available slots',
                      style: Theme.of(sheetContext).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final slot in availableSlots)
                          ChoiceChip(
                            label: Text(
                              '${slot.date} ${slot.time}'
                              '${(slot.label ?? '').isEmpty ? '' : '\n${slot.label}'}',
                            ),
                            selected: selectedDate == slot.date && selectedTime == slot.time,
                            onSelected: busy
                                ? null
                                : (_) {
                                    setModalState(() {
                                      selectedDate = slot.date;
                                      selectedTime = slot.time;
                                      selectedLabel = slot.label ?? '';
                                    });
                                  },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () async {
                                  final value = await _pickBookingDate();
                                  if (value == null) return;
                                  setModalState(() {
                                    selectedDate = value;
                                  });
                                },
                          icon: const Icon(Icons.calendar_month_rounded),
                          label: Text(selectedDate ?? 'Pick date'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () async {
                                  final value = await _pickBookingTime();
                                  if (value == null) return;
                                  setModalState(() {
                                    selectedTime = value;
                                  });
                                },
                          icon: const Icon(Icons.schedule_rounded),
                          label: Text(selectedTime ?? 'Pick time'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: phoneController,
                    enabled: !busy,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone number',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: messageController,
                    enabled: !busy,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Message (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: busy ? null : submit,
                      child: Text(busy ? 'Submitting...' : 'Request booking'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    phoneController.dispose();
    messageController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AppController>(
      builder: (context, controller, _) {
        final listing = _listing;

        return Scaffold(
          appBar: AppBar(
            title: Text(listing?.name ?? 'Listing details'),
            actions: [
              IconButton(
                onPressed: listing == null ? null : _toggleSaved,
                icon: Icon(
                  listing != null && controller.isSaved(listing.id)
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_outline_rounded,
                ),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _load,
            child: _loading
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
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
                                    'Could not load this listing',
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
                    : listing == null
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(height: 180),
                              Center(child: Text('Listing not found')),
                            ],
                          )
                        : ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                            children: [
                              ListingImage(
                                imageUrl: listing.image,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                listing.name,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Chip(
                                    label: Text(CategoryCatalog.labelOf(listing.category)),
                                  ),
                                  if (listing.verified)
                                    const Chip(label: Text('Verified')),
                                  if (listing.isFeatured)
                                    const Chip(label: Text('Featured')),
                                  Chip(
                                    label: Text(listing.isAvailable ? 'Available' : 'Unavailable'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                listing.priceRange,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.near_me_rounded, size: 18),
                                  const SizedBox(width: 6),
                                  Text('${listing.distance.toStringAsFixed(1)} km from campus'),
                                  const SizedBox(width: 14),
                                  const Icon(Icons.star_rounded, size: 18, color: Color(0xFFEAB308)),
                                  const SizedBox(width: 6),
                                  Text('${listing.rating.toStringAsFixed(1)} (${listing.reviewCount} reviews)'),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                listing.address,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: _busyAction ? null : _callOwner,
                                      icon: const Icon(Icons.call_rounded),
                                      label: Text(_busyAction ? 'Opening...' : 'Call owner'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _openMap,
                                      icon: const Icon(Icons.map_rounded),
                                      label: const Text('Open map'),
                                    ),
                                  ),
                                ],
                              ),
                              if (listing.bookingEnabled == true && _bookingData != null) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.tonalIcon(
                                    onPressed: _showBookingSheet,
                                    icon: const Icon(Icons.event_available_rounded),
                                    label: Text(
                                      _bookingData!.bookingPrice == null
                                          ? 'Book a visit'
                                          : 'Book a visit - Rs ${_bookingData!.bookingPrice!.toStringAsFixed(0)}',
                                    ),
                                  ),
                                ),
                              ],
                              if ((listing.tourUrl ?? '').isNotEmpty) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: _openTour,
                                    icon: const Icon(Icons.view_in_ar_rounded),
                                    label: const Text('Open 3D tour'),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 24),
                              _InfoSection(
                                title: 'About this place',
                                child: Text(
                                  listing.description,
                                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
                                ),
                              ),
                              const SizedBox(height: 18),
                              _InfoSection(
                                title: 'Amenities',
                                child: listing.amenities.isEmpty
                                    ? const Text('No amenities listed yet.')
                                    : Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final amenity in listing.amenities)
                                            Chip(label: Text(amenity)),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 18),
                              _InfoSection(
                                title: 'Property details',
                                child: Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    if ((listing.sharingType ?? '').isNotEmpty)
                                      _DetailTag(label: 'Sharing: ${listing.sharingType}'),
                                    if ((listing.furnished ?? '').isNotEmpty)
                                      _DetailTag(label: 'Furnished: ${listing.furnished}'),
                                    if ((listing.bhk ?? '').isNotEmpty)
                                      _DetailTag(label: 'BHK: ${listing.bhk}'),
                                    if (listing.capacity != null)
                                      _DetailTag(label: 'Capacity: ${listing.capacity}'),
                                    if (listing.availableRooms != null)
                                      _DetailTag(label: 'Rooms left: ${listing.availableRooms}'),
                                    if (listing.mealsIncluded == true)
                                      const _DetailTag(label: 'Meals included'),
                                    if (listing.bookingEnabled == true)
                                      _DetailTag(
                                        label: listing.bookingPrice == null
                                            ? 'Booking enabled'
                                            : 'Booking fee: ${listing.bookingPrice}',
                                      ),
                                  ],
                                ),
                              ),
                              if (_priceFairness != null) ...[
                                const SizedBox(height: 18),
                                _InfoSection(
                                  title: 'Price fairness',
                                  child: _PriceFairnessCard(info: _priceFairness!),
                                ),
                              ],
                              if (_bookingData != null && listing.bookingEnabled == true) ...[
                                const SizedBox(height: 18),
                                _InfoSection(
                                  title: 'Booking availability',
                                  child: _BookingAvailabilityCard(
                                    bookingData: _bookingData!,
                                    onBook: _showBookingSheet,
                                  ),
                                ),
                              ],
                              if ((_reviewSummary ?? '').trim().isNotEmpty) ...[
                                const SizedBox(height: 18),
                                _InfoSection(
                                  title: 'AI review summary',
                                  child: Text(
                                    _reviewSummary!,
                                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),
                              _InfoSection(
                                title: 'Reviews',
                                action: controller.isSignedIn
                                    ? TextButton.icon(
                                        onPressed: _showReviewSheet,
                                        icon: const Icon(Icons.rate_review_rounded),
                                        label: const Text('Add review'),
                                      )
                                    : TextButton.icon(
                                        onPressed: _openAuth,
                                        icon: const Icon(Icons.login_rounded),
                                        label: const Text('Sign in to review'),
                                      ),
                                child: _reviews.isEmpty
                                    ? const Text('No reviews yet. Be the first to review this listing.')
                                    : Column(
                                        children: [
                                          for (final review in _reviews) ...[
                                            _ReviewTile(review: review),
                                            if (review != _reviews.last) const Divider(height: 24),
                                          ],
                                        ],
                                      ),
                              ),
                            ],
                          ),
          ),
        );
      },
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({
    required this.title,
    required this.child,
    this.action,
  });

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (action != null) action!,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _DetailTag extends StatelessWidget {
  const _DetailTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _PriceFairnessCard extends StatelessWidget {
  const _PriceFairnessCard({required this.info});

  final PriceFairnessInfo info;

  Color _color() {
    switch (info.verdict) {
      case 'great':
        return const Color(0xFF15803D);
      case 'fair':
        return const Color(0xFF2563EB);
      case 'above':
        return const Color(0xFFD97706);
      case 'high':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF475569);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color();
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Chip(
                backgroundColor: color.withValues(alpha: 0.16),
                label: Text(
                  info.label.isEmpty ? info.verdict.toUpperCase() : info.label,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
              ),
              const Spacer(),
              if (info.percentile != null) Text('Percentile ${info.percentile}'),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            info.reason,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          if (info.median != null || info.avg != null || info.listingPrice != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (info.listingPrice != null) _DetailTag(label: 'Listing price: Rs ${info.listingPrice}'),
                if (info.median != null) _DetailTag(label: 'Median: Rs ${info.median}'),
                if (info.avg != null) _DetailTag(label: 'Average: Rs ${info.avg}'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BookingAvailabilityCard extends StatelessWidget {
  const _BookingAvailabilityCard({
    required this.bookingData,
    required this.onBook,
  });

  final BookingSlotsResponse bookingData;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final availableSlots = bookingData.slots.where((slot) => !slot.booked).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          availableSlots.isEmpty
              ? 'No preset slots available right now, but you can still request a preferred time.'
              : '${availableSlots.length} slot${availableSlots.length == 1 ? '' : 's'} available',
        ),
        if (bookingData.bookingPrice != null) ...[
          const SizedBox(height: 8),
          Text('Booking fee: Rs ${bookingData.bookingPrice!.toStringAsFixed(0)}'),
        ],
        if (availableSlots.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in availableSlots.take(6))
                Chip(
                  label: Text(
                    '${slot.date} ${slot.time}'
                    '${(slot.label ?? '').isEmpty ? '' : '\n${slot.label}'}',
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        FilledButton.tonalIcon(
          onPressed: onBook,
          icon: const Icon(Icons.event_available_rounded),
          label: const Text('Continue to booking'),
        ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                review.userName,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Icon(Icons.star_rounded, color: Color(0xFFEAB308), size: 18),
            const SizedBox(width: 4),
            Text(review.rating.toString()),
          ],
        ),
        const SizedBox(height: 6),
        if (review.date.isNotEmpty)
          Text(
            review.date,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: 8),
        Text(
          review.comment,
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
        ),
      ],
    );
  }
}
