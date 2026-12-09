import 'package:flutter/material.dart';

import 'account_style.dart';

class AccountLayout extends StatelessWidget {
  const AccountLayout({
    super.key,
    required this.child,
    this.title,
    this.onRefresh,
    this.canPop = true,
    this.onBack,
  });

  final Widget child;
  final String? title;
  final Future<void> Function()? onRefresh;
  final bool canPop;
  final VoidCallback? onBack;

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

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack?.call();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: onBack == null ? null : BackButton(onPressed: onBack),
          title: Text(title!, style: heading(23)),
          backgroundColor: const Color(0xFFF7F7EF),
          foregroundColor: primary,
        ),
        body: SafeArea(child: body),
      ),
    );
  }
}
