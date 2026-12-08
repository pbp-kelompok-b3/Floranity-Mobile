import 'package:flutter/material.dart';
import 'package:floranity_mobile/forum/widgets/forum_feed_tab.dart';

enum ForumFeedType { homePage, myPost, likedPost, bookmarkedPost }

class ForumPage extends StatelessWidget {
  const ForumPage({super.key, this.onOpenCatalog});

  final VoidCallback? onOpenCatalog;

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 4, 
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: .start,
            tabs: [
              Tab(text: 'Beranda'),
              Tab(text: 'Post Saya'),
              Tab(text: 'Post Disukai'),
              Tab(text: 'Post Tersimpan'),
            ]
          ),
          Expanded(child: TabBarView(
            children: [
              ForumFeedTab(type: ForumFeedType.homePage),
              ForumFeedTab(type: ForumFeedType.myPost),
              ForumFeedTab(type: ForumFeedType.likedPost),
              ForumFeedTab(type: ForumFeedType.bookmarkedPost)
            ]
            )
          )
        ],
      )
    );
  }
}
