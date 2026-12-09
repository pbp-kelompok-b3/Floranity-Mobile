import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';
import '../theme/home_theme.dart';

class HomeLayout extends StatelessWidget {
  const HomeLayout({super.key, required this.children, this.onRefresh});

  final List<Widget> children;
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: HomeTheme.pagePadding,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: HomeTheme.contentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final child in children)
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: HomeTheme.sectionSpacing,
                    ),
                    child: child,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
    return ColoredBox(
      color: KoleksiColors.paper,
      child: SafeArea(
        top: false,
        child: onRefresh == null
            ? list
            : RefreshIndicator(onRefresh: onRefresh!, child: list),
      ),
    );
  }
}
