import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kuliner_kita/core/network/osm_restaurant_client.dart';
import 'package:kuliner_kita/data/services/firebase_hybrid_service.dart';
import 'package:kuliner_kita/ui/view_models/foodview_ui_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FirebaseHybridService.instance.resetForTesting();
  });

  test('OsmRestaurantClient sorts restaurants by actual Haversine distance from coordinates', () async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'elements': [
            {
              'type': 'node',
              'id': 1,
              'lat': -5.1800,
              'lon': 119.4500,
              'tags': {'name': 'Restoran Jauh', 'amenity': 'restaurant'},
            },
            {
              'type': 'node',
              'id': 2,
              'lat': -5.1478,
              'lon': 119.4328,
              'tags': {'name': 'Warung Terdekat', 'amenity': 'restaurant'},
            },
            {
              'type': 'node',
              'id': 3,
              'lat': -5.1550,
              'lon': 119.4350,
              'tags': {'name': 'Kafe Sedang', 'amenity': 'cafe'},
            },
          ],
        }),
        200,
      );
    });

    final client = OsmRestaurantClient(client: mockClient);
    final results = await client.searchNearby(
      latitude: -5.1477,
      longitude: 119.4327,
      limit: 10,
    );

    expect(results.length, 3);
    expect(results[0].name, 'Warung Terdekat');
    expect(results[1].name, 'Kafe Sedang');
    expect(results[2].name, 'Restoran Jauh');
  });

  test('OsmRestaurantClient falls back to Nominatim bounded viewbox when Overpass mirrors fail', () async {
    final mockClient = MockClient((request) async {
      if (request.url.host.contains('nominatim')) {
        return http.Response(
          jsonEncode([
            {
              'place_id': 99,
              'lat': '-5.1480',
              'lon': '119.4330',
              'name': 'Bakso Nominatim',
              'display_name': 'Bakso Nominatim, Makassar',
              'type': 'restaurant',
            },
          ]),
          200,
        );
      }
      return http.Response('rate limited', 429);
    });

    final client = OsmRestaurantClient(client: mockClient);
    final results = await client.searchNearby(
      latitude: -5.1477,
      longitude: 119.4327,
    );

    expect(results.length, 1);
    expect(results.first.name, 'Bakso Nominatim');
  });

  test('closestFeedRestaurants sorts by coordinate distance and caps feed at 15', () async {
    final state = FoodViewUiState();
    await state.setManualLocation(-5.1477, 119.4327, 'Makassar');

    state.restaurants.clear();
    for (var i = 0; i < 20; i++) {
      state.restaurants.add(
        RestaurantModel(
          id: 'r_$i',
          name: 'Resto $i',
          category: 'Restoran',
          description: '',
          address: 'Alamat $i',
          imageAsset: '',
          latitude: -5.1477 + (20 - i) * 0.002,
          longitude: 119.4327,
        ),
      );
    }

    // Trigger sorting via setManualLocation or distance calculation
    await state.setManualLocation(-5.1477, 119.4327, 'Makassar');
    final feed = state.closestFeedRestaurants;

    expect(feed.length, 15);
    expect(feed.first.id, 'r_19'); // closest coordinate
    expect(
      feed.first.distanceFromUser! <= feed.last.distanceFromUser!,
      true,
    );
  });
}
