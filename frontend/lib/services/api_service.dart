import "package:dio/dio.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../core/constants/api_constants.dart";
import "../core/navigation/app_navigation.dart";
import "../models/announcement.dart";
import "../models/event.dart";
import "../models/schedule.dart";

class _AuthInterceptor extends Interceptor {
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("auth_token");
    if (token != null && token.isNotEmpty) {
      options.headers["Authorization"] = "Bearer $token";
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 &&
        !err.requestOptions.path.endsWith("/auth/login")) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove("auth_token");
      redirectToLogin();
    }
    handler.next(err);
  }
}

class ApiService {
  static String get baseUrl => ApiConstants.baseUrl;

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal() {
    _init();
  }

  late final Dio _dio;

  void _init() {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      ),
    );
    _dio.interceptors.add(_AuthInterceptor());
  }

  Future<void> login({required String email, required String password}) async {
    final response = await _dio.post(
      "/auth/login",
      data: {"email": email, "password": password},
    );
    final responseData = response.data;
    final data = responseData is Map<String, dynamic>
        ? responseData["data"] as Map<String, dynamic>?
        : null;
    final token = data?["token"] as String?;
    if (token == null || token.isEmpty) {
      throw const FormatException(
        "The API did not return an authentication token.",
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("auth_token", token);
  }

  Future<bool> hasAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("auth_token");
    return token != null && token.isNotEmpty;
  }

  // --- ANNOUNCEMENTS ---
  Future<List<Announcement>> getAnnouncements({
    String? category,
    bool? pinned,
  }) async {
    final params = <String, dynamic>{};
    if (category != null) params["category"] = category;
    if (pinned == true) params["pinned"] = "true";

    final response = await _dio.get("/announcements", queryParameters: params);
    return (response.data["data"] as List)
        .map((j) => Announcement.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  // --- EVENTS ---
  Future<List<Event>> getEvents({String? category, String? status}) async {
    final params = <String, dynamic>{};
    if (category != null) params["category"] = category;
    if (status != null) params["status"] = status;

    final response = await _dio.get("/events", queryParameters: params);
    return (response.data["data"] as List)
        .map((j) => Event.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> rsvpToEvent(int eventId) async {
    final response = await _dio.post("/events/$eventId/rsvp");
    return response.data["data"] as Map<String, dynamic>;
  }

  // --- SCHEDULE ---
  Future<ScheduleData> getSchedule() async {
    final response = await _dio.get("/schedules");
    return ScheduleData.fromJson(response.data["data"] as Map<String, dynamic>);
  }

  // --- NOTIFICATIONS ---
  Future<Map<String, dynamic>> getNotifications({
    bool unreadOnly = false,
    String? type,
  }) async {
    final params = <String, dynamic>{};
    if (unreadOnly) params["unread"] = "true";
    if (type != null) params["type"] = type;

    final response = await _dio.get("/notifications", queryParameters: params);
    return response.data["data"] as Map<String, dynamic>;
  }

  Future<void> markNotificationRead(int notificationId) async {
    await _dio.patch("/notifications/$notificationId/read");
  }

  Future<void> deleteNotification(int notificationId) async {
    await _dio.delete("/notifications/$notificationId");
  }
}
