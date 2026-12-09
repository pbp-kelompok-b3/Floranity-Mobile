import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../akun/account_controller.dart';
import '../../akun/models/profile.dart';
import '../../akun/services/django_session.dart';
import '../../journal/journal_api.dart';
import '../../journal/models/journal_data.dart';
import '../../koleksi/services/koleksi_api_client.dart';
import '../../schedule/schedule_api.dart';
import '../theme/home_theme.dart';
import '../widgets/catalog_preview.dart';
import '../widgets/guest_banner.dart';
import '../widgets/home_greeting.dart';
import '../widgets/home_layout.dart';
import '../widgets/home_panel.dart';
import '../widgets/home_quick_actions.dart';
import '../widgets/recent_activity.dart';
import '../widgets/today_care_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.active,
    required this.onLogin,
    required this.onRegister,
    required this.onCollection,
    required this.onCatalog,
    required this.onAddPlant,
    required this.onJournal,
    required this.onLogCare,
    required this.onForum,
    required this.onSchedule,
  });

  final bool active;
  final VoidCallback onLogin, onRegister, onCollection, onCatalog, onAddPlant;
  final VoidCallback onJournal, onLogCare, onForum, onSchedule;

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountController>();
    final profile = account.profile;
    if (profile == null) {
      return HomeLayout(
        children: [
          const HomeGreeting(greeting: 'Selamat datang di Floranity'),
          GuestBanner(onLogin: onLogin, onRegister: onRegister),
          const HomeHeading('Jelajahi Floranity'),
          HomeQuickActions(
            actions: [
              (
                icon: Icons.yard_outlined,
                label: 'Katalog Spesies',
                description: 'Panduan merawat tanaman',
                onTap: onCatalog,
              ),
              (
                icon: Icons.forum_outlined,
                label: 'Forum Komunitas',
                description: 'Diskusi dan observasi',
                onTap: onForum,
              ),
            ],
          ),
          if (active)
            CatalogPreview(session: account.api.session, onCatalog: onCatalog),
        ],
      );
    }

    final session = account.api.session;
    return _Dashboard(
      key: ValueKey((session, session.revision, profile.userId)),
      profile: profile,
      session: session,
      home: this,
    );
  }
}

class _Dashboard extends StatefulWidget {
  const _Dashboard({
    super.key,
    required this.profile,
    required this.session,
    required this.home,
  });

  final Profile profile;
  final DjangoSession session;
  final HomePage home;

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  Future<int>? _plants;
  Future<List<JournalEntry>>? _logs;
  Future<List<ScheduleEntry>>? _schedule;

  @override
  void initState() {
    super.initState();
    if (widget.home.active) _load();
  }

  @override
  void didUpdateWidget(covariant _Dashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.home.active && !oldWidget.home.active) _load();
  }

  Future<void> _load() async {
    final session = widget.session;
    final plants = KoleksiApiClient(session)
        .fetchKoleksi()
        .then((items) => items.length);
    final logs = JournalApi(session)
        .logs(const {})
        .then(
          (items) =>
              [...items]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt)),
        );
    final schedule = ScheduleApi(session).load(days: 1, status: 'active');
    _plants = plants;
    _logs = logs;
    _schedule = schedule;
    // FutureBuilders render independent errors. Wait for all requests on pull-to-refresh.
    await Future.wait<Object>([plants, logs, schedule])
        .then<void>((_) {}, onError: (Object _, StackTrace _) {});
  }

  Future<void> _refresh() {
    late Future<void> pending;
    setState(() => pending = _load());
    return pending;
  }

  String _count(AsyncSnapshot<Object> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) return 'Memuat…';
    if (snapshot.hasError) return 'Gagal dimuat';
    return switch (snapshot.data) {
      final int count => '$count',
      final List<JournalEntry> items => '${items.length}',
      _ => '—',
    };
  }

  String _weather(AsyncSnapshot<List<ScheduleEntry>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return 'Memuat cuaca…';
    }
    for (final entry in snapshot.data ?? const <ScheduleEntry>[]) {
      if (entry.temperature == null && entry.rainfall == null) continue;
      return [
        if (entry.temperature case final value?)
          'Maks. ${value.toStringAsFixed(0)} °C',
        if (entry.rainfall case final value?)
          '${value.toStringAsFixed(1)} mm hujan',
      ].join(' · ');
    }
    return 'Cuaca lokal belum tersedia';
  }

  @override
  Widget build(BuildContext context) {
    final home = widget.home;
    final username = widget.profile.username?.trim() ?? '';
    final name = widget.profile.displayName.trim();
    final greeting = username.isNotEmpty
        ? 'Halo, @$username'
        : name.isNotEmpty
        ? 'Halo, $name'
        : 'Halo!';
    return FutureBuilder<List<ScheduleEntry>>(
      future: _schedule,
      builder: (context, schedule) => FutureBuilder<List<JournalEntry>>(
        future: _logs,
        builder: (context, logs) => FutureBuilder<int>(
          future: _plants,
          builder: (context, plants) => HomeLayout(
            onRefresh: _refresh,
            children: [
              HomeGreeting(
                greeting: greeting,
                weather: _weather(schedule),
                initials: widget.profile.initials,
                onAccount: home.onLogin,
              ),
              TodayCareCard(
                snapshot: schedule,
                onLog: home.onLogCare,
                onSchedule: home.onSchedule,
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: HomeStatCard(
                      label: 'Total Koleksi',
                      value: _count(plants),
                      icon: Icons.local_florist_outlined,
                      onTap: home.onCollection,
                    ),
                  ),
                  const SizedBox(width: HomeTheme.gridSpacing),
                  Expanded(
                    child: HomeStatCard(
                      label: 'Catatan Tumbuh',
                      value: _count(logs),
                      icon: Icons.book_outlined,
                      onTap: home.onJournal,
                    ),
                  ),
                ],
              ),
              if (schedule.hasError || logs.hasError || plants.hasError)
                OutlinedButton(
                  onPressed: _refresh,
                  child: const Text('Muat ulang beranda'),
                ),
              const HomeHeading('Akses cepat'),
              HomeQuickActions(
                actions: [
                  (
                    icon: Icons.add,
                    label: 'Tambah Tanaman',
                    description: null,
                    onTap: home.onAddPlant,
                  ),
                  (
                    icon: Icons.edit_note_outlined,
                    label: 'Catat Perawatan',
                    description: null,
                    onTap: home.onLogCare,
                  ),
                  (
                    icon: Icons.yard_outlined,
                    label: 'Katalog Spesies',
                    description: null,
                    onTap: home.onCatalog,
                  ),
                  (
                    icon: Icons.forum_outlined,
                    label: 'Forum & Observasi',
                    description: null,
                    onTap: home.onForum,
                  ),
                ],
              ),
              RecentActivity(snapshot: logs, onViewAll: home.onJournal),
            ],
          ),
        ),
      ),
    );
  }
}
