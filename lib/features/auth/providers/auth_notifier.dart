import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/analytics/analytics_service.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/notifications/push_service.dart';
import '../data/auth_repository.dart';
import '../data/social_sign_in_service.dart';
import '../domain/auth_user.dart';
import '../domain/login_request.dart';
import '../domain/register_employee_request.dart';
import '../domain/register_logistics_request.dart';
import '../domain/register_supplier_request.dart';
import '../domain/user_role.dart';
import '../domain/user_status.dart';
import 'auth_state.dart';
import '../../onboarding/providers/onboarding_profile_flush.dart';

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    ref.listen(sessionInvalidationProvider, (previous, next) {
      if (state is AuthAuthenticated) {
        state = const AuthUnauthenticated();
      }
    });
    return const AuthInitial();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  String? _webOnlyMessage(AuthUser user) {
    if (user.role == UserRole.admin) {
      return 'This app is for employees. Please sign in on the Pantri Admin '
          'web portal.';
    }
    if (user.role == UserRole.employer) {
      return 'This app is for employees. Please sign in on the Pantri Employer '
          'web portal.';
    }
    return null;
  }

  Future<void> bootstrap() async {
    state = const AuthLoading();
    try {
      final user = await _repo.bootstrap();
      if (user == null) {
        state = const AuthUnauthenticated();
      } else {
        state = AuthAuthenticated(user);
        await flushOnboardingPrefs(ref, user.role);
      }
    } catch (e) {
      state = AuthError(e.toString());
      state = const AuthUnauthenticated();
    }
  }

  Future<void> login({required String email, required String password}) async {
    state = const AuthLoading();
    try {
      final response = await _repo.login(
        LoginRequest(email: email.trim(), password: password),
      );
      final webOnly = _webOnlyMessage(response.user);
      if (webOnly != null) {
        await _repo.logout();
        state = AuthError(webOnly);
        return;
      }
      state = AuthAuthenticated(response.user);
      await flushOnboardingPrefs(ref, response.user.role);
      ref.read(analyticsServiceProvider).track(AnalyticsEvents.login);
    } on ApiException catch (e) {
      if (e.isPendingApproval) {
        state = AuthPendingApproval(message: e.message);
      } else {
        state = AuthError(e.message);
      }
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  /// Google / Apple sign-in. Creates the account on first use.
  Future<void> socialSignIn(SocialProvider provider) async {
    state = const AuthLoading();
    try {
      final credential = await ref
          .read(socialSignInServiceProvider)
          .signIn(provider);
      if (credential == null) {
        state = const AuthUnauthenticated();
        return;
      }
      final response = await _repo.socialLogin(credential);
      final webOnly = _webOnlyMessage(response.user);
      if (webOnly != null) {
        await _repo.logout();
        state = AuthError(webOnly);
        return;
      }
      state = AuthAuthenticated(response.user);
      await flushOnboardingPrefs(ref, response.user.role);
      ref.read(analyticsServiceProvider).track(AnalyticsEvents.login);
    } on ApiException catch (e) {
      if (e.isPendingApproval) {
        state = AuthPendingApproval(message: e.message);
      } else {
        state = AuthError(e.message);
      }
    } on SocialSignInException catch (e) {
      state = AuthError(e.message);
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  /// Redeems an employer invite code for the signed-in employee. Returns an
  /// error message, or null on success.
  Future<String?> linkEmployer({
    required String inviteCode,
    String? phone,
  }) async {
    try {
      final user = await _repo.linkEmployer(
        inviteCode: inviteCode.trim().toUpperCase(),
        phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
      );
      state = AuthAuthenticated(user);
      ref.read(analyticsServiceProvider).track(
        AnalyticsEvents.invitationAccepted,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  /// Re-fetches the signed-in user (e.g. after verification status changes).
  Future<void> refreshUser() async {
    if (state is! AuthAuthenticated) return;
    try {
      state = AuthAuthenticated(await _repo.me());
    } catch (_) {
      // Keep the current session; a 401 is handled by the Dio interceptor.
    }
  }

  /// Permanently deletes the account. Returns an error message, or null on success.
  Future<String?> deleteAccount() async {
    try {
      await ref.read(pushServiceProvider).unregister();
      await _repo.deleteAccount();
      await ref.read(socialSignInServiceProvider).signOut();
      state = const AuthUnauthenticated();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> registerEmployee({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? inviteCode,
    String? phone,
  }) async {
    state = const AuthLoading();
    try {
      final code = inviteCode?.trim().toUpperCase() ?? '';
      final response = await _repo.registerEmployee(
        RegisterEmployeeRequest(
          email: email.trim(),
          password: password,
          firstName: firstName.trim(),
          lastName: lastName.trim(),
          inviteCode: code.isEmpty ? null : code,
          phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
        ),
      );
      state = AuthAuthenticated(response.user);
      await flushOnboardingPrefs(ref, response.user.role);
      final analytics = ref.read(analyticsServiceProvider);
      analytics.track(AnalyticsEvents.accountCreated);
      if (code.isNotEmpty) {
        analytics.track(AnalyticsEvents.invitationAccepted);
      }
      analytics.track(AnalyticsEvents.registrationCompleted);
    } on ApiException catch (e) {
      state = AuthError(e.message);
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  Future<void> registerSupplier({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String businessName,
  }) async {
    state = const AuthLoading();
    try {
      final response = await _repo.registerSupplier(
        RegisterSupplierRequest(
          email: email.trim(),
          password: password,
          firstName: firstName.trim(),
          lastName: lastName.trim(),
          businessName: businessName.trim(),
        ),
      );
      if (response.user.status == UserStatus.pendingApproval) {
        state = const AuthPendingApproval(
          message:
              'Your supplier account was created and is awaiting admin approval.',
        );
      } else {
        state = AuthAuthenticated(response.user);
      }
    } on ApiException catch (e) {
      state = AuthError(e.message);
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  Future<void> registerLogistics({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String fleetName,
  }) async {
    state = const AuthLoading();
    try {
      final response = await _repo.registerLogistics(
        RegisterLogisticsRequest(
          email: email.trim(),
          password: password,
          firstName: firstName.trim(),
          lastName: lastName.trim(),
          fleetName: fleetName.trim(),
        ),
      );
      if (response.user.status == UserStatus.pendingApproval) {
        state = const AuthPendingApproval(
          message:
              'Your logistics account was created and is awaiting admin approval.',
        );
      } else {
        state = AuthAuthenticated(response.user);
      }
    } on ApiException catch (e) {
      state = AuthError(e.message);
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  Future<void> logout() async {
    ref.read(analyticsServiceProvider).track(AnalyticsEvents.logout);
    await ref.read(analyticsServiceProvider).flush();
    await ref.read(pushServiceProvider).unregister();
    await _repo.logout();
    await ref.read(socialSignInServiceProvider).signOut();
    state = const AuthUnauthenticated();
  }

  void clearError() {
    if (state is AuthError) {
      state = const AuthUnauthenticated();
    }
  }
}
