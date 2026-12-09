import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../akun/account_controller.dart';
import 'screens/post_creation.dart';
import 'services/forum_api.dart';
import 'widgets/forum_feed_tab.dart';

class ForumPage extends StatefulWidget {
  const ForumPage({
    super.key,
    required this.active,
    required this.onOpenAccount,
  });

  final bool active;
  final VoidCallback onOpenAccount;

  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  int _feedRevision = 0;

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();
    final profileId = context.select(
      (AccountController account) => account.profile?.userId,
    );
    final loggedIn = profileId != null;

    return DefaultTabController(
      key: ValueKey(profileId),
      length: 4,
      child: Scaffold(
        body: Column(
          children: [
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Beranda'),
                Tab(text: 'Post Saya'),
                Tab(text: 'Post Disukai'),
                Tab(text: 'Post Tersimpan'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final type in ForumFeedType.values)
                    if (loggedIn || type == ForumFeedType.homePage)
                      ForumFeedTab(
                        key: ValueKey((type, _feedRevision)),
                        type: type,
                        onChanged: _refreshFeeds,
                        onOpenAccount: widget.onOpenAccount,
                      )
                    else
                      Center(
                        child: FilledButton.tonal(
                          onPressed: widget.onOpenAccount,
                          child: const Text('Masuk ke Akun'),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          heroTag: 'forum-create-post',
          tooltip: 'Buat post',
          onPressed: loggedIn ? _openPostCreation : widget.onOpenAccount,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  void _refreshFeeds() {
    if (mounted) setState(() => _feedRevision++);
  }

  Future<void> _openPostCreation() async {
    final created = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const PostCreation()));
    if (created == true) _refreshFeeds();
  }
}
