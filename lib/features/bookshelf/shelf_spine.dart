import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../widgets/book_spine.dart';

/// Kitabın raftaki görünüşü: sırtı, gölgesi ve yuvarlaklığı. Önizlemeden
/// rafa dönen kitap da son anda buna dönüşür.
class ShelfSpine extends StatelessWidget {
  const ShelfSpine({
    super.key,
    required this.book,
    required this.width,
    required this.height,
    this.elevation = 2,
  });

  final Book book;
  final double width;
  final double height;
  final double elevation;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: Material(
      elevation: elevation,
      shadowColor: Colors.black,
      borderRadius: BorderRadius.circular(2),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          BookSpine(book: book),
          // Sırtın yuvarlaklığı: kenarlara doğru gölge, ortada parlama.
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0x55000000),
                    Color(0x00000000),
                    Color(0x14FFFFFF),
                    Color(0x00000000),
                    Color(0x66000000),
                  ],
                  stops: [0, 0.18, 0.45, 0.75, 1],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
