import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overflow_text_animated/overflow_text_animated.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

OverflowTextAnimated _text(String text, OverFlowTextAnimations animation) =>
    OverflowTextAnimated(
      text: text,
      style: const TextStyle(fontSize: 14),
      animation: animation,
      delay: const Duration(milliseconds: 100),
      animateDuration: const Duration(milliseconds: 100),
    );

const _long = 'A text that is far too long to fit in fifty pixels';

void main() {
  // flutter_test fails a test whose timers are still pending when it ends, so
  // each test also checks that no animation loop is left running.

  testWidgets('a text that fits in a Column does not start animating', (
    tester,
  ) async {
    await tester.pumpWidget(_app(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_text('Short', OverFlowTextAnimations.scrollRepeat)],
    )));
    await tester.pump(const Duration(seconds: 1));
  });

  for (final animation in [
    OverFlowTextAnimations.scrollRepeat,
    OverFlowTextAnimations.scrollOpposite,
  ]) {
    testWidgets('$animation scrolls an overflowing text and stops once it is '
        'gone', (tester) async {
      await tester.pumpWidget(_app(Center(
        child: SizedBox(width: 50, child: _text(_long, animation)),
      )));
      await tester.pump();
      // The delay ends and the scroll starts, then it is drawn halfway.
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pump(const Duration(milliseconds: 50));
      final position = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(position.position.pixels, greaterThan(0));

      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('infiniteLoop cancels its timer once it is gone', (tester) async {
    await tester.pumpWidget(_app(Center(
      child: SizedBox(
        width: 50,
        child: _text(_long, OverFlowTextAnimations.infiniteLoop),
      ),
    )));
    await tester.pump(const Duration(milliseconds: 500));

    await tester.pumpWidget(_app(const SizedBox()));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a text that only overflows after a change starts scrolling', (
    tester,
  ) async {
    Widget box(String text) => _app(Center(
          child: SizedBox(
            width: 50,
            child: _text(text, OverFlowTextAnimations.scrollRepeat),
          ),
        ));
    // 'Hi' fits 50 px in the test font (14 px a letter).
    await tester.pumpWidget(box('Hi'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.pumpWidget(box(_long));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 50));
    final position = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(position.position.pixels, greaterThan(0));

    await tester.pumpWidget(_app(const SizedBox()));
    await tester.pump(const Duration(seconds: 1));
  });
}
