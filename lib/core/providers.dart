import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/database.dart';
import 'files/app_files.dart';

/// main() içinde gerçek örneklerle değiştirilir.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider main() içinde verilir'),
);

final appFilesProvider = Provider<AppFiles>(
  (ref) => throw UnimplementedError('appFilesProvider main() içinde verilir'),
);

final booksProvider = StreamProvider<List<Book>>(
  (ref) => ref.watch(databaseProvider).watchBooks(),
);

final bookProvider = StreamProvider.family<Book?, int>(
  (ref, id) => ref.watch(databaseProvider).watchBook(id),
);
