import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../../../shared/models/models.dart';

class AuthState {
  const AuthState({this.token, this.user});
  final String? token;
  final UserInfo? user;

  bool get isAuthenticated => token != null && token!.isNotEmpty;

  AuthState copyWith({String? token, UserInfo? user}) =>
      AuthState(token: token ?? this.token, user: user ?? this.user);
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final repo = ref.read(authRepositoryProvider);
    final t = repo.token;
    return AuthState(token: t);
  }

  Future<void> refreshFromStorage() async {
    final repo = ref.read(authRepositoryProvider);
    final t = repo.token;
    if (t == null || t.isEmpty) {
      state = const AuthState();
      return;
    }
    try {
      final user = await repo.me();
      state = AuthState(token: t, user: user);
    } catch (_) {
      state = AuthState(token: t);
    }
  }

  Future<void> login(String email, String password) async {
    final repo = ref.read(authRepositoryProvider);
    final token = await repo.login(email, password);
    try {
      final user = await repo.me();
      state = AuthState(token: token, user: user);
    } catch (_) {
      state = AuthState(token: token);
    }
  }

  Future<void> loadUser() async {
    final repo = ref.read(authRepositoryProvider);
    if (repo.token == null) return;
    try {
      final user = await repo.me();
      state = state.copyWith(user: user);
    } catch (_) {}
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState();
  }
}
