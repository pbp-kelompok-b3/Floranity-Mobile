import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:floranity_mobile/forum/data_model/post.dart';
import 'package:floranity_mobile/forum/widgets/comment_section.dart';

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

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _userLikedPost = _post.isUserLikes;
    _userBookmarkedPost = _post.isUserBookmarks;
  }

  @override
  Widget build(BuildContext context) {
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
                    if (_userLikedPost) 
                      IconButton(
                        onPressed:() => setState(() {
                          _userLikedPost = !_userLikedPost;
                        }),
                        icon: Icon(
                          Icons.favorite,
                          color: Color.fromARGB(255, 193, 0, 0),
                        )
                      )
                    else
                      IconButton(
                        onPressed:() => setState(() {
                          _userLikedPost = !_userLikedPost;
                        }),
                        icon: Icon(
                          Icons.favorite_border,
                          color: Color.fromARGB(255, 193, 0, 0),
                        )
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

                Row(
                  children: [
                    if (_userBookmarkedPost) 
                      IconButton(
                        onPressed:() => setState(() {
                          _userBookmarkedPost = !_userBookmarkedPost;
                        }),
                        icon: Icon(
                          Icons.bookmark,
                          color: Color.fromARGB(255, 48, 48, 48),
                        )
                      )
                    else
                      IconButton(
                        onPressed:() => setState(() {
                          _userBookmarkedPost = !_userBookmarkedPost;
                        }),
                        icon: Icon(
                          Icons.bookmark_outline,
                          color: Color.fromARGB(255, 48, 48,48),
                        )
                      ),
                  ],
                ),
              ],
            )
          ],
        ),
      ) 
    );
  }
  
}