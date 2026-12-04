import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pattubook/models/ledger_models.dart';
import 'package:pattubook/services/cloud_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CloudSyncService & Freemium Plan contracts', () {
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

    test('buildPushPayload omits local-only base64 bill photos', () {
      final service = CloudSyncService(
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      final payload = service.buildPushPayload(
        shop: const ShopProfile(
          shopName: 'Sri Lakshmi Kirana',
          phone: '9845012345',
          upiId: 'lakshmi@okaxis',
        ),
        customers: [
          Customer(
            id: 'c1',
            partyType: PartyType.vendor,
            name: 'Annapurna Wholesale',
            phone: '9844001122',
            note: 'APMC',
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
            billPhotoBase64: 'LOCAL_BASE64_SHOULD_NOT_SYNC',
            createdAt: DateTime(2026, 12, 2),
          ),
        ],
      );

      final encoded = jsonEncode(payload);
      expect(encoded.contains('LOCAL_BASE64_SHOULD_NOT_SYNC'), isFalse);
      expect((payload['customers'] as List).length, 1);
      expect((payload['entries'] as List).length, 1);
    });

    test('login persists token/user and handles 402 plan quota exceeded',
        () async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/api/auth/login') {
          return http.Response(
            jsonEncode({
              'token': 'jwt_abc',
              'user': {
                'id': 'u1',
                'name': 'Lakshmi Owner',
                'email': 'owner@kirana.in',
                'plan': 'free',
                'planExpiresAt': null,
                'createdAt': '2026-12-01T00:00:00Z',
              },
            }),
            200,
          );
        }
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
        return http.Response('{}', 404);
      });

      final service = CloudSyncService(client: mockClient);
      final auth = await service.login(
        apiUrl: 'https://pattubook-api.example.workers.dev',
        email: 'owner@kirana.in',
        password: 'password123',
      );
      expect(auth.token, 'jwt_abc');
      expect(auth.user.isPro, isFalse);

      final session = await service.loadSession();
      expect(session.token, 'jwt_abc');
      expect(session.user?.email, 'owner@kirana.in');

      expect(
        () => service.pushLedger(
          apiUrl: 'https://pattubook-api.example.workers.dev',
          token: auth.token,
          shop: ShopProfile.defaults(),
          customers: const [],
          entries: const [],
        ),
        throwsA(
          isA<CloudApiException>()
              .having((e) => e.isPlanLimitExceeded, 'isPlanLimitExceeded', true),
        ),
      );
    });

    test('pullLedger restores shop, customers, and entries cleanly', () async {
      final mockClient = MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer jwt_pro');
        return http.Response(
          jsonEncode({
            'user': {
              'id': 'u2',
              'name': 'Sanoj',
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
                'name': 'Ramesh Kumar',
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
      final pull = await service.pullLedger(
        apiUrl: 'https://pattubook-api.example.workers.dev',
        token: 'jwt_pro',
      );
      expect(pull.user.isPro, isTrue);
      expect(pull.shop?.shopName, 'SM Mart');
      expect(pull.customers.length, 1);
      expect(pull.customers.first.dueDay, 7);
      expect(pull.entries.length, 1);
      expect(pull.entries.first.amountPaise, 20000);
    });
  });
}
