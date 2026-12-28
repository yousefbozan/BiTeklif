import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../data/king_ai_client.dart';

/// Bottom-right entry to the AI assistant. As a Scaffold FAB it sits above the
/// navigation bar and system insets, and it disappears while typing so it
/// never covers a form field. Lists behind it need [listBottomPadding].
class KingAiFab extends StatelessWidget {
  const KingAiFab({super.key, this.availability});

  static const listBottomPadding = 96.0;

  /// Test override; the live value comes from the session and build config.
  final KingAiAvailability? availability;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }
    return FloatingActionButton(
      heroTag: 'king-ai-fab',
      tooltip: 'King AI araç asistanı',
      backgroundColor: AppColors.navy,
      foregroundColor: AppColors.cyan,
      onPressed: () => _open(context),
      child: const Icon(Icons.build_rounded),
    );
  }

  void _open(BuildContext context) {
    final state = availability ?? KingAiClient.availability;
    if (state == KingAiAvailability.ready) {
      context.push('/king-ai');
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(state.message),
        action: state == KingAiAvailability.signedOut
            ? SnackBarAction(
                label: 'Giriş Yap',
                onPressed: () => context.go('/auth/login'),
              )
            : null,
      ));
  }
}
