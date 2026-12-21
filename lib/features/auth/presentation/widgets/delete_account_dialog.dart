import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_notifier.dart';

/// Confirms, then permanently deletes the signed-in account.
Future<void> confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete your account?'),
      content: const Text(
        'This permanently removes your profile, saved items, cart and '
        'preferences, and signs you out. Any outstanding credit balance must '
        'be repaid before the account can be deleted. Order and payroll '
        'records we are required to keep are retained in anonymised form.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(ctx).colorScheme.error,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Delete account'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final error = await ref.read(authNotifierProvider.notifier).deleteAccount();
  messenger.showSnackBar(
    SnackBar(content: Text(error ?? 'Your account has been deleted.')),
  );
}
