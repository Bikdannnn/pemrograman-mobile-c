import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuliner_kita/core/auth/authorization_policy.dart';
import 'package:kuliner_kita/core/auth/password_hasher.dart';
import 'package:kuliner_kita/data/services/firebase_hybrid_service.dart';
import 'package:kuliner_kita/ui/screens/user/user_auth_screen.dart';
import 'package:kuliner_kita/ui/view_models/foodview_ui_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FirebaseHybridService.instance.resetForTesting();
  });

  group('PasswordHasher', () {
    test('hashes password deterministically and never equals plain text', () {
      final hash1 = PasswordHasher.hash('12345678');
      final hash2 = PasswordHasher.hash('12345678');

      expect(hash1, isNot('12345678'));
      expect(PasswordHasher.isHashed(hash1), isTrue);
      expect(hash1, equals(hash2));
      expect(PasswordHasher.verify('12345678', hash1), isTrue);
      expect(PasswordHasher.verify('salah123', hash1), isFalse);
    });
  });

  group('FirebaseHybridService Local Auth', () {
    test('logs in demo user & owner and rejects wrong password / cross-role',
        () async {
      final service = FirebaseHybridService.instance;

      // Demo user success
      final userRes = await service.signInWithEmail(
        email: 'jason271@gmail.com',
        password: '12345678',
        expectedRole: 'user',
      );
      expect(userRes.isSuccess, isTrue);
      expect(userRes.profile?.role, 'user');
      expect(userRes.profile?.name, 'Jason');

      // Wrong password rejected
      final wrongPass = await service.signInWithEmail(
        email: 'jason271@gmail.com',
        password: 'wrongpassword',
        expectedRole: 'user',
      );
      expect(wrongPass.isSuccess, isFalse);

      // Unregistered email rejected
      final unknownEmail = await service.signInWithEmail(
        email: 'tidakada@gmail.com',
        password: '12345678',
        expectedRole: 'user',
      );
      expect(unknownEmail.isSuccess, isFalse);

      // Cross-role rejected (user cannot login as owner)
      final crossRole = await service.signInWithEmail(
        email: 'jason271@gmail.com',
        password: '12345678',
        expectedRole: 'owner',
      );
      expect(crossRole.isSuccess, isFalse);

      // Demo owner success with r_buatik restaurantId
      final ownerRes = await service.signInWithEmail(
        email: 'buatikwar@gmail.com',
        password: '12345678',
        expectedRole: 'owner',
      );
      expect(ownerRes.isSuccess, isTrue);
      expect(ownerRes.profile?.role, 'owner');
      expect(ownerRes.profile?.restaurantId, 'r_buatik');
    });

    test('registers user & owner, hashes password, restores session & logs out',
        () async {
      final service = FirebaseHybridService.instance;

      final regUser = await service.registerUserWithEmail(
        name: 'Faiq',
        username: 'faiq1109',
        email: 'faiq@example.com',
        password: 'password123',
      );
      expect(regUser.isSuccess, isTrue);
      expect(regUser.profile?.username, '@faiq1109');

      // Duplicate email rejected
      final dupUser = await service.registerUserWithEmail(
        name: 'Faiq 2',
        username: 'faiq2',
        email: 'faiq@example.com',
        password: 'password123',
      );
      expect(dupUser.isSuccess, isFalse);

      // Password stored as hash in SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final accountsRaw = prefs.getString('foodview_local_accounts_v1');
      expect(accountsRaw, isNotNull);
      final accountsMap = jsonDecode(accountsRaw!) as Map<String, dynamic>;
      final storedUser = accountsMap['faiq@example.com'] as Map<String, dynamic>;
      expect(storedUser['password'], isNot('password123'));
      expect(PasswordHasher.isHashed(storedUser['password'] as String), isTrue);

      // Session restores properly
      final restored = await service.restoreSession();
      expect(restored?.email, 'faiq@example.com');

      // Logout clears active session
      await service.signOut();
      final afterLogout = await service.restoreSession();
      expect(afterLogout, isNull);
    });
  });

  group('AuthorizationPolicy & FoodViewUiState RBAC', () {
    test('guest is denied favorites, reviews, owner dashboard, and menu CRUD',
        () {
      final state = FoodViewUiState();

      expect(state.currentUserRole, UserRole.guest);
      expect(state.hasPermission(AppPermission.viewCatalog), isTrue);
      expect(state.hasPermission(AppPermission.toggleFavorite), isFalse);
      expect(state.hasPermission(AppPermission.writeReview), isFalse);
      expect(state.hasPermission(AppPermission.accessOwnerDashboard), isFalse);
      expect(state.hasPermission(AppPermission.manageMenus), isFalse);

      // Cannot bypass to owner screen via setRole
      expect(state.setRole(AppActiveRole.pemilikRestoran), isFalse);
      expect(state.activeRole, AppActiveRole.user);
      expect(state.lastAuthorizationError, isNotNull);

      // Blocked from favorite, review, and menu CRUD
      final firstRestoId = state.restaurants.first.id;
      final firstMenuId = state.menus.first.id;
      expect(state.toggleRestaurantFavorite(firstRestoId), isFalse);
      expect(state.toggleMenuFavorite(firstMenuId), isFalse);
      expect(state.addRestaurantReview(firstRestoId, 5, 'Enak!'), isFalse);
      expect(state.addMenuReview(firstMenuId, 5, 'Mantap!'), isFalse);
      expect(
        state.addOwnerMenu(
          name: 'Menu Ilegal',
          price: '10000',
          description: 'Tidak boleh lolos',
        ),
        isFalse,
      );
      expect(state.deleteOwnerMenu(firstMenuId), isFalse);
    });

    test('authenticated user can favorite & review, but denied owner actions',
        () async {
      final state = FoodViewUiState();
      final loginRes = await state.loginUser(
        email: 'jason271@gmail.com',
        password: '12345678',
      );
      expect(loginRes.isSuccess, isTrue);
      expect(state.currentUserRole, UserRole.user);
      expect(state.isUserLoggedIn, isTrue);
      expect(state.isOwnerLoggedIn, isFalse);

      final firstRestoId = state.restaurants.first.id;
      final firstMenuId = state.menus.first.id;
      expect(state.toggleRestaurantFavorite(firstRestoId), isTrue);
      expect(state.toggleMenuFavorite(firstMenuId), isTrue);
      expect(state.addRestaurantReview(firstRestoId, 5, 'Mantap!'), isTrue);

      // Denied owner dashboard & menu management
      expect(state.setRole(AppActiveRole.pemilikRestoran), isFalse);
      expect(
        state.addOwnerMenu(
          name: 'Menu User',
          price: '15000',
          description: 'User tidak boleh tambah menu',
        ),
        isFalse,
      );
    });

    test(
        'owner role resets user session, manages only own restaurantId, and logout revokes access',
        () async {
      final state = FoodViewUiState();

      // Login as User first
      await state.loginUser(
        email: 'jason271@gmail.com',
        password: '12345678',
      );
      expect(state.isUserLoggedIn, isTrue);

      // Now login as demo Owner (r_buatik) -> dual-login must NOT happen
      final ownerRes = await state.loginOwner(
        email: 'buatikwar@gmail.com',
        password: '12345678',
      );
      expect(ownerRes.isSuccess, isTrue);
      expect(state.currentUserRole, UserRole.owner);
      expect(state.isOwnerLoggedIn, isTrue);
      expect(state.isUserLoggedIn, isFalse);
      expect(state.activeOwnerRestaurantId, 'r_buatik');

      // Owner cannot write customer review or favorite
      expect(
        state.addRestaurantReview(state.restaurants.first.id, 5, 'Test'),
        isFalse,
      );
      expect(state.toggleMenuFavorite(state.menus.first.id), isFalse);

      // Owner can add/update/delete menu for r_buatik
      final added = state.addOwnerMenu(
        name: 'Ayam Bakar Bu Atik',
        price: '28000',
        description: 'Ayam bakar bumbu khas',
      );
      expect(added, isTrue);
      final createdMenu =
          state.menus.firstWhere((m) => m.name == 'Ayam Bakar Bu Atik');
      expect(createdMenu.restaurantId, 'r_buatik');
      expect(
        state.updateOwnerMenu(
          id: createdMenu.id,
          name: 'Ayam Bakar Spesial',
          price: '30000',
          description: 'Update deskripsi',
        ),
        isTrue,
      );

      // Register a second owner and verify isolation (cannot edit/delete r_buatik menu)
      final regOwner2 = await state.registerOwner(
        fullName: 'Budi',
        email: 'budi.owner@example.com',
        phone: '081234567890',
        password: 'password123',
        restaurantName: 'Warung Budi',
        restaurantAddress: 'Jl. Pettarani',
        legalFileName: 'izin-budi.jpg',
      );
      expect(regOwner2.isSuccess, isTrue);
      expect(state.activeOwnerRestaurantId, isNot('r_buatik'));
      expect(state.canManageMenu('r_buatik'), isFalse);
      expect(state.deleteOwnerMenu(createdMenu.id), isFalse);
      expect(
        state.updateOwnerMenu(
          id: createdMenu.id,
          name: 'Hack',
          price: '1000',
          description: 'Tidak boleh',
        ),
        isFalse,
      );

      // Logout revokes owner privileges back to guest
      await state.logoutOwner();
      expect(state.currentUserRole, UserRole.guest);
      expect(state.hasPermission(AppPermission.accessOwnerDashboard), isFalse);
      expect(state.hasPermission(AppPermission.manageMenus), isFalse);
    });
  });

  group('Auth Form UI', () {
    testWidgets(
        'toggling UserAuthScreen from Login to Register does not obscure Nama Pengguna',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => FoodViewUiState(),
          child: const MaterialApp(
            home: UserAuthScreen(),
          ),
        ),
      );

      // Tap secondary button "Buat Akun" to switch from Login to Register
      final registerToggle = find.widgetWithText(ElevatedButton, 'Buat Akun');
      await tester.ensureVisible(registerToggle);
      await tester.tap(registerToggle);
      await tester.pumpAndSettle();

      TextField findFieldByKey(String key) {
        return tester.widget<TextField>(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(TextField),
          ),
        );
      }

      expect(findFieldByKey('user_name').obscureText, isFalse);
      expect(findFieldByKey('user_username').obscureText, isFalse);
      expect(findFieldByKey('user_email').obscureText, isFalse);
      expect(findFieldByKey('user_password').obscureText, isTrue);
    });

    test('saveRememberedEmail persists email per role across signOut and clears when disabled',
        () async {
      final service = FirebaseHybridService.instance;

      await service.saveRememberedEmail(
        role: 'user',
        email: 'JASON271@gmail.com',
        remember: true,
      );
      await service.saveRememberedEmail(
        role: 'owner',
        email: 'buatikwar@gmail.com',
        remember: true,
      );

      expect(await service.getRememberedEmail(role: 'user'), 'jason271@gmail.com');
      expect(await service.getRememberedEmail(role: 'owner'), 'buatikwar@gmail.com');

      // Logout must NOT clear remembered emails
      await service.signOut();
      expect(await service.getRememberedEmail(role: 'user'), 'jason271@gmail.com');
      expect(await service.getRememberedEmail(role: 'owner'), 'buatikwar@gmail.com');

      // Disabling remember clears only that role's email
      await service.saveRememberedEmail(
        role: 'user',
        email: 'jason271@gmail.com',
        remember: false,
      );
      expect(await service.getRememberedEmail(role: 'user'), isNull);
      expect(await service.getRememberedEmail(role: 'owner'), 'buatikwar@gmail.com');
    });

    testWidgets(
        'Remember Me pre-fills email only (password stays empty) after logout and clears when unchecked',
        (WidgetTester tester) async {
      final state = FoodViewUiState();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const MaterialApp(
            home: UserAuthScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      TextField fieldByKey(String key) {
        return tester.widget<TextField>(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(TextField),
          ),
        );
      }

      Checkbox rememberCheckbox() {
        return tester.widget<Checkbox>(
          find.descendant(
            of: find.byKey(const ValueKey('user_remember_me')),
            matching: find.byType(Checkbox),
          ),
        );
      }

      // Fill email & password, check "Ingat saya", then login
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('user_email')),
          matching: find.byType(TextField),
        ),
        'jason271@gmail.com',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('user_password')),
          matching: find.byType(TextField),
        ),
        '12345678',
      );
      final rememberTile = find.byKey(const ValueKey('user_remember_me'));
      await tester.ensureVisible(rememberTile);
      await tester.tap(rememberTile);
      await tester.pumpAndSettle();
      expect(rememberCheckbox().value, isTrue);

      final loginBtn = find.widgetWithText(ElevatedButton, 'Masuk');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      expect(state.isUserLoggedIn, isTrue);

      // Logout and mount a fresh UserAuthScreen
      await tester.runAsync(() => state.logoutUser());
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const MaterialApp(
            home: UserAuthScreen(key: ValueKey('reopened_user_auth')),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();

      // Email is pre-filled and checkbox checked, while password remains empty
      expect(fieldByKey('user_email').controller?.text, 'jason271@gmail.com');
      expect(fieldByKey('user_password').controller?.text, isEmpty);
      expect(rememberCheckbox().value, isTrue);

      // Uncheck Remember Me, type password manually, and login -> clears saved email
      final rememberTile2 = find.byKey(const ValueKey('user_remember_me'));
      await tester.ensureVisible(rememberTile2);
      await tester.tap(rememberTile2);
      await tester.pumpAndSettle();
      expect(rememberCheckbox().value, isFalse);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('user_password')),
          matching: find.byType(TextField),
        ),
        '12345678',
      );
      final loginBtn2 = find.widgetWithText(ElevatedButton, 'Masuk');
      await tester.ensureVisible(loginBtn2);
      await tester.tap(loginBtn2);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();

      final savedAfterUncheck = await tester.runAsync(
        () => state.getRememberedEmail(role: 'user'),
      );
      expect(savedAfterUncheck, isNull);
    });
  });
}
