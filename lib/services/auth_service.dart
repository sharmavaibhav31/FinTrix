import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  // Static flag for demo/offline mode
  static bool isMockLoggedIn = false;

  // Sign in with email and password
  Future<AuthResponse> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    // TEMPORARY CREDENTIALS BYPASS
    if (email == "admin@fintrix.com" && password == "admin123") {
      isMockLoggedIn = true;
      return AuthResponse(
        session: null,
        user: User(
          id: 'mock-id',
          appMetadata: {},
          userMetadata: {'username': 'Admin User'},
          aud: 'authenticated',
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
    }

    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Sign up with email, password, and username
  Future<AuthResponse> signUpWithEmailPassword({
    required String email,
    required String password,
    required String username,
  }) async {
    return await Supabase.instance.client.auth.signUp(
      email: email,
      password: password,
      data: {
        'username': username,
      },
    );
  }

  // Sign out
  Future<void> signOut() async {
    isMockLoggedIn = false;
    await _supabase.auth.signOut();
  }

  // Get email of current user
  String? currentUserEmail() {
    if (isMockLoggedIn) return "admin@fintrix.com";
    final user = _supabase.auth.currentUser;
    return user?.email;
  }

  // Get username of current user
  String? currentUsername() {
    if (isMockLoggedIn) return "Admin User";
    final user = _supabase.auth.currentUser;
    return user?.userMetadata?['username'] as String?;
  }

  List getCurrentUserDetails() {
    if (isMockLoggedIn) {
      return ['mock-id', 'admin@fintrix.com', 'Admin User', null];
    }
    final user = _supabase.auth.currentUser;
    final currentUserId = user?.id;
    final currentUserEmail = user?.email;
    final String? currentUsername = user?.userMetadata?['username'] as String?;
    final currentUserIdentities = _supabase.auth.currentUser?.identities;

    return [currentUserId, currentUserEmail, currentUsername, currentUserIdentities];
  }
}
