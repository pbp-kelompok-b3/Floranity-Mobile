import 'package:flutter/material.dart';

import 'account_style.dart';

class AccountLayout extends StatelessWidget {
  const AccountLayout({
    super.key,
    required this.child,
    this.title,
    this.onRefresh,
  });

  final Widget child;
  final String? title;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: DefaultTextStyle(style: bodyStyle, child: child),
        ),
      ),
    );
    final body = ColoredBox(
      color: const Color(0xFFF7F7EF),
      child: onRefresh == null
          ? content
          : RefreshIndicator(onRefresh: onRefresh!, child: content),
    );
    if (title == null) return SizedBox.expand(child: body);

    return Scaffold(
      appBar: AppBar(
        title: Text(title!, style: heading(23)),
        backgroundColor: const Color(0xFFF7F7EF),
        foregroundColor: primary,
      ),
      body: SafeArea(child: body),
    );
  }
}
