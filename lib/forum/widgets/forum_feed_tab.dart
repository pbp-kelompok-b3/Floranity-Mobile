import 'package:flutter/material.dart';
import 'package:floranity_mobile/forum/forum_page.dart';
import 'package:floranity_mobile/forum/data_model/post.dart';
import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:floranity_mobile/forum/widgets/forum_post.dart';
import 'package:floranity_mobile/forum/services/auth_state.dart';
import 'package:provider/provider.dart';

class ForumFeedTab extends StatefulWidget {
  const ForumFeedTab({super.key, required this.type});

  final ForumFeedType type;

  @override
  State<ForumFeedTab> createState() => _ForumFeedTabState();
}

class _ForumFeedTabState extends State<ForumFeedTab> {
  Future<List<Post>>? _posts;

  late bool userOnly;
  late bool bookmarkedOnly;
  late bool likedOnly;

  bool get requiredLoggedIn => userOnly || bookmarkedOnly | likedOnly;

  @override
  void initState() {
    super.initState();

    userOnly = widget.type == ForumFeedType.myPost;
    bookmarkedOnly = widget.type == ForumFeedType.bookmarkedPost;
    likedOnly = widget.type == ForumFeedType.likedPost;
  }

  Future<List<Post>> _fetch() {
    return context.read<ForumApiClient>().getPosts(
      userOnly: userOnly,
      bookmarkedOnly: bookmarkedOnly,
      likedOnly: likedOnly 
    );
  }

  Future<void> _reload() async {
    final future = _fetch(); 

    setState(() {
      _posts = future;
    });

    await future;
  }

  @override
  Widget build(BuildContext context) {
    bool isLoggedIn = context.watch<AuthState>().isLoggedIn;

    if (requiredLoggedIn && !isLoggedIn) {
      return const SizedBox.shrink();
    }

    _posts = _posts ?? _fetch();

    return FutureBuilder(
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
                    'Gagal untuk memuat post: \n${snapshot.error}',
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
            )
          );
        }

        final posts = snapshot.data ?? const <Post>[];
        if (posts.isEmpty) {
          return Center(
            child: RefreshIndicator(
              onRefresh: _reload,
              child: SingleChildScrollView(
                child: Text("Post tidak ditemukan")
              )
            ) ,
          );
        }

        return RefreshIndicator(
          onRefresh: _reload, 
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: ListView(
            physics: AlwaysScrollableScrollPhysics(),
            children: posts.map((item) => ForumPost(post: item)).toList(),
          ),
          ) 
        );
      }
    );
  }
}