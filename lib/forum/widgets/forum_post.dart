import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:floranity_mobile/forum/data_model/post.dart';

class ForumPost extends StatefulWidget {
  const ForumPost({super.key, required this.post});
  final Post post;

  @override
  State<ForumPost> createState() => _ForumPostState();
}

class _ForumPostState extends State<ForumPost> {
  @override
  Widget build(BuildContext context) {
    final Post post = widget.post;
    bool userLikedPost = post.isUserLikes;
    bool userBookmarkedPost = post.isUserBookmarks;
    bool commentSectionOpened = false;

    return Container(
      padding: EdgeInsets.all(16.0),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.0)
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Text(
                post.authorUsername ?? "Anonymous",
                style: TextStyle(
                    fontWeight: .w600
                ),
              ),

              Text("•"),

              Text(
                DateFormat('dd-MM-yyyy HH:mm').format(post.createdAt),
                style: TextStyle(
                    fontWeight: .w500
                ),
              ),
            ],
          ),

          Text(
            post.postTitle,
            style: TextStyle(
              fontWeight: .w700 
            ),
          ),

          Text(
            post.postBody,
            maxLines: 3,
            overflow: .ellipsis,
          ),

          Row(
            mainAxisAlignment: .start,
            children: [
              Row(
                children: [
                  if (userLikedPost) 
                    IconButton(
                      onPressed:() => setState(() {
                        userLikedPost = !userLikedPost;
                      }),
                      icon: Icon(
                        Icons.favorite,
                        color: Color.fromARGB(255, 193, 0, 0),
                      )
                    )
                  else
                    IconButton(
                      onPressed:() => setState(() {
                        userLikedPost = !userLikedPost;
                      }),
                      icon: Icon(
                        Icons.favorite_border,
                        color: Color.fromARGB(255, 193, 0, 0),
                      )
                    ),

                    Text("${post.likesCount}")                  
                ],
              ),

              Row(
                children: [
                  if (commentSectionOpened == true) 
                    IconButton(
                      onPressed:() => setState(() {
                        commentSectionOpened = !commentSectionOpened;
                      }),
                      icon: Icon(
                        Icons.chat_bubble,
                        color: Color.fromARGB(255, 48, 48, 48),
                      )
                    )
                  else
                    IconButton(
                      onPressed:() => setState(() {
                        commentSectionOpened = !commentSectionOpened;
                      }),
                      icon: Icon(
                        Icons.chat_bubble_outline,
                        color: Color.fromARGB(255, 48, 48, 48),
                      )
                    ),              
                ],
              ),

              Row(
                children: [
                  if (userBookmarkedPost) 
                    IconButton(
                      onPressed:() => setState(() {
                        userBookmarkedPost = !userBookmarkedPost;
                      }),
                      icon: Icon(
                        Icons.bookmark,
                        color: Color.fromARGB(255, 48, 48, 48),
                      )
                    )
                  else
                    IconButton(
                      onPressed:() => setState(() {
                        userBookmarkedPost = !userBookmarkedPost;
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
    );
  }
  
}