import 'package:go_router/go_router.dart';
import '../../presentation/screens/dashboard_screen.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/details/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'];
          return DashboardScreen(selectedTransactionId: id);
        },
      ),
    ],
  );
}
