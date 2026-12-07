import 'package:flutter/cupertino.dart';

/// Retain decoded geometry across Markdown reparses, without retaining pixels.
class StablePreviewImage extends StatefulWidget {
  const StablePreviewImage({
    super.key,
    required this.identity,
    required this.provider,
    required this.builder,
    this.onGeometryChange,
    this.width,
    this.height,
  });
  final Object identity;
  final VoidCallback? onGeometryChange;
  final Future<ImageProvider> Function() provider;
  final Widget Function(Widget placeholder) builder;
  final double? width, height;
  @override
  State<StablePreviewImage> createState() => _StablePreviewImageState();
}

class _StablePreviewImageState extends State<StablePreviewImage> {
  static final _sizes = <Object, Size>{};
  ImageStream? _stream;
  ImageStreamListener? _listener;
  int _generation = 0;
  Size? _size;
  @override
  void initState() {
    super.initState();
    _size = _sizes[widget.identity];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(StablePreviewImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.identity != widget.identity) {
      _size = _sizes[widget.identity];
      _resolve();
    }
  }

  void _detach() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  Future<void> _resolve() async {
    final generation = ++_generation;
    _detach();
    final configuration = createLocalImageConfiguration(context);
    try {
      final provider = await widget.provider();
      if (!mounted || generation != _generation) return;
      _stream = provider.resolve(configuration);
      _listener = ImageStreamListener((info, synchronous) {
        final size = Size(
          info.image.width / info.scale,
          info.image.height / info.scale,
        );
        info.dispose();
        _sizes.remove(widget.identity);
        _sizes[widget.identity] = size;
        while (_sizes.length > 128) {
          _sizes.remove(_sizes.keys.first);
        }
        if (mounted && size != _size) {
          widget.onGeometryChange?.call();
          setState(() => _size = size);
        }
      }, onError: (Object error, StackTrace? stack) {});
      _stream!.addListener(_listener!);
    } catch (_) {
      // The actual image owns error reporting and retry actions.
    }
  }

  @override
  void dispose() {
    _generation++;
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final available = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : 480.0;
      final width = (widget.width ?? _size?.width ?? available)
          .clamp(0.0, available)
          .toDouble();
      final ratio = _size == null ? 16 / 9 : _size!.width / _size!.height;
      final height = widget.height ?? width / ratio;
      return widget.builder(
        SizedBox(
          width: width,
          height: height,
          child: const Center(
            child: CupertinoActivityIndicator(animating: false),
          ),
        ),
      );
    },
  );
}
