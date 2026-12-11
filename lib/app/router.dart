import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/add_book/add_book_screen.dart';
import '../features/book_detail/book_detail_screen.dart';
import '../features/cards/cards_screen.dart';
import '../features/cards/study_screen.dart';
import '../features/library/library_screen.dart';
import '../features/ocr_demo/ocr_demo_screen.dart';
import '../features/pages/page_viewer_screen.dart';
import '../features/reader/reader_screen.dart';
import '../features/scan/scan_pages_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/shelf_scan/shelf_scan_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/library',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (context, state) => const LibraryScreen(),
                routes: [
                  GoRoute(
                    path: 'book/:id',
                    builder: (context, state) => BookDetailScreen(
                      bookId: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cards',
                builder: (context, state) => const CardsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      // Tam ekran akışlar alt menünün üstünde açılır.
      GoRoute(
        path: '/shelf-scan',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const ShelfScanScreen(),
      ),
      GoRoute(
        path: '/add-book',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => AddBookScreen(
          bookId: int.tryParse(state.uri.queryParameters['book'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/scan/:bookId',
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            ScanPagesScreen(bookId: int.parse(state.pathParameters['bookId']!)),
      ),
      GoRoute(
        path: '/study',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => StudyScreen(
          bookId: int.tryParse(state.uri.queryParameters['book'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/page/:id',
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            PageViewerScreen(pageId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/read/:bookId',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => ReaderScreen(
          bookId: int.parse(state.pathParameters['bookId']!),
          initialPageId: int.tryParse(state.uri.queryParameters['page'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/ocr-demo',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const OcrDemoScreen(),
      ),
    ],
  );
});
