import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, [this.statusCode = 0]);
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const _tokenKey = 'kamrupa_token';
  static const _baseUrlKey = 'kamrupa_base_url';

  String? _token;
  String _baseUrl = _defaultBaseUrl();

  static String _defaultBaseUrl() {
    if (kIsWeb) return 'http://127.0.0.1:8000';
    if (Platform.isAndroid) return 'http://192.168.0.237:8000';
    return 'http://127.0.0.1:8000';
  }

  String get baseUrl => _baseUrl;
  bool get hasToken => _token != null && _token!.isNotEmpty;

  String resolveMediaUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    return '$_baseUrl$url';
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    final savedBase = prefs.getString(_baseUrlKey);
    if (savedBase != null && savedBase.trim().isNotEmpty) {
      _baseUrl = savedBase.trim().replaceAll(RegExp(r'/+$'), '');
    }
  }

  Future<void> setBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    _baseUrl = clean.isEmpty ? _defaultBaseUrl() : clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, _baseUrl);
  }

  Future<void> setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null || token.isEmpty) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token);
    }
  }

  Map<String, String> _headers({bool jsonBody = true}) {
    final h = <String, String>{};
    if (_token != null && _token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $_token';
    }
    if (jsonBody) {
      h['Content-Type'] = 'application/json';
    }
    return h;
  }

  dynamic _decode(http.Response res) {
    dynamic body;
    if (res.bodyBytes.isNotEmpty) {
      final text = utf8.decode(res.bodyBytes);
      try {
        body = jsonDecode(text);
      } catch (_) {
        body = text;
      }
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }
    String msg = 'Request failed (${res.statusCode})';
    if (body is Map<String, dynamic> && body['detail'] != null) {
      msg = body['detail'].toString();
    } else if (body is String && body.isNotEmpty) {
      msg = body;
    }
    throw ApiException(msg, res.statusCode);
  }

  Future<dynamic> get(String path) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/api/v1$path'),
      headers: _headers(jsonBody: false),
    );
    return _decode(res);
  }

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/api/v1$path'),
      headers: _headers(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _decode(res);
  }

  Future<dynamic> patch(String path, Map<String, dynamic> body) async {
    final res = await http.patch(
      Uri.parse('$_baseUrl/api/v1$path'),
      headers: _headers(),
      body: jsonEncode(body),
    );
    return _decode(res);
  }

  Future<dynamic> delete(String path) async {
    final res = await http.delete(
      Uri.parse('$_baseUrl/api/v1$path'),
      headers: _headers(jsonBody: false),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> uploadFile(
    String path,
    String filePath, {
    bool auth = true,
    Map<String, String>? queryParams,
  }) async {
    var uri = Uri.parse('$_baseUrl/api/v1$path');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(
        queryParameters: {
          ...uri.queryParameters,
          ...queryParams,
        },
      );
    }
    final req = http.MultipartRequest('POST', uri);
    if (auth && _token != null && _token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $_token';
    }
    req.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    return _decode(res) as Map<String, dynamic>;
  }

  // Auth
  Future<UserModel> login(String username, String password) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/api/v1/auth/login'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': username, 'password': password},
    );
    final data = _decode(res) as Map<String, dynamic>;
    await setToken(data['access_token'] as String);
    return getMe();
  }

  Future<UserModel> register(Map<String, dynamic> payload) async {
    final data = await post('/auth/register', payload) as Map<String, dynamic>;
    final user = UserModel.fromJson(data);
    await login(user.username, payload['password'] as String);
    return user;
  }

  Future<UserModel> getMe() async {
    final data = await get('/users/me') as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<UserModel> updateMe(Map<String, dynamic> payload) async {
    final data = await patch('/users/me', payload) as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<UserModel> deleteMyAvatar() async {
    final data = await delete('/users/me/avatar') as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<UserModel> deleteMyCover() async {
    final data = await delete('/users/me/cover') as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  // Posts & Stories
  Future<List<PostModel>> getFeed({
    int limit = 30,
    bool reelsOnly = false,
    int? pageId,
    int? groupId,
  }) async {
    final q = <String>['limit=$limit'];
    if (reelsOnly) q.add('reels_only=true');
    if (pageId != null) q.add('page_id=$pageId');
    if (groupId != null) q.add('group_id=$groupId');
    final list = await get('/posts/feed?${q.join('&')}') as List<dynamic>;
    return list
        .map((e) => PostModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PostModel>> getSavedPosts() async {
    final list = await get('/posts/saved') as List<dynamic>;
    return list
        .map((e) => PostModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PostModel> createPost(Map<String, dynamic> payload) async {
    final data = await post('/posts', payload) as Map<String, dynamic>;
    return PostModel.fromJson(data);
  }

  Future<void> deletePost(int postId) async => delete('/posts/$postId');

  Future<bool> toggleSavePost(int postId) async {
    final data = await post('/posts/$postId/save') as Map<String, dynamic>;
    return (data['saved'] ?? false) as bool;
  }

  Future<void> reactPost(int postId, String type) async {
    await post('/posts/$postId/react', {'type': type});
  }

  Future<PostModel> sharePost(
    int postId, {
    String? caption,
    String visibility = 'public',
  }) async {
    final data = await post('/posts/$postId/share', {
      'caption': caption,
      'visibility': visibility,
    }) as Map<String, dynamic>;
    return PostModel.fromJson(data);
  }

  Future<List<CommentModel>> getComments(int postId) async {
    final list = await get('/posts/$postId/comments') as List<dynamic>;
    return list
        .map((e) => CommentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> addComment(int postId, String text, {int? parentId}) async {
    await post('/posts/$postId/comments', {
      'text': text,
      'parent_id': ?parentId,
    });
  }

  Future<List<StoryModel>> getStories() async {
    final list = await get('/posts/stories') as List<dynamic>;
    return list
        .map((e) => StoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<StoryModel> createStory(String mediaUrl, {String? caption}) async {
    final data = await post('/posts/stories', {
      'media_url': mediaUrl,
      'caption': caption,
    }) as Map<String, dynamic>;
    return StoryModel.fromJson(data);
  }

  Future<void> reactStory(int storyId, String type) async {
    await post('/posts/stories/$storyId/react', {'type': type});
  }

  Future<StoryModel> toggleHighlightStory(int storyId) async {
    final data = await post('/posts/stories/$storyId/highlight') as Map<String, dynamic>;
    return StoryModel.fromJson(data);
  }

  Future<void> deleteStory(int storyId) async {
    await delete('/posts/stories/$storyId');
  }

  Future<List<Map<String, dynamic>>> searchMusic({String q = ''}) async {
    final path = '/posts/music?q=${Uri.encodeQueryComponent(q.trim())}';
    final list = await get(path) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<String> mergeStoryMusic({
    required String mediaUrl,
    required String musicUrl,
    int startSec = 0,
    int durationSec = 15,
  }) async {
    final data = await post('/posts/stories/merge-music', {
      'media_url': mediaUrl,
      'music_url': musicUrl,
      'start_sec': startSec,
      'duration_sec': durationSec,
    }) as Map<String, dynamic>;
    return (data['url'] ?? '') as String;
  }

  Future<Map<String, dynamic>> getDashboardAnalytics() async {
    return await get('/posts/dashboard/analytics') as Map<String, dynamic>;
  }

  // Users & Friends
  Future<List<UserModel>> discoverUsers({String q = ''}) async {
    final path = q.trim().isNotEmpty
        ? '/users/discover?q=${Uri.encodeQueryComponent(q.trim())}'
        : '/users/discover';
    final list = await get(path) as List<dynamic>;
    return list
        .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<UserProfileModel> getUserProfile(int userId) async {
    final data = await get('/users/$userId/profile') as Map<String, dynamic>;
    return UserProfileModel.fromJson(data);
  }

  Future<List<UserBrief>> getFriends() async {
    final list = await get('/users/friends') as List<dynamic>;
    return list
        .map((e) => UserBrief.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<UserBrief>> getIncomingFriendRequests() async {
    final list = await get('/users/friend-requests') as List<dynamic>;
    return list
        .map((e) => UserBrief.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<UserBrief>> getSentFriendRequests() async {
    final list = await get('/users/friend-requests/sent') as List<dynamic>;
    return list
        .map((e) => UserBrief.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> sendFriendRequest(int userId) async =>
      post('/users/$userId/friend-request');
  Future<void> acceptFriendRequest(int userId) async =>
      post('/users/friend-requests/$userId/accept');
  Future<void> rejectFriendRequest(int userId) async =>
      delete('/users/friend-requests/$userId/reject');
  Future<void> unfriend(int userId) async => delete('/users/friends/$userId');

  // Pages & Groups
  Future<List<PageModel>> getPages() async {
    final list = await get('/pages') as List<dynamic>;
    return list
        .map((e) => PageModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PageModel> createPage(Map<String, dynamic> payload) async {
    final data = await post('/pages', payload) as Map<String, dynamic>;
    return PageModel.fromJson(data);
  }

  Future<void> toggleFollowPage(int pageId, bool isFollowing) async {
    if (isFollowing) {
      await delete('/pages/$pageId/follow');
    } else {
      await post('/pages/$pageId/follow');
    }
  }

  Future<List<GroupModel>> getGroups() async {
    final list = await get('/groups') as List<dynamic>;
    return list
        .map((e) => GroupModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<GroupModel> createGroup(Map<String, dynamic> payload) async {
    final data = await post('/groups', payload) as Map<String, dynamic>;
    return GroupModel.fromJson(data);
  }

  Future<GroupModel> updateGroup(int id, Map<String, dynamic> payload) async {
    final data = await patch('/groups/$id', payload) as Map<String, dynamic>;
    return GroupModel.fromJson(data);
  }

  Future<void> deleteGroup(int id) async => delete('/groups/$id');

  Future<void> toggleJoinGroup(int groupId, bool isMember) async {
    if (isMember) {
      await delete('/groups/$groupId/leave');
    } else {
      await post('/groups/$groupId/join');
    }
  }

  Future<List<Map<String, dynamic>>> getGroupMembers(int groupId) async {
    final list = await get('/groups/$groupId/members') as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  // Notifications & Chat
  Future<List<NotificationModel>> getNotifications() async {
    final list = await get('/notifications') as List<dynamic>;
    return list
        .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> markAllNotificationsRead() async => post('/notifications/read');

  Future<List<ConversationModel>> getConversations() async {
    final list = await get('/chat/conversations') as List<dynamic>;
    return list
        .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<MessageModel>> getMessages(int userId) async {
    final list = await get('/chat/$userId') as List<dynamic>;
    return list
        .map((e) => MessageModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MessageModel> sendMessage(int userId, String text) async {
    final data = await post('/chat/$userId', {'text': text}) as Map<String, dynamic>;
    return MessageModel.fromJson(data);
  }
}
