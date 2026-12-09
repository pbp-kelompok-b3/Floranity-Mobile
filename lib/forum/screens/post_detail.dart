import 'package:floranity_mobile/forum/data_model/post.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:floranity_mobile/forum/widgets/comment_section.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({
    super.key,
    required this.post,
    required this.onChanged,
    required this.onOpenAccount,
  });

  final Post post;
  final VoidCallback onChanged;
  final VoidCallback onOpenAccount;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  late Post _post;
  late bool _userLikedPost;
  late bool _userBookmarkedPost;
  late int _likesCount;

  bool _savingReaction = false;

  void _openAccount() {
    Navigator.of(context).pop();
    widget.onOpenAccount();
  }

  Future<void> _toggleReaction({
    required bool like,
    required bool loggedIn,
  }) async {
    if (!loggedIn) {
      _openAccount();
      return;
    }
    final postId = _post.postId;
    if (_savingReaction || postId == null) return;

    final api = context.read<ForumApiClient>();
    setState(() => _savingReaction = true);
    try {
      if (like) {
        await api.likePost(postId);
        if (mounted) {
          setState(() {
            _userLikedPost = !_userLikedPost;
            _likesCount += _userLikedPost ? 1 : -1;
          });
        }
      } else {
        final bookmarked = await api.bookmarkPost(postId);
        if (mounted) setState(() => _userBookmarkedPost = bookmarked);
      }
      widget.onChanged();
    } on ForumApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _savingReaction = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _userLikedPost = _post.isUserLikes ?? false;
    _userBookmarkedPost = _post.isUserBookmarks ?? false;
    _likesCount = _post.likesCount ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select(
      (AccountController account) => account.profile != null,
    );

    return Scaffold(
      appBar: AppBar(title: const Text("Post")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _post.postTitle,
              style: const TextStyle(
                fontSize: 25.0,
                fontWeight: FontWeight.w700,
                color: Color.fromARGB(255, 20, 59, 48),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Flexible(
                  child: Text(
                    _post.authorUsername ?? "Anonymous",
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 5.0),
                const Text("•"),
                const SizedBox(width: 5.0),
                if (_post.createdAt case final createdAt?)
                  Text(
                    DateFormat('dd-MM-yyyy HH:mm').format(createdAt.toLocal()),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(_post.postBody),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Divider(height: 5.0),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Suka',
                  onPressed: _savingReaction
                      ? null
                      : () => _toggleReaction(like: true, loggedIn: loggedIn),
                  icon: Icon(
                    _userLikedPost ? Icons.favorite : Icons.favorite_outline,
                  ),
                  color: const Color.fromARGB(255, 193, 0, 0),
                ),
                Text("$_likesCount"),
                const SizedBox(width: 16.0),
                IconButton(
                  tooltip: 'Komentar',
                  onPressed: _post.postId == null
                      ? null
                      : () => showCommentSection(
                          context,
                          _post.postId!,
                          onOpenAccount: _openAccount,
                        ),
                  icon: const Icon(
                    Icons.chat_bubble_outline,
                    color: Color.fromARGB(255, 48, 48, 48),
                  ),
                ),
                const SizedBox(width: 16.0),
                IconButton(
                  onPressed: _savingReaction
                      ? null
                      : () => _toggleReaction(like: false, loggedIn: loggedIn),
                  icon: Icon(
                    _userBookmarkedPost
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                  ),
                  color: const Color.fromARGB(255, 48, 48, 48),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
