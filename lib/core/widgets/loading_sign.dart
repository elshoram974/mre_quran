import 'package:flutter/widgets.dart';

/// How many parts in view say they are still waiting for their data. The
/// launch screen stays over a screen opened from outside the app (a
/// notification, a widget, a shortcut) until none does, so no loading is seen
/// there either.
class LoadingSigns {
  /// The signs in view now.
  int shown = 0;
}

/// Gives the [LoadingSign]s below it [signs] to be counted in.
class LoadingSignsScope extends InheritedWidget {
  /// Creates the scope over [child].
  const LoadingSignsScope({
    super.key,
    required this.signs,
    required super.child,
  });

  /// Where the signs below are counted.
  final LoadingSigns signs;

  @override
  bool updateShouldNotify(LoadingSignsScope oldWidget) => false;
}

/// Counts [child] as loading for as long as it is in view. Wrap every loader
/// and placeholder in it. A page offstage (covered by another, or a tab not
/// shown) has its tickers off and does not count.
class LoadingSign extends StatefulWidget {
  /// Creates the sign over [child].
  const LoadingSign({super.key, required this.child});

  /// The loader or placeholder.
  final Widget child;

  @override
  State<LoadingSign> createState() => _LoadingSignState();
}

class _LoadingSignState extends State<LoadingSign> {
  LoadingSigns? _counted;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _countIn(
      TickerMode.valuesOf(context).enabled
          ? context.getInheritedWidgetOfExactType<LoadingSignsScope>()?.signs
          : null,
    );
  }

  @override
  void dispose() {
    _countIn(null);
    super.dispose();
  }

  void _countIn(LoadingSigns? signs) {
    if (identical(signs, _counted)) return;
    _counted?.shown--;
    signs?.shown++;
    _counted = signs;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
