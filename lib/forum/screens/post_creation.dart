import 'package:floranity_mobile/forum/data_model/post.dart';
import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class PostCreation extends StatefulWidget {
  const PostCreation({super.key});

  @override
  State<PostCreation> createState() => _PostCreationState();
}

class _PostCreationState extends State<PostCreation> {
  final _postTitleController = TextEditingController();
  final _postBodyController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  PostTag _selectedTag = PostTag.question;

  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _createPost() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      Post newPost = Post(
        postTitle: _postTitleController.text.trim(),
        postBody: _postBodyController.text.trim(),
        tag: _selectedTag,
      );

      await context.read<ForumApiClient>().createPost(newPost);
      if (!mounted) return;

      Navigator.of(context).pop(true);
    } on ForumApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _postTitleController.dispose();
    _postBodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Buat Post")),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Field Judul Post
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: TextFormField(
                    controller: _postTitleController,
                    maxLength: 250,
                    decoration: InputDecoration(
                      hintText: "Judul post",
                      labelText: "Judul Post",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5.0),
                      ),
                    ),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? "Judul post tidak boleh kosong"
                        : null,
                  ),
                ),

                // Field Body Post
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: TextFormField(
                    controller: _postBodyController,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: "Isi konten post",
                      labelText: "Isi Konten Post",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5.0),
                      ),
                    ),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? "Isi konten post tidak boleh kosong"
                        : null,
                  ),
                ),

                // Field Post Tag Choices
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: DropdownButtonFormField<PostTag>(
                    decoration: InputDecoration(
                      labelText: "Tag Post",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5.0),
                      ),
                    ),
                    initialValue: _selectedTag,
                    items: PostTag.values
                        .map(
                          (t) =>
                              DropdownMenuItem(value: t, child: Text(t.label)),
                        )
                        .toList(),
                    onChanged: (t) => setState(() => _selectedTag = t!),
                  ),
                ),

                // Menampilkan pesan error
                if (_errorMessage != null) ...[
                  SizedBox(height: 12.0),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                SizedBox(height: 16.0),

                // Tombol Submit
                FilledButton(
                  onPressed: _isLoading ? null : _createPost,
                  style: const ButtonStyle(
                    backgroundColor: WidgetStatePropertyAll(
                      Color.fromARGB(255, 20, 59, 48),
                    ),
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(vertical: 10.0, horizontal: 16.0),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text("Buat Post"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
