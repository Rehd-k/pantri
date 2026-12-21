import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../onboarding/domain/setup_steps.dart';
import '../../onboarding/presentation/widgets/setup_progress.dart';
import '../../onboarding/providers/first_launch_provider.dart';
import '../providers/auth_notifier.dart';
import '../providers/auth_state.dart';
import 'widgets/auth_password_field.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/auth_validators.dart';
import 'widgets/legal_links.dart';
import 'widgets/social_sign_in_buttons.dart';

@RoutePage()
class RegisterEmployeeScreen extends ConsumerStatefulWidget {
  const RegisterEmployeeScreen({super.key, this.inviteCode});

  final String? inviteCode;

  @override
  ConsumerState<RegisterEmployeeScreen> createState() =>
      _RegisterEmployeeScreenState();
}

class _RegisterEmployeeScreenState
    extends ConsumerState<RegisterEmployeeScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _inviteCode = TextEditingController();
  final _phone = TextEditingController();

  String? _firstNameError;
  String? _lastNameError;
  String? _emailError;
  String? _passwordError;
  String? _inviteError;
  var _stepsReady = false;

  @override
  void initState() {
    super.initState();
    final code = widget.inviteCode?.trim();
    if (code != null && code.isNotEmpty) {
      _inviteCode.text = code;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      ref.read(authNotifierProvider.notifier).clearError();
      await ref.read(onboardingPrefsDraftProvider.notifier).hydrateFromStorage();
      if (mounted) setState(() => _stepsReady = true);
    });
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    _inviteCode.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final firstNameError = AuthValidators.requiredName(
      _firstName.text,
      'First name',
    );
    final lastNameError = AuthValidators.requiredName(
      _lastName.text,
      'Last name',
    );
    final emailError = AuthValidators.email(_email.text);
    final passwordError = AuthValidators.password(_password.text);
    final inviteError = AuthValidators.inviteCode(_inviteCode.text);

    setState(() {
      _firstNameError = firstNameError;
      _lastNameError = lastNameError;
      _emailError = emailError;
      _passwordError = passwordError;
      _inviteError = inviteError;
    });
    if (firstNameError != null ||
        lastNameError != null ||
        emailError != null ||
        passwordError != null ||
        inviteError != null) {
      return;
    }

    await ref
        .read(authNotifierProvider.notifier)
        .registerEmployee(
          email: _email.text,
          password: _password.text,
          firstName: _firstName.text,
          lastName: _lastName.text,
          inviteCode: _inviteCode.text,
          phone: _phone.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final loading = authState is AuthLoading;
    final error = authState is AuthError ? authState.message : null;
    final draft = ref.watch(onboardingPrefsDraftProvider);
    final steps = setupStepsFor(householdSize: draft.householdSize);

    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (next is AuthAuthenticated) {
        context.router.replaceAll([roleHomeRoute(next.user.role)]);
      }
    });

    return AuthScaffold(
      headerColor: Theme.of(context).colorScheme.tertiaryContainer,
      child: AutofillGroup(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            if (_stepsReady) ...[
              SetupProgress(steps: steps, index: steps.length - 1),
              const SizedBox(height: AppSpacing.lg),
            ],
            const AuthScreenHeader(
              title: 'Create your account',
              subtitle:
                  'Browse and plan your pantry right away. Add your employer '
                  'invite code to unlock payroll checkout, now or later.',
            ),
            const SizedBox(height: AppSpacing.xl),
            const SocialSignInButtons(showDivider: false),
            const SizedBox(height: AppSpacing.lg),
            const _SignUpWithEmailDivider(),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _firstName,
              label: 'First name',
              enabled: !loading,
              errorText: _firstNameError,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.givenName],
              prefixIcon: const Icon(Icons.person_outline_rounded),
              onChanged: (_) {
                if (_firstNameError != null) {
                  setState(() => _firstNameError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _lastName,
              label: 'Last name',
              enabled: !loading,
              errorText: _lastNameError,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.familyName],
              prefixIcon: const Icon(Icons.person_outline_rounded),
              onChanged: (_) {
                if (_lastNameError != null) {
                  setState(() => _lastNameError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _email,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              enabled: !loading,
              errorText: _emailError,
              prefixIcon: const Icon(Icons.mail_outline_rounded),
              onChanged: (_) {
                if (_emailError != null) setState(() => _emailError = null);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthPasswordField(
              controller: _password,
              hint: 'At least 8 characters',
              enabled: !loading,
              isNewPassword: true,
              errorText: _passwordError,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _phone,
              label: 'Phone (optional)',
              hint: 'Required if the invite was issued to a number',
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.telephoneNumber],
              enabled: !loading,
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _inviteCode,
              label: 'Employer invite code (optional)',
              hint: 'Unlocks checkout with payroll credit',
              enabled: !loading,
              errorText: _inviteError,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              prefixIcon: const Icon(Icons.vpn_key_outlined),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                _UpperCaseTextFormatter(),
              ],
              onChanged: (_) {
                if (_inviteError != null) setState(() => _inviteError = null);
              },
              onSubmitted: (_) => _submit(),
            ),
            if (error != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AuthErrorBanner(message: error),
            ],
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'Create account',
              expanded: true,
              loading: loading,
              onPressed: loading ? null : _submit,
            ),
            const SizedBox(height: AppSpacing.lg),
            const LegalLinks(),
          ],
        ),
      ),
    );
  }
}

class _SignUpWithEmailDivider extends StatelessWidget {
  const _SignUpWithEmailDivider();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.outlineVariant;
    return Row(
      children: [
        Expanded(child: Divider(color: color)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            'or sign up with email',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
        Expanded(child: Divider(color: color)),
      ],
    );
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
