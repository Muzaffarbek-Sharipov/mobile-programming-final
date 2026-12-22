import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/auth/auth_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/dashboard/wireframe_style.dart';
import 'screens/game_control/game_control_screen.dart';
import 'screens/game_details/game_details_screen.dart';
import 'screens/game_page/game_page_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/past_questions/past_questions_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/team/team_screen.dart';

/// Every named route in the app. See docs/PLAN.md §4.
///
/// Push with arguments like this:
/// `Navigator.pushNamed(context, AppRoutes.gameDetails, arguments: gameId)`.
abstract final class AppRoutes {
  static const auth = '/auth'; // no arguments
  static const home = '/home'; // no arguments
  static const gameDetails = '/game-details'; // String gameId
  static const team = '/team'; // bool fromRegistration (optional), pops Team?
  static const game = '/game'; // String gameId
  static const pastQuestions = '/past-questions'; // String? gameId
  static const profile = '/profile'; // no arguments
  static const dashboard = '/dashboard'; // no arguments
  static const gameControl = '/game-control'; // String gameId

  static const all = [
    auth,
    home,
    gameDetails,
    team,
    game,
    pastQuestions,
    profile,
    dashboard,
    gameControl,
  ];
}

class ZakovatApp extends StatelessWidget {
  const ZakovatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp(
        title: 'Zakovat Club',
        debugShowCheckedModeBanner: false,
        // screen transitions, dialogs and sheets follow the app look too
        theme: Wf.theme(ThemeData()),
        initialRoute: AppRoutes.auth,
        // without this Flutter also puts "/" under the login screen, and Back
        // lands on "Page not found". Nobody is logged in yet, so always login.
        onGenerateInitialRoutes: (_) => [
          onGenerateRoute(const RouteSettings(name: AppRoutes.auth)),
        ],
        onGenerateRoute: onGenerateRoute,
      ),
    );
  }
}

/// Builds the page for [settings.name]. Unknown names and wrong argument
/// types land on a "page not found" screen instead of crashing.
Route<Object?> onGenerateRoute(RouteSettings settings) {
  final args = settings.arguments;

  Widget? page;
  switch (settings.name) {
    case AppRoutes.auth:
      page = const AuthScreen();
    case AppRoutes.home:
      page = const HomeScreen();
    case AppRoutes.gameDetails:
      if (args is String) page = GameDetailsScreen(gameId: args);
    case AppRoutes.team:
      page = TeamScreen(fromRegistration: args is bool && args);
    case AppRoutes.game:
      if (args is String) page = GamePageScreen(gameId: args);
    case AppRoutes.pastQuestions:
      page = PastQuestionsScreen(gameId: args is String ? args : null);
    case AppRoutes.profile:
      page = const ProfileScreen();
    case AppRoutes.dashboard:
      page = const DashboardScreen();
    case AppRoutes.gameControl:
      if (args is String) page = GameControlScreen(gameId: args);
  }

  return MaterialPageRoute<Object?>(
    settings: settings,
    builder: (_) => page ?? _NotFoundScreen(settings: settings),
  );
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen({required this.settings});

  final RouteSettings settings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No page for "${settings.name}" '
            'with arguments ${settings.arguments}.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
