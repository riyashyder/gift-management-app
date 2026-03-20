import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import '../config/api_config.dart';
import '../models/gift.dart';
import '../models/user.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late final Dio _dio;

  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // Add interceptor for logging
    _dio.interceptors.add(
      LogInterceptor(requestBody: true, responseBody: true),
    );

    // Add retry interceptor for resilient network calls
    _dio.interceptors.add(
      RetryInterceptor(
        dio: _dio,
        retries: 3,
        retryDelays: const [
          Duration(seconds: 1),
          Duration(seconds: 2),
          Duration(seconds: 4),
        ],
        retryableExtraStatuses: {408}, // Request Timeout
      ),
    );
  }

  /// POST /api/gift/create – Generate a new gift QR
  Future<Gift> createGift({
    required String guestId,
    required String eventId,
  }) async {
    try {
      final response = await _dio.post(
        '/gift/create',
        data: {'guest_id': guestId, 'event_id': eventId},
      );
      return Gift.fromJson(response.data['gift']);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// POST /api/gift/unlock – Unlock QR after scratch
  Future<Gift> unlockGift({required String giftId}) async {
    try {
      final response = await _dio.post(
        '/gift/unlock',
        data: {'gift_id': giftId},
      );
      return Gift.fromJson(response.data['gift']);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// GET /api/gift/status/:gift_id – Get QR status
  Future<Gift> getGiftStatus({required String giftId}) async {
    try {
      final response = await _dio.get('/gift/status/$giftId');
      return Gift.fromJson(response.data['gift']);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// POST /api/gift/share – Record sharing
  Future<void> shareGift({
    required String giftId,
    required String sharedBy,
    String? sharedToPhone,
  }) async {
    try {
      await _dio.post(
        '/gift/share',
        data: {
          'gift_id': giftId,
          'shared_by': sharedBy,
          'shared_to_phone': sharedToPhone,
        },
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// POST /api/gift/redeem – Redeem QR via scanner
  Future<Map<String, dynamic>> redeemGift({
    required String qrToken,
    required String hostId,
  }) async {
    try {
      final response = await _dio.post(
        '/gift/redeem',
        data: {'qr_token': qrToken, 'host_id': hostId},
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// POST /api/user/create – Register a new user
  Future<User> createUser({
    required String name,
    required String phone,
    required String role,
  }) async {
    try {
      final response = await _dio.post(
        '/user/create',
        data: {'name': name, 'phone': phone, 'role': role},
      );
      return User.fromJson(response.data['user']);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// GET /api/users – Get all users
  Future<List<User>> getUsers() async {
    try {
      final response = await _dio.get('/users');
      final List usersJson = response.data['users'];
      return usersJson.map((json) => User.fromJson(json)).toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// POST /api/user/login – Login by phone number
  Future<User> loginUser({required String phone}) async {
    try {
      final response = await _dio.post(
        '/user/login',
        data: {'phone': phone},
      );
      return User.fromJson(response.data['user']);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// GET /api/user/:id – Get user by id
  Future<User> getUserById(String id) async {
    try {
      final response = await _dio.get('/user/$id');
      return User.fromJson(response.data['user']);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// POST /api/event/create – Create a new event
  Future<Map<String, dynamic>> createEvent({
    required String eventName,
    required String eventDate,
  }) async {
    try {
      final response = await _dio.post(
        '/event/create',
        data: {'event_name': eventName, 'event_date': eventDate},
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// GET /api/events – Get all events
  Future<List<dynamic>> getEvents() async {
    try {
      final response = await _dio.get('/events');
      return response.data['events'];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }
  /// GET /api/gift/user/:user_id – Get all gifts for a user
  Future<List<Gift>> getUserGifts(String userId) async {
    try {
      final response = await _dio.get('/gift/user/$userId');
      final List giftsJson = response.data['gifts'];
      return giftsJson.map((json) => Gift.fromJson(json)).toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Handle Dio errors gracefully
  String _handleError(DioException e) {
    if (e.response != null) {
      final data = e.response?.data;
      if (data is Map && data.containsKey('error')) {
        return data['error'].toString();
      }
      return 'Server error: ${e.response?.statusCode}';
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Connection timeout. Please check your network.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Unable to connect to server. Please check your network.';
    }
    return 'An unexpected error occurred.';
  }
}
