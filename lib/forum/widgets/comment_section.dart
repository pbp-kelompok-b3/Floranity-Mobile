import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../akun/account_controller.dart';
import '../data_model/comment.dart';
import '../services/forum_api.dart';
import 'comment_item.dart';

void showCommentSection(
  BuildContext context,
  String postId, {
  required VoidCallback onOpenAccount,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        CommentSection(postId: postId, onOpenAccount: onOpenAccount),
  );
}

class CommentSection extends StatefulWidget {
  const CommentSection({
    super.key,
    required this.postId,
    required this.onOpenAccount,
  });

  final String postId;
  final VoidCallback onOpenAccount;

  @override
  State<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends State<CommentSection> {
  final _form = GlobalKey<FormState>();
  final _controller = TextEditingController();
  late Future<List<Comment>> _comments;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _comments = context.read<ForumApiClient>().getComments(widget.postId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _reload() {
    final comments = context.read<ForumApiClient>().getComments(widget.postId);
    setState(() => _comments = comments);
  }

  Future<void> _sendComment() async {
    if (_sending || !_form.currentState!.validate()) return;
    final api = context.read<ForumApiClient>();
    setState(() => _sending = true);
    try {
      await api.createComment(
        widget.postId,
        Comment(commentBody: _controller.text.trim()),
      );
      if (!mounted) return;
      _controller.clear();
      _reload();
    } on ForumApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select(
      (AccountController account) => account.profile != null,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Material(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Komentar',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: FutureBuilder<List<Comment>>(
                  future: _comments,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.all(16),
                        children: [
                          Text(
                            'Gagal memuat komentar. ${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          Center(
                            child: FilledButton.tonal(
                              onPressed: _reload,
                              child: const Text('Coba Lagi'),
                            ),
                          ),
                        ],
                      );
                    }

                    final comments = snapshot.requireData;
                    return ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: comments.isEmpty ? 1 : comments.length,
                      itemBuilder: (context, index) => comments.isEmpty
                          ? const Center(child: Text('Belum ada komentar'))
                          : Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: CommentItem(comment: comments[index]),
                            ),
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                minimum: const EdgeInsets.all(12),
                child: loggedIn
                    ? Form(
                        key: _form,
                        child: Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _controller,
                                enabled: !_sending,
                                decoration: const InputDecoration(
                                  hintText: 'Beri komentar...',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? 'Komentar tidak boleh kosong.'
                                    : null,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Kirim komentar',
                              onPressed: _sending ? null : _sendComment,
                              icon: const Icon(Icons.send),
                            ),
                          ],
                        ),
                      )
                    : FilledButton.tonal(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onOpenAccount();
                        },
                        child: const Text('Masuk untuk berkomentar'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
