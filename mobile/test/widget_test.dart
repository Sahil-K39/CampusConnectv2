import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campusconnect_mobile/app/app_controller.dart';
import 'package:campusconnect_mobile/app/campusconnect_app.dart';
import 'package:campusconnect_mobile/core/models/app_models.dart';
import 'package:campusconnect_mobile/core/network/api_client.dart';
import 'package:campusconnect_mobile/core/storage/session_storage.dart';
import 'package:campusconnect_mobile/data/campus_repository.dart';

void main() {
  testWidgets('shows CampusConnect mobile shell', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await SessionStorage.create();
    final snapshot = storage.read();
    final apiClient = ApiClient(
      storage: storage,
      accessToken: snapshot.accessToken,
      refreshCookie: snapshot.refreshCookie,
    );
    final controller = await AppController.create(
      storage: storage,
      apiClient: apiClient,
      repository: _FakeCampusRepository(apiClient),
      bootstrap: false,
    );

    await tester.pumpWidget(CampusConnectApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('CampusConnect'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Listings'), findsOneWidget);
  });
}

class _FakeCampusRepository extends CampusRepository {
  _FakeCampusRepository(super.client);

  @override
  Future<ListingPage> fetchListings({
    String? category,
    String? search,
    bool featured = false,
    bool mine = false,
    bool available = false,
    int page = 1,
    int limit = 20,
  }) async {
    return const ListingPage(
      listings: <Listing>[],
      pagination: PaginationInfo(
        total: 0,
        page: 1,
        limit: 20,
        totalPages: 1,
        hasNext: false,
        hasPrev: false,
      ),
    );
  }

  @override
  Future<List<PartnerOffer>> fetchPartnerOffers({String? category}) async {
    return const <PartnerOffer>[];
  }
}
