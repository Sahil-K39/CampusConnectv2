import '../core/models/app_models.dart';
import '../core/network/api_client.dart';

class AuthResult {
  const AuthResult({required this.user});

  final AppUser user;
}

class ChatTurn {
  const ChatTurn({
    required this.role,
    required this.content,
  });

  final String role;
  final String content;

  JsonMap toJson() => {
        'role': role,
        'content': content,
      };
}

class CampusRepository {
  const CampusRepository(this._client);

  final ApiClient _client;

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final data = await _client.post(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    ) as JsonMap;
    return AuthResult(user: AppUser.fromJson(data['user'] as JsonMap));
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await _client.post(
      '/auth/register',
      body: {'name': name.trim(), 'email': email.trim(), 'password': password},
    ) as JsonMap;
    return AuthResult(user: AppUser.fromJson(data['user'] as JsonMap));
  }

  Future<AuthResult> loginWithGoogle(String accessToken) async {
    final data = await _client.post(
      '/auth/google',
      body: {'accessToken': accessToken},
    ) as JsonMap;
    return AuthResult(user: AppUser.fromJson(data['user'] as JsonMap));
  }

  Future<void> logout() async {
    await _client.post('/auth/logout', auth: false);
  }

  Future<AppUser> me() async {
    final data = await _client.get('/auth/me', auth: true) as JsonMap;
    return AppUser.fromJson(data['user'] as JsonMap);
  }

  Future<AppUser> setOwnerRole() async {
    final data = await _client.post('/auth/set-owner-role', auth: true) as JsonMap;
    return AppUser.fromJson(data['user'] as JsonMap);
  }

  Future<void> registerDeviceToken({
    required String token,
    String platform = 'android',
  }) async {
    await _client.post(
      '/auth/device-tokens',
      auth: true,
      body: {
        'token': token.trim(),
        'platform': platform,
      },
    );
  }

  Future<void> unregisterDeviceToken(String token) async {
    await _client.delete(
      '/auth/device-tokens',
      auth: true,
      body: {'token': token.trim()},
    );
  }

  Future<ListingPage> fetchListings({
    String? category,
    String? search,
    bool featured = false,
    bool mine = false,
    bool available = false,
    int page = 1,
    int limit = 20,
  }) async {
    final data = await _client.get(
      '/listings',
      auth: mine,
      query: {
        'category': category,
        'search': search,
        if (featured) 'featured': 'true',
        if (mine) 'mine': 'true',
        if (available) 'available': 'true',
        'page': '$page',
        'limit': '$limit',
      },
    ) as JsonMap;

    return ListingPage(
      listings: (data['listings'] as List<dynamic>? ?? const [])
          .map((entry) => Listing.fromJson(entry as JsonMap))
          .toList(),
      pagination: PaginationInfo.fromJson(
        data['pagination'] as JsonMap? ?? <String, dynamic>{},
      ),
    );
  }

  Future<ListingPage> smartSearch(String query) async {
    final data = await _client.post(
      '/ai/smart-search',
      body: {'query': query.trim()},
    ) as JsonMap;

    return ListingPage(
      listings: (data['listings'] as List<dynamic>? ?? const [])
          .map((entry) => Listing.fromJson(entry as JsonMap))
          .toList(),
      pagination: PaginationInfo(
        total: _asResultsCount(data),
        page: 1,
        limit: (data['listings'] as List<dynamic>? ?? const []).length,
        totalPages: 1,
        hasNext: false,
        hasPrev: false,
      ),
    );
  }

  Future<Listing> fetchListingById(String id) async {
    final data = await _client.get('/listings/$id') as JsonMap;
    return Listing.fromJson(data['listing'] as JsonMap);
  }

  Future<Listing> createListing(JsonMap body) async {
    final data = await _client.post('/listings', auth: true, body: body) as JsonMap;
    return Listing.fromJson(data['listing'] as JsonMap);
  }

  Future<Listing> updateListing(String id, JsonMap body) async {
    final data = await _client.put('/listings/$id', auth: true, body: body) as JsonMap;
    return Listing.fromJson(data['listing'] as JsonMap);
  }

  Future<void> deleteListing(String id) async {
    await _client.delete('/listings/$id', auth: true);
  }

  Future<Listing> subscribeListing(String id, String plan) async {
    final data = await _client.post(
      '/listings/$id/subscribe',
      auth: true,
      body: {'plan': plan},
    ) as JsonMap;
    return Listing.fromJson(data['listing'] as JsonMap);
  }

  Future<void> recordContactClick(String id) async {
    await _client.post('/listings/$id/contact-click');
  }

  Future<ListingAnalytics> fetchListingAnalytics(String id) async {
    final data = await _client.get('/listings/$id/analytics', auth: true) as JsonMap;
    return ListingAnalytics.fromJson(data);
  }

  Future<List<Review>> fetchReviews(String listingId) async {
    final data = await _client.get('/reviews', query: {'listingId': listingId}) as JsonMap;
    return (data['reviews'] as List<dynamic>? ?? const [])
        .map((entry) => Review.fromJson(entry as JsonMap))
        .toList();
  }

  Future<String?> fetchReviewSummary(String listingId) async {
    final data = await _client.post(
      '/ai/review-summary',
      body: {'listingId': listingId},
    ) as JsonMap;
    return data['summary']?.toString();
  }

  Future<Review> createReview({
    required String listingId,
    required int rating,
    required String comment,
  }) async {
    final data = await _client.post(
      '/reviews',
      auth: true,
      body: {
        'listingId': listingId,
        'rating': rating,
        'comment': comment.trim(),
      },
    ) as JsonMap;
    return Review.fromJson(data['review'] as JsonMap);
  }

  Future<List<Listing>> fetchSavedListings() async {
    final data = await _client.get('/saved', auth: true) as JsonMap;
    return (data['listings'] as List<dynamic>? ?? const [])
        .map((entry) => Listing.fromJson(entry as JsonMap))
        .toList();
  }

  Future<bool> toggleSaved(String listingId) async {
    final data = await _client.post('/saved/$listingId', auth: true) as JsonMap;
    return data['saved'] == true;
  }

  Future<List<PartnerOffer>> fetchPartnerOffers({String? category}) async {
    final data = await _client.get('/partners', query: {'category': category}) as JsonMap;
    return (data['offers'] as List<dynamic>? ?? const [])
        .map((entry) => PartnerOffer.fromJson(entry as JsonMap))
        .toList();
  }

  Future<String> sendCampusBotMessage({
    required String message,
    List<ChatTurn> history = const [],
  }) async {
    final data = await _client.post(
      '/ai/chat',
      body: {
        'message': message.trim(),
        'history': history.map((turn) => turn.toJson()).toList(),
      },
    ) as JsonMap;
    return (data['reply'] ?? '').toString();
  }

  Future<String> generateDescription(JsonMap fields) async {
    final data = await _client.post(
      '/ai/generate-description',
      auth: true,
      body: fields,
    ) as JsonMap;
    return (data['description'] ?? '').toString();
  }

  Future<PriceFairnessInfo> fetchPriceFairness(String listingId) async {
    final data = await _client.post(
      '/ai/price-fairness',
      body: {'listingId': listingId},
    ) as JsonMap;
    return PriceFairnessInfo.fromJson(data);
  }

  Future<List<PriceAlert>> fetchPriceAlerts() async {
    final data = await _client.get('/alerts', auth: true) as JsonMap;
    return (data['alerts'] as List<dynamic>? ?? const [])
        .map((entry) => PriceAlert.fromJson(entry as JsonMap))
        .toList();
  }

  Future<PriceAlert> createPriceAlert({
    required String category,
    required int maxPrice,
    String? location,
  }) async {
    final data = await _client.post(
      '/alerts',
      auth: true,
      body: {
        'category': category,
        'maxPrice': maxPrice,
        'location': location?.trim(),
      },
    ) as JsonMap;
    return PriceAlert.fromJson(data['alert'] as JsonMap);
  }

  Future<void> deletePriceAlert(String id) async {
    await _client.delete('/alerts/$id', auth: true);
  }

  Future<List<AlertMatch>> checkPriceAlerts() async {
    final data = await _client.get('/alerts/check', auth: true) as JsonMap;
    return (data['matches'] as List<dynamic>? ?? const [])
        .map((entry) {
          final map = entry as JsonMap;
          return AlertMatch(
            alert: PriceAlert.fromJson(map['alert'] as JsonMap),
            listings: (map['listings'] as List<dynamic>? ?? const [])
                .map((listing) => Listing.fromJson(listing as JsonMap))
                .toList(),
          );
        })
        .toList();
  }

  Future<SubscriptionInfo> fetchMySubscription() async {
    final data = await _client.get('/subscription/me', auth: true) as JsonMap;
    return SubscriptionInfo.fromJson(data['subscription'] as JsonMap);
  }

  Future<CouponValidationResult> validateCoupon({
    required String couponCode,
    required String subscriptionType,
  }) async {
    final data = await _client.post(
      '/subscription/validate-coupon',
      auth: true,
      body: {
        'couponCode': couponCode.trim(),
        'subscriptionType': subscriptionType,
      },
    ) as JsonMap;
    return CouponValidationResult.fromJson(data);
  }

  Future<SubscriptionInfo> applyCouponFree({
    required String couponCode,
    required String subscriptionType,
  }) async {
    final data = await _client.post(
      '/subscription/apply-coupon',
      auth: true,
      body: {
        'couponCode': couponCode.trim(),
        'subscriptionType': subscriptionType,
      },
    ) as JsonMap;
    return SubscriptionInfo.fromJson(data['subscription'] as JsonMap);
  }

  Future<SubscriptionOrder> createSubscriptionOrder({
    required String subscriptionType,
    String? couponCode,
  }) async {
    final data = await _client.post(
      '/subscription/create-order',
      auth: true,
      body: {
        'subscriptionType': subscriptionType,
        'couponCode': couponCode?.trim(),
      },
    ) as JsonMap;
    return SubscriptionOrder.fromJson(data);
  }

  Future<SubscriptionInfo> verifySubscriptionOrder({
    required String orderId,
    String? couponCode,
  }) async {
    final data = await _client.post(
      '/subscription/verify-order',
      auth: true,
      body: {
        'orderId': orderId,
        'couponCode': couponCode?.trim(),
      },
    ) as JsonMap;
    return SubscriptionInfo.fromJson(data['subscription'] as JsonMap);
  }

  Future<SubscriptionInfo> upgradeSubscription(
    String subscriptionType, {
    String? couponCode,
  }) async {
    final data = await _client.post(
      '/subscription/upgrade',
      auth: true,
      body: {
        'subscriptionType': subscriptionType,
        'couponCode': couponCode?.trim(),
      },
    ) as JsonMap;
    return SubscriptionInfo.fromJson(data['subscription'] as JsonMap);
  }

  Future<void> cancelSubscription() async {
    await _client.post('/subscription/cancel', auth: true);
  }

  Future<BookingSlotsResponse> fetchBookingSlots(String listingId) async {
    final data = await _client.get('/bookings/slots/$listingId') as JsonMap;
    return BookingSlotsResponse.fromJson(data);
  }

  Future<BookingInfo> createBooking({
    required String listingId,
    required String date,
    required String time,
    required String userPhone,
    String? slotLabel,
    String? userEmail,
    String? message,
  }) async {
    final data = await _client.post(
      '/bookings',
      auth: true,
      body: {
        'listingId': listingId,
        'date': date,
        'time': time,
        'slotLabel': slotLabel,
        'userPhone': userPhone.trim(),
        'userEmail': userEmail?.trim(),
        'message': message?.trim(),
      },
    ) as JsonMap;
    return BookingInfo.fromJson(data['booking'] as JsonMap);
  }

  Future<List<BookingInfo>> fetchMyBookings() async {
    final data = await _client.get('/bookings/my', auth: true) as JsonMap;
    return (data['bookings'] as List<dynamic>? ?? const [])
        .map((entry) => BookingInfo.fromJson(entry as JsonMap))
        .toList();
  }

  Future<List<BookingInfo>> fetchOwnerBookings({String? status}) async {
    final data = await _client.get(
      '/bookings/mine',
      auth: true,
      query: {'status': status},
    ) as JsonMap;
    return (data['bookings'] as List<dynamic>? ?? const [])
        .map((entry) => BookingInfo.fromJson(entry as JsonMap))
        .toList();
  }

  Future<BookingInfo> updateBookingStatus({
    required String bookingId,
    required String status,
  }) async {
    final data = await _client.put(
      '/bookings/$bookingId/status',
      auth: true,
      body: {'status': status},
    ) as JsonMap;
    return BookingInfo.fromJson(data['booking'] as JsonMap);
  }

  Future<void> cancelBooking(String bookingId) async {
    await _client.delete('/bookings/$bookingId', auth: true);
  }

  Future<RelocationChecklistResult> generateRelocationChecklist({
    String? city,
    String? college,
    String? moveDate,
    String? category,
  }) async {
    final data = await _client.post(
      '/ai/relocation-checklist',
      body: {
        'city': city?.trim(),
        'college': college?.trim(),
        'moveDate': moveDate?.trim(),
        'category': category,
      },
    ) as JsonMap;

    return RelocationChecklistResult(
      city: (data['city'] ?? '').toString(),
      items: (data['checklist'] as List<dynamic>? ?? const [])
          .map((entry) => ChecklistItem.fromJson(entry as JsonMap))
          .toList(),
    );
  }

  Future<JsonMap> fetchRoommatePrefs() async {
    final data = await _client.get('/roommates/prefs', auth: true) as JsonMap;
    return data['roommatePrefs'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(data['roommatePrefs'] as JsonMap)
        : <String, dynamic>{};
  }

  Future<JsonMap> updateRoommatePrefs(JsonMap prefs) async {
    final data = await _client.put('/roommates/prefs', auth: true, body: prefs) as JsonMap;
    return data['roommatePrefs'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(data['roommatePrefs'] as JsonMap)
        : <String, dynamic>{};
  }

  Future<(List<RoommateMatch>, JsonMap)> fetchRoommateMatches() async {
    final data = await _client.get('/roommates/matches', auth: true) as JsonMap;
    final prefs = data['myPrefs'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(data['myPrefs'] as JsonMap)
        : <String, dynamic>{};
    final matches = (data['matches'] as List<dynamic>? ?? const [])
        .map((entry) => RoommateMatch.fromJson(entry as JsonMap))
        .toList();
    return (matches, prefs);
  }

  Future<String> fetchRoommateCompatibility({
    required JsonMap myPrefs,
    required JsonMap candidatePrefs,
    required String candidateName,
    required int score,
  }) async {
    final data = await _client.post(
      '/ai/roommate-compatibility',
      auth: true,
      body: {
        'myPrefs': myPrefs,
        'candidatePrefs': candidatePrefs,
        'candidateName': candidateName,
        'score': score,
      },
    ) as JsonMap;
    return (data['insight'] ?? '').toString();
  }

  Future<AdminStatsResult> fetchAdminStats() async {
    final data = await _client.get('/admin/stats', auth: true) as JsonMap;
    return AdminStatsResult(
      stats: AdminStatsInfo.fromJson(data['stats'] as JsonMap),
      categoryBreakdown: (data['categoryBreakdown'] as List<dynamic>? ?? const [])
          .map((entry) => CategoryBreakdownItem.fromJson(entry as JsonMap))
          .toList(),
      recentUsers: (data['recentUsers'] as List<dynamic>? ?? const [])
          .map((entry) => AppUser.fromJson(entry as JsonMap))
          .toList(),
      recentListings: (data['recentListings'] as List<dynamic>? ?? const [])
          .map((entry) => Listing.fromJson(entry as JsonMap))
          .toList(),
    );
  }

  Future<(List<AppUser>, PaginationInfo)> fetchAdminUsers({
    int page = 1,
    int limit = 20,
    String? role,
    String? search,
  }) async {
    final data = await _client.get(
      '/admin/users',
      auth: true,
      query: {
        'page': '$page',
        'limit': '$limit',
        'role': role,
        'search': search,
      },
    ) as JsonMap;
    final users = (data['users'] as List<dynamic>? ?? const [])
        .map((entry) => AppUser.fromJson(entry as JsonMap))
        .toList();
    final pagination = PaginationInfo.fromJson(
      data['pagination'] as JsonMap? ?? <String, dynamic>{},
    );
    return (users, pagination);
  }

  Future<AppUser> updateAdminUserRole({
    required String userId,
    required String role,
  }) async {
    final data = await _client.patch(
      '/admin/users/$userId/role',
      auth: true,
      body: {'role': role},
    ) as JsonMap;
    return AppUser.fromJson(data['user'] as JsonMap);
  }

  Future<void> deleteAdminUser(String userId) async {
    await _client.delete('/admin/users/$userId', auth: true);
  }

  Future<(List<Listing>, PaginationInfo)> fetchAdminListings({
    int page = 1,
    int limit = 20,
    String? category,
    bool? verified,
    bool? isActive,
    String? search,
  }) async {
    final data = await _client.get(
      '/admin/listings',
      auth: true,
      query: {
        'page': '$page',
        'limit': '$limit',
        'category': category,
        'verified': verified == null ? null : '$verified',
        'isActive': isActive == null ? null : '$isActive',
        'search': search,
      },
    ) as JsonMap;
    final listings = (data['listings'] as List<dynamic>? ?? const [])
        .map((entry) => Listing.fromJson(entry as JsonMap))
        .toList();
    final pagination = PaginationInfo.fromJson(
      data['pagination'] as JsonMap? ?? <String, dynamic>{},
    );
    return (listings, pagination);
  }

  Future<Listing> verifyAdminListing({
    required String listingId,
    required bool verified,
  }) async {
    final data = await _client.patch(
      '/admin/listings/$listingId/verify',
      auth: true,
      body: {'verified': verified},
    ) as JsonMap;
    return Listing.fromJson(data['listing'] as JsonMap);
  }

  Future<Listing> toggleAdminListing(String listingId) async {
    final data = await _client.patch(
      '/admin/listings/$listingId/toggle',
      auth: true,
    ) as JsonMap;
    return Listing.fromJson(data['listing'] as JsonMap);
  }

  Future<void> deleteAdminListing(String listingId) async {
    await _client.delete('/admin/listings/$listingId', auth: true);
  }

  Future<List<PartnerOffer>> fetchAdminPartnerOffers() async {
    final data = await _client.get('/admin/partner-offers', auth: true) as JsonMap;
    return (data['offers'] as List<dynamic>? ?? const [])
        .map((entry) => PartnerOffer.fromJson(entry as JsonMap))
        .toList();
  }

  Future<PartnerOffer> createAdminPartnerOffer(JsonMap body) async {
    final data = await _client.post(
      '/admin/partner-offers',
      auth: true,
      body: body,
    ) as JsonMap;
    return PartnerOffer.fromJson(data['offer'] as JsonMap);
  }

  Future<void> deleteAdminPartnerOffer(String offerId) async {
    await _client.delete('/admin/partner-offers/$offerId', auth: true);
  }

  Future<String> broadcastAdminNotification({
    required String title,
    required String message,
    String? targetRole,
  }) async {
    final data = await _client.post(
      '/admin/broadcast',
      auth: true,
      body: {
        'title': title.trim(),
        'message': message.trim(),
        'targetRole': targetRole,
      },
    ) as JsonMap;
    return (data['message'] ?? '').toString();
  }

  Future<NotificationFeed> fetchNotifications({bool unreadOnly = false}) async {
    final data = await _client.get(
      '/notifications',
      auth: true,
      query: {'unreadOnly': unreadOnly ? 'true' : null},
    ) as JsonMap;
    return NotificationFeed(
      notifications: (data['notifications'] as List<dynamic>? ?? const [])
          .map((entry) => NotificationItem.fromJson(entry as JsonMap))
          .toList(),
      unreadCount: (data['unreadCount'] ?? 0) is int
          ? data['unreadCount'] as int
          : int.tryParse('${data['unreadCount']}') ?? 0,
    );
  }

  Future<void> markNotificationRead(String id) async {
    await _client.patch('/notifications/$id/read', auth: true);
  }

  Future<void> markAllNotificationsRead() async {
    await _client.patch('/notifications/read-all', auth: true);
  }

  Future<void> deleteNotification(String id) async {
    await _client.delete('/notifications/$id', auth: true);
  }

  Future<List<String>> uploadImages(List<String> filePaths) async {
    final data = await _client.postMultipart(
      '/upload/images',
      auth: true,
      filePaths: filePaths,
      fieldName: 'images',
    ) as JsonMap;
    return (data['urls'] as List<dynamic>? ?? const <dynamic>[])
        .map((entry) => entry.toString())
        .toList();
  }
}

int _asResultsCount(JsonMap data) {
  final explicit = data['total'];
  if (explicit is int) return explicit;
  if (explicit is num) return explicit.toInt();
  return (data['listings'] as List<dynamic>? ?? const []).length;
}
