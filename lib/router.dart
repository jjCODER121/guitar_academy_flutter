import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'ui/screens/backup/backup_screen.dart';
import 'ui/screens/catalog/catalog_screen.dart';
import 'ui/screens/catalog/part_edit_screen.dart';
import 'ui/screens/estimates/estimate_editor_screen.dart';
import 'ui/screens/estimates/estimates_list_screen.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/more/more_screen.dart';
import 'ui/screens/profile/profile_screen.dart';
import 'ui/screens/works/work_edit_screen.dart';
import 'ui/screens/works/works_screen.dart';

/// Маршруты:
///   /estimates            список смет            (вкладка 1)
///   /catalog              каталог деталей        (вкладка 2)
///   /works                прайс работ            (вкладка 3)
///   /more                 профиль, резерв, тема  (вкладка 4)
///   /estimate/:id         редактор сметы (во весь экран, без нижнего меню)
///   /part/:id | /part/new карточка детали
///   /work/:id | /work/new карточка работы
///   /profile, /backup
final rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/estimates',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => HomeShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/estimates', builder: (c, s) => const EstimatesListScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/catalog', builder: (c, s) => const CatalogScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/works', builder: (c, s) => const WorksScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/more', builder: (c, s) => const MoreScreen()),
        ]),
      ],
    ),
    GoRoute(
      parentNavigatorKey: rootNavigatorKey,
      path: '/estimate/:id',
      builder: (c, s) => EstimateEditorScreen(estimateId: int.parse(s.pathParameters['id']!)),
    ),
    GoRoute(
      parentNavigatorKey: rootNavigatorKey,
      path: '/part/:id',
      builder: (c, s) {
        final raw = s.pathParameters['id']!;
        return PartEditScreen(partId: raw == 'new' ? null : int.parse(raw));
      },
    ),
    GoRoute(
      parentNavigatorKey: rootNavigatorKey,
      path: '/work/:id',
      builder: (c, s) {
        final raw = s.pathParameters['id']!;
        return WorkEditScreen(workId: raw == 'new' ? null : int.parse(raw));
      },
    ),
    GoRoute(parentNavigatorKey: rootNavigatorKey, path: '/profile', builder: (c, s) => const ProfileScreen()),
    GoRoute(parentNavigatorKey: rootNavigatorKey, path: '/backup', builder: (c, s) => const BackupScreen()),
  ],
);
