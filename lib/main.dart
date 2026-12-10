import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/screens/profile_screen.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/akun/services/session_store.dart';
import 'package:floranity_mobile/akun/akun_page.dart';
import 'package:floranity_mobile/forum/forum_page.dart';
import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:floranity_mobile/home/screens/landing_page.dart';
import 'package:floranity_mobile/home/screens/home_page.dart';
import 'package:floranity_mobile/akun/screens/auth_screen.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/schedule/schedule_page.dart';
import 'package:floranity_mobile/navigation/floranity_navigation_bar.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.accountApi, this.sessionStore});

  final AccountApi? accountApi;
  final SessionStore? sessionStore;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      lazy: false,
      create: (_) {
        final api = accountApi ?? AccountApi(DjangoSession());
        final url = api.session.baseUrl;
        return AccountController(
          api,
          sessionStore:
              sessionStore ??
              (accountApi == null ? SecureSessionStore.forMobile(url) : null),
          restoreBrowserSession: kIsWeb && url.origin == Uri.base.origin,
        )..restoreSession();
      },
      child: Provider<ForumApiClient>(
        create: (context) =>
            ForumApiClient(context.read<AccountController>().api.session),
        child: Builder(
          builder: (context) => MaterialApp(
            title: 'Floranity',
            locale: const Locale('id'),
            supportedLocales: const [Locale('id')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xff244d3b),
              ),
              fontFamily: 'DM Sans',
              scaffoldBackgroundColor: KoleksiColors.paper,
              appBarTheme: const AppBarThemeData(
                backgroundColor: KoleksiColors.surface,
                foregroundColor: KoleksiColors.leaf,
                surfaceTintColor: Colors.transparent,
              ),
              useMaterial3: true,
            ),
            home: const LandingPage(),
            routes: {'/app': (_) => const MainNavigationPage()},
            onGenerateRoute: (settings) {
              final path =
                  Uri.tryParse(settings.name ?? '')?.pathSegments ?? [];
              if (path.length != 2 || path.first != 'profil') return null;
              final userId = int.tryParse(path.last);
              if (userId == null || userId < 1) return null;
              final api = context.read<AccountController>().api;
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => PublicProfileScreen(api: api, userId: userId),
              );
            },
          ),
        ),
      ),
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key, this.initialIndex = homeIndex});

  static const homeIndex = 5;
  final int initialIndex;

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  late int _selectedIndex;
  final _collectionKey = GlobalKey<KoleksiPageState>();
  int _createLogRequest = 0;

  static const List<String> _titles = [
    'Koleksi',
    'Jurnal',
    'Forum',
    'Akun',
    'Jadwal',
    'Floranity',
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  void _selectTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _selectedIndex = index);
  }

  void _openCollection({bool catalog = false, bool create = false}) {
    _selectTab(0);
    final collection = _collectionKey.currentState;
    if (catalog) collection?.openCatalog();
    if (create) collection?.addPlant();
    if (!catalog && !create) collection?.showCollection();
  }

  Future<void> _register() async {
    final account = context.read<AccountController>();
    final username = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => AuthScreen(
          account: account,
          register: true,
          onOpenLogin: () {
            if (mounted) _selectTab(3);
          },
        ),
      ),
    );
    if (mounted && username != null) _selectTab(3);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _selectedIndex == MainNavigationPage.homeIndex
          ? null
          : AppBar(title: Text(_titles[_selectedIndex])),
      body: SafeArea(
        top: false,
        bottom: false,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            KoleksiPage(
              key: _collectionKey,
              active: _selectedIndex == 0,
              onOpenAccount: () => _selectTab(3),
            ),
            JournalPage(
              active: _selectedIndex == 1,
              createRequest: _createLogRequest,
              onOpenAccount: () => _selectTab(3),
            ),
            ForumPage(
              active: _selectedIndex == 2,
              onOpenAccount: () => _selectTab(3),
            ),
            const AkunPage(),
            SchedulePage(
              active: _selectedIndex == 4,
              onOpenAccount: () => _selectTab(3),
              onOpenCollection: _openCollection,
            ),
            HomePage(
              active: _selectedIndex == MainNavigationPage.homeIndex,
              onLogin: () => _selectTab(3),
              onRegister: _register,
              onCollection: () => _openCollection(),
              onCatalog: () => _openCollection(catalog: true),
              onAddPlant: () => _openCollection(create: true),
              onJournal: () => _selectTab(1),
              onLogCare: () {
                _createLogRequest++;
                _selectTab(1);
              },
              onSchedule: () => _selectTab(4),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : FloranityNavigationBar(
              selectedTab: _selectedIndex,
              onTabSelected: _selectTab,
            ),
    );
  }
}
