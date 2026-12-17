import 'package:material_ui/material_ui.dart';

import '../screens/dashboard/wireframe_style.dart';

// Shared loading / error / empty bodies. Use them for every AsyncValue:
//
//   body: switch (games) {
//     AsyncData(:final value) when value.isEmpty =>
//       const EmptyState(icon: Icons.event_busy, message: 'No games yet'),
//     AsyncData(:final value) => _List(value),
//     AsyncError() => ErrorView(onRetry: () => ref.invalidate(gamesProvider)),
//     _ => const LoadingView(),
//   }

/// Centered spinner.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// A drawing (or the icon in a tinted tile) with a short message, plus an
/// optional button under it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.art,
    this.action,
  });

  final IconData icon;
  final String message;

  /// Drawing shown instead of [icon], for the bigger empty screens.
  final WfArtwork? art;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (art case final art?) WfArt(art) else WfIconTile(icon, size: 72),
            const SizedBox(height: Wf.s5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

/// Error message with a Retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    this.message = 'Something went wrong',
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      art: WfArtwork.offline,
      message: message,
      action: FilledButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Retry'),
      ),
    );
  }
}
