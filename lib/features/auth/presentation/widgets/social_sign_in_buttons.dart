import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../data/social_sign_in_service.dart';
import '../../providers/auth_notifier.dart';
import '../../providers/auth_state.dart';

/// "Continue with Apple / Google" buttons. Navigation after success is handled
/// by the router's auth guard.
class SocialSignInButtons extends ConsumerWidget {
  const SocialSignInButtons({super.key, this.showDivider = true});

  final bool showDivider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loading = ref.watch(authNotifierProvider) is AuthLoading;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notifier = ref.read(authNotifierProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showDivider) ...[
          const _OrDivider(),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (SocialSignInService.isAppleAvailable) ...[
          SignInWithAppleButton(
            text: 'Continue with Apple',
            height: 50,
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            style: isDark
                ? SignInWithAppleButtonStyle.white
                : SignInWithAppleButtonStyle.black,
            onPressed: loading
                ? () {}
                : () => notifier.socialSignIn(SocialProvider.apple),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _GoogleButton(
          onPressed: loading
              ? null
              : () => notifier.socialSignIn(SocialProvider.google),
        ),
      ],
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.outlineVariant;
    return Row(
      children: [
        Expanded(child: Divider(color: color)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            'or',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
        Expanded(child: Divider(color: color)),
      ],
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: isDark ? const Color(0xFF131314) : Colors.white,
          foregroundColor: isDark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F),
          side: BorderSide(
            color: isDark ? const Color(0xFF8E918F) : const Color(0xFF747775),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: 20,
              child: CustomPaint(painter: _GoogleLogoPainter()),
            ),
            SizedBox(width: AppSpacing.md),
            Text('Continue with Google'),
          ],
        ),
      ),
    );
  }
}

/// Four-colour Google "G" drawn with arcs, so no image asset is needed.
class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    Paint arc(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    double deg(double d) => d * math.pi / 180;
    canvas.drawArc(rect, deg(-40), deg(-100), false, arc(_red));
    canvas.drawArc(rect, deg(-140), deg(-90), false, arc(_yellow));
    canvas.drawArc(rect, deg(130), deg(-100), false, arc(_green));
    canvas.drawArc(rect, deg(30), deg(-30), false, arc(_blue));

    final center = size.center(Offset.zero);
    canvas.drawRect(
      Rect.fromLTRB(
        center.dx,
        center.dy - stroke / 2,
        size.width,
        center.dy + stroke / 2,
      ),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
