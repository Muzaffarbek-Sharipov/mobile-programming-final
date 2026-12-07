import 'package:material_ui/material_ui.dart';

import '../app.dart';

/// Temporary body for screens that are not built yet.
///
/// Shows the screen name, its owner and arguments, plus a list of every route
/// so the whole navigation map can be clicked through. Delete the usage from
/// your screen once you start building it.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    required this.owner,
    this.arguments = const {},
  });

  final String title;
  final String owner;
  final Map<String, Object?> arguments;

  /// Sample arguments for routes that need a gameId.
  static const _sampleGameId = 'sample-game';

  static Object? _sampleArgs(String route) => switch (route) {
    AppRoutes.gameDetails ||
    AppRoutes.game ||
    AppRoutes.gameControl => _sampleGameId,
    AppRoutes.team => true,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Placeholder', style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(title, style: theme.textTheme.headlineSmall),
          Text('Owner: $owner', style: theme.textTheme.bodyMedium),
          for (final MapEntry(:key, :value) in arguments.entries)
            Text('$key: $value', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 24),
          Text('All routes', style: theme.textTheme.titleMedium),
          for (final route in AppRoutes.all)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(route),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pushNamed(
                context,
                route,
                arguments: _sampleArgs(route),
              ),
            ),
        ],
      ),
    );
  }
}
