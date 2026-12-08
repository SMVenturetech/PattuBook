import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/ledger_models.dart';

/// Default Cloudflare Worker URL (matches SMVenture Workers subdomain;
/// editable in Auth / Cloud Sync settings).
const String kDefaultCloudApiUrl = 'https://pattubook-api.sanumpzha.workers.dev';

class CloudPlanLimits {
  final int maxParties;
  final int maxEntries;

  const CloudPlanLimits({
    required this.maxParties,
    required this.maxEntries,
  });

  factory CloudPlanLimits.freeDefaults() => const CloudPlanLimits(
        maxParties: 100,
        maxEntries: 1000,
      );

  factory CloudPlanLimits.fromJson(Map<String, dynamic> json) {
    return CloudPlanLimits(
      maxParties: (json['maxParties'] as num?)?.toInt() ?? 100,
      maxEntries: (json['maxEntries'] as num?)?.toInt() ?? 1000,
    );
  }

  Map<String, dynamic> toJson() => {
        'maxParties': maxParties,
        'maxEntries': maxEntries,
      };
}

class CloudUsage {
  final int parties;
  final int entries;

  const CloudUsage({
    required this.parties,
    required this.entries,
  });

  factory CloudUsage.fromJson(Map<String, dynamic> json) {
    return CloudUsage(
      parties: (json['parties'] as num?)?.toInt() ?? 0,
      entries: (json['entries'] as num?)?.toInt() ?? 0,
    );
  }
}

class CloudUser {
  final String id;
  final String name;
  final String shopName;
  final String phone;
  final String upiId;
  final bool hasPin;
  final String preferredLang; // '', 'en', 'ml', 'ta', 'hi'
  final String email;
  final String plan; // 'free' | 'pro'
  final String? planExpiresAt;
  final String createdAt;

  const CloudUser({
    required this.id,
    required this.name,
    this.shopName = 'My Store',
    this.phone = '',
    this.upiId = '',
    this.hasPin = false,
    this.preferredLang = '',
    required this.email,
    this.plan = 'free',
    this.planExpiresAt,
    required this.createdAt,
  });

  bool get isPro => plan == 'pro';

  CloudUser copyWith({
    String? preferredLang,
    String? plan,
    String? planExpiresAt,
  }) {
    return CloudUser(
      id: id,
      name: name,
      shopName: shopName,
      phone: phone,
      upiId: upiId,
      hasPin: hasPin,
      preferredLang: preferredLang ?? this.preferredLang,
      email: email,
      plan: plan ?? this.plan,
      planExpiresAt: planExpiresAt ?? this.planExpiresAt,
      createdAt: createdAt,
    );
  }

  factory CloudUser.fromJson(Map<String, dynamic> json) {
    return CloudUser(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      shopName: (json['shopName'] ?? 'My Store').toString(),
      phone: (json['phone'] ?? '').toString(),
      upiId: (json['upiId'] ?? '').toString(),
      hasPin: json['hasPin'] == true,
      preferredLang: (json['preferredLang'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      plan: (json['plan'] ?? 'free').toString(),
      planExpiresAt: json['planExpiresAt']?.toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shopName': shopName,
        'phone': phone,
        'upiId': upiId,
        'hasPin': hasPin,
        'preferredLang': preferredLang,
        'email': email,
        'plan': plan,
        'planExpiresAt': planExpiresAt,
        'createdAt': createdAt,
      };
}

class CloudSessionData {
  final String apiUrl;
  final String? token;
  final CloudUser? user;
  final DateTime? lastSyncedAt;

  const CloudSessionData({
    required this.apiUrl,
    this.token,
    this.user,
    this.lastSyncedAt,
  });
}

class CloudPlanStatus {
  final String plan;
  final String? planExpiresAt;
  final CloudPlanLimits limits;
  final CloudUsage usage;

  const CloudPlanStatus({
    required this.plan,
    this.planExpiresAt,
    required this.limits,
    required this.usage,
  });

  bool get isPro => plan == 'pro';

  factory CloudPlanStatus.fromJson(Map<String, dynamic> json) {
    return CloudPlanStatus(
      plan: (json['plan'] ?? 'free').toString(),
      planExpiresAt: json['planExpiresAt']?.toString(),
      limits: json['limits'] is Map<String, dynamic>
          ? CloudPlanLimits.fromJson(json['limits'] as Map<String, dynamic>)
          : CloudPlanLimits.freeDefaults(),
      usage: json['usage'] is Map<String, dynamic>
          ? CloudUsage.fromJson(json['usage'] as Map<String, dynamic>)
          : const CloudUsage(parties: 0, entries: 0),
    );
  }
}

class CloudSyncPullResult {
  final CloudUser user;
  final CloudPlanLimits limits;
  final DateTime serverTime;
  final ShopProfile? shop;
  final List<Customer> customers;
  final List<LedgerEntry> entries;

  const CloudSyncPullResult({
    required this.user,
    required this.limits,
    required this.serverTime,
    this.shop,
    required this.customers,
    required this.entries,
  });

  factory CloudSyncPullResult.fromJson(Map<String, dynamic> json) {
    final shopRaw = json['shop'];
    final custList = (json['customers'] as List<dynamic>? ?? [])
        .map((e) => Customer.fromJson(e as Map<String, dynamic>))
        .toList();
    final entryList = (json['entries'] as List<dynamic>? ?? [])
        .map((e) => LedgerEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    return CloudSyncPullResult(
      user: CloudUser.fromJson(json['user'] as Map<String, dynamic>),
      limits: json['limits'] is Map<String, dynamic>
          ? CloudPlanLimits.fromJson(json['limits'] as Map<String, dynamic>)
          : CloudPlanLimits.freeDefaults(),
      serverTime:
          DateTime.tryParse((json['serverTime'] ?? '').toString()) ?? DateTime.now(),
      shop: shopRaw is Map<String, dynamic> ? ShopProfile.fromJson(shopRaw) : null,
      customers: custList,
      entries: entryList,
    );
  }
}

class CloudSyncPushResult {
  final int syncedParties;
  final int syncedEntries;
  final String plan;
  final CloudPlanLimits limits;
  final DateTime serverTime;

  const CloudSyncPushResult({
    required this.syncedParties,
    required this.syncedEntries,
    required this.plan,
    required this.limits,
    required this.serverTime,
  });

  factory CloudSyncPushResult.fromJson(Map<String, dynamic> json) {
    return CloudSyncPushResult(
      syncedParties: (json['syncedParties'] as num?)?.toInt() ?? 0,
      syncedEntries: (json['syncedEntries'] as num?)?.toInt() ?? 0,
      plan: (json['plan'] ?? 'free').toString(),
      limits: json['limits'] is Map<String, dynamic>
          ? CloudPlanLimits.fromJson(json['limits'] as Map<String, dynamic>)
          : CloudPlanLimits.freeDefaults(),
      serverTime:
          DateTime.tryParse((json['serverTime'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class CloudApiException implements Exception {
  final String message;
  final int statusCode;
  final String? code;
  final CloudPlanLimits? limits;

  const CloudApiException(
    this.message, {
    this.statusCode = 0,
    this.code,
    this.limits,
  });

  bool get isPlanLimitExceeded =>
      code == 'PLAN_LIMIT_EXCEEDED' || statusCode == 402;

  @override
  String toString() => message;
}

class CloudSyncService {
  static const _tokenKey = 'pattubook_cloud_token';
  static const _userKey = 'pattubook_cloud_user';
  static const _apiUrlKey = 'pattubook_cloud_api_url';
  static const _lastSyncKey = 'pattubook_cloud_last_sync';

  final http.Client _client;

  CloudSyncService({http.Client? client}) : _client = client ?? http.Client();

  String normalizeApiUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return kDefaultCloudApiUrl;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return 'https://$trimmed';
    }
    return trimmed;
  }

  Future<CloudSessionData> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final apiUrl = normalizeApiUrl(prefs.getString(_apiUrlKey) ?? '');
    final token = prefs.getString(_tokenKey);
    final userRaw = prefs.getString(_userKey);
    final syncRaw = prefs.getString(_lastSyncKey);

    CloudUser? user;
    if (userRaw != null && userRaw.isNotEmpty) {
      try {
        user = CloudUser.fromJson(jsonDecode(userRaw) as Map<String, dynamic>);
      } catch (_) {
        user = null;
      }
    }

    return CloudSessionData(
      apiUrl: apiUrl,
      token: (token != null && token.isNotEmpty) ? token : null,
      user: user,
      lastSyncedAt: syncRaw != null ? DateTime.tryParse(syncRaw) : null,
    );
  }

  Future<String> saveApiUrl(String url) async {
    final normalized = normalizeApiUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiUrlKey, normalized);
    return normalized;
  }

  Future<void> saveAuth(String token, CloudUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<void> updateSavedUser(CloudUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<void> saveLastSyncedAt(DateTime dt) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, dt.toIso8601String());
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    await prefs.remove(_lastSyncKey);
  }

  Map<String, dynamic> buildPushPayload({
    required ShopProfile shop,
    required List<Customer> customers,
    required List<LedgerEntry> entries,
    bool replaceAll = true,
  }) {
    return {
      'shop': shop.toJson(),
      'customers': customers.map((c) => c.toJson()).toList(),
      'entries': entries
          .map((e) => {
                'id': e.id,
                'customerId': e.customerId,
                'type': e.type.apiValue,
                'amountPaise': e.amountPaise,
                'itemDetails': e.itemDetails,
                'qtyNote': e.qtyNote,
                'paymentMode': e.paymentMode,
                'billPhotoBase64': e.billPhotoBase64,
                'createdAt': e.createdAt.toIso8601String(),
              })
          .toList(),
      'replaceAll': replaceAll,
    };
  }

  Future<Map<String, dynamic>> _requestJson({
    required String apiUrl,
    required String method,
    required String path,
    String? token,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('${normalizeApiUrl(apiUrl)}$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    late http.Response res;
    try {
      final encoded = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'GET':
          res = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 18));
          break;
        case 'POST':
          res = await _client
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 18));
          break;
        case 'PUT':
          res = await _client
              .put(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 18));
          break;
        case 'DELETE':
          res = await _client
              .delete(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 18));
          break;
        default:
          throw CloudApiException('Unsupported method: $method');
      }
    } catch (e) {
      if (e is CloudApiException) rethrow;
      throw const CloudApiException(
        'Cannot reach PattuBook server. Check your internet connection.',
      );
    }

    Map<String, dynamic> parsed = {};
    try {
      if (res.body.isNotEmpty) {
        parsed = jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {
      parsed = {};
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = (parsed['error'] ??
              'Server returned status ${res.statusCode}')
          .toString();
      throw CloudApiException(
        msg,
        statusCode: res.statusCode,
        code: parsed['code']?.toString(),
        limits: parsed['limits'] is Map<String, dynamic>
            ? CloudPlanLimits.fromJson(
                parsed['limits'] as Map<String, dynamic>,
              )
            : null,
      );
    }

    return parsed;
  }

  Future<bool> checkHealth(String apiUrl) async {
    final res = await _requestJson(
      apiUrl: apiUrl,
      method: 'GET',
      path: '/api/health',
    );
    return res['ok'] == true;
  }

  Future<void> sendSignupOtp({
    required String apiUrl,
    required String name,
    required String email,
  }) async {
    await _requestJson(
      apiUrl: apiUrl,
      method: 'POST',
      path: '/api/auth/send-signup-otp',
      body: {'name': name.trim(), 'email': email.trim()},
    );
  }

  Future<({String token, CloudUser user, ShopProfile shop})> register({
    required String apiUrl,
    required String name,
    required String shopName,
    required String phone,
    required String upiId,
    required String email,
    required String password,
    required String pin,
    required String otp,
  }) async {
    final res = await _requestJson(
      apiUrl: apiUrl,
      method: 'POST',
      path: '/api/auth/register',
      body: {
        'name': name.trim(),
        'shopName': shopName.trim(),
        'phone': phone.trim(),
        'upiId': upiId.trim(),
        'email': email.trim(),
        'password': password,
        'pin': pin.trim(),
        'otp': otp.trim(),
      },
    );
    final token = (res['token'] ?? '').toString();
    final user = CloudUser.fromJson(res['user'] as Map<String, dynamic>);
    final shopRaw = res['shop'];
    final shop = shopRaw is Map<String, dynamic>
        ? ShopProfile.fromJson(shopRaw)
        : ShopProfile(
            shopName: user.shopName,
            phone: user.phone,
            upiId: user.upiId,
          );
    await saveAuth(token, user);
    return (token: token, user: user, shop: shop);
  }

  Future<({String token, CloudUser user, ShopProfile? shop})> login({
    required String apiUrl,
    required String email,
    String? password,
    String? pin,
  }) async {
    final body = <String, dynamic>{'email': email.trim()};
    if (pin != null && pin.trim().isNotEmpty) {
      body['pin'] = pin.trim();
    } else {
      body['password'] = password ?? '';
    }

    final res = await _requestJson(
      apiUrl: apiUrl,
      method: 'POST',
      path: '/api/auth/login',
      body: body,
    );
    final token = (res['token'] ?? '').toString();
    final user = CloudUser.fromJson(res['user'] as Map<String, dynamic>);
    final shopRaw = res['shop'];
    final shop =
        shopRaw is Map<String, dynamic> ? ShopProfile.fromJson(shopRaw) : null;
    await saveAuth(token, user);
    return (token: token, user: user, shop: shop);
  }

  Future<void> forgotPassword({
    required String apiUrl,
    required String email,
  }) async {
    await _requestJson(
      apiUrl: apiUrl,
      method: 'POST',
      path: '/api/auth/forgot-password',
      body: {'email': email.trim()},
    );
  }

  Future<void> resetPassword({
    required String apiUrl,
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    await _requestJson(
      apiUrl: apiUrl,
      method: 'POST',
      path: '/api/auth/reset-password',
      body: {
        'email': email.trim(),
        'otp': otp.trim(),
        'newPassword': newPassword,
      },
    );
  }

  Future<CloudPlanStatus> fetchPlan({
    required String apiUrl,
    required String token,
  }) async {
    final res = await _requestJson(
      apiUrl: apiUrl,
      method: 'GET',
      path: '/api/plan',
      token: token,
    );
    return CloudPlanStatus.fromJson(res);
  }

  Future<CloudUser?> updatePreferredLanguage({
    required String apiUrl,
    required String token,
    required AppLang lang,
  }) async {
    final res = await _requestJson(
      apiUrl: apiUrl,
      method: 'PUT',
      path: '/api/auth/language',
      token: token,
      body: {'lang': lang.code},
    );
    final rawUser = res['user'];
    if (rawUser is Map<String, dynamic>) {
      final updated = CloudUser.fromJson(rawUser);
      await updateSavedUser(updated);
      return updated;
    }
    return null;
  }

  Future<void> deleteAccount({
    required String apiUrl,
    required String token,
  }) async {
    await _requestJson(
      apiUrl: apiUrl,
      method: 'DELETE',
      path: '/api/auth/account',
      token: token,
    );
    await clearSession();
  }

  Future<CloudSyncPushResult> pushLedger({
    required String apiUrl,
    required String token,
    required ShopProfile shop,
    required List<Customer> customers,
    required List<LedgerEntry> entries,
    bool replaceAll = true,
  }) async {
    final res = await _requestJson(
      apiUrl: apiUrl,
      method: 'POST',
      path: '/api/sync/push',
      token: token,
      body: buildPushPayload(
        shop: shop,
        customers: customers,
        entries: entries,
        replaceAll: replaceAll,
      ),
    );
    final parsed = CloudSyncPushResult.fromJson(res);
    await saveLastSyncedAt(parsed.serverTime);
    return parsed;
  }

  Future<CloudSyncPullResult> pullLedger({
    required String apiUrl,
    required String token,
  }) async {
    final res = await _requestJson(
      apiUrl: apiUrl,
      method: 'GET',
      path: '/api/sync/pull',
      token: token,
    );
    final parsed = CloudSyncPullResult.fromJson(res);
    await updateSavedUser(parsed.user);
    await saveLastSyncedAt(parsed.serverTime);
    return parsed;
  }
}
