import 'package:flutter/material.dart';

class FloranityNavigationBar extends StatelessWidget {
  const FloranityNavigationBar({
    super.key,
    required this.selectedTab,
    required this.onTabSelected,
  });

  final int selectedTab;
  final ValueChanged<int> onTabSelected;

  // Display order is independent of the shell's tab indices.
  static const _tabs = [
    (5, 'Beranda', Icons.home_outlined, Icons.home_rounded),
    (0, 'Koleksi', Icons.local_florist_outlined, Icons.local_florist_rounded),
    (4, 'Jadwal', Icons.calendar_today_outlined, Icons.calendar_today_rounded),
    (1, 'Jurnal', Icons.menu_book_outlined, Icons.menu_book_rounded),
    (2, 'Forum', Icons.forum_outlined, Icons.forum_rounded),
    (3, 'Akun', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  static const _leaf = Color(0xFF244D3B);
  static const _muted = Color(0xFF4C5C53);
  static const _radius = BorderRadius.all(Radius.circular(24));

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final gutter = constraints.maxWidth >= 344 ? 12.0 : 0.0;
        final availableWidth = (constraints.maxWidth - gutter * 2).clamp(
          0.0,
          600.0,
        );
        final showLabels =
            MediaQuery.textScalerOf(context).scale(11) / 11 <=
            availableWidth / 288;
        return Padding(
          padding: EdgeInsets.fromLTRB(gutter, 4, gutter, 8),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Material(
                color: const Color(0xFFFCFDF9),
                elevation: 3,
                shadowColor: const Color(0x26244D3B),
                shape: const RoundedRectangleBorder(
                  borderRadius: _radius,
                  side: BorderSide(color: Color(0xFFE0E8DB)),
                ),
                clipBehavior: Clip.antiAlias,
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    iconTheme: WidgetStateProperty.resolveWith(
                      (states) => IconThemeData(
                        size: 22,
                        color: states.contains(WidgetState.selected)
                            ? _leaf
                            : _muted,
                      ),
                    ),
                  ),
                  child: NavigationBar(
                    height: showLabels ? 68 : 56,
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    indicatorColor: const Color(0xFFDFEBCF),
                    labelBehavior: showLabels
                        ? NavigationDestinationLabelBehavior.alwaysShow
                        : NavigationDestinationLabelBehavior.alwaysHide,
                    labelTextStyle: WidgetStateProperty.resolveWith((states) {
                      final selected = states.contains(WidgetState.selected);
                      return TextStyle(
                        color: selected ? _leaf : _muted,
                        fontSize: 11,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      );
                    }),
                    selectedIndex: _tabs.indexWhere(
                      (tab) => tab.$1 == selectedTab,
                    ),
                    onDestinationSelected: (index) =>
                        onTabSelected(_tabs[index].$1),
                    destinations: [
                      for (final (_, label, icon, selectedIcon) in _tabs)
                        NavigationDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(selectedIcon),
                          label: label,
                          tooltip: label,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
