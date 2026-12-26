"""Adds stall watchers to a throwaway copy of the app, for the probe only."""
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])


def edit(path, old, new):
    text = path.read_text()
    assert old in text, (str(path), old)
    path.write_text(text.replace(old, new, 1))


main = root / 'lib/main.dart'
# Nothing from the probe reaches the real crash reports.
edit(main, 'return FirebaseCrashReporter();', 'return const NoopCrashReporter();')
edit(main, "  _trace.mark('dart:main');\n", "  _trace.mark('dart:main');\n  _probe();\n")
text = main.read_text()
text = text.replace("import '", "import 'dart:ui' show FrameTiming;\nimport 'package:flutter/scheduler.dart';\nimport '", 1)
text += '''
void _probe() {
  final watch = Stopwatch()..start();
  var last = 0;
  Timer.periodic(const Duration(milliseconds: 50), (_) {
    final now = watch.elapsedMilliseconds;
    // ignore: avoid_print
    if (now - last > 200) print('PROBE dart stall ${now - last} ms');
    last = now;
  });
  WidgetsFlutterBinding.ensureInitialized();
  SchedulerBinding.instance.addTimingsCallback((List<FrameTiming> timings) {
    var build = 0;
    var raster = 0;
    var span = 0;
    for (final t in timings) {
      if (t.buildDuration.inMilliseconds > build) {
        build = t.buildDuration.inMilliseconds;
      }
      if (t.rasterDuration.inMilliseconds > raster) {
        raster = t.rasterDuration.inMilliseconds;
      }
      if (t.totalSpan.inMilliseconds > span) span = t.totalSpan.inMilliseconds;
    }
    // ignore: avoid_print
    print('PROBE frames ${timings.length} build $build raster $raster span $span');
  });
}
'''
main.write_text(text)

router = root / 'lib/app/router.dart'
edit(router, '                  onEnd: duration == Duration.zero\n',
     """                  onEnd: duration == Duration.zero\n""")
edit(router, '                      : () {\n                          if (mounted &&',
     """                      : () {\n                          debugPrintSynchronously('PROBE fade end $i of ${widget.index}');\n                          if (mounted &&""")
edit(router, '  Widget build(BuildContext context) {\n    final duration = MediaQuery.disableAnimationsOf(context)\n        ? Duration.zero\n        : AppTokens.motionMedium;\n    return Stack(',
     """  Widget build(BuildContext context) {\n    debugPrintSynchronously('PROBE shell ${widget.index} still ${MediaQuery.disableAnimationsOf(context)}');\n    final duration = MediaQuery.disableAnimationsOf(context)\n        ? Duration.zero\n        : AppTokens.motionMedium;\n    return Stack(""")
edit(router, "import '", "import 'package:flutter/foundation.dart' show debugPrintSynchronously;\nimport '")

kotlin = root / 'android/app/src/main/kotlin/net/mrecode/mre_quran'
(kotlin / 'ProbeWatchdog.kt').write_text('''package net.mrecode.mre_quran

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

internal object ProbeWatchdog {
    private var started = false

    fun start() {
        if (started) return
        started = true
        val main = Handler(Looper.getMainLooper())
        thread(isDaemon = true) {
            while (true) {
                val answered = CountDownLatch(1)
                val asked = SystemClock.uptimeMillis()
                main.post { answered.countDown() }
                if (!answered.await(200, TimeUnit.MILLISECONDS)) {
                    do {
                        val stack = Looper.getMainLooper().thread.stackTrace.take(30).joinToString(" | ")
                        Log.w("PROBE", "main busy ${SystemClock.uptimeMillis() - asked} ms: $stack")
                    } while (!answered.await(500, TimeUnit.MILLISECONDS))
                    Log.w("PROBE", "main stall ended after ${SystemClock.uptimeMillis() - asked} ms")
                }
                Thread.sleep(100)
            }
        }
    }
}
''')
activity = kotlin / 'MainActivity.kt'
text = activity.read_text()
text, n = re.subn(r'(super\.onCreate\([^)]*\))', r'\1\n        ProbeWatchdog.start()', text, count=1)
assert n == 1, 'no onCreate in MainActivity'
activity.write_text(text)

# The candidate fix: a tab shown for the first time comes at once, no fade.
if sys.argv[2] == 'instant-first':
    edit(router, '  late final Set<int> _visible = {widget.index};\n',
         '  late final Set<int> _visible = {widget.index};\n'
         '  late final Set<int> _seen = {widget.index};\n'
         '  bool _instant = false;\n')
    edit(router, '    super.didUpdateWidget(oldWidget);\n    if (MediaQuery.disableAnimationsOf(context)) {',
         '    super.didUpdateWidget(oldWidget);\n'
         '    if (widget.index != oldWidget.index) _instant = _seen.add(widget.index);\n'
         '    if (_instant || MediaQuery.disableAnimationsOf(context)) {')
    edit(router, '    final duration = MediaQuery.disableAnimationsOf(context)\n        ? Duration.zero\n        : AppTokens.motionMedium;\n    return Stack(',
         '    final duration = _instant || MediaQuery.disableAnimationsOf(context)\n        ? Duration.zero\n        : AppTokens.motionMedium;\n    return Stack(')
