import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data_model/comment.dart';

class CommentItem extends StatelessWidget {
  const CommentItem({super.key, required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            Text(
              comment.userUsername ?? 'Anonim',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (comment.createdAt case final createdAt?)
              Text(DateFormat('dd-MM-yyyy HH:mm').format(createdAt.toLocal())),
          ],
        ),
        Text(comment.commentBody),
      ],
    );
  }
}
