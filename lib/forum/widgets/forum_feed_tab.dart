import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data_model/post.dart';
import '../services/forum_api.dart';
import 'forum_post.dart';

class ForumFeedTab extends StatefulWidget {
  const ForumFeedTab({
    super.key,
    required this.type,
    required this.onChanged,
    required this.onOpenAccount,
  });

  final ForumFeedType type;
  final VoidCallback onChanged;
  final VoidCallback onOpenAccount;

  @override
  State<ForumFeedTab> createState() => _ForumFeedTabState();
}

class _ForumFeedTabState extends State<ForumFeedTab> {
  late Future<List<Post>> _posts;

  @override
  void initState() {
    super.initState();
    _posts = context.read<ForumApiClient>().getPosts(widget.type);
  }

  Future<void> _reload() async {
    final posts = context.read<ForumApiClient>().getPosts(widget.type);
    setState(() => _posts = posts);
    await posts.then<void>((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Post>>(
      future: _posts,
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
                    'Gagal memuat post. ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: _reload,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final posts = snapshot.requireData;
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: posts.isEmpty ? 1 : posts.length,
            itemBuilder: (context, index) {
              if (posts.isEmpty) {
                return const Center(child: Text('Post tidak ditemukan'));
              }
              return ForumPost(
                post: posts[index],
                onChanged: widget.onChanged,
                onOpenAccount: widget.onOpenAccount,
              );
            },
          ),
        );
      },
    );
  }
}
