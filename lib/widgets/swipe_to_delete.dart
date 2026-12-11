import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Uygulamadaki tüm "kaydırıp sil" satırları: sola biraz kaydırınca sağda
/// sil düğmesi belirir; düğmeye basınca [onDelete] çağrılır. Dışarıya
/// dokunmak, satıra dokunmak ya da geri kaydırmak düğmeyi kapatır.
/// Aynı anda yalnız bir satır açık kalır.
class SwipeToDelete extends StatefulWidget {
  const SwipeToDelete({
    super.key,
    required this.child,
    required this.onDelete,
    this.buttonKey,
  });

  final Widget child;
  final VoidCallback onDelete;
  final Key? buttonKey;

  @override
  State<SwipeToDelete> createState() => _SwipeToDeleteState();
}

/// Açık olan satır: başkası açılınca o kapanır.
final _openRow = ValueNotifier<Object?>(null);

class _SwipeToDeleteState extends State<SwipeToDelete>
    with SingleTickerProviderStateMixin {
  static const _actionWidth = 80.0;

  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );

  @override
  void initState() {
    super.initState();
    _openRow.addListener(_onOtherOpened);
  }

  @override
  void dispose() {
    _openRow.removeListener(_onOtherOpened);
    if (_openRow.value == this) _openRow.value = null;
    _c.dispose();
    super.dispose();
  }

  void _onOtherOpened() {
    if (_openRow.value != this && _c.value > 0) _close();
  }

  void _open() {
    _openRow.value = this;
    _c.animateTo(1, curve: Curves.easeOut);
  }

  void _close() {
    if (_openRow.value == this) _openRow.value = null;
    _c.animateTo(0, curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return TapRegion(
      onTapOutside: (_) {
        if (_c.value > 0) _close();
      },
      child: GestureDetector(
        onHorizontalDragUpdate: (d) =>
            _c.value = (_c.value - d.primaryDelta! / _actionWidth).clamp(0, 1),
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -300 || (v.abs() <= 300 && _c.value > 0.5)) {
            _open();
          } else {
            _close();
          }
        },
        child: AnimatedBuilder(
          animation: _c,
          child: widget.child,
          builder: (context, child) {
            final shift = _actionWidth * _c.value;
            return Stack(
              children: [
                Transform.translate(
                  offset: Offset(-shift, 0),
                  // Açıkken satıra dokunmak yalnız kapatır.
                  child: _c.value > 0
                      ? GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _close,
                          child: AbsorbPointer(child: child),
                        )
                      : child,
                ),
                if (_c.value > 0)
                  Positioned(
                    top: 0,
                    bottom: 0,
                    right: 0,
                    width: shift,
                    child: Material(
                      color: scheme.error,
                      child: ClipRect(
                        child: IconButton(
                          key: widget.buttonKey,
                          tooltip: l10n.delete,
                          color: scheme.onError,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            _close();
                            widget.onDelete();
                          },
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
