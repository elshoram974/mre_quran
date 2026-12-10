import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/config/app_config.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_pin_map.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../prayer/application/prayer_provider.dart';
import '../application/mosque_providers.dart';
import '../data/mosque_source.dart';
import '../domain/mosque.dart';
import 'mosque_labels.dart';
import 'mosque_map_controls.dart';

/// Reports a mosque OpenStreetMap's map lacks, or what one it has offers
/// ([existing]): the person moves the map until the pin is on it, writes
/// its name, ticks what it has (a place for wudu, toilets, …), may add a
/// word, and sends.
///
/// The app has no server: the report is a public, anonymous note on
/// OpenStreetMap, which the map's volunteers check and add, often within
/// days. The app does not add it to its own list; it shows once it is on the
/// map. When the note cannot be sent, the page offers OpenStreetMap's own
/// page for it.
class MosqueAddPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const MosqueAddPage({super.key, this.existing});

  /// The mosque on the map the details are for, or null for a missing one.
  final Mosque? existing;

  @override
  ConsumerState<MosqueAddPage> createState() => _MosqueAddPageState();
}

class _MosqueAddPageState extends ConsumerState<MosqueAddPage> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.nameIn(
      WidgetsBinding.instance.platformDispatcher.locale.languageCode,
    ),
  );
  final TextEditingController _comment = TextEditingController();
  final Set<MosqueFacility> _facilities = {};
  final AppPinMapController _map = AppPinMapController();
  MapPoint? _target;
  bool _sending = false;
  bool _failed = false;
  bool _locating = false;

  @override
  void dispose() {
    _name.dispose();
    _comment.dispose();
    super.dispose();
  }

  /// Puts the pin on the phone's place, asked for by the person's tap.
  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    final point = await readPlaceForMap(context, ref);
    if (!mounted) return;
    setState(() => _locating = false);
    if (point != null) await _moveTo(point);
  }

  /// Opens the map on a page of its own, and moves the pin where the person
  /// confirmed there.
  Future<void> _openFullMap(MapPoint at) async {
    final point = await context.push<MapPoint>(
      AppRoute.mosqueMap.path,
      extra: at,
    );
    if (point != null && mounted) await _moveTo(point);
  }

  Future<void> _moveTo(MapPoint point) async {
    setState(() => _target = point);
    await _map.moveTo(point, mosqueMapZoom);
  }

  Future<void> _send(MapPoint at) async {
    final name = _name.text.trim();
    if (name.isEmpty || _sending) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _failed = false;
    });
    try {
      await ref
          .read(mosqueSourceProvider)
          .report(
            MosqueReport(
              latitude: at.latitude,
              longitude: at.longitude,
              name: name,
              existing: widget.existing,
              facilities: {..._facilities},
              comment: _comment.text,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(AppSnackBar(context.l10n.mosqueAddSent));
      context.pop();
    } on MosqueSourceException catch (error) {
      AppLogger.debug('Mosque note not sent: $error');
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final place = ref.watch(prayerProvider.select((s) => s.value?.place));
    final existing = widget.existing;
    final MapPoint? start = existing != null
        ? (latitude: existing.latitude, longitude: existing.longitude)
        : place == null
        ? null
        : (latitude: place.latitude, longitude: place.longitude);
    final at = _target ?? start;
    final canSend = at != null && !_sending && _name.text.trim().isNotEmpty;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return AppPageScaffold(
      title: existing == null ? l10n.mosqueAddTitle : l10n.mosqueDetailsAdd,
      loading: _sending || _locating,
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The map takes less room while the keyboard is up, so the
            // field being typed in stays in sight.
            SizedBox(
              // Of the room left above what floats over the page.
              height:
                  (constraints.maxHeight -
                      MediaQuery.paddingOf(context).bottom) *
                  (keyboard ? 0.22 : 0.42),
              child: start == null
                  ? const SizedBox.shrink()
                  : Stack(
                      children: [
                        AppPinMap(
                          initial: start,
                          zoom: mosqueMapZoom,
                          controller: _map,
                          onMove: (target) => _target = target,
                          // The button and the link read the pin's place
                          // when the map settles.
                          onIdle: () => setState(() {}),
                        ),
                        PositionedDirectional(
                          top: AppTokens.spaceSmall,
                          start: AppTokens.gutterCompact,
                          end: AppTokens.gutterCompact,
                          child: IgnorePointer(
                            child: Center(
                              child: MosqueMapHint(l10n.mosqueAddPinHint),
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          bottom: AppTokens.spaceMedium,
                          end: AppTokens.gutterCompact,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              MosqueMapButton(
                                icon: Icons.open_in_full,
                                tooltip: l10n.mosqueMapExpand,
                                onPressed: at == null
                                    ? null
                                    : () => _openFullMap(at),
                              ),
                              const SizedBox(height: AppTokens.spaceSmall),
                              MosqueMapButton(
                                icon: Icons.my_location,
                                tooltip: l10n.mosqueMyLocation,
                                onPressed: _locating ? null : _locate,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsetsDirectional.all(
                  AppTokens.gutterCompact,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Label(l10n.mosqueAddNameLabel),
                    MRETextField(
                      controller: _name,
                      hintText: l10n.mosqueAddNameHint,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppTokens.spaceLarge),
                    _Label(l10n.mosqueFacilitiesAsk),
                    Wrap(
                      spacing: AppTokens.spaceSmall,
                      runSpacing: AppTokens.spaceSmall,
                      children: [
                        for (final facility in MosqueFacility.values)
                          FilterChip(
                            avatar: Icon(mosqueFacilityIcon(facility)),
                            label: Text(mosqueFacilityName(l10n, facility)),
                            selected: _facilities.contains(facility),
                            onSelected: (on) => setState(
                              () => on
                                  ? _facilities.add(facility)
                                  : _facilities.remove(facility),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.spaceLarge),
                    _Label(l10n.mosqueCommentLabel),
                    MRETextField(
                      controller: _comment,
                      hintText: l10n.mosqueCommentHint,
                      maxLines: 3,
                    ),
                    if (_failed) ...[
                      const SizedBox(height: AppTokens.spaceLarge),
                      AppNotice(l10n.mosqueAddFailed, error: true),
                      if (at != null)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: () => openLinkOrSay(
                              context,
                              ref,
                              AppConfig.osmNewNote(at.latitude, at.longitude),
                            ),
                            icon: const Icon(Icons.open_in_new),
                            label: Text(l10n.mosqueAddOnWeb),
                          ),
                        ),
                    ],
                    const SizedBox(height: AppTokens.spaceLarge),
                    Text(
                      existing == null
                          ? l10n.mosqueAddHint
                          : l10n.mosqueDetailsHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // The button stays in sight under the form, however long it is.
            MosqueBottomBar(
              child: FilledButton.icon(
                onPressed: canSend ? () => _send(at) : null,
                icon: const Icon(Icons.send_outlined),
                label: Text(l10n.mosqueAddSend),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The words over a group of the form.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: AppTokens.spaceSmall),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}
