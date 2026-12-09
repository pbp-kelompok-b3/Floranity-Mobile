import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:flutter/material.dart';
import 'package:floranity_mobile/forum/data_model/post.dart';
import 'package:floranity_mobile/forum/data_model/comment.dart';
import 'package:floranity_mobile/forum/widgets/comment_item.dart';
import 'package:provider/provider.dart';

void showCommentSection(BuildContext context, Post post) {
  showModalBottomSheet(
    context: context, 
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder:(context) {
      return CommentSection(post: post);
    },
  );
}

class CommentSection extends StatefulWidget {
  const CommentSection({super.key, required this._post});

  final Post _post;

  @override
  State<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends State<CommentSection> {
  late Future<List<Comment>> _comments;

  @override
  void initState() {
    super.initState();
    _comments = context.read<ForumApiClient>().getComments(widget._post.postId);
  }

  Future<void> _reload() async {
    final future = context.read<ForumApiClient>().getComments(widget._post.postId);

    setState(() {
      _comments = future;
    });

    await future;
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.90,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              // Drag Indicator
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              // Header
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  "Komentar",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const Divider(height: 1),

              // Daftar Komentar
              FutureBuilder(
                future: _comments, 
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Gagal memuat komentar: ${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: _reload,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final comments = snapshot.data ?? const <Comment>[];
                  if (comments.isEmpty) {
                    return Expanded(
                      child: Center(
                        child: Text(
                          "Belum ada komentar",
                          style: TextStyle(
                            fontSize: 20.0
                          ),
                        ),
                      )
                    ); 
                  }

                  return Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.all(16.0),
                      controller: ScrollController(),
                      itemCount: comments.length,
                      itemBuilder:(context, index) {
                        final Comment comment = comments[index];
                        return Expanded(
                          child: Container(
                            margin: EdgeInsets.only(bottom: 16.0),
                            child: CommentItem(comment: comment),
                          )
                        ); 
                      },
                    )
                  );
                },
              ),    

              // Input komen
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        child: Icon(Icons.person, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: "Beri komentar...",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            contentPadding:
                                const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

