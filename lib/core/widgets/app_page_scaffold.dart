import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../l10n/l10n.dart';
import '../theme/app_platform.dart';
import '../theme/app_tokens.dart';
import 'app_glass_bar.dart';
import 'loading_sign.dart';

/// Scaffold for screens pushed on top of the tab shell.
///
/// iOS gets a glass app bar ([AppGlassBar]) with a glass back button. Android
/// gets a Material 3 top app bar. Scroll views pad with `pagePadding(context)`,
/// from any context, the page's own included: on both, the page starts the
/// bar's height down and keeps the status bar in its [MediaQuery] padding, so
/// its first line rests just below the bar and the status bar is never counted
/// twice. Scrolled content passes under the bar.
///
/// A page that draws itself before its data has arrived says so in the bar
/// with [loading] (`docs/UI_RULES.md`, section 5).
class AppPageScaffold extends StatelessWidget {
  /// Creates a scaffold titled [title].
  const AppPageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.loading = false,
    this.scrollEdge = true,
    this.titleContent,
    this.resizeForKeyboard = true,
  });

  /// Bar title.
  final String title;

  /// What stands in the bar in the title's place, from the back button to the
  /// end: a search field, say. The bar is taller for it, and its text grows
  /// no further than [AppTokens.chromeTextScaleMax]. [title] still names the
  /// page.
  final Widget? titleContent;

  /// Whether the page shrinks above the keyboard. Off where the keyboard may
  /// simply cover its foot, as under a map searched from the bar, which then
  /// does not move.
  final bool resizeForKeyboard;

  /// Whether iOS fades what scrolls under the bar. Off where a map starts
  /// right under it: nothing scrolls there, and the fade only washes the map
  /// and lays one more layer over the phone's own view.
  final bool scrollEdge;

  /// Page content.
  final Widget body;

  /// Whether the page is still waiting for what it shows. The bar says so in
  /// each platform's own way, a thin line along its bottom edge on Android
  /// and a spinner at its end on iOS, without moving anything, and screen
  /// readers announce it. A wait shorter than [AppTokens.loaderDelay] shows
  /// nothing.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final content = switch (titleContent) {
      null => null,
      final widget => MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppTokens.chromeTextScaleMax,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: title,
          child: widget,
        ),
      ),
    };
    if (!context.isCupertino) {
      final barHeight = content == null
          ? kToolbarHeight
          : AppTokens.searchBarHeight;
      return Scaffold(
        resizeToAvoidBottomInset: resizeForKeyboard,
        appBar: AppBar(
          toolbarHeight: barHeight,
          titleSpacing: content == null ? null : 0,
          title: content == null
              ? Text(title)
              : Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: AppTokens.spaceMedium,
                  ),
                  child: content,
                ),
          // Stacked behind the toolbar and outside its layout, so the title
          // stays where it is when the line comes and goes.
          flexibleSpace: loading ? const AppBarLoading() : null,
        ),
        // The body reaches up behind the bar, which hands it the status bar
        // and the bar's height as padding; the bar's part is taken back off.
        extendBodyBehindAppBar: true,
        body: Builder(
          builder: (context) {
            final media = MediaQuery.of(context);
            return Padding(
              padding: EdgeInsetsDirectional.only(top: barHeight),
              child: MediaQuery(
                data: media.copyWith(
                  padding: media.padding.copyWith(
                    top: media.padding.top - barHeight,
                  ),
                ),
                child: body,
              ),
            );
          },
        ),
      );
    }
    final barHeight = content == null
        ? AppTokens.appBarHeight
        : AppTokens.glassSearchBarHeight;
    return Material(
      type: MaterialType.transparency,
      child: GlassScaffold(
        resizeToAvoidBottomInset: resizeForKeyboard,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        // The bar brings its own scroll edge effect.
        topEdgeFade: false,
        appBar: AppGlassBar(
          title: title,
          titleContent: content,
          height: barHeight,
          scrollEdge: scrollEdge,
          leading: GlassButton(
            icon: const BackButtonIcon(),
            label: context.l10n.back,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          // The glass bar centres its title on its whole width, so a spinner
          // in the trailing slot does not move it either.
          actions: loading ? const [AppBarLoading()] : null,
        ),
        body: Padding(
          padding: EdgeInsetsDirectional.only(top: barHeight),
          child: GlassInsetBody(compact: false, hasAppBar: false, child: body),
        ),
      ),
    );
  }
}

/// The bar's sign that the page is loading: Material's thin line along the
/// bar's bottom edge, or the glass kit's spinner where iOS puts a bar button.
/// It waits [AppTokens.loaderDelay] before showing, so a quick load shows no
/// loader at all, and it takes the same room shown or not. Put it in
/// `AppBar.flexibleSpace` on Android and in `AppGlassBar.actions` on iOS.
/// Every page and tab drawn inert before its data shows it
/// (`docs/UI_RULES.md`, section 5, rule 9).
class AppBarLoading extends StatefulWidget {
  /// Creates the loader.
  const AppBarLoading({super.key});

  @override
  State<AppBarLoading> createState() => _AppBarLoadingState();
}

class _AppBarLoadingState extends State<AppBarLoading> {
  late final Timer _delay;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _delay = Timer(AppTokens.loaderDelay, () => setState(() => _shown = true));
  }

  @override
  void dispose() {
    _delay.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LoadingSign(child: _line(context));

  Widget _line(BuildContext context) {
    final label = context.l10n.loading;
    if (!context.isCupertino) {
      return Align(
        alignment: AlignmentDirectional.bottomCenter,
        child: _shown
            ? Semantics(
                liveRegion: true,
                child: LinearProgressIndicator(
                  minHeight: AppTokens.barProgressHeight,
                  semanticsLabel: label,
                ),
              )
            : null,
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: AppTokens.appBarHeight,
      child: _shown
          ? Center(
              child: Semantics(
                liveRegion: true,
                child: GlassProgressIndicator.circular(
                  color: scheme.primary,
                  backgroundColor: scheme.surfaceContainerHighest,
                  semanticLabel: label,
                ),
              ),
            )
          : null,
    );
  }
}

/// Publishes the floating glass bar heights through [MediaQuery.padding] so
/// pages can pad their content with `pagePadding`.
class GlassInsetBody extends StatelessWidget {
  /// Creates the wrapper. [compact] also reserves room for the tab bar.
  const GlassInsetBody({
    super.key,
    required this.compact,
    required this.hasAppBar,
    required this.child,
  });

  /// Whether a floating bottom tab bar is shown.
  final bool compact;

  /// Whether a floating glass app bar is shown.
  final bool hasAppBar;

  /// Page content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          top: media.padding.top + (hasAppBar ? AppTokens.appBarHeight : 0),
          bottom: media.padding.bottom + (compact ? AppTokens.barClearance : 0),
        ),
      ),
      // The glass kit is built on the SDK's Cupertino library, which cannot
      // see this app's theme: under its scaffold every icon with no colour of
      // its own would turn system blue.
      child: IconTheme(
        data: Theme.of(context).iconTheme,
        // A glass screen has no Material Scaffold, and a SnackBar has nowhere
        // to appear without one. This transparent one gives it a place. The
        // empty bottom bar is the glass bar's room: a SnackBar floats above
        // it, and the page still runs underneath, as `extendBody` keeps it.
        child: Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: false,
          extendBody: true,
          bottomNavigationBar: compact
              ? const SizedBox(height: AppTokens.barClearance)
              : null,
          body: child,
        ),
      ),
    );
  }
}
