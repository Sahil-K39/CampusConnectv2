import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/catalog/category_catalog.dart';
import '../../../core/models/app_models.dart';
import '../../shared/widgets/auth_required_card.dart';
import '../../shared/widgets/listing_card.dart';

class ListingEditorScreen extends StatefulWidget {
  const ListingEditorScreen({super.key, this.listing});

  final Listing? listing;

  bool get isEditing => listing != null;

  @override
  State<ListingEditorScreen> createState() => _ListingEditorScreenState();
}

class _ListingEditorScreenState extends State<ListingEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _priceRangeController = TextEditingController();
  final _contactController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageController = TextEditingController();
  final _sharingTypeController = TextEditingController();
  final _bhkController = TextEditingController();
  final _capacityController = TextEditingController();
  final _availableRoomsController = TextEditingController();
  final _tourUrlController = TextEditingController();
  final _bookingPriceController = TextEditingController();
  final _rentalDepositController = TextEditingController();
  final _rentalDurationController = TextEditingController();
  final _monthlyPackageController = TextEditingController();
  final _perMealRateController = TextEditingController();
  final _mealsPerDayController = TextEditingController();
  final _imagePicker = ImagePicker();

  String? _selectedCategory;
  String? _furnished;
  String? _itemCondition;
  bool _mealsIncluded = false;
  bool _has3DTour = false;
  bool _isAvailable = true;
  bool _bookingEnabled = false;
  bool _submitting = false;
  bool _generating = false;
  bool _uploadingMedia = false;
  String? _error;
  List<String> _amenities = <String>[];
  List<String> _rules = <String>[];
  List<String> _mediaUrls = <String>[];
  List<String> _videoUrls = <String>[];
  List<_SlotDraft> _bookingSlots = <_SlotDraft>[];

  static const Map<String, List<String>> _fieldsByCategory = {
    'hostel': ['sharingType', 'capacity', 'mealsIncluded', 'rules'],
    'pg': ['sharingType', 'capacity', 'mealsIncluded', 'rules'],
    'flat': ['bhk', 'furnished', 'rules'],
    'private_room': ['sharingType', 'capacity', 'rules'],
    'dormitory': ['sharingType', 'capacity', 'mealsIncluded', 'rules'],
    'rental_electronics': ['rentalDeposit', 'rentalDuration', 'itemCondition'],
    'rental_furniture': ['rentalDeposit', 'rentalDuration', 'itemCondition'],
  };

  static const _furnishedOptions = ['furnished', 'semi-furnished', 'unfurnished'];
  static const _itemConditions = ['Brand New', 'Like New', 'Good', 'Fair', 'Refurbished'];

  List<String> get _extras => _fieldsByCategory[_selectedCategory] ?? const <String>[];

  @override
  void initState() {
    super.initState();
    final listing = widget.listing;
    if (listing == null) return;
    _selectedCategory = listing.category;
    _nameController.text = listing.name;
    _addressController.text = listing.address;
    _priceRangeController.text = listing.priceRange;
    _contactController.text = listing.contact;
    _descriptionController.text = listing.description;
    _imageController.text = listing.image;
    _sharingTypeController.text = listing.sharingType ?? '';
    _bhkController.text = listing.bhk ?? '';
    _capacityController.text = listing.capacity?.toString() ?? '';
    _availableRoomsController.text = listing.availableRooms?.toString() ?? '';
    _tourUrlController.text = listing.tourUrl ?? '';
    _bookingPriceController.text = listing.bookingPrice?.toString() ?? '';
    _rentalDepositController.text = listing.rentalDeposit?.toString() ?? '';
    _rentalDurationController.text = listing.rentalDuration ?? '';
    _monthlyPackageController.text = listing.monthlyPackage?.toString() ?? '';
    _perMealRateController.text = listing.perMealRate?.toString() ?? '';
    _mealsPerDayController.text = listing.mealsPerDay?.toString() ?? '';
    _furnished = listing.furnished;
    _itemCondition = listing.itemCondition;
    _mealsIncluded = listing.mealsIncluded == true;
    _has3DTour = listing.has3DTour == true;
    _isAvailable = listing.isAvailable;
    _bookingEnabled = listing.bookingEnabled == true;
    _amenities = [...listing.amenities];
    _rules = [...listing.rules];
    _mediaUrls = [...listing.mediaUrls];
    _videoUrls = [...listing.videoUrls];
    _bookingSlots = listing.bookingSlots.map(_SlotDraft.fromSlot).toList();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _priceRangeController.dispose();
    _contactController.dispose();
    _descriptionController.dispose();
    _imageController.dispose();
    _sharingTypeController.dispose();
    _bhkController.dispose();
    _capacityController.dispose();
    _availableRoomsController.dispose();
    _tourUrlController.dispose();
    _bookingPriceController.dispose();
    _rentalDepositController.dispose();
    _rentalDurationController.dispose();
    _monthlyPackageController.dispose();
    _perMealRateController.dispose();
    _mealsPerDayController.dispose();
    super.dispose();
  }

  bool get _canEdit {
    final controller = context.read<AppController>();
    return controller.isSignedIn && (controller.isOwner || controller.isAdmin);
  }

  Future<void> _generateDescription() async {
    if (_selectedCategory == null || _nameController.text.trim().isEmpty) {
      setState(() {
        _error = 'Enter a listing name and category before using AI.';
      });
      return;
    }

    setState(() {
      _generating = true;
      _error = null;
    });

    try {
      final description = await context.read<AppController>().repository.generateDescription({
        'name': _nameController.text.trim(),
        'category': _selectedCategory,
        'address': _addressController.text.trim(),
        'priceRange': _priceRangeController.text.trim(),
        'amenities': _amenities,
        'sharingType': _sharingTypeController.text.trim(),
        'bhk': _bhkController.text.trim(),
        'furnished': _furnished,
        'mealsIncluded': _mealsIncluded,
        'rules': _rules,
        'capacity': int.tryParse(_capacityController.text.trim()),
      });
      if (!mounted) return;
      _descriptionController.text = description;
      setState(() {});
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _generating = false;
        });
      }
    }
  }

  Future<void> _addSlot() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (pickedTime == null || !mounted) return;

    final labelController = TextEditingController();
    final label = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Slot label'),
        content: TextField(
          controller: labelController,
          decoration: const InputDecoration(
            hintText: 'Optional',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(labelController.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    labelController.dispose();
    if (label == null || !mounted) return;

    final date = '${pickedDate.year.toString().padLeft(4, '0')}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}';
    final time = '${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}';

    setState(() {
      _bookingSlots = [
        ..._bookingSlots,
        _SlotDraft(date: date, time: time, label: label, booked: false),
      ]..sort((a, b) => '${a.date} ${a.time}'.compareTo('${b.date} ${b.time}'));
    });
  }

  Future<void> _uploadImages(
    List<String> filePaths, {
    required bool asCover,
  }) async {
    if (filePaths.isEmpty) return;

    setState(() {
      _uploadingMedia = true;
      _error = null;
    });

    try {
      final urls = await context.read<AppController>().repository.uploadImages(filePaths);
      if (!mounted) return;

      final uniqueUrls = urls.where((url) => url.trim().isNotEmpty).toList();
      if (uniqueUrls.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No upload URLs were returned. Please try again.')),
        );
        return;
      }

      setState(() {
        if (asCover) {
          _imageController.text = uniqueUrls.first;
        } else {
          _mediaUrls = {..._mediaUrls, ...uniqueUrls}.toList();
          if (_imageController.text.trim().isEmpty) {
            _imageController.text = uniqueUrls.first;
          }
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            asCover
                ? 'Cover image uploaded successfully.'
                : '${uniqueUrls.length} gallery image${uniqueUrls.length == 1 ? '' : 's'} uploaded.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _uploadingMedia = false;
        });
      }
    }
  }

  Future<void> _pickAndUploadCoverImage() async {
    final image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
    );
    if (image == null || !mounted) return;
    await _uploadImages([image.path], asCover: true);
  }

  Future<void> _pickAndUploadGalleryImages() async {
    final images = await _imagePicker.pickMultiImage(imageQuality: 86);
    if (images.isEmpty || !mounted) return;
    await _uploadImages(
      images.map((image) => image.path).toList(),
      asCover: false,
    );
  }

  Future<void> _save() async {
    if (!_canEdit || !(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final body = <String, dynamic>{
      'name': _nameController.text.trim(),
      'category': _selectedCategory,
      'address': _addressController.text.trim(),
      'distance': widget.listing?.distance ?? 0,
      'priceRange': _priceRangeController.text.trim(),
      'contact': _contactController.text.trim(),
      'description': _descriptionController.text.trim(),
      'image': _imageController.text.trim(),
      'amenities': _amenities,
      'mediaUrls': _mediaUrls,
      'videoUrls': _videoUrls,
      'sharingType': _sharingTypeController.text.trim().isEmpty ? null : _sharingTypeController.text.trim(),
      'bhk': _bhkController.text.trim().isEmpty ? null : _bhkController.text.trim(),
      'furnished': _furnished,
      'capacity': int.tryParse(_capacityController.text.trim()),
      'mealsIncluded': _mealsIncluded,
      'rules': _rules,
      'has3DTour': _has3DTour,
      'tourUrl': _tourUrlController.text.trim().isEmpty ? null : _tourUrlController.text.trim(),
      'isAvailable': _isAvailable,
      'availableRooms': int.tryParse(_availableRoomsController.text.trim()),
      'monthlyPackage': int.tryParse(_monthlyPackageController.text.trim()),
      'perMealRate': int.tryParse(_perMealRateController.text.trim()),
      'mealsPerDay': int.tryParse(_mealsPerDayController.text.trim()),
      'bookingEnabled': _bookingEnabled,
      'bookingPrice': double.tryParse(_bookingPriceController.text.trim()),
      'bookingSlots': _bookingSlots
          .map((slot) => {'date': slot.date, 'time': slot.time, 'label': slot.label, 'booked': slot.booked})
          .toList(),
      'rentalDeposit': double.tryParse(_rentalDepositController.text.trim()),
      'rentalDuration': _rentalDurationController.text.trim().isEmpty ? null : _rentalDurationController.text.trim(),
      'itemCondition': _itemCondition,
    };

    try {
      final repository = context.read<AppController>().repository;
      final listing = widget.isEditing
          ? await repository.updateListing(widget.listing!.id, body)
          : await repository.createListing(body);
      if (!mounted) return;
      Navigator.of(context).pop(listing);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  Widget _textField(
    TextEditingController controller, {
    required String label,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        suffixIcon: suffixIcon,
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final theme = Theme.of(context);

    if (!controller.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.isEditing ? 'Edit listing' : 'Add listing')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AuthRequiredCard(
              title: 'Sign in to manage listings',
              body: 'Owner and admin tools use the same CampusConnect account as the web app.',
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
    }

    if (!_canEdit) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.isEditing ? 'Edit listing' : 'Add listing')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Owner access is required before you can publish or edit listings. Activate an owner plan from the subscription screen first.',
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit listing' : 'Add listing')),
      body: Form(
        key: _formKey,
        child: ListView(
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
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Basic information', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    _textField(_nameController, label: 'Listing name', validator: (value) => value == null || value.trim().isEmpty ? 'Enter a listing name.' : null),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      items: CategoryCatalog.categories.map((item) => DropdownMenuItem<String>(value: item.id, child: Text(item.label))).toList(),
                      onChanged: (value) => setState(() => _selectedCategory = value),
                      decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                      validator: (value) => value == null || value.isEmpty ? 'Choose a category.' : null,
                    ),
                    const SizedBox(height: 12),
                    _textField(
                      _descriptionController,
                      label: 'Description',
                      maxLines: 5,
                      validator: (value) => value == null || value.trim().isEmpty ? 'Enter a description.' : null,
                      suffixIcon: IconButton(
                        onPressed: _generating ? null : _generateDescription,
                        icon: _generating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.auto_awesome_rounded),
                      ),
                    ),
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
                    Text('Location and contact', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    _textField(_addressController, label: 'Address', validator: (value) => value == null || value.trim().isEmpty ? 'Enter an address.' : null),
                    const SizedBox(height: 12),
                    _textField(_contactController, label: 'Contact number', keyboardType: TextInputType.phone, validator: (value) => value == null || value.trim().isEmpty ? 'Enter a contact number.' : null),
                    const SizedBox(height: 12),
                    _textField(_priceRangeController, label: 'Price range', hint: 'Rs 4,000 - Rs 7,000/month', validator: (value) => value == null || value.trim().isEmpty ? 'Enter a price range.' : null),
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
                    Text('Media and tags', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    if (_imageController.text.trim().isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: ListingImage(imageUrl: _imageController.text.trim()),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _textField(_imageController, label: 'Cover image URL', validator: (value) => value == null || value.trim().isEmpty ? 'Add a cover image URL.' : null),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: _uploadingMedia ? null : _pickAndUploadCoverImage,
                            icon: _uploadingMedia
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.upload_file_rounded),
                            label: const Text('Upload cover'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _uploadingMedia ? null : _pickAndUploadGalleryImages,
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Upload gallery'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _TagField(label: 'Amenities', values: _amenities, placeholder: 'Wi-Fi, AC, parking...', onChanged: (values) => setState(() => _amenities = values)),
                    if (_mediaUrls.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 92,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _mediaUrls.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final imageUrl = _mediaUrls[index];
                            return SizedBox(
                              width: 120,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(18),
                                      child: ListingImage(imageUrl: imageUrl),
                                    ),
                                  ),
                                  Positioned(
                                    top: 6,
                                    right: 6,
                                    child: IconButton.filledTonal(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        setState(() {
                                          _mediaUrls = _mediaUrls
                                              .where((entry) => entry != imageUrl)
                                              .toList();
                                        });
                                      },
                                      icon: const Icon(Icons.close_rounded, size: 16),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _TagField(label: 'Additional image URLs', values: _mediaUrls, placeholder: 'Paste another image URL', onChanged: (values) => setState(() => _mediaUrls = values)),
                    const SizedBox(height: 12),
                    _TagField(label: 'Video URLs', values: _videoUrls, placeholder: 'YouTube or mp4 URL', onChanged: (values) => setState(() => _videoUrls = values)),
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
                    Text('Property details', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    if (_extras.contains('sharingType')) ...[
                      _textField(_sharingTypeController, label: 'Sharing type', hint: 'Single, Double, Triple'),
                      const SizedBox(height: 12),
                    ],
                    if (_extras.contains('bhk')) ...[
                      _textField(_bhkController, label: 'BHK'),
                      const SizedBox(height: 12),
                    ],
                    if (_extras.contains('furnished')) ...[
                      DropdownButtonFormField<String>(
                        value: _furnished,
                        items: _furnishedOptions.map((item) => DropdownMenuItem<String>(value: item, child: Text(item))).toList(),
                        onChanged: (value) => setState(() => _furnished = value),
                        decoration: const InputDecoration(labelText: 'Furnished', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_extras.contains('capacity')) ...[
                      _textField(_capacityController, label: 'Capacity', keyboardType: TextInputType.number),
                      const SizedBox(height: 12),
                    ],
                    if (_extras.contains('mealsIncluded'))
                      SwitchListTile.adaptive(
                        value: _mealsIncluded,
                        onChanged: (value) => setState(() => _mealsIncluded = value),
                        title: const Text('Meals included'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    if (_extras.contains('rules'))
                      _TagField(label: 'Rules', values: _rules, placeholder: 'No smoking, curfew 10 PM...', onChanged: (values) => setState(() => _rules = values)),
                    if (_selectedCategory == 'mess') ...[
                      const SizedBox(height: 12),
                      _textField(_monthlyPackageController, label: 'Monthly package', keyboardType: TextInputType.number),
                      const SizedBox(height: 12),
                      _textField(_perMealRateController, label: 'Per-meal rate', keyboardType: TextInputType.number),
                      const SizedBox(height: 12),
                      _textField(_mealsPerDayController, label: 'Meals per day', keyboardType: TextInputType.number),
                    ],
                    if (_extras.contains('rentalDeposit') || _extras.contains('rentalDuration') || _extras.contains('itemCondition')) ...[
                      const SizedBox(height: 12),
                      _textField(_rentalDepositController, label: 'Rental deposit', keyboardType: TextInputType.number),
                      const SizedBox(height: 12),
                      _textField(_rentalDurationController, label: 'Minimum rental duration', hint: '1 week, 1 month, flexible'),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _itemCondition,
                        items: _itemConditions.map((item) => DropdownMenuItem<String>(value: item, child: Text(item))).toList(),
                        onChanged: (value) => setState(() => _itemCondition = value),
                        decoration: const InputDecoration(labelText: 'Item condition', border: OutlineInputBorder()),
                      ),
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
                    Text('Availability and booking', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(value: _isAvailable, onChanged: (value) => setState(() => _isAvailable = value), title: const Text('Available for students'), contentPadding: EdgeInsets.zero),
                    _textField(_availableRoomsController, label: 'Available rooms', keyboardType: TextInputType.number),
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(value: _has3DTour, onChanged: (value) => setState(() => _has3DTour = value), title: const Text('3D tour available'), contentPadding: EdgeInsets.zero),
                    if (_has3DTour) ...[
                      const SizedBox(height: 8),
                      _textField(_tourUrlController, label: '3D tour URL'),
                    ],
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(value: _bookingEnabled, onChanged: (value) => setState(() => _bookingEnabled = value), title: const Text('Allow direct bookings'), contentPadding: EdgeInsets.zero),
                    if (_bookingEnabled) ...[
                      const SizedBox(height: 8),
                      _textField(_bookingPriceController, label: 'Booking fee (optional)', keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: Text('Booking slots', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
                          FilledButton.tonalIcon(onPressed: _addSlot, icon: const Icon(Icons.add_rounded), label: const Text('Add slot')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_bookingSlots.isEmpty)
                        const Text('No booking slots added yet.')
                      else
                        Column(
                          children: [
                            for (final slot in _bookingSlots) ...[
                              _SlotTile(
                                slot: slot,
                                onRemove: slot.booked ? null : () => setState(() => _bookingSlots = _bookingSlots.where((entry) => entry != slot).toList()),
                              ),
                              if (slot != _bookingSlots.last) const SizedBox(height: 10),
                            ],
                          ],
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: _submitting ? null : () => Navigator.of(context).pop(), child: const Text('Cancel'))),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _submitting ? null : _save,
                    icon: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.publish_rounded),
                    label: Text(widget.isEditing ? 'Save changes' : 'Publish listing'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TagField extends StatefulWidget {
  const _TagField({
    required this.label,
    required this.values,
    required this.placeholder,
    required this.onChanged,
  });

  final String label;
  final List<String> values;
  final String placeholder;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_TagField> createState() => _TagFieldState();
}

class _TagFieldState extends State<_TagField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty || widget.values.contains(value)) return;
    widget.onChanged([...widget.values, value]);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
        if (widget.values.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in widget.values)
                Chip(
                  label: Text(value),
                  onDeleted: () => widget.onChanged(widget.values.where((entry) => entry != value).toList()),
                ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(hintText: widget.placeholder, border: const OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(onPressed: _submit, child: const Text('Add')),
          ],
        ),
      ],
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({required this.slot, this.onRemove});

  final _SlotDraft slot;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${slot.date} at ${slot.time}', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                if (slot.label.isNotEmpty) ...[const SizedBox(height: 4), Text(slot.label)],
                if (slot.booked) ...[
                  const SizedBox(height: 6),
                  Text('Already booked', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          ),
          if (onRemove != null) IconButton(onPressed: onRemove, icon: const Icon(Icons.delete_outline_rounded)),
        ],
      ),
    );
  }
}

class _SlotDraft {
  const _SlotDraft({
    required this.date,
    required this.time,
    required this.label,
    required this.booked,
  });

  final String date;
  final String time;
  final String label;
  final bool booked;

  factory _SlotDraft.fromSlot(BookingSlot slot) {
    return _SlotDraft(
      date: slot.date,
      time: slot.time,
      label: slot.label ?? '',
      booked: slot.booked,
    );
  }
}
