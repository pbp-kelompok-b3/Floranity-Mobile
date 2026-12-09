import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../akun/services/django_session.dart';
import '../data_model/comment.dart';
import '../data_model/post.dart';

enum ForumFeedType {
  homePage('posts/'),
  myPost('posts/my_post/'),
  likedPost('posts/liked_post/'),
  bookmarkedPost('posts/bookmarked_post/');

  const ForumFeedType(this.path);
  final String path;
}

class ForumApiClient {
  const ForumApiClient(this._session);

  final DjangoSession _session;

  Future<List<Post>> getPosts(ForumFeedType type) async {
    final data = await _request('GET', type.path);
    return _decode(
      () => (data as List<dynamic>)
          .map((item) => Post.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<Post> createPost(Post post) async {
    final data = await _request('POST', 'posts/', post.toJson());
    return _decode(() => Post.fromJson(data as Map<String, dynamic>));
  }

  Future<void> likePost(String postId) async {
    await _request('POST', 'post/$postId/like/');
  }

  Future<bool> bookmarkPost(String postId) async {
    // The web endpoint returns the saved state and uses the same Django session.
    final uri = Uri.parse('${_session.baseUrl}/forum/$postId/bookmark/');
    final data = await _send(http.Request('POST', uri));
    return switch (data) {
      {'toggle_command': 'toggle'} => true,
      {'toggle_command': 'untoggle'} => false,
      _ => throw const ForumApiException('Status simpan tidak dapat dibaca.'),
    };
  }

  Future<List<Comment>> getComments(String postId) async {
    final data = await _request('GET', 'comments/$postId/');
    return _decode(
      () => (data as List<dynamic>)
          .map((item) => Comment.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<Comment> createComment(String postId, Comment comment) async {
    final data = await _request('POST', 'comments/$postId/', {
      ...comment.toJson(),
      'commented_at': postId,
    });
    return _decode(() => Comment.fromJson(data as Map<String, dynamic>));
  }

  Future<Object?> _request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) {
    final request = http.Request(method, _session.endpoint(path));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=UTF-8';
      request.body = jsonEncode(body);
    }
    return _send(request);
  }

  Future<Object?> _send(http.Request request) async {
    try {
      final response = await _session
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 404) {
          throw const ForumApiException('Layanan forum belum tersedia.');
        }
        throw ForumApiException(
          'Permintaan forum gagal (${response.statusCode}).',
        );
      }
      if (response.bodyBytes.isEmpty) return null;
      return _decode<Object?>(
        () => jsonDecode(utf8.decode(response.bodyBytes)),
      );
    } on TimeoutException {
      throw const ForumApiException('Koneksi terlalu lama. Coba lagi.');
    } on http.ClientException {
      throw const ForumApiException('Tidak dapat terhubung ke layanan forum.');
    }
  }

  T _decode<T>(T Function() decode) {
    try {
      return decode();
    } on FormatException {
      throw const ForumApiException('Data forum tidak dapat dibaca.');
    } on TypeError {
      throw const ForumApiException('Data forum tidak dapat dibaca.');
    }
  }
}

class ForumApiException implements Exception {
  const ForumApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
