import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/auth_user.dart';
import '../../providers/auth_notifier.dart';
import '../../providers/auth_state.dart';
import 'auth_validators.dart';

/// Returns true once the account is linked to an employer.
Future<bool> showLinkEmployerSheet(
  BuildContext context, {
  String? initialCode,
}) async {
  final linked = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _LinkEmployerSheet(initialCode: initialCode),
  );
  return linked == true;
}

/// Opens the sheet when the signed-in employee has no employer yet.
/// Returns true if checkout may proceed.
Future<bool> ensureEmployerLinked(BuildContext context, WidgetRef ref) async {
  final auth = ref.read(authNotifierProvider);
  if (auth is! AuthAuthenticated || !auth.user.needsEmployerLink) return true;
  return showLinkEmployerSheet(context);
}

class _LinkEmployerSheet extends ConsumerStatefulWidget {
  const _LinkEmployerSheet({this.initialCode});

  final String? initialCode;

  @override
  ConsumerState<_LinkEmployerSheet> createState() => _LinkEmployerSheetState();
}

class _LinkEmployerSheetState extends ConsumerState<_LinkEmployerSheet> {
  late final _code = TextEditingController(text: widget.initialCode ?? '');
  final _phone = TextEditingController();
  String? _codeError;
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _code.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    final codeError = code.isEmpty
        ? 'Enter your invite code'
        : AuthValidators.inviteCode(code);
    setState(() {
      _codeError = codeError;
      _error = null;
    });
    if (codeError != null) return;

    setState(() => _submitting = true);
    final error = await ref
        .read(authNotifierProvider.notifier)
        .linkEmployer(inviteCode: code, phone: _phone.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Employer linked. Checkout is unlocked.')),
      );
      return;
    }
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl + bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Link your employer',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Checkout uses payroll credit from your employer. Enter the '
            'invite code your HR team sent to your email.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppTextField(
            controller: _code,
            label: 'Invite code',
            enabled: !_submitting,
            errorText: _codeError,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
            prefixIcon: const Icon(Icons.vpn_key_outlined),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
              TextInputFormatter.withFunction(
                (_, next) => next.copyWith(text: next.text.toUpperCase()),
              ),
            ],
            onChanged: (_) {
              if (_codeError != null) setState(() => _codeError = null);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _phone,
            label: 'Phone (optional)',
            hint: 'Required if the invite was issued to a number',
            keyboardType: TextInputType.phone,
            enabled: !_submitting,
            textInputAction: TextInputAction.done,
            prefixIcon: const Icon(Icons.phone_outlined),
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Link employer',
            expanded: true,
            loading: _submitting,
            onPressed: _submitting ? null : _submit,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Not now',
            variant: AppButtonVariant.text,
            expanded: true,
            onPressed: _submitting
                ? null
                : () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}

/// Prompt shown on Home and Profile while the employee has no employer.
class LinkEmployerBanner extends ConsumerWidget {
  const LinkEmployerBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authNotifierProvider);
    if (auth is! AuthAuthenticated || !auth.user.needsEmployerLink) {
      return const SizedBox.shrink();
    }
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: colorScheme.tertiaryContainer,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showLinkEmployerSheet(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.business_outlined, color: colorScheme.onTertiaryContainer),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Unlock checkout',
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.onTertiaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Add your employer invite code to pay with payroll '
                      'credit.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.onTertiaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}
