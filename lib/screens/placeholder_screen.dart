import 'package:material_ui/material_ui.dart';

import '../app.dart';
import 'dashboard/wireframe_style.dart';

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
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: Wf.muted);

    return WfTheme(
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.all(Wf.s4),
          children: [
            // same look as EmptyState, which can't sit inside a list
            const SizedBox(height: Wf.s4),
            const Center(child: WfArt(WfArtwork.search)),
            const SizedBox(height: Wf.s5),
            Text(
              'Placeholder',
              textAlign: TextAlign.center,
              style: text.labelLarge?.copyWith(color: Wf.lapis),
            ),
            const SizedBox(height: Wf.s1),
            Text(title, textAlign: TextAlign.center, style: text.headlineSmall),
            const SizedBox(height: Wf.s2),
            Text('Owner: $owner', textAlign: TextAlign.center, style: muted),
            for (final MapEntry(:key, :value) in arguments.entries)
              Text('$key: $value', textAlign: TextAlign.center, style: muted),
            const SizedBox(height: Wf.s6),
            Padding(
              padding: const EdgeInsets.fromLTRB(Wf.s1, 0, Wf.s1, Wf.s2),
              child: Text('All routes', style: text.titleMedium),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, route) in AppRoutes.all.indexed) ...[
                    if (i > 0) const Divider(indent: Wf.s4, endIndent: Wf.s4),
                    ListTile(
                      title: Text(route),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: Wf.muted,
                      ),
                      onTap: () => Navigator.pushNamed(
                        context,
                        route,
                        arguments: _sampleArgs(route),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
