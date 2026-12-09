import 'package:material_ui/material_ui.dart';

/// A web-friendly hover primitive: gently scales (and optionally elevates) its
/// [child] while the pointer is over it.
///
/// This is the one low-level interaction primitive that holds local state — all
/// feature/page widgets stay stateless and simply compose this.
class HoverScale extends StatefulWidget {
  const HoverScale({
    super.key,
    required this.child,
    this.scale = 1.02,
    this.duration = const Duration(milliseconds: 150),
    this.cursor = SystemMouseCursors.click,
    this.enabled = true,
  });

  final Widget child;

  /// Target scale while hovered.
  final double scale;

  /// Animation duration for the scale transition.
  final Duration duration;

  /// Cursor shown while hovering.
  final MouseCursor cursor;

  /// When false, hovering has no visual effect (e.g. disabled buttons).
  final bool enabled;

  @override
  State<HoverScale> createState() => _HoverScaleState();
}

class _HoverScaleState extends State<HoverScale> {
  bool _hovered = false;

  // Tracks the pointer even while disabled, so the widget doesn't stay
  // enlarged when it is disabled under the pointer and the pointer leaves.
  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.enabled ? widget.cursor : MouseCursor.defer,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: AnimatedScale(
        scale: widget.enabled && _hovered ? widget.scale : 1.0,
        duration: widget.duration,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
