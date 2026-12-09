import 'package:floranity_mobile/forum/services/auth_state.dart';
import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:floranity_mobile/forum/widgets/login_popup.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:floranity_mobile/forum/data_model/post.dart';
import 'package:floranity_mobile/forum/widgets/comment_section.dart';
import 'package:provider/provider.dart';

class ForumPost extends StatefulWidget {
  const ForumPost({super.key, required this.post});
  final Post post;

  @override
  State<ForumPost> createState() => _ForumPostState();
}

class _ForumPostState extends State<ForumPost> {
  late Post _post;
  late bool _userLikedPost;
  late bool _userBookmarkedPost;

  void _buttonInteracted(bool loggedIn, {bool like = false, bool bookmark = false}) async {
    if (!loggedIn) {
      showLoginPopup(context);
    } else {
      if (like) {
        try {
          await context.read<ForumApiClient>().likePost(_post.postId);

          if (!mounted) return;
          setState(() {
            _userLikedPost = !_userLikedPost;
          });
        } on ApiException {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text("Aksi gagal dilakukan"))
            );
        }
      } else if (bookmark) {
        try {
          await context.read<ForumApiClient>().bookmarkPost(_post.postId);

          if (!mounted) return;
          setState(() {
            _userLikedPost = !_userLikedPost;
          });
        } on ApiException {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text("Aksi gagal dilakukan"))
            );
        }
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _userLikedPost = _post.isUserLikes;
    _userBookmarkedPost = _post.isUserBookmarks;
  }

  @override
  Widget build(BuildContext context) {
    bool loggedIn = context.watch<AuthState>().isLoggedIn;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              children: [
                Text(
                  _post.authorUsername ?? "Anonymous",
                  style: TextStyle(
                      fontWeight: .w600
                  ),
                ),

                SizedBox(width: 5.0,),

                Text("•"),

                SizedBox(width: 5.0,),

                Text(
                  DateFormat('dd-MM-yyyy HH:mm').format(_post.createdAt),
                  style: TextStyle(
                      fontWeight: .w500
                  ),
                ),
              ],
            ),

            SizedBox(height: 16),

            Text(
              _post.postTitle,
              style: TextStyle(
                fontWeight: .w700, 
                fontSize: 16.0,
                color: Theme.of(context).colorScheme.inverseSurface
              ),
            ),

            Text(
              _post.postBody,
              maxLines: 3,
              overflow: .ellipsis,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary
              ),
            ),

            SizedBox(height: 16),

            Row(
              mainAxisAlignment: .start,
              children: [
                Row(
                  children: [
                      IconButton(
                        onPressed:() => _buttonInteracted(loggedIn, like: true), 
                        icon: Icon(_userLikedPost ? Icons.favorite : Icons.favorite_outline),
                        color: Color.fromARGB(255, 193, 0, 0),
                      ),

                      Text("${_post.likesCount}")                  
                  ],
                ),

                SizedBox(width: 16.0),

                IconButton(
                  onPressed: () => showCommentSection(context, _post),
                  icon: Icon(
                    Icons.chat_bubble_outline,
                    color: Color.fromARGB(255, 48, 48, 48),
                  )
                ),       

                SizedBox(width: 16.0),

                IconButton(
                  onPressed:() => _buttonInteracted(loggedIn, bookmark: true), 
                  icon: Icon(_userBookmarkedPost ? Icons.bookmark : Icons.bookmark_border),
                  color: Color.fromARGB(255, 48, 48, 48),
                ),
              ],
            )
          ],
        ),
      ) 
    );
  }
}