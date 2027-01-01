import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

CustomTransitionPage<T> fadePage<T>({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 250),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    },
  );
}

List<RouteBase> crudRoutes<T>({
  required String path,
  required Widget Function() index,
  required Widget Function() create,
  required Widget Function(T model) edit,
}) {
  return [
    GoRoute(
      path: path,

      pageBuilder: (context, state) {
        return fadePage(key: state.pageKey, child: index());
      },

      routes: [
        GoRoute(
          path: 'create',
          pageBuilder: (context, state) {
            return fadePage(key: state.pageKey, child: create());
          },
        ),

        GoRoute(
          path: 'edit',
          pageBuilder: (context, state) {
            final model = state.extra as T;

            return fadePage(key: state.pageKey, child: edit(model));
          },
        ),
      ],
    ),
  ];
}
