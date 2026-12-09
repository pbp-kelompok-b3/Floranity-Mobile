import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:floranity_mobile/main.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  static const Color _paper = Color(0xFFF7F7F2);
  static const Color _sageSurface = Color(0xFFE3EDE2);
  static const Color _leaf = Color(0xFF244D3B);
  static const Color _leafAccent = Color(0xFF567A55);
  static const Color _ink = Color(0xFF1E3026);
  static const Color _muted = Color(0xFF5E6E62);
  static const Color _border = Color(0x1C244D3B);
  static const Color _warmPillBg = Color(0xFFFBF0CA);
  static const Color _warmPillText = Color(0xFF8A6512);

  static const int _pageCount = 3;

  final PageController _controller = PageController();
  int _currentPage = 0;

  bool get _isLastPage => _currentPage == _pageCount - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _enterApp({int initialTab = 0}) {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => MainNavigationPage(initialIndex: initialTab),
        transitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
      ),
    );
  }

  void _goToPage(int index) {
    final target = index.clamp(0, _pageCount - 1);
    _controller.animateToPage(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _currentPage == 1 ? _sageSurface : _paper;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isShortScreen = screenHeight < 620;

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        color: bgColor,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  isShortScreen ? 8 : 14,
                  20,
                  isShortScreen ? 14 : 22,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SegmentedProgressBar(
                      count: _pageCount,
                      currentIndex: _currentPage,
                      activeColor: _leaf,
                      inactiveColor: const Color(0x28244D3B),
                      onSelect: _goToPage,
                    ),
                    SizedBox(height: isShortScreen ? 2 : 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IgnorePointer(
                          ignoring: _currentPage == 0,
                          child: ExcludeSemantics(
                            excluding: _currentPage == 0,
                            child: AnimatedOpacity(
                              opacity: _currentPage == 0 ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOut,
                              child: AnimatedSlide(
                                offset: _currentPage == 0
                                    ? const Offset(-0.08, 0)
                                    : Offset.zero,
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutCubic,
                                child: Image.asset(
                                  'assets/landing/floranity.png',
                                  height: 24,
                                  semanticLabel: _currentPage > 0
                                      ? 'Floranity'
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _enterApp(initialTab: 3),
                          style: TextButton.styleFrom(
                            foregroundColor: _leaf,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Sign in',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              fontVariations: [FontVariation('wght', 600)],
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: isShortScreen ? 6 : 10),
                    Expanded(
                      child: ScrollConfiguration(
                        behavior: const MaterialScrollBehavior().copyWith(
                          dragDevices: {
                            PointerDeviceKind.touch,
                            PointerDeviceKind.mouse,
                            PointerDeviceKind.trackpad,
                          },
                        ),
                        child: PageView.builder(
                          controller: _controller,
                          itemCount: _pageCount,
                          onPageChanged: (index) {
                            setState(() => _currentPage = index);
                          },
                          itemBuilder: (context, index) {
                            final isActive = index == _currentPage;
                            switch (index) {
                              case 0:
                                return _SubtleReveal(
                                  key: ValueKey(
                                    'slide-0-${isActive ? _currentPage : -1}',
                                  ),
                                  enabled: isActive,
                                  child: const _WelcomeSlide(),
                                );
                              case 1:
                                return _SubtleReveal(
                                  key: ValueKey(
                                    'slide-1-${isActive ? _currentPage : -1}',
                                  ),
                                  enabled: isActive,
                                  child: const _CollectionSlide(),
                                );
                              default:
                                return _SubtleReveal(
                                  key: ValueKey(
                                    'slide-2-${isActive ? _currentPage : -1}',
                                  ),
                                  enabled: isActive,
                                  child: const _GetStartedSlide(),
                                );
                            }
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: isShortScreen ? 10 : 16),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: FilledButton(
                              onPressed: () => _enterApp(initialTab: MainNavigationPage.homeIndex),
                              style: FilledButton.styleFrom(
                                backgroundColor: _leaf,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Start your plant Journey',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  fontVariations: [FontVariation('wght', 600)],
                                ),
                              ),
                            ),
                          ),
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          child: _isLastPage
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.only(left: 10),
                                  child: SizedBox(
                                    width: 52,
                                    height: 52,
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          _goToPage(_currentPage + 1),
                                      style: OutlinedButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        backgroundColor: const Color(
                                          0xBFFFFFFF,
                                        ),
                                        foregroundColor: _leaf,
                                        side: const BorderSide(
                                          color: Color(0x2E244D3B),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      child: const Tooltip(
                                        message: 'Next slide',
                                        child: Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SegmentedProgressBar extends StatelessWidget {
  const _SegmentedProgressBar({
    required this.count,
    required this.currentIndex,
    required this.activeColor,
    required this.inactiveColor,
    required this.onSelect,
  });

  final int count;
  final int currentIndex;
  final Color activeColor;
  final Color inactiveColor;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => onSelect(i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    height: 3,
                    color: inactiveColor,
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      width: i <= currentIndex ? 500 : 0,
                      height: 3,
                      color: activeColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SubtleReveal extends StatelessWidget {
  const _SubtleReveal({super.key, required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled || MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      builder: (context, value, widgetChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 10),
            child: widgetChild,
          ),
        );
      },
      child: child,
    );
  }
}

class _WelcomeSlide extends StatelessWidget {
  const _WelcomeSlide();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 430;
        final logoHeight = (constraints.maxHeight * (isCompact ? 0.30 : 0.34))
            .clamp(108.0, 185.0);

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 20 : 28,
                vertical: isCompact ? 24 : 36,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0x0F244D3B)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D1E3625),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/landing/logo_title.png',
                    height: logoHeight,
                    fit: BoxFit.contain,
                    semanticLabel: 'Floranity',
                  ),
                  SizedBox(height: isCompact ? 18 : 28),
                  Semantics(
                    header: true,
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: isCompact ? 21 : 24,
                          height: 1.18,
                          letterSpacing: -0.5,
                          fontWeight: FontWeight.w700,
                          fontVariations: const [FontVariation('wght', 700)],
                        ),
                        children: const [
                          TextSpan(
                            text: 'Precise care.\n',
                            style: TextStyle(color: _LandingPageState._leaf),
                          ),
                          TextSpan(
                            text: 'Effortless growth.',
                            style: TextStyle(
                              color: _LandingPageState._leafAccent,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  SizedBox(height: isCompact ? 10 : 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 265),
                    child: Text(
                      'Plant care that adapts to the weather, with a community to help you grow.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isCompact ? 13.5 : 14.5,
                        height: 1.5,
                        color: _LandingPageState._muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CollectionSlide extends StatelessWidget {
  const _CollectionSlide();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 460;

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Your little jungle.\nAll in one place.',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: isCompact ? 24 : 30,
                          height: 1.1,
                          letterSpacing: -0.8,
                          color: _LandingPageState._leaf,
                          fontWeight: FontWeight.w700,
                          fontVariations: const [FontVariation('wght', 700)],
                        ),
                      ),
                    ),
                    SizedBox(height: isCompact ? 6 : 10),
                    Text(
                      'Keep your plants, care history and growing notes together.',
                      style: TextStyle(
                        fontSize: isCompact ? 13.5 : 14.5,
                        height: 1.45,
                        color: _LandingPageState._muted,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isCompact ? 12 : 18),
                Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(isCompact ? 13 : 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: _LandingPageState._border),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0A1E3625),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text(
                                'My collection',
                                style: TextStyle(
                                  fontFamily: 'Manrope',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: _LandingPageState._leaf,
                                  fontVariations: [FontVariation('wght', 700)],
                                ),
                              ),
                              Text(
                                '8 plants',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: _LandingPageState._muted,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isCompact ? 10 : 14),
                          _CollectionPreviewRow(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                'assets/landing/monstera.jpg',
                                width: 42,
                                height: 42,
                                fit: BoxFit.cover,
                                semanticLabel: 'Foto tanaman koleksi',
                              ),
                            ),
                            topBarWidth: 88,
                            bottomBarWidth: 62,
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _LandingPageState._warmPillBg,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                'Water today',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _LandingPageState._warmPillText,
                                  fontVariations: [FontVariation('wght', 600)],
                                ),
                              ),
                            ),
                          ),
                          const _PreviewDivider(),
                          const _CollectionPreviewRow(
                            topBarWidth: 104,
                            bottomBarWidth: 144,
                            trailingLabel: 'Indoor',
                          ),
                          const _PreviewDivider(),
                          const _CollectionPreviewRow(
                            topBarWidth: 74,
                            bottomBarWidth: 120,
                            trailingLabel: 'Terrace',
                          ),
                          const _PreviewDivider(),
                          const _CollectionPreviewRow(
                            topBarWidth: 68,
                            bottomBarWidth: 108,
                            trailingLabel: 'Balcony',
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isCompact ? 10 : 12),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 14 : 16,
                        vertical: isCompact ? 12 : 14,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F6F1),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _LandingPageState._border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Journal · 20 Nov 2026',
                            style: TextStyle(
                              fontSize: 12,
                              color: _LandingPageState._muted,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'A new leaf starts to open, healthy and bright green.',
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: isCompact ? 14.5 : 15.5,
                              height: 1.32,
                              color: _LandingPageState._leaf,
                              fontWeight: FontWeight.w700,
                              fontVariations: const [
                                FontVariation('wght', 700),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CollectionPreviewRow extends StatelessWidget {
  const _CollectionPreviewRow({
    this.leading,
    required this.topBarWidth,
    required this.bottomBarWidth,
    this.trailing,
    this.trailingLabel,
  });

  final Widget? leading;
  final double topBarWidth;
  final double bottomBarWidth;
  final Widget? trailing;
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 12)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SkeletonBar(width: topBarWidth, height: 9),
              const SizedBox(height: 6),
              _SkeletonBar(width: bottomBarWidth, height: 8),
            ],
          ),
        ),
        const SizedBox(width: 10),
        if (trailing != null)
          trailing!
        else if (trailingLabel != null)
          Text(
            trailingLabel!,
            style: const TextStyle(
              fontSize: 12,
              color: _LandingPageState._muted,
            ),
          ),
      ],
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFDCDFD9),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}

class _PreviewDivider extends StatelessWidget {
  const _PreviewDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Divider(height: 1, thickness: 1, color: Color(0x12244D3B)),
    );
  }
}

class _GetStartedSlide extends StatelessWidget {
  const _GetStartedSlide();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 460;
        final photoHeight = (constraints.maxHeight * (isCompact ? 0.42 : 0.47))
            .clamp(165.0, 310.0);

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: photoHeight,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/landing/monstera.jpg',
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, 0.25),
                        semanticLabel: 'Monstera dalam pot keramik',
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xEBFFFFFF),
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x141E3625),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Text(
                            'Depok · 31°C',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _LandingPageState._leaf,
                              fontVariations: [FontVariation('wght', 600)],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xF5FFFFFF),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x181E3625),
                                blurRadius: 14,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: _LandingPageState._warmPillBg,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.water_drop_outlined,
                                  color: _LandingPageState._warmPillText,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Monty is ready for a drink',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: _LandingPageState._ink,
                                        fontVariations: [
                                          FontVariation('wght', 700),
                                        ],
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'A little extra care on a warm day.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _LandingPageState._muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: isCompact ? 14 : 20),
              Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: isCompact ? 26 : 33,
                      height: 1.06,
                      letterSpacing: -0.9,
                      fontWeight: FontWeight.w700,
                      fontVariations: const [FontVariation('wght', 700)],
                    ),
                    children: const [
                      TextSpan(
                        text: 'Let good\n',
                        style: TextStyle(color: _LandingPageState._leaf),
                      ),
                      TextSpan(
                        text: 'things grow.',
                        style: TextStyle(color: _LandingPageState._leafAccent),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: isCompact ? 8 : 12),
              Text(
                'Your next chapter starts with a plant. Give it a little care. See where it takes you.',
                style: TextStyle(
                  fontSize: isCompact ? 13.5 : 14.5,
                  height: 1.48,
                  color: _LandingPageState._muted,
                ),
              ),
              Divider(
                color: const Color(0x18244D3B),
                height: isCompact ? 18 : 24,
              ),
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: isCompact ? 13 : 13.5,
                    height: 1.45,
                    color: _LandingPageState._muted,
                  ),
                  children: const [
                    TextSpan(
                      text: 'Grow better, together.',
                      style: TextStyle(
                        color: _LandingPageState._leaf,
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
                      ),
                    ),
                    TextSpan(
                      text: ' Find advice and share your progress with fellow plant people.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
