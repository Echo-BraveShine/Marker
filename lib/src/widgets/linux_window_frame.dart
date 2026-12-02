import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

/// GTK rounds the titlebar; clip Flutter's opaque content on both backends.
class LinuxWindowFrame extends StatefulWidget {
  const LinuxWindowFrame({
    super.key,
    required this.enabled,
    required this.child,
  });
  final bool enabled;
  final Widget child;
  @override
  State<LinuxWindowFrame> createState() => _LinuxWindowFrameState();
}

class _LinuxWindowFrameState extends State<LinuxWindowFrame>
    with WindowListener {
  bool _maximized = false, _fullscreen = false;
  int _revision = 0;
  @override
  void initState() {
    super.initState();
    if (widget.enabled) _connect();
  }

  void _connect() {
    windowManager.addListener(this);
    _readState();
  }

  Future<void> _readState() async {
    final revision = ++_revision;
    try {
      final values = await Future.wait([
        windowManager.isMaximized(),
        windowManager.isFullScreen(),
      ]);
      if (mounted && widget.enabled && revision == _revision) {
        setState(() {
          _maximized = values[0];
          _fullscreen = values[1];
        });
      }
    } catch (_) {
      // Embedded previews may omit the native window host.
    }
  }

  @override
  void didUpdateWidget(covariant LinuxWindowFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled == widget.enabled) return;
    ++_revision;
    if (widget.enabled) {
      _connect();
    } else {
      windowManager.removeListener(this);
    }
  }

  void _update({bool? maximized, bool? fullscreen}) {
    ++_revision;
    if (!mounted || !widget.enabled) return;
    setState(() {
      _maximized = maximized ?? _maximized;
      _fullscreen = fullscreen ?? _fullscreen;
    });
  }

  @override
  void onWindowMaximize() => _update(maximized: true);
  @override
  void onWindowUnmaximize() => _update(maximized: false);
  @override
  void onWindowEnterFullScreen() => _update(fullscreen: true);
  @override
  void onWindowLeaveFullScreen() => _update(fullscreen: false);
  @override
  void dispose() {
    if (widget.enabled) windowManager.removeListener(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !widget.enabled
      ? widget.child
      : ClipRRect(
          key: const Key('linux-window-corners'),
          borderRadius: _maximized || _fullscreen
              ? BorderRadius.zero
              : const BorderRadius.vertical(bottom: Radius.circular(10)),
          clipBehavior: Clip.antiAlias,
          child: widget.child,
        );
}
