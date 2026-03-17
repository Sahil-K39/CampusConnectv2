import 'dart:convert';

typedef JsonMap = Map<String, dynamic>;

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.avatar,
    this.authProvider,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String? avatar;
  final String? authProvider;

  factory AppUser.fromJson(JsonMap json) {
    return AppUser(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'student').toString(),
      avatar: json['avatar']?.toString(),
      authProvider: json['authProvider']?.toString(),
    );
  }

  JsonMap toJson() => {
        '_id': id,
        'name': name,
        'email': email,
        'role': role,
        'avatar': avatar,
        'authProvider': authProvider,
      };

  String encode() => jsonEncode(toJson());

  static AppUser? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return AppUser.fromJson(jsonDecode(raw) as JsonMap);
  }
}

class PaginationInfo {
  const PaginationInfo({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrev,
  });

  final int total;
  final int page;
  final int limit;
  final int totalPages;
  final bool hasNext;
  final bool hasPrev;

  factory PaginationInfo.fromJson(JsonMap json) {
    return PaginationInfo(
      total: _asInt(json['total']),
      page: _asInt(json['page'], fallback: 1),
      limit: _asInt(json['limit'], fallback: 20),
      totalPages: _asInt(json['totalPages'], fallback: 1),
      hasNext: json['hasNext'] == true,
      hasPrev: json['hasPrev'] == true,
    );
  }
}

class ListingPage {
  const ListingPage({
    required this.listings,
    required this.pagination,
  });

  final List<Listing> listings;
  final PaginationInfo pagination;
}

class BookingSlot {
  const BookingSlot({
    required this.date,
    required this.time,
    required this.booked,
    this.label,
  });

  final String date;
  final String time;
  final bool booked;
  final String? label;

  factory BookingSlot.fromJson(JsonMap json) {
    return BookingSlot(
      date: (json['date'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
      booked: json['booked'] == true,
      label: json['label']?.toString(),
    );
  }
}

class Listing {
  const Listing({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.distance,
    required this.priceRange,
    required this.contact,
    required this.amenities,
    required this.rating,
    required this.reviewCount,
    required this.verified,
    required this.image,
    required this.description,
    this.isFeatured = false,
    this.isAvailable = true,
    this.availableRooms,
    this.subscriptionPlan,
    this.subscriptionExpiresAt,
    this.createdBy,
    this.sharingType,
    this.mealsIncluded,
    this.furnished,
    this.bhk,
    this.capacity,
    this.rules = const [],
    this.has3DTour,
    this.tourUrl,
    this.mediaUrls = const [],
    this.videoUrls = const [],
    this.monthlyPackage,
    this.perMealRate,
    this.mealsPerDay,
    this.viewCount,
    this.contactClicks,
    this.bookingEnabled,
    this.bookingPrice,
    this.bookingSlots = const [],
    this.rentalDeposit,
    this.rentalDuration,
    this.itemCondition,
    this.isActive,
  });

  final String id;
  final String name;
  final String category;
  final String address;
  final double distance;
  final String priceRange;
  final String contact;
  final List<String> amenities;
  final double rating;
  final int reviewCount;
  final bool verified;
  final String image;
  final String description;
  final bool isFeatured;
  final bool isAvailable;
  final int? availableRooms;
  final String? subscriptionPlan;
  final String? subscriptionExpiresAt;
  final String? createdBy;
  final String? sharingType;
  final bool? mealsIncluded;
  final String? furnished;
  final String? bhk;
  final int? capacity;
  final List<String> rules;
  final bool? has3DTour;
  final String? tourUrl;
  final List<String> mediaUrls;
  final List<String> videoUrls;
  final int? monthlyPackage;
  final int? perMealRate;
  final int? mealsPerDay;
  final int? viewCount;
  final int? contactClicks;
  final bool? bookingEnabled;
  final double? bookingPrice;
  final List<BookingSlot> bookingSlots;
  final double? rentalDeposit;
  final String? rentalDuration;
  final String? itemCondition;
  final bool? isActive;

  factory Listing.fromJson(JsonMap json) {
    final createdByValue = json['createdBy'];
    final createdBy = createdByValue is Map<String, dynamic>
        ? (createdByValue['_id'] ?? createdByValue['id'])?.toString()
        : createdByValue?.toString();

    return Listing(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      distance: _asDouble(json['distance']),
      priceRange: (json['priceRange'] ?? '').toString(),
      contact: (json['contact'] ?? '').toString(),
      amenities: _asStringList(json['amenities']),
      rating: _asDouble(json['rating']),
      reviewCount: _asInt(json['reviewCount']),
      verified: json['verified'] == true,
      image: (json['image'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      isFeatured: json['isFeatured'] == true,
      isAvailable: json['isAvailable'] != false,
      availableRooms: _asNullableInt(json['availableRooms']),
      subscriptionPlan: json['subscriptionPlan']?.toString(),
      subscriptionExpiresAt: json['subscriptionExpiresAt']?.toString(),
      createdBy: createdBy,
      sharingType: json['sharingType']?.toString(),
      mealsIncluded: json['mealsIncluded'] is bool ? json['mealsIncluded'] as bool : null,
      furnished: json['furnished']?.toString(),
      bhk: json['bhk']?.toString(),
      capacity: _asNullableInt(json['capacity']),
      rules: _asStringList(json['rules']),
      has3DTour: json['has3DTour'] is bool ? json['has3DTour'] as bool : null,
      tourUrl: json['tourUrl']?.toString(),
      mediaUrls: _asStringList(json['mediaUrls']),
      videoUrls: _asStringList(json['videoUrls']),
      monthlyPackage: _asNullableInt(json['monthlyPackage']),
      perMealRate: _asNullableInt(json['perMealRate']),
      mealsPerDay: _asNullableInt(json['mealsPerDay']),
      viewCount: _asNullableInt(json['viewCount']),
      contactClicks: _asNullableInt(json['contactClicks']),
      bookingEnabled: json['bookingEnabled'] is bool ? json['bookingEnabled'] as bool : null,
      bookingPrice: _asNullableDouble(json['bookingPrice']),
      bookingSlots: _asObjectList(json['bookingSlots'])
          .map(BookingSlot.fromJson)
          .toList(),
      rentalDeposit: _asNullableDouble(json['rentalDeposit']),
      rentalDuration: json['rentalDuration']?.toString(),
      itemCondition: json['itemCondition']?.toString(),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : null,
    );
  }
}

class Review {
  const Review({
    required this.id,
    required this.listingId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.date,
  });

  final String id;
  final String listingId;
  final int rating;
  final String userName;
  final String comment;
  final String date;

  factory Review.fromJson(JsonMap json) {
    final userValue = json['userId'];
    final derivedUserName = userValue is Map<String, dynamic>
        ? (userValue['name'] ?? userValue['userName'])?.toString()
        : null;

    return Review(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      listingId: (json['listingId'] ?? '').toString(),
      userName: (json['userName'] ?? derivedUserName ?? 'Anonymous').toString(),
      rating: _asInt(json['rating'], fallback: 0),
      comment: (json['comment'] ?? '').toString(),
      date: (json['date'] ?? json['createdAt'] ?? '').toString(),
    );
  }
}

class PartnerOffer {
  const PartnerOffer({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.discountText,
    required this.partnerName,
    this.partnerContact,
    this.validUntil,
    this.couponCode,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String discountText;
  final String partnerName;
  final String? partnerContact;
  final String? validUntil;
  final String? couponCode;

  factory PartnerOffer.fromJson(JsonMap json) {
    return PartnerOffer(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      discountText: (json['discountText'] ?? '').toString(),
      partnerName: (json['partnerName'] ?? '').toString(),
      partnerContact: json['partnerContact']?.toString(),
      validUntil: json['validUntil']?.toString(),
      couponCode: json['couponCode']?.toString(),
    );
  }
}

class PriceAlert {
  const PriceAlert({
    required this.id,
    required this.category,
    required this.maxPrice,
    required this.isActive,
    this.location,
  });

  final String id;
  final String category;
  final int maxPrice;
  final bool isActive;
  final String? location;

  factory PriceAlert.fromJson(JsonMap json) {
    return PriceAlert(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      maxPrice: _asInt(json['maxPrice']),
      isActive: json['isActive'] != false,
      location: json['location']?.toString(),
    );
  }
}

class AlertMatch {
  const AlertMatch({
    required this.alert,
    required this.listings,
  });

  final PriceAlert alert;
  final List<Listing> listings;
}

class SubscriptionInfo {
  const SubscriptionInfo({
    required this.plan,
    required this.isActive,
    this.subscriptionType,
    this.expiresAt,
    this.priceInr,
    this.couponUsed,
  });

  final String plan;
  final bool isActive;
  final String? subscriptionType;
  final String? expiresAt;
  final int? priceInr;
  final String? couponUsed;

  bool get isPremium => isActive && plan == 'premium';

  factory SubscriptionInfo.fromJson(JsonMap json) {
    return SubscriptionInfo(
      plan: (json['plan'] ?? 'free').toString(),
      isActive: json['isActive'] == true,
      subscriptionType: json['subscriptionType']?.toString(),
      expiresAt: json['expiresAt']?.toString(),
      priceInr: _asNullableInt(json['priceINR']),
      couponUsed: json['couponUsed']?.toString(),
    );
  }
}

class CouponValidationResult {
  const CouponValidationResult({
    required this.code,
    required this.type,
    required this.value,
    required this.originalPrice,
    required this.finalPrice,
    required this.isFree,
  });

  final String code;
  final String type;
  final int value;
  final int originalPrice;
  final int finalPrice;
  final bool isFree;

  factory CouponValidationResult.fromJson(JsonMap json) {
    return CouponValidationResult(
      code: (json['code'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      value: _asInt(json['value']),
      originalPrice: _asInt(json['originalPrice']),
      finalPrice: _asInt(json['finalPrice']),
      isFree: json['isFree'] == true,
    );
  }
}

class SubscriptionOrder {
  const SubscriptionOrder({
    required this.orderId,
    required this.paymentSessionId,
    required this.cfEnvironment,
    required this.finalPrice,
    required this.subscriptionType,
    this.couponCode,
  });

  final String orderId;
  final String paymentSessionId;
  final String cfEnvironment;
  final int finalPrice;
  final String subscriptionType;
  final String? couponCode;

  factory SubscriptionOrder.fromJson(JsonMap json) {
    return SubscriptionOrder(
      orderId: (json['orderId'] ?? '').toString(),
      paymentSessionId: (json['paymentSessionId'] ?? '').toString(),
      cfEnvironment: (json['cfEnv'] ?? 'sandbox').toString(),
      finalPrice: _asInt(json['finalPrice']),
      subscriptionType: (json['subscriptionType'] ?? 'student').toString(),
      couponCode: json['couponCode']?.toString(),
    );
  }
}

class BookingInfo {
  const BookingInfo({
    required this.id,
    required this.listingId,
    required this.date,
    required this.time,
    required this.userName,
    required this.userPhone,
    required this.status,
    this.listingName,
    this.listingCategory,
    this.listingAddress,
    this.listingImage,
    this.userId,
    this.userEmail,
    this.slotLabel,
    this.message,
    this.amountPaid,
    this.createdAt,
  });

  final String id;
  final String listingId;
  final String date;
  final String time;
  final String userName;
  final String userPhone;
  final String status;
  final String? listingName;
  final String? listingCategory;
  final String? listingAddress;
  final String? listingImage;
  final String? userId;
  final String? userEmail;
  final String? slotLabel;
  final String? message;
  final int? amountPaid;
  final String? createdAt;

  factory BookingInfo.fromJson(JsonMap json) {
    final listingValue = json['listingId'];
    final userValue = json['userId'];

    return BookingInfo(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      listingId: listingValue is Map<String, dynamic>
          ? (listingValue['_id'] ?? listingValue['id'] ?? '').toString()
          : listingValue?.toString() ?? '',
      date: (json['date'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
      userName: (json['userName'] ??
              (userValue is Map<String, dynamic> ? userValue['name'] : null) ??
              '')
          .toString(),
      userPhone: (json['userPhone'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      listingName: listingValue is Map<String, dynamic> ? listingValue['name']?.toString() : null,
      listingCategory:
          listingValue is Map<String, dynamic> ? listingValue['category']?.toString() : null,
      listingAddress:
          listingValue is Map<String, dynamic> ? listingValue['address']?.toString() : null,
      listingImage:
          listingValue is Map<String, dynamic> ? listingValue['image']?.toString() : null,
      userId: userValue is Map<String, dynamic>
          ? (userValue['_id'] ?? userValue['id'])?.toString()
          : userValue?.toString(),
      userEmail: (json['userEmail'] ??
              (userValue is Map<String, dynamic> ? userValue['email'] : null))
          ?.toString(),
      slotLabel: json['slotLabel']?.toString(),
      message: json['message']?.toString(),
      amountPaid: _asNullableInt(json['amountPaid']),
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class BookingSlotsResponse {
  const BookingSlotsResponse({
    required this.slots,
    required this.bookingEnabled,
    this.bookingPrice,
  });

  final List<BookingSlot> slots;
  final bool bookingEnabled;
  final double? bookingPrice;

  factory BookingSlotsResponse.fromJson(JsonMap json) {
    return BookingSlotsResponse(
      slots: _asObjectList(json['slots']).map(BookingSlot.fromJson).toList(),
      bookingEnabled: json['bookingEnabled'] == true,
      bookingPrice: _asNullableDouble(json['bookingPrice']),
    );
  }
}

class ChecklistItem {
  const ChecklistItem({
    required this.task,
    required this.category,
    required this.priority,
    required this.tip,
    required this.availableOnPlatform,
  });

  final String task;
  final String category;
  final String priority;
  final String tip;
  final bool availableOnPlatform;

  factory ChecklistItem.fromJson(JsonMap json) {
    return ChecklistItem(
      task: (json['task'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      priority: (json['priority'] ?? 'low').toString(),
      tip: (json['tip'] ?? '').toString(),
      availableOnPlatform: json['available_on_platform'] == true,
    );
  }
}

class RelocationChecklistResult {
  const RelocationChecklistResult({
    required this.city,
    required this.items,
  });

  final String city;
  final List<ChecklistItem> items;
}

class RoommateMatch {
  const RoommateMatch({
    required this.id,
    required this.name,
    required this.score,
    required this.label,
    required this.color,
    required this.prefs,
    this.avatar,
    this.collegeName,
    this.joinedDate,
  });

  final String id;
  final String name;
  final int score;
  final String label;
  final String color;
  final JsonMap prefs;
  final String? avatar;
  final String? collegeName;
  final String? joinedDate;

  factory RoommateMatch.fromJson(JsonMap json) {
    return RoommateMatch(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      score: _asInt(json['score']),
      label: (json['label'] ?? '').toString(),
      color: (json['color'] ?? '').toString(),
      prefs: json['prefs'] is Map<String, dynamic>
          ? json['prefs'] as JsonMap
          : <String, dynamic>{},
      avatar: json['avatar']?.toString(),
      collegeName: json['collegeName']?.toString(),
      joinedDate: json['joinedDate']?.toString(),
    );
  }
}

class ListingAnalytics {
  const ListingAnalytics({
    required this.totalViews,
    required this.totalContacts,
    required this.daily,
  });

  final int totalViews;
  final int totalContacts;
  final List<AnalyticsPoint> daily;

  factory ListingAnalytics.fromJson(JsonMap json) {
    final total = json['total'] is Map<String, dynamic>
        ? json['total'] as JsonMap
        : <String, dynamic>{};

    return ListingAnalytics(
      totalViews: _asInt(total['views']),
      totalContacts: _asInt(total['contacts']),
      daily: _asObjectList(json['daily']).map(AnalyticsPoint.fromJson).toList(),
    );
  }
}

class AnalyticsPoint {
  const AnalyticsPoint({
    required this.date,
    required this.views,
    required this.contacts,
  });

  final String date;
  final int views;
  final int contacts;

  factory AnalyticsPoint.fromJson(JsonMap json) {
    return AnalyticsPoint(
      date: (json['date'] ?? '').toString(),
      views: _asInt(json['views']),
      contacts: _asInt(json['contacts']),
    );
  }
}

class PriceFairnessInfo {
  const PriceFairnessInfo({
    required this.verdict,
    required this.label,
    required this.reason,
    this.percentile,
    this.median,
    this.avg,
    this.listingPrice,
  });

  final String verdict;
  final String label;
  final String reason;
  final int? percentile;
  final int? median;
  final int? avg;
  final int? listingPrice;

  factory PriceFairnessInfo.fromJson(JsonMap json) {
    return PriceFairnessInfo(
      verdict: (json['verdict'] ?? 'neutral').toString(),
      label: (json['label'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      percentile: _asNullableInt(json['percentile']),
      median: _asNullableInt(json['median']),
      avg: _asNullableInt(json['avg']),
      listingPrice: _asNullableInt(json['listingPrice']),
    );
  }
}

class AdminStatsInfo {
  const AdminStatsInfo({
    required this.totalUsers,
    required this.totalListings,
    required this.activeListings,
    required this.totalReviews,
    required this.premiumUsers,
    required this.totalOffers,
    required this.newUsersThisWeek,
    required this.newListingsThisWeek,
    required this.inactiveListings,
  });

  final int totalUsers;
  final int totalListings;
  final int activeListings;
  final int totalReviews;
  final int premiumUsers;
  final int totalOffers;
  final int newUsersThisWeek;
  final int newListingsThisWeek;
  final int inactiveListings;

  factory AdminStatsInfo.fromJson(JsonMap json) {
    return AdminStatsInfo(
      totalUsers: _asInt(json['totalUsers']),
      totalListings: _asInt(json['totalListings']),
      activeListings: _asInt(json['activeListings']),
      totalReviews: _asInt(json['totalReviews']),
      premiumUsers: _asInt(json['premiumUsers']),
      totalOffers: _asInt(json['totalOffers']),
      newUsersThisWeek: _asInt(json['newUsersThisWeek']),
      newListingsThisWeek: _asInt(json['newListingsThisWeek']),
      inactiveListings: _asInt(json['inactiveListings']),
    );
  }
}

class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.category,
    required this.count,
  });

  final String category;
  final int count;

  factory CategoryBreakdownItem.fromJson(JsonMap json) {
    return CategoryBreakdownItem(
      category: (json['_id'] ?? json['category'] ?? '').toString(),
      count: _asInt(json['count']),
    );
  }
}

class AdminStatsResult {
  const AdminStatsResult({
    required this.stats,
    required this.categoryBreakdown,
    required this.recentUsers,
    required this.recentListings,
  });

  final AdminStatsInfo stats;
  final List<CategoryBreakdownItem> categoryBreakdown;
  final List<AppUser> recentUsers;
  final List<Listing> recentListings;
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.read,
    required this.createdAt,
    this.listingId,
  });

  final String id;
  final String type;
  final String title;
  final String message;
  final bool read;
  final String createdAt;
  final String? listingId;

  factory NotificationItem.fromJson(JsonMap json) {
    return NotificationItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      type: (json['type'] ?? 'system').toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      read: json['read'] == true,
      createdAt: (json['createdAt'] ?? '').toString(),
      listingId: json['listingId']?.toString(),
    );
  }
}

class NotificationFeed {
  const NotificationFeed({
    required this.notifications,
    required this.unreadCount,
  });

  final List<NotificationItem> notifications;
  final int unreadCount;
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

int? _asNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

double _asDouble(dynamic value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

double? _asNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

List<String> _asStringList(dynamic value) {
  if (value is List) {
    return value.map((entry) => entry.toString()).toList();
  }
  return const [];
}

List<JsonMap> _asObjectList(dynamic value) {
  if (value is List) {
    return value
        .whereType<Map<String, dynamic>>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList();
  }
  return const <JsonMap>[];
}
