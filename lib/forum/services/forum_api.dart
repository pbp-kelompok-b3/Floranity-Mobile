import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:floranity_mobile/forum/data_model/comment.dart';
import 'package:floranity_mobile/forum/data_model/post.dart';

class ForumApiClient {
  ForumApiClient({
    http.Client? client,
    this._baseUrl = "http://localhost:8000/"
  }) : _client = client ?? http.Client();


  final http.Client _client;
  final String _baseUrl;

  Uri _uri(String path) => Uri.parse("$_baseUrl$path");

  final Map<String, String> _cookies = {};

  Map<String, String> _setHeaders({bool json = false, bool csrf = false}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type' : 'application/json; charset=UTF-8',
    if (_cookies.isNotEmpty)
      'Cookie': _cookies.entries.map((e) => '${e.key}=${e.value}').join('; '),
    if (csrf && _cookies['csrftoken'] != null) 
      'X-CSRFToken' : _cookies['csrftoken']!,
  };

  void _storeCookies(http.Response response) {
    final raw = response.headers['set-cookie'];
    if (raw == null) return;
    for (final m in RegExp(r'(csrftoken|sessionid)=([^;,\s]*)').allMatches(raw)) {
      final name = m.group(1)!;
      final value = m.group(2)!;
      if (value.isEmpty || value == '""') {
        _cookies.remove(name); // cookie dihapus oleh server
      } else {
        _cookies[name] = value;
      }
    }
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(statusCode: response.statusCode, message: response.body);
  }

  Future<void> _ensureCsrfAvailable() async {
    if (_cookies.containsKey('csrftoken')) return;
    final response = await _client.get(
      _uri("api/v1/akun/csrf/"),
      headers: _setHeaders()
    );
    _ensureSuccess(response);
    _storeCookies(response);
  }

  // ---------------------------------
  // API Connection for Authentication
  // ---------------------------------
  Future<void> logout() async {
    final response = await _client.post(
      _uri("api/v1/akun/logout/"),
      headers: _setHeaders()
    );
    _ensureSuccess(response);
    _cookies.clear();
    _storeCookies(response);
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    await _ensureCsrfAvailable();
    final response = await _client.post(
      _uri("api/v1/akun/login/"),
      headers: _setHeaders(json: true, csrf: true),
      body: jsonEncode({
        'username' : username, 
        'password' : password    
      })
    );

    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded;
  }

  Future<Map<String, dynamic>> register(String username, String password) async {
    await _ensureCsrfAvailable();
    final response = await _client.post(
      _uri("api/v1/akun/login/"),
      headers: _setHeaders(json: true, csrf: true),
      body: jsonEncode({
        'username' : username, 
        'password' : password    
      })
    );

    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded;
  }

  // ----------------------------
  // API Connection for Post Data
  // ----------------------------
  Future<List<Post>> getPosts(
    {bool userOnly=false, bool bookmarkedOnly=false, bool likedOnly=false}
  ) async {
    String path = "api/v1/posts/";
    if (userOnly) {
      path = "api/v1/posts/my_post/";
    } else if (bookmarkedOnly) {
      path = "api/v1/posts/bookmarked_post/";
    } else if (likedOnly) {
      path = "api/v1/posts/liked_post/";
    }

    final response = await _client.get(
      _uri(path),
      headers: _setHeaders(),
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded.map(
        (item) => Post.fromJson(item as Map<String, dynamic>)
    ).toList();
  }

  Future<Post> getPostDetails({required String postId}) async {
    final response = await _client.get(
      _uri("api/v1/post/$postId/"),
      headers: _setHeaders()
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Post.fromJson(decoded);
  }

  Future<List<Post>> createPost(
    Post post, 
    // {required String token}
  ) async {
    final response = await _client.post(
      _uri("api/v1/posts/"),
      headers: _setHeaders(json: true, csrf: true),
      body: jsonEncode(post.toJson())
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded.map(
      (item) => Post.fromJson(item as Map<String, dynamic>)
    ).toList();
  }

  Future<Post> editPost(
    Post post,
    String postId, 
    // {required String token}
  ) async {
    final response = await _client.post(
      _uri("api/v1/post/$postId"),
      headers: _setHeaders(json: true, csrf: true),
      body: jsonEncode(post.toJson())
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Post.fromJson(decoded);
  }

  Future<void> deletePost(String postId) async {
    final response = await _client.delete(
      _uri("api/v1/post/$postId"),
      headers: _setHeaders()
    );

    _ensureSuccess(response);
  }
  
  Future<void> likePost(String postId) async {
    final response = await _client.post(
      _uri("api/v1/post/$postId/like"),
      headers: _setHeaders()
    );

    _ensureSuccess(response);
  }

  Future<void> bookmarkPost(String postId) async {
    final response = await _client.post(
      _uri("api/v1/post/$postId/bookmark"),
      headers: _setHeaders()
    );

    _ensureSuccess(response);
  }


  // -------------------------------
  // API Connection for Comment Data
  // -------------------------------
  Future<List<Comment>> getComments(String postId) async {
    final response = await _client.get(
      _uri("api/v1/comments/$postId/"),
     headers: _setHeaders()
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded.map(
      (item) => Comment.fromJson(item as Map<String, dynamic>)
    ).toList();
  }

  Future<Comment> createComment(String postId, Comment comment) async {
    final response = await _client.post(
      _uri("api/v1/comments/$postId/"),
      headers: _setHeaders(json: true, csrf: true),
      body: jsonEncode(comment.toJson())
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Comment.fromJson(decoded);
  }

  Future<Comment> editComment(String commentId, Comment comment) async {
    final response = await _client.put(
      _uri("api/v1/comment/$commentId/"),
      headers: _setHeaders(json: true, csrf: true),
      body: jsonEncode(comment.toJson())
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Comment.fromJson(decoded);
  }

  Future<void> deleteComment(String commentId) async {
    final response = await _client.delete(
      _uri("api/v1/comment/$commentId/"),
      headers: _setHeaders()
    );

    _ensureSuccess(response);
  }
}


class ApiException implements Exception {
  const ApiException({required this.statusCode, required this.message});

  final int statusCode;
  final String message;

  @override
  String toString() {
    return "ApiException ($statusCode): $message";
  }
}
