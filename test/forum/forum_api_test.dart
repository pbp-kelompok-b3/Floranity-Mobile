import 'dart:convert';

import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/forum/data_model/comment.dart';
import 'package:floranity_mobile/forum/data_model/post.dart';
import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Forum uses the Account session and decodes a created post', () async {
    final requests = <http.Request>[];
    final session = DjangoSession(
      baseUrl: 'https://floranity.example',
      client: MockClient((request) async {
        requests.add(request);
        return switch (request.url.path) {
          '/api/v1/akun/csrf/' => http.Response('{"csrfToken":"csrf"}', 200),
          '/api/v1/akun/login/' => http.Response(
            '{}',
            200,
            headers: {'set-cookie': 'sessionid=account-session; Path=/'},
          ),
          '/api/v1/posts/' => http.Response(
            '{"id":"saved-post","post_title":"Tanaman","post_body":"Catatan","tag":"tips"}',
            201,
          ),
          '/api/v1/comments/saved-post/' => http.Response(
            '{"id":"saved-comment","comment_body":"Terima kasih"}',
            201,
          ),
          '/api/v1/post/saved-post/like/' => http.Response('', 200),
          '/forum/saved-post/bookmark/' => http.Response(
            '{"toggle_command":"toggle"}',
            200,
          ),
          _ => http.Response('', 404),
        };
      }),
    );
    addTearDown(session.close);
    await session.post(session.endpoint('akun/login/'));
    session.markSignedIn();
    final forum = ForumApiClient(session);

    final post = await forum.createPost(
      const Post(postTitle: 'Tanaman', postBody: 'Catatan', tag: PostTag.tips),
    );
    final comment = await forum.createComment(
      post.postId!,
      const Comment(commentBody: 'Terima kasih'),
    );
    await forum.likePost(post.postId!);
    expect(await forum.bookmarkPost(post.postId!), isTrue);

    expect(post.postId, 'saved-post');
    expect(comment.commentId, 'saved-comment');
    final forumWrites = requests
        .where(
          (request) =>
              request.method == 'POST' &&
              !request.url.path.startsWith('/api/v1/akun/'),
        )
        .toList();
    expect(forumWrites, hasLength(4));
    expect(jsonDecode(forumWrites[1].body), {
      'comment_body': 'Terima kasih',
      'commented_at': 'saved-post',
    });
    for (final request in forumWrites) {
      expect(request.headers['Cookie'], 'sessionid=account-session');
      expect(request.headers['X-CSRFToken'], 'csrf');
    }
  });

  test('A missing Forum backend is reported as a retryable error', () async {
    final session = DjangoSession(
      baseUrl: 'https://floranity.example',
      client: MockClient((_) async => http.Response('<html>404</html>', 404)),
    );
    addTearDown(session.close);
    await expectLater(
      ForumApiClient(session).getPosts(ForumFeedType.homePage),
      throwsA(isA<ForumApiException>()),
    );
  });
}
