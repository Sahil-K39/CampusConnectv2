class CategoryInfo {
  const CategoryInfo({
    required this.id,
    required this.label,
    required this.description,
    required this.icon,
  });

  final String id;
  final String label;
  final String description;
  final String icon;
}

class CategoryCatalog {
  static const List<CategoryInfo> categories = [
    CategoryInfo(id: 'hostel', label: 'Hostels', description: 'Affordable shared accommodation', icon: '🏠'),
    CategoryInfo(id: 'pg', label: 'PG', description: 'Paying guest with meals', icon: '🛋️'),
    CategoryInfo(id: 'flat', label: 'Flats', description: 'Independent furnished flats', icon: '🏢'),
    CategoryInfo(id: 'private_room', label: 'Private Rooms', description: 'Private room or house portion', icon: '🚪'),
    CategoryInfo(id: 'dormitory', label: 'Dormitories', description: 'Budget dorm stays', icon: '🛏️'),
    CategoryInfo(id: 'mess', label: 'Mess', description: 'Monthly meal subscriptions', icon: '🍛'),
    CategoryInfo(id: 'food', label: 'Food & Cafes', description: 'Eat, drink, repeat', icon: '🍕'),
    CategoryInfo(id: 'tiffin', label: 'Tiffin', description: 'Home-cooked tiffin delivery', icon: '🥡'),
    CategoryInfo(id: 'cook', label: 'Cook', description: 'Private cook hiring', icon: '👨‍🍳'),
    CategoryInfo(id: 'laundry', label: 'Laundry', description: 'Wash & fold services', icon: '👕'),
    CategoryInfo(id: 'transport', label: 'Transport', description: 'Autos, buses & bikes', icon: '🚌'),
    CategoryInfo(id: 'movers_packers', label: 'Movers & Packers', description: 'Relocation & shifting help', icon: '📦'),
    CategoryInfo(id: 'stationery', label: 'Stationery', description: 'Books, prints & supplies', icon: '📚'),
    CategoryInfo(id: 'medical', label: 'Medical', description: 'Pharmacies & clinics', icon: '💊'),
    CategoryInfo(id: 'wifi', label: 'WiFi', description: 'Broadband & WiFi operators', icon: '📶'),
    CategoryInfo(id: 'cyber_cafe', label: 'Cyber Cafe', description: 'Printing & internet', icon: '💻'),
    CategoryInfo(id: 'library', label: 'Library', description: 'Reading & study spaces', icon: '📖'),
    CategoryInfo(id: 'rental_electronics', label: 'Electronics Rental', description: 'Rent gadgets and appliances', icon: '📱'),
    CategoryInfo(id: 'rental_furniture', label: 'Furniture Rental', description: 'Rent beds, desks and chairs', icon: '🪑'),
  ];

  static CategoryInfo? byId(String categoryId) {
    for (final category in categories) {
      if (category.id == categoryId) return category;
    }
    return null;
  }

  static String labelOf(String categoryId) {
    return byId(categoryId)?.label ?? categoryId;
  }
}
