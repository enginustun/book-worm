import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers.dart';
import 'sized_file_image.dart';

/// Kitap kapağı; kapak yoksa başlıklı bir yer tutucu çizer.
class BookCover extends ConsumerWidget {
  const BookCover({
    super.key,
    required this.path,
    required this.title,
    this.borderRadius = 8,
  });

  /// Belgeler klasörüne göre yol.
  final String? path;
  final String title;
  final double borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      color: scheme.primaryContainer,
      padding: const EdgeInsets.all(8),
      alignment: Alignment.center,
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: path == null
          ? placeholder
          : SizedFileImage(
              File(ref.read(appFilesProvider).resolve(path!)),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
