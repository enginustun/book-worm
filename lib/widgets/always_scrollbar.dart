import 'package:material_ui/material_ui.dart';

/// Kaydırma çubuğu hep görünen alan: içeriğin uzun olduğu ilk bakışta
/// anlaşılsın. [builder] verilen denetleyiciyi kaydırılabilir alana vermeli.
class AlwaysScrollbar extends StatefulWidget {
  const AlwaysScrollbar({super.key, required this.builder});

  final Widget Function(ScrollController controller) builder;

  @override
  State<AlwaysScrollbar> createState() => _AlwaysScrollbarState();
}

class _AlwaysScrollbarState extends State<AlwaysScrollbar> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _controller,
    thumbVisibility: true,
    child: ScrollConfiguration(
      // Uygulama geneli çubuk ikinci kez eklenmesin.
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: widget.builder(_controller),
    ),
  );
}
