import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../errors/friendly_error.dart';
import '../supabase/supabase_config.dart';
import '../theme/app_colors.dart';

/// Full-area message for empty, error, offline and unauthorized states. It
/// scrolls, so it never overflows on short screens or with the keyboard open.
class AppStateView extends StatelessWidget {
  const AppStateView({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(28, 28, 28, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.blue),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(
                description!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key, required this.error, this.onRetry});

  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = describeError(error);
    final signedOut = failure.kind == FailureKind.signedOut;
    return AppStateView(
      icon: switch (failure.kind) {
        FailureKind.offline => Icons.wifi_off_rounded,
        FailureKind.unauthorized => Icons.lock_outline_rounded,
        FailureKind.signedOut => Icons.person_outline_rounded,
        FailureKind.configuration => Icons.settings_outlined,
        FailureKind.server => Icons.error_outline_rounded,
      },
      title: switch (failure.kind) {
        FailureKind.offline => 'Bağlantı yok',
        FailureKind.unauthorized => 'Erişim yetkiniz yok',
        FailureKind.signedOut => 'Oturum açılmadı',
        FailureKind.configuration => 'Yapılandırma gerekli',
        FailureKind.server => 'Bilgiler yüklenemedi',
      },
      description: failure.message,
      actionLabel: signedOut ? 'Giriş Yap' : 'Tekrar Dene',
      onAction: signedOut ? () => context.go('/auth/login') : onRetry,
    );
  }
}

/// Shows [builder] only while a Supabase session exists, and follows sign-in
/// and sign-out while the screen stays open.
class SessionGate extends StatelessWidget {
  const SessionGate({super.key, required this.builder, this.description});

  final WidgetBuilder builder;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final client = SupabaseConfig.client;
    if (client == null) {
      return const AppStateView(
        icon: Icons.settings_outlined,
        title: 'Yapılandırma eksik',
        description: 'Uygulama sunucu bilgileri olmadan derlenmiş.',
      );
    }
    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, _) {
        final user = client.auth.currentUser;
        if (user == null) {
          return AppStateView(
            icon: Icons.person_outline_rounded,
            title: 'Oturum açılmadı',
            description:
                description ?? 'Bu bölümü kullanmak için hesabınıza giriş yapın.',
            actionLabel: 'Giriş Yap',
            onAction: () => context.go('/auth/login'),
          );
        }
        // A different account must not reuse the previous account's state.
        return KeyedSubtree(key: ValueKey(user.id), child: builder(context));
      },
    );
  }
}

/// Loads once, keeps the future in state and offers pull-to-refresh and retry.
class AsyncLoader<T> extends StatefulWidget {
  const AsyncLoader({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(
      BuildContext context, T data, Future<void> Function() reload) builder;

  @override
  State<AsyncLoader<T>> createState() => _AsyncLoaderState<T>();
}

class _AsyncLoaderState<T> extends State<AsyncLoader<T>> {
  late Future<T> _future = widget.load();

  Future<void> _reload() async {
    if (!mounted) return;
    final next = widget.load();
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {
      // The FutureBuilder below shows the failure.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState == ConnectionState.waiting;
        if (snapshot.hasError && !waiting) {
          return AppErrorView(error: snapshot.error, onRetry: _reload);
        }
        // While refreshing, the previous data stays visible.
        if (!snapshot.hasData && waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        return RefreshIndicator(
          onRefresh: _reload,
          child: widget.builder(context, snapshot.data as T, _reload),
        );
      },
    );
  }
}

/// Subscribes once (not on every rebuild) and resubscribes on retry.
class LiveStream<T> extends StatefulWidget {
  const LiveStream({super.key, required this.create, required this.builder});

  final Stream<T> Function() create;
  final Widget Function(BuildContext context, T data) builder;

  @override
  State<LiveStream<T>> createState() => _LiveStreamState<T>();
}

class _LiveStreamState<T> extends State<LiveStream<T>> {
  late Stream<T> _stream = _open();

  Stream<T> _open() {
    try {
      return widget.create();
    } catch (error) {
      return Stream<T>.error(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<T>(
      stream: _stream,
      builder: (context, snapshot) {
        // A dropped realtime channel must not wipe data already on screen.
        if (snapshot.hasError && !snapshot.hasData) {
          return AppErrorView(
            error: snapshot.error,
            onRetry: () => setState(() => _stream = _open()),
          );
        }
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        return widget.builder(context, snapshot.data as T);
      },
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void goBack(BuildContext context, {String fallback = '/'}) =>
    context.canPop() ? context.pop() : context.go(fallback);
