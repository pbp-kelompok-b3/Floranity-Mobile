import 'package:floranity_mobile/forum/data_model/post.dart';
import 'package:floranity_mobile/forum/services/auth_state.dart';
import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:floranity_mobile/forum/widgets/comment_section.dart';
import 'package:floranity_mobile/forum/widgets/login_popup.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({super.key, required this._post});
  
  final Post _post;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}


class _PostDetailPageState extends State<PostDetailPage> {
  late Post _post;
  late bool _userLikedPost;
  late bool _userBookmarkedPost;
  late int _likesCount;

  void _buttonInteracted(bool loggedIn, {bool like = false, bool bookmark = false}) async {
    if (!loggedIn) {
      showLoginPopup(context);
      return;
    } 

    try {
      if (like) {
        await context.read<ForumApiClient>().likePost(_post.postId!);

        if (!mounted) return;
        setState(() {
          _userLikedPost = !_userLikedPost;
        });
      } else if (bookmark) {
        await context.read<ForumApiClient>().bookmarkPost(_post.postId!);

        if (!mounted) return;
        setState(() {
          _userBookmarkedPost = !_userBookmarkedPost;
        });
      }
    } on ApiException {
      ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text("Aksi gagal dilakukan"))
          );
    }
  }

  @override
  void initState() {
    super.initState();
    _post = widget._post;
    _userLikedPost = _post.isUserLikes!;
    _userBookmarkedPost = _post.isUserBookmarks!;
    _likesCount = _post.likesCount!;
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<AuthState>().isLoggedIn;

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
                Text(
                  DateFormat('dd-MM-yyyy HH:mm').format(_post.createdAt!),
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
                  onPressed: () => _buttonInteracted(loggedIn, like: true),
                  icon: Icon(_userLikedPost ? Icons.favorite : Icons.favorite_outline),
                  color: const Color.fromARGB(255, 193, 0, 0),
                ),
                Text("$_likesCount"),
                const SizedBox(width: 16.0),
                IconButton(
                  onPressed: () => showCommentSection(context, _post),
                  icon: const Icon(Icons.chat_bubble_outline,
                      color: Color.fromARGB(255, 48, 48, 48)),
                ),
                const SizedBox(width: 16.0),
                IconButton(
                  onPressed: () => _buttonInteracted(loggedIn, bookmark: true),
                  icon: Icon(_userBookmarkedPost ? Icons.bookmark : Icons.bookmark_border),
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