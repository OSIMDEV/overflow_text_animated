import 'dart:async';
import 'package:flutter/material.dart';

/// Include animations of text
enum OverFlowTextAnimations {
  /// scrolls in an infinite loop
  infiniteLoop,

  /// scroll from top to end and vice versa
  scrollOpposite,

  /// scroll from top to end and repeat
  scrollRepeat
}

class OverflowTextAnimated extends StatefulWidget {
  const OverflowTextAnimated({
    required this.text,
    Key? key,
    this.animation = OverFlowTextAnimations.infiniteLoop,
    required this.style,
    this.delay = const Duration(milliseconds: 1500),
    this.animateDuration = const Duration(milliseconds: 150),
    this.curve = Curves.easeInOut,
    this.loopSpace = 0,
    this.scrollSpace = 5,
  }) : super(key: key);

  /// required properties
  final String text;

  /// style of text
  final TextStyle? style;

  /// [delay] is the break time between 2 animations
  final Duration delay;

  /// [animateDuration] is the duration of the animation
  final Duration animateDuration;

  /// motion curves of animation effects
  final Curve curve;

  /// animation type
  final OverFlowTextAnimations animation;

  /// space of 2 loop contents
  final int loopSpace;

  /// space of scroll
  final int scrollSpace;

  @override
  State<OverflowTextAnimated> createState() => _OverflowTextAnimatedState();
}

class _OverflowTextAnimatedState extends State<OverflowTextAnimated> {
  /// Scroll controller of SingleChildScrollView wrap text
  final ScrollController _scrollController = ScrollController();

  /// [_exceeded] save value overflow or not
  bool _exceeded = false;

  /// max lines of text. Now, only support 1 line
  final int _maxLines = 1;

  /// content of text
  late String _text;

  /// [infiniteLoop] - space characters, init based  [loopSpace]
  String _spaces = '';

  /// [infiniteLoop] - save position of scroll
  double _scrollPosition = 0.0;

  /// [infiniteLoop] - auto-scroll timer, cancelled in [dispose]
  Timer? _timer;

  /// Whether the animation loop has started; it runs until [dispose].
  bool _started = false;

  /// Starts the animation once the text overflows. [build] calls this after
  /// every layout, so a text that only overflows later (a longer label, a
  /// narrower parent) still starts animating.
  void _startIfExceeded() {
    if (_started || !_exceeded || !mounted) return;
    _started = true;
    switch (widget.animation) {
      case OverFlowTextAnimations.scrollOpposite:
        _handlerScrollOpposite();
        break;
      case OverFlowTextAnimations.scrollRepeat:
        _handlerScrollRepeat();
        break;
      default:
        _handlerInfiniteLoop();
    }
  }

  Future _handlerScrollOpposite() async {
    /// scroll to end and wait delay
    /// then scroll to top
    while (mounted) {
      await Future.delayed(widget.delay);
      if (mounted && _scrollController.hasClients) {
        await _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: widget.animateDuration,
          curve: widget.curve,
        );
        await Future.delayed(widget.delay);
        if (mounted && _scrollController.hasClients) {
          await _scrollController.animateTo(
            _scrollController.position.minScrollExtent,
            duration: widget.animateDuration,
            curve: widget.curve,
          );
        }
      }
    }
  }

  Future _handlerScrollRepeat() async {
    /// scroll to end and wait delay
    /// then jump back to top
    while (mounted) {
      await Future.delayed(widget.delay);
      if (mounted && _scrollController.hasClients) {
        await _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: widget.animateDuration,
          curve: widget.curve,
        );
        await Future.delayed(widget.delay);
        if (mounted && _scrollController.hasClients) {
          _scrollController.jumpTo(
            _scrollController.position.minScrollExtent,
          );
        }
      }
    }
  }

  Future _handlerInfiniteLoop() async {
    for (int i = 0; i < widget.loopSpace; i++) {
      _spaces += ' ';
    }

    _scrollController.addListener(_scrollListener);

    /// Auto scroll with periodic
    _timer = Timer.periodic(widget.animateDuration, (Timer timer) {
      _autoScroll();
    });
  }

  /// Auto scroll
  void _autoScroll() {
    setState(() {
      _scrollPosition += widget.scrollSpace;
      _scrollController.animateTo(
        _scrollPosition,
        duration: widget.animateDuration,
        curve: Curves.linear,
      );
    });
  }

  /// Function listens for scroll event and checks scroll position
  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent) {
      setState(() {
        /// If the scroll position is near the end, add new text
        _text += '$_spaces${widget.text}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    _text = widget.text;

    return LayoutBuilder(builder: (context, size) {
      final span = TextSpan(
        text: _text,
        style: widget.style,
      );

      final tp = TextPainter(
          maxLines: _maxLines,
          textAlign: TextAlign.left,
          textDirection: TextDirection.ltr,
          text: span,
          strutStyle: StrutStyle(
            fontSize: widget.style?.fontSize,
            fontWeight: widget.style?.fontWeight,
            height: widget.style?.fontSize,
            fontStyle: widget.style?.fontStyle,
            fontFamily: widget.style?.fontFamily,
          ));

      // maxWidth, not minWidth: under loose constraints (inside a Row or a
      // Column) minWidth is 0, so every text looked overflowing and started
      // an animation loop. An unbounded width never overflows.
      tp.layout(maxWidth: size.maxWidth);

      /// check overflow
      _exceeded = tp.didExceedMaxLines;
      if (_exceeded && !_started) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _startIfExceeded());
      }

      return SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: Text.rich(
          span,
          maxLines: _maxLines,
          style: widget.style,
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();

    /// dispose controller
    _scrollController.dispose();
    super.dispose();
  }
}
