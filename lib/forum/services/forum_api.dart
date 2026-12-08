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
      headers: const {'Accept': 'application/json'},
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
      headers: {'Accept': 'application/json'}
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
      headers: const {
        'Accept' : 'application/json',
        'Content-Type' : 'application/json; charset=UTF-8',
        // 'Authorization' : 'Token $token'
      },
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
      headers: const {
        'Accept' : 'application/json',
        'Content-Type' : 'application/json; charset=UTF-8',
        // 'Authorization' : 'Token $token'
      },
      body: jsonEncode(post.toJson())
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Post.fromJson(decoded);
  }

  Future<void> deletePost(String postId) async {
    final response = await _client.delete(
      _uri("api/v1/post/$postId")
    );

    _ensureSuccess(response);
  }
  
  Future<void> likePost(String postId) async {
    final response = await _client.post(
      _uri("api/v1/post/$postId/like")
    );

    _ensureSuccess(response);
  }

  Future<void> bookmarkPost(String postId) async {
    final response = await _client.post(
      _uri("api/v1/post/$postId/bookmark")
    );

    _ensureSuccess(response);
  }


  // -------------------------------
  // API Connection for Comment Data
  // -------------------------------
  Future<List<Comment>> getComments(String postId) async {
    final response = await _client.get(
      _uri("api/v1/comments/$postId/"),
      headers: const {'Accept' : 'application/json'}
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
      headers: const {
        'Accept' : 'application/json',
        'Content-Type' : 'application/json; charset=UTF-8',
      },
      body: jsonEncode(comment.toJson())
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Comment.fromJson(decoded);
  }

  Future<Comment> editComment(String commentId, Comment comment) async {
    final response = await _client.put(
      _uri("api/v1/comment/$commentId/"),
      headers: const {
        'Accept' : 'application/json',
        'Content-Type' : 'application/json; charset=UTF-8',
      },
      body: jsonEncode(comment.toJson())
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Comment.fromJson(decoded);
  }

  Future<void> deleteComment(String commentId) async {
    final response = await _client.delete(
      _uri("api/v1/comment/$commentId/")
    );

    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(statusCode: response.statusCode, message: response.body);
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
