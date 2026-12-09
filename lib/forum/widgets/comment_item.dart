import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:floranity_mobile/forum/data_model/comment.dart';

class CommentItem extends StatelessWidget {
  const CommentItem({required this._comment, super.key, });

  final Comment _comment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        Row (
          children: [
            Text(
              _comment.userUsername ?? "Anonymous",
              style: TextStyle(
                  fontWeight: .w600
              ),
            ),

            SizedBox(width: 5.0,),

            Text("•"),

            SizedBox(width: 5.0,),

            Text(
              DateFormat('dd-MM-yyyy HH:mm').format(_comment.createdAt!),
              style: TextStyle(
                  fontWeight: .w500
              ),
            ),


          ],
        ),

        Text(
          _comment.commentBody
        )
      ],
    );
  }
}