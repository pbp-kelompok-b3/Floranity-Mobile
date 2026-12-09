import 'package:floranity_mobile/forum/services/forum_api.dart';
import 'package:flutter/material.dart';

class AuthState extends ChangeNotifier {
  AuthState({required this._forumApiClient});

  final ForumApiClient _forumApiClient;
  Map<String, dynamic>? _user;

  Map<String,dynamic>? get user => _user;
  bool get isLoggedIn => _user != null;

  Future<void> login(String username, String password) async {
    _user = await _forumApiClient.login(username, password);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _forumApiClient.logout();
    } finally {
      _user = null;
      notifyListeners();
    }
  }

}