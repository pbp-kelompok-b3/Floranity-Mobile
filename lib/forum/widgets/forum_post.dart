import 'package:floranity_mobile/forum/screens/post_detail.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:floranity_mobile/forum/data_model/post.dart';

class ForumPost extends StatelessWidget {
  const ForumPost({super.key, required this._post});
  final Post _post;

  String _postTagLabel(PostTag postTag) {
    if (postTag == PostTag.question) {
      return PostTag.question.label;
    } else if (postTag == PostTag.showcase) {
      return PostTag.showcase.label;
    } else {
      return PostTag.tips.label;
    }
  }

  Color _tagBackgroundColor(PostTag postTag) {
    if (postTag == PostTag.question) {
      return const Color.fromARGB(255, 27, 77, 62);
    } else if (postTag == PostTag.showcase) {
      return const Color.fromARGB(255, 243, 232, 210);
    } else {
      return const Color.fromARGB(255, 90, 115, 105);
    }
  }

  Color _tagTextColor(PostTag postTag) {
    if (postTag == PostTag.question) {
      return const Color.fromARGB(255, 237, 242, 247);
    } else if (postTag == PostTag.showcase) {
      return const Color.fromARGB(255, 27, 77, 62);
    } else {
      return const Color.fromARGB(255, 250, 242, 226);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12.0),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder:(context) => PostDetailPage(post: _post),)
        ), 
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Row(
                mainAxisAlignment: .spaceBetween,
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
                        DateFormat('dd-MM-yyyy HH:mm').format(_post.createdAt!),
                        style: TextStyle(
                            fontWeight: .w500
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
                    decoration: BoxDecoration(
                      color: _tagBackgroundColor(_post.tag),
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: Text(
                      _postTagLabel(_post.tag),
                      style: TextStyle(
                        color: _tagTextColor(_post.tag),
                        fontSize: 12.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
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
            ],
          ),
        ) 
      )
    ); 
  } 
}