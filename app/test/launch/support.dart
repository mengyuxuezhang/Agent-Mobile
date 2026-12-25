// Shared pieces of the launch screen tests: a native side that records what it is asked, the
// shipped launcher icon drawn the way the system splash draws it, and a pump.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dsh_app/launch/custom_launch.dart';
import 'package:dsh_app/launch/launch_state.dart';
import 'package:dsh_app/launch/whale_motion.dart';
import 'package:dsh_app/ui/launch/launch_overlay.dart';
import 'package:dsh_app/ui/launch/whale_painter.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_fonts.dart';

class FakeLaunchChannel extends LaunchChannel {
  FakeLaunchChannel({this.answer});

  final Map<Object?, Object?>? answer;
  final calls = <String>[];
  final marks = <String>[];
  void Function(Rect? icon, {bool removed})? onSystemSplash;

  /// Holds `reveal` until completed (the native fade).
  Completer<void>? fading;

  @override
  Future<Map<Object?, Object?>?> begin() async {
    calls.add('begin');
    return answer;
  }

  @override
  Future<bool> reveal() async {
    calls.add('reveal');
    if (fading case final f?) await f.future;
    return true;
  }

  @override
  Future<void> mark(String name) async => marks.add(name);

  @override
  Future<void> done() async => calls.add('done');

  @override
  void listen(void Function(Rect? icon, {bool removed}) onSystemSplash) => this.onSystemSplash = onSystemSplash;

  @override
  void stopListening() => calls.add('stopListening');
}

/// The managed build stages the project icon only at packaging time.
/// Supply a distinct system bitmap for each simulated Android launcher.
Future<ui.Image> shippedIcon(int px, {String variant = 'mist'}) => flatImage(px, px, switch (variant) {
  'night' => const Color(0xff182445),
  'frost' => const Color(0xffb9ddff),
  'ink' => const Color(0xff151515),
  _ => const Color(0xff3745ad),
});

/// A plain square in [color], for tests that only measure.
Future<ui.Image> flatImage(int width, int height, Color color) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), Paint()..color = color);
  return recorder.endRecording().toImage(width, height);
}

LaunchSnapshot snapshotFor({
  ui.Image? icon,
  int sdk = 35,
  bool systemSplash = true,
  bool dark = false,
  int iconPx = 320,
  bool coldEngine = false,
  bool systemIcon = true,
  bool motionAfterReady = false,
  Color? background,
}) => LaunchSnapshot(
  sdk: sdk,
  systemSplash: systemSplash,
  iconPx: iconPx,
  icon: icon,
  background: background ?? (dark ? LaunchColors.nightTop : LaunchColors.mistTop),
  backgroundBottom: dark ? LaunchColors.nightBottom : LaunchColors.mistBottom,
  dark: dark,
  coldEngine: coldEngine,
  systemIcon: systemIcon,
  motionAfterReady: motionAfterReady,
);

/// The phone the goldens are drawn on: 390 × 844 at 2× (the shell goldens' surface).
void usePhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.padding = const FakeViewPadding(top: 64, bottom: 48);
  tester.view.viewPadding = const FakeViewPadding(top: 64, bottom: 48);
  addTearDown(tester.view.reset);
}

/// The overlay over a stand-in home, as the app root stacks it.
Widget launchApp(
  LaunchController controller, {
  Brightness brightness = Brightness.light,
  bool reduceMotion = false,
  Widget home = const Scaffold(body: Center(child: Text('home'))),
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: withTestFonts(buildLightTheme()),
  darkTheme: withTestFonts(buildDarkTheme()),
  themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
  locale: const Locale('zh', 'CN'),
  supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: Stack(
      fit: StackFit.expand,
      children: [
        child!,
        LaunchOverlay(controller: controller),
      ],
    ),
  ),
  home: home,
);

/// Rect of [finder] rounded to 1/1000 of a logical pixel, to compare geometry.
Rect rectOf(WidgetTester tester, Finder finder) {
  final r = tester.getRect(finder);
  double round(double v) => (v * 1000).roundToDouble() / 1000;
  return Rect.fromLTRB(round(r.left), round(r.top), round(r.right), round(r.bottom));
}

double opacityOf(WidgetTester tester, Finder finder) => tester.widget<Opacity>(finder).opacity;

/// Angle helper for the sweep geometry.
double degrees(double radians) => radians * 180 / math.pi;

/// The default motion's canvas, while the whale plays.
final whaleCanvas = find.byKey(LaunchOverlay.whaleKey);

WhalePainter whaleOf(WidgetTester tester) => tester.widget<CustomPaint>(whaleCanvas).painter! as WhalePainter;

/// How far into the whale's timeline the launch screen is, ms.
double whaleMs(WidgetTester tester) => whaleOf(tester).progress.value * WhaleMotion.total.inMilliseconds;
