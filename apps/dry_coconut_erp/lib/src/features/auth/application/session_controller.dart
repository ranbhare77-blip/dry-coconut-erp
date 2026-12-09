import 'package:erp_core/erp_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/repository/repository_provider.dart';

/// The local users and the person currently signed in.
final class SessionState {
  const SessionState({this.users = const <AppUser>[], this.currentUser});

  final List<AppUser> users;
  final AppUser? currentUser;

  bool get needsOwner => users.isEmpty;
  bool get isSignedIn => currentUser != null;

  SessionState copyWith({
    List<AppUser>? users,
    AppUser? currentUser,
    bool clearCurrentUser = false,
  }) {
    return SessionState(
      users: users ?? this.users,
      currentUser: clearCurrentUser ? null : currentUser ?? this.currentUser,
    );
  }
}

/// Loads the user list, then tracks the signed-in user for this app session.
final sessionControllerProvider =
    AsyncNotifierProvider<SessionController, SessionState>(
      SessionController.new,
    );

/// Read only inside authenticated pages and guarded actions.
final currentUserProvider = Provider<AppUser>((ref) {
  final session = ref.watch(sessionControllerProvider);
  final user = session.valueOrNull?.currentUser;
  if (user == null) {
    throw StateError('currentUserProvider was read without a signed-in user.');
  }
  return user;
});

/// Feature gate for navigation items and action buttons.
final canProvider = Provider.family<bool, AppPermission>((ref, permission) {
  final session = ref.watch(sessionControllerProvider);
  return session.valueOrNull?.currentUser?.can(permission) ?? false;
});

class SessionController extends AsyncNotifier<SessionState> {
  ErpRepository get _repository => ref.read(erpRepositoryProvider);

  @override
  Future<SessionState> build() async {
    final repository = ref.watch(erpRepositoryProvider);
    await repository.initialize();
    final users = await repository.listUsers();
    return SessionState(users: users);
  }

  Future<void> refreshUsers() async {
    final users = await _repository.listUsers();
    final current = state.valueOrNull;
    state = AsyncData(
      SessionState(users: users, currentUser: current?.currentUser),
    );
  }

  Future<AppUser> createOwner({
    required String name,
    required String pin,
  }) async {
    state = const AsyncLoading<SessionState>().copyWithPrevious(state);
    try {
      final owner = await _repository.createOwner(name: name, pin: pin);
      final users = await _repository.listUsers();
      state = AsyncData(SessionState(users: users, currentUser: owner));
      return owner;
    } catch (error, stackTrace) {
      state = AsyncError<SessionState>(
        error,
        stackTrace,
      ).copyWithPrevious(state);
      rethrow;
    }
  }

  Future<AppUser> signIn({required String userId, required String pin}) async {
    final user = await _repository.signIn(userId: userId, pin: pin);
    final users = await _repository.listUsers();
    state = AsyncData(SessionState(users: users, currentUser: user));
    return user;
  }

  Future<void> signOut() async {
    final user = state.valueOrNull?.currentUser;
    if (user != null) {
      try {
        await _repository.recordSignOut(user);
      } on Object {
        // Signing out must never trap the user in the app.
      }
    }
    final users = await _repository.listUsers();
    state = AsyncData(SessionState(users: users));
  }
}
