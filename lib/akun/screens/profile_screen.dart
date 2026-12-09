import 'package:flutter/material.dart';

import '../account_controller.dart';
import '../models/profile.dart';
import '../services/account_api.dart';
import '../widgets/account_layout.dart';
import '../widgets/account_style.dart';
import 'edit_profile_screen.dart';
import 'remove_account_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.profile, this.account});

  final Profile profile;
  final AccountController? account;

  Future<void> _perform(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } on AccountApiException catch (error) {
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = account;
    final busy = owner?.busy ?? false;
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final joined = profile.joinedAt.toLocal();
    final date = '${months[joined.month - 1]} ${joined.year}';

    return AccountLayout(
      title: owner == null ? 'Profil anggota' : null,
      onRefresh: owner == null
          ? null
          : () => _perform(context, owner.refreshProfile),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountPanel(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: soft,
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 42),
                    child: Text(
                      'Setiap daun punya cerita.',
                      style: heading(21).copyWith(color: primary),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 66,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                top: -36,
                                child: ProfileAvatar(profile, size: 92),
                              ),
                              if (owner != null)
                                Positioned(
                                  right: 0,
                                  top: 6,
                                  child: AccountButton(
                                    'Edit profil',
                                    outline: true,
                                    arrow: false,
                                    onPressed: busy
                                        ? null
                                        : () {
                                            Navigator.of(context).push<void>(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    EditProfileScreen(
                                                      account: owner,
                                                    ),
                                              ),
                                            );
                                          },
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(profile.displayName, style: heading(28)),
                        Text('Tumbuh bersama sejak $date', style: mutedStyle),
                        const SizedBox(height: 18),
                        const Divider(color: line),
                        const SizedBox(height: 12),
                        Text('Tentang saya', style: heading(20)),
                        const SizedBox(height: 8),
                        Text(
                          profile.bio.isNotEmpty
                              ? profile.bio
                              : owner == null
                              ? 'Anggota ini belum menambahkan bio.'
                              : 'Tambahkan bio untuk memperkenalkan dirimu.',
                          style: profile.bio.isEmpty ? mutedStyle : bodyStyle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (owner != null) ...[
            const SizedBox(height: 16),
            AccountLink(
              'Lihat profil publik',
              onTap: busy
                  ? null
                  : () =>
                        Navigator.of(context)
                            .pushNamed('/profil/${profile.userId}'),
            ),
            const SizedBox(height: 12),
            AccountPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Akun pribadi', style: heading(20)),
                  const SizedBox(height: 8),
                  Text(
                    (profile.email ?? '').isNotEmpty
                        ? profile.email!
                        : profile.username ?? '',
                    style: bodyStyle,
                  ),
                  const Text(
                    'Informasi ini hanya terlihat olehmu.',
                    style: fineStyle,
                  ),
                  const SizedBox(height: 16),
                  AccountButton(
                    'Keluar akun',
                    outline: true,
                    arrow: false,
                    busy: busy,
                    onPressed: () => _perform(context, owner.logout),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AccountLink(
              'Hapus akun permanen',
              color: danger,
              onTap: busy
                  ? null
                  : () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => RemoveAccountScreen(account: owner),
                        ),
                      );
                    },
            ),
          ],
        ],
      ),
    );
  }
}

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({
    super.key,
    required this.api,
    required this.userId,
  });

  final AccountApi api;
  final int userId;

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  late Future<Profile> _profile = widget.api.publicProfile(widget.userId);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _profile,
    builder: (context, snapshot) {
      if (snapshot.hasData) return ProfileScreen(profile: snapshot.data!);
      final error = snapshot.error;
      return AccountLayout(
        title: 'Profil anggota',
        child: AccountPanel(
          child: error == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Text(
                      error is AccountApiException && error.statusCode == 404
                          ? 'Profil anggota tidak ditemukan.'
                          : 'Profil tidak dapat dimuat.',
                    ),
                    const SizedBox(height: 12),
                    AccountButton(
                      'Coba lagi',
                      onPressed: () {
                        setState(
                          () => _profile = widget.api.publicProfile(
                            widget.userId,
                          ),
                        );
                      },
                    ),
                  ],
                ),
        ),
      );
    },
  );
}
