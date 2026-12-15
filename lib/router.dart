import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'domain/enums.dart';
import 'ui/screens/add/add_line_screen.dart';
import 'ui/screens/catalog/catalog_item_screen.dart';
import 'ui/screens/catalog/catalog_screen.dart';
import 'ui/screens/clients/client_screen.dart';
import 'ui/screens/clients/clients_screen.dart';
import 'ui/screens/estimates/estimate_screen.dart';
import 'ui/screens/estimates/estimates_screen.dart';
import 'ui/screens/handover/handover_docs_screen.dart';
import 'ui/screens/handover/handover_screen.dart';
import 'ui/screens/handover/photo_group_screen.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/preview/preview_screen.dart';
import 'ui/screens/profile/profile_screen.dart';
import 'ui/screens/totals/totals_screen.dart';

/// /estimates /catalog /clients /profile — вкладки нижнего меню;
/// /estimate/:id → /add, /totals, /preview — во весь экран.
final rootKey = GlobalKey<NavigatorState>();

int _id(GoRouterState s) => int.parse(s.pathParameters['id']!);

final appRouter = GoRouter(
  navigatorKey: rootKey,
  initialLocation: '/estimates',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (c, s, shell) => HomeShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/estimates', builder: (c, s) => const EstimatesScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/catalog', builder: (c, s) => const CatalogScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/clients', builder: (c, s) => const ClientsScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (c, s) => const ProfileScreen())]),
      ],
    ),
    GoRoute(
      parentNavigatorKey: rootKey,
      path: '/estimate/:id',
      builder: (c, s) => EstimateScreen(estimateId: _id(s)),
      routes: [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: 'add',
          builder: (c, s) => AddLineScreen(
            estimateId: _id(s),
            roomId: int.parse(s.uri.queryParameters['room']!),
            onlyExtras: s.uri.queryParameters['extras'] == '1',
            over: s.uri.queryParameters['over'] == '1',
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootKey,
          path: 'handover',
          builder: (c, s) => HandoverScreen(estimateId: _id(s)),
          routes: [
            GoRoute(parentNavigatorKey: rootKey, path: 'docs', builder: (c, s) => HandoverDocsScreen(estimateId: _id(s))),
            GoRoute(
              parentNavigatorKey: rootKey,
              path: 'group/:gid',
              builder: (c, s) => PhotoGroupScreen(estimateId: _id(s), groupId: int.parse(s.pathParameters['gid']!)),
            ),
          ],
        ),
        GoRoute(parentNavigatorKey: rootKey, path: 'totals', builder: (c, s) => TotalsScreen(estimateId: _id(s))),
        GoRoute(
          parentNavigatorKey: rootKey,
          path: 'preview',
          builder: (c, s) => PreviewScreen(
            estimateId: _id(s),
            initialKind: s.uri.queryParameters['kind'] == 'parts' ? DocKind.partsOnly : DocKind.full,
          ),
        ),
      ],
    ),
    GoRoute(
      parentNavigatorKey: rootKey,
      path: '/item/:id',
      builder: (c, s) {
        final raw = s.pathParameters['id']!;
        return CatalogItemScreen(itemId: raw == 'new' ? null : int.parse(raw));
      },
    ),
    GoRoute(
      parentNavigatorKey: rootKey,
      path: '/client/:id',
      builder: (c, s) {
        final raw = s.pathParameters['id']!;
        return ClientScreen(clientId: raw == 'new' ? null : int.parse(raw));
      },
    ),
  ],
);
