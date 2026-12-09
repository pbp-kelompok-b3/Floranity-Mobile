import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/screens/profile_screen.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/akun/akun_page.dart';
import 'package:floranity_mobile/forum/forum_page.dart';
import 'package:floranity_mobile/home/screens/landing_page.dart';
import 'package:floranity_mobile/home/screens/home_page.dart';
import 'package:floranity_mobile/akun/screens/auth_screen.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/schedule/schedule_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.accountApi});

  final AccountApi? accountApi;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          AccountController(accountApi ?? AccountApi(DjangoSession())),
      child: Builder(
        builder: (context) => MaterialApp(
          title: 'Floranity',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xff244d3b),
            ),
            fontFamily: 'DM Sans',
            navigationBarTheme: const NavigationBarThemeData(
              backgroundColor: Color(0xfffbfcf8),
              indicatorColor: Color(0xffdfeccf),
              height: 68,
            ),
            useMaterial3: true,
          ),
          home: const LandingPage(),
          routes: {'/app': (_) => const MainNavigationPage()},
          onGenerateRoute: (settings) {
            final path = Uri.tryParse(settings.name ?? '')?.pathSegments ?? [];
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
        builder: (_) => AuthScreen(account: account, register: true),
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
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          KoleksiPage(key: _collectionKey, active: _selectedIndex == 0),
          JournalPage(
            active: _selectedIndex == 1,
            createRequest: _createLogRequest,
            onOpenAccount: () => _selectTab(3),
          ),
          const ForumPage(),
          const AkunPage(),
          SchedulePage(
            active: _selectedIndex == 4,
            onOpenAccount: () => _selectTab(3),
            onOpenCollection: () => _selectTab(0),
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
            onForum: () => _selectTab(2),
            onSchedule: () => _selectTab(4),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.local_florist_outlined),
            selectedIcon: Icon(Icons.local_florist),
            label: 'Koleksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            selectedIcon: Icon(Icons.book),
            label: 'Jurnal',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum),
            label: 'Forum',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Akun',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Jadwal',
          ),
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
        ],
      ),
    );
  }
}
