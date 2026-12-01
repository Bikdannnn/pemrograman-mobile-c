import 'package:flutter_test/flutter_test.dart';
import 'package:kuliner_kita/data/services/firebase_hybrid_service.dart';
import 'package:kuliner_kita/ui/view_models/foodview_ui_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FirebaseHybridService.instance.resetForTesting();
  });

  test('OwnerNotificationModel.fromFirestore parses fields and copyWith updates isRead', () {
    final model = OwnerNotificationModel.fromFirestore('notif_1', {
      'restaurantId': 'rest_123',
      'targetType': 'restaurant',
      'menuName': 'Warung Nusantara',
      'userName': 'Budi',
      'comment': 'Enak sekali!',
      'stars': 5,
      'isRead': false,
      'createdAt': '2026-12-01T14:00:00Z',
    });

    expect(model.id, 'notif_1');
    expect(model.restaurantId, 'rest_123');
    expect(model.targetType, 'restaurant');
    expect(model.menuName, 'Warung Nusantara');
    expect(model.userName, 'Budi');
    expect(model.comment, 'Enak sekali!');
    expect(model.stars, 5);
    expect(model.isRead, false);
    expect(model.createdAt, isNotNull);

    final readModel = model.copyWith(isRead: true);
    expect(readModel.isRead, true);
    expect(readModel.comment, 'Enak sekali!');
  });

  test('addRestaurantReview adds unread owner notification and markOwnerNotificationRead clears unread count', () async {
    final state = FoodViewUiState();
    final regResult = await state.registerUser(
      name: 'Budi Tester',
      username: 'buditest',
      email: 'budi.test@foodview.id',
      password: r'12345678',
    );
    expect(regResult.isSuccess, true);

    state.restaurants.add(
      RestaurantModel(
        id: 'rest_abc',
        name: 'Bakso Mantap',
        category: 'Bakso',
        description: 'Bakso sapi asli',
        address: 'Jl. Merdeka No. 1',
        imageAsset: '',
        latitude: -5.147665,
        longitude: 119.432732,
      ),
    );

    final ok = state.addRestaurantReview(
      'rest_abc',
      4,
      'Kuahnya gurih dan dagingnya terasa!',
    );

    expect(ok, true);
    expect(state.ownerNotifications.length, 1);
    final notif = state.ownerNotifications.first;
    expect(notif.restaurantId, 'rest_abc');
    expect(notif.targetType, 'restaurant');
    expect(notif.menuName, 'Bakso Mantap');
    expect(notif.comment, 'Kuahnya gurih dan dagingnya terasa!');
    expect(notif.stars, 4);
    expect(notif.isRead, false);
    expect(state.unreadOwnerNotificationCount, 1);

    await state.markOwnerNotificationRead(notif.id);
    expect(state.unreadOwnerNotificationCount, 0);
    expect(state.ownerNotifications.first.isRead, true);
  });

  test('setOwnerTabIndex updates ownerTabIndex and pushStream carries targetScreen metadata', () async {
    final state = FoodViewUiState();
    expect(state.ownerTabIndex, 1);
    state.setOwnerTabIndex(0);
    expect(state.ownerTabIndex, 0);

    final futureEvent = FirebaseHybridService.instance.pushStream.first;
    FirebaseHybridService.instance.triggerPushNotification(
      title: 'Komentar Baru',
      body: 'Budi (5★): "Mantap!"',
      targetScreen: 'owner_notifications',
      restaurantId: 'rest_abc',
      comment: 'Mantap!',
    );

    final event = await futureEvent;
    expect(event.targetScreen, 'owner_notifications');
    expect(event.restaurantId, 'rest_abc');
    expect(event.comment, 'Mantap!');
  });

  test('reviews persist across app restart via fetchReviewsFromFirestore', () async {
    await FirebaseHybridService.instance.syncReviewToFirestore(
      targetId: 'rest_persist_1',
      restaurantId: 'rest_persist_1',
      targetType: 'restaurant',
      targetName: 'Warung Persistent',
      userName: 'Tester',
      comment: 'Bertahan setelah restart!',
      stars: 5,
    );

    final fetched =
        await FirebaseHybridService.instance.fetchReviewsFromFirestore();
    expect(fetched.length, 1);
    expect(fetched.first['targetId'], 'rest_persist_1');
    expect(fetched.first['comment'], 'Bertahan setelah restart!');
    expect(fetched.first['stars'], 5);
  });
}
