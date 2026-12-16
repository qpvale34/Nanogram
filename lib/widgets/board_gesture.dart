import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Track the original contact before the scale recognizer crosses touch slop.
/// A second finger reserves the rest of this gesture for the camera.
class BoardGesture<T extends Object> extends StatefulWidget {
  const BoardGesture({
    super.key,
    required this.pick,
    required this.canPaint,
    required this.onPaint,
    required this.onTapUp,
    required this.onCameraStart,
    required this.onCameraUpdate,
    required this.onContact,
    required this.child,
  });

  final T? Function(Offset) pick;
  final bool Function(T) canPaint;
  final ValueChanged<List<T>>? onPaint;
  final GestureTapUpCallback onTapUp;
  final GestureScaleStartCallback onCameraStart;
  final GestureScaleUpdateCallback onCameraUpdate;
  final ValueChanged<bool> onContact;
  final Widget child;

  @override
  State<BoardGesture<T>> createState() => _BoardGestureState<T>();
}

class _BoardGestureState<T extends Object> extends State<BoardGesture<T>> {
  final _pointers = <int>{};
  final _seen = <T>{};
  Offset? _previous;
  bool _multi = false;
  bool _painting = false;

  void _down(PointerDownEvent event) {
    _pointers.add(event.pointer);
    _multi = _pointers.length > 1;
    _previous = null;
    if (_multi) return;
    widget.onContact(true);
    _seen.clear();
    _painting = false;
    if (widget.onPaint == null) return;
    final hit = widget.pick(event.localPosition);
    if (hit != null && widget.canPaint(hit)) _previous = event.localPosition;
  }

  void _move(PointerMoveEvent event) {
    final from = _previous;
    if (from == null || _multi) return;
    final delta = event.localPosition - from;
    final distance = delta.distance;
    // Adjacent slots on a 19-wide phone board can be closer than touch slop.
    if (!_painting && distance <= kTouchSlop / 2) return;
    _painting = true;
    // Interpolate fast flicks, emitting one ordered batch per pointer event.
    final steps = (distance / 3).ceil().clamp(1, 512);
    final cells = <T>[];
    for (var i = 0; i <= steps; i++) {
      final cell = widget.pick(from + delta * (i / steps));
      if (cell != null && _seen.add(cell) && widget.canPaint(cell)) {
        cells.add(cell);
      }
    }
    _previous = event.localPosition;
    if (cells.isNotEmpty) widget.onPaint?.call(cells);
  }

  void _end(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty) {
      _previous = null;
      widget.onContact(false);
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerCancel: _end,
    onPointerUp: _end,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: widget.onCameraStart,
      onScaleUpdate: (d) {
        if (d.pointerCount >= 2 || (!_multi && _previous == null)) {
          widget.onCameraUpdate(d);
        }
      },
      onTapUp: (d) {
        if (!_multi && !_painting) widget.onTapUp(d);
      },
      child: widget.child,
    ),
  );
}
