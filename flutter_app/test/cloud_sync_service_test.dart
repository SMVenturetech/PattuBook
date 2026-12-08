import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pattubook/l10n/app_strings.dart';
import 'package:pattubook/models/ledger_models.dart';
import 'package:pattubook/services/cloud_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CloudSyncService, OTP Signup & 4-Digit PIN Auth', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('normalizes worker API URL cleanly', () {
      final service = CloudSyncService(
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      expect(service.normalizeApiUrl(''), kDefaultCloudApiUrl);
      expect(
        service.normalizeApiUrl('pattubook-api.example.workers.dev/'),
        'https://pattubook-api.example.workers.dev',
      );
    });

    test('register sends merchant, shop, phone, upi, email, password, pin, otp',
        () async {
      final mockClient = MockClient((req) async {
        expect(req.url.path, '/api/auth/register');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['name'], 'Sanoj M');
        expect(body['shopName'], 'SM Super Market');
        expect(body['phone'], '9845001122');
        expect(body['upiId'], 'smsuper@okaxis');
        expect(body['pin'], '4829');
        expect(body['otp'], '123456');

        return http.Response(
          jsonEncode({
            'token': 'jwt_new',
            'user': {
              'id': 'u1',
              'name': 'Sanoj M',
              'shopName': 'SM Super Market',
              'phone': '9845001122',
              'upiId': 'smsuper@okaxis',
              'hasPin': true,
              'email': 'sanoj@smventure.in',
              'plan': 'free',
              'planExpiresAt': null,
              'createdAt': '2026-12-04T00:00:00Z',
            },
            'shop': {
              'shopName': 'SM Super Market',
              'phone': '9845001122',
              'upiId': 'smsuper@okaxis',
            },
          }),
          201,
        );
      });

      final service = CloudSyncService(client: mockClient);
      final res = await service.register(
        apiUrl: 'https://pattubook-api.example.workers.dev',
        name: 'Sanoj M',
        shopName: 'SM Super Market',
        phone: '9845001122',
        upiId: 'smsuper@okaxis',
        email: 'sanoj@smventure.in',
        password: 'password123',
        pin: '4829',
        otp: '123456',
      );

      expect(res.token, 'jwt_new');
      expect(res.user.hasPin, isTrue);
      expect(res.shop.shopName, 'SM Super Market');
      expect(res.shop.upiId, 'smsuper@okaxis');
    });

    test('login supports both email+password and email+4-digit PIN', () async {
      final mockClient = MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['email'], 'owner@store.in');
        if (body.containsKey('pin')) {
          expect(body['pin'], '7391');
        } else {
          expect(body['password'], 'password123');
        }
        return http.Response(
          jsonEncode({
            'token': 'jwt_abc',
            'user': {
              'id': 'u1',
              'name': 'Store Owner',
              'shopName': 'City Traders',
              'phone': '9845000001',
              'upiId': 'city@okaxis',
              'hasPin': true,
              'email': 'owner@store.in',
              'plan': 'free',
              'planExpiresAt': null,
              'createdAt': '2026-12-01T00:00:00Z',
            },
            'shop': {
              'shopName': 'City Traders',
              'phone': '9845000001',
              'upiId': 'city@okaxis',
            },
          }),
          200,
        );
      });

      final service = CloudSyncService(client: mockClient);
      final passAuth = await service.login(
        apiUrl: 'https://pattubook-api.example.workers.dev',
        email: 'owner@store.in',
        password: 'password123',
      );
      expect(passAuth.token, 'jwt_abc');
      expect(passAuth.shop?.shopName, 'City Traders');

      final pinAuth = await service.login(
        apiUrl: 'https://pattubook-api.example.workers.dev',
        email: 'owner@store.in',
        pin: '7391',
      );
      expect(pinAuth.user.hasPin, isTrue);
    });

    test('buildPushPayload includes billPhotoBase64 for cloud storage', () {
      final service = CloudSyncService(
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      final payload = service.buildPushPayload(
        shop: const ShopProfile(
          shopName: 'City Traders',
          phone: '9845000001',
          upiId: 'city@okaxis',
        ),
        customers: [
          Customer(
            id: 'c1',
            partyType: PartyType.vendor,
            name: 'Metro Wholesale',
            phone: '9844001122',
            note: 'Wholesale',
            dueType: DueScheduleType.monthlyDay,
            dueDay: 5,
            createdAt: DateTime(2026, 12, 1),
          ),
        ],
        entries: [
          LedgerEntry(
            id: 'e1',
            customerId: 'c1',
            type: LedgerEntryType.credit,
            amountPaise: 20000,
            itemDetails: 'Rice 100 + Oil 100',
            qtyNote: '',
            paymentMode: '',
            billPhotoBase64: 'CLOUD_BASE64_PHOTO_DATA',
            createdAt: DateTime(2026, 12, 2),
          ),
        ],
      );

      final encoded = jsonEncode(payload);
      expect(encoded.contains('CLOUD_BASE64_PHOTO_DATA'), isTrue);
      expect((payload['customers'] as List).length, 1);
      expect((payload['entries'] as List).length, 1);
    });

    test('handles 402 plan quota exceeded and pullLedger deserialization',
        () async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/api/sync/push') {
          return http.Response(
            jsonEncode({
              'error': 'Cloud Free limit reached (100 parties / 1000 entries).',
              'code': 'PLAN_LIMIT_EXCEEDED',
              'plan': 'free',
              'limits': {'maxParties': 100, 'maxEntries': 1000},
            }),
            402,
          );
        }
        return http.Response(
          jsonEncode({
            'user': {
              'id': 'u2',
              'name': 'Sanoj',
              'shopName': 'SM Mart',
              'phone': '9845000000',
              'upiId': 'smmart@okaxis',
              'hasPin': true,
              'email': 'sanoj@smventure.in',
              'plan': 'pro',
              'planExpiresAt': '2027-12-01T00:00:00Z',
              'createdAt': '2026-12-01T00:00:00Z',
            },
            'limits': {'maxParties': 100000, 'maxEntries': 1000000},
            'serverTime': '2026-12-04T10:00:00Z',
            'shop': {
              'shopName': 'SM Mart',
              'phone': '9845000000',
              'upiId': 'smmart@okaxis',
            },
            'customers': [
              {
                'id': 'c1',
                'partyType': 'customer',
                'name': 'Customer One',
                'phone': '9845112233',
                'note': 'Monthly',
                'dueType': 'monthly_day',
                'dueDay': 7,
                'createdAt': '2026-11-01T10:00:00Z',
              },
            ],
            'entries': [
              {
                'id': 'e1',
                'customerId': 'c1',
                'type': 'credit',
                'amountPaise': 20000,
                'itemDetails': 'Rice & Oil',
                'qtyNote': '1 bag + 1L',
                'paymentMode': '',
                'createdAt': '2026-11-15T10:00:00Z',
              },
            ],
          }),
          200,
        );
      });

      final service = CloudSyncService(client: mockClient);
      expect(
        () => service.pushLedger(
          apiUrl: 'https://pattubook-api.example.workers.dev',
          token: 'jwt_free',
          shop: ShopProfile.defaults(),
          customers: const [],
          entries: const [],
        ),
        throwsA(
          isA<CloudApiException>()
              .having((e) => e.isPlanLimitExceeded, 'isPlanLimitExceeded', true),
        ),
      );

      final pull = await service.pullLedger(
        apiUrl: 'https://pattubook-api.example.workers.dev',
        token: 'jwt_pro',
      );
      expect(pull.user.isPro, isTrue);
      expect(pull.shop?.shopName, 'SM Mart');
      expect(pull.customers.length, 1);
      expect(pull.entries.first.amountPaise, 20000);
    });

    test('updatePreferredLanguage calls PUT /api/auth/language and saves user',
        () async {
      final mockClient = MockClient((req) async {
        expect(req.method, 'PUT');
        expect(req.url.path, '/api/auth/language');
        expect(req.headers['Authorization'], 'Bearer jwt_lang');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['lang'], 'ml');
        return http.Response(
          jsonEncode({
            'ok': true,
            'preferredLang': 'ml',
            'user': {
              'id': 'u1',
              'name': 'Owner',
              'shopName': 'Store',
              'phone': '9845000001',
              'upiId': '',
              'hasPin': true,
              'preferredLang': 'ml',
              'email': 'owner@store.in',
              'plan': 'free',
              'planExpiresAt': null,
              'createdAt': '2026-12-01T00:00:00Z',
            },
          }),
          200,
        );
      });

      final service = CloudSyncService(client: mockClient);
      final updated = await service.updatePreferredLanguage(
        apiUrl: 'https://pattubook-api.example.workers.dev',
        token: 'jwt_lang',
        lang: AppLang.ml,
      );
      expect(updated?.preferredLang, 'ml');
      final session = await service.loadSession();
      expect(session.user?.preferredLang, 'ml');
    });
  });
}
