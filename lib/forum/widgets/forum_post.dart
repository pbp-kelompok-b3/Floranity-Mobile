import 'package:floranity_mobile/forum/screens/post_detail.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:floranity_mobile/forum/data_model/post.dart';

class ForumPost extends StatelessWidget {
  const ForumPost({super.key, required this._post});
  final Post _post;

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