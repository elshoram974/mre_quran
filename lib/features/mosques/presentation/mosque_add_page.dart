import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/config/app_config.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_map_pin.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../prayer/application/prayer_provider.dart';
import '../application/mosque_providers.dart';
import '../data/mosque_source.dart';
import '../domain/mosque.dart';
import 'mosque_labels.dart';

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
  LatLng? _target;
  bool _sending = false;
  bool _failed = false;

  /// Close enough to put the pin on one building.
  static const double _zoom = 18;

  @override
  void dispose() {
    _name.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send(LatLng at) async {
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
    final place = ref.watch(prayerProvider.select((s) => s.value?.place));
    final existing = widget.existing;
    final start = existing != null
        ? LatLng(existing.latitude, existing.longitude)
        : place == null
        ? null
        : LatLng(place.latitude, place.longitude);
    final at = _target ?? start;
    return AppPageScaffold(
      title: existing == null ? l10n.mosqueAddTitle : l10n.mosqueDetailsAdd,
      loading: _sending,
      body: Column(
        children: [
          Expanded(
            child: start == null
                ? const SizedBox.shrink()
                : Stack(
                    children: [
                      RepaintBoundary(
                        child: GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: start,
                            zoom: _zoom,
                          ),
                          buildingsEnabled: false,
                          indoorViewEnabled: false,
                          tiltGesturesEnabled: false,
                          rotateGesturesEnabled: false,
                          compassEnabled: false,
                          mapToolbarEnabled: false,
                          myLocationButtonEnabled: false,
                          onCameraMove: (position) => _target = position.target,
                          // The button and the link read the pin's place
                          // when the map settles.
                          onCameraIdle: () => setState(() {}),
                        ),
                      ),
                      const IgnorePointer(child: Center(child: AppMapPin())),
                    ],
                  ),
          ),
          SafeArea(
            top: false,
            child: ConstrainedBox(
              // Small screens and large text: the panel scrolls rather than
              // push the map away.
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.5,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.all(
                  AppTokens.gutterCompact,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppNotice(
                      existing == null
                          ? l10n.mosqueAddHint
                          : l10n.mosqueDetailsHint,
                      icon: Icons.info_outline,
                    ),
                    const SizedBox(height: AppTokens.spaceMedium),
                    MRETextField(
                      controller: _name,
                      hintText: l10n.mosqueAddNameHint,
                      textInputAction: TextInputAction.send,
                      onChanged: (_) => setState(() {}),
                      onFieldSubmitted: (_) {
                        if (at != null) _send(at);
                      },
                    ),
                    const SizedBox(height: AppTokens.spaceMedium),
                    Text(
                      l10n.mosqueFacilitiesAsk,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppTokens.spaceSmall),
                    Wrap(
                      spacing: AppTokens.spaceSmall,
                      runSpacing: AppTokens.spaceSmall,
                      children: [
                        for (final facility in MosqueFacility.values)
                          FilterChip(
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
                    const SizedBox(height: AppTokens.spaceMedium),
                    MRETextField(
                      controller: _comment,
                      hintText: l10n.mosqueCommentHint,
                      maxLines: 3,
                    ),
                    if (_failed) ...[
                      const SizedBox(height: AppTokens.spaceMedium),
                      AppNotice(l10n.mosqueAddFailed, error: true),
                      if (at != null)
                        TextButton.icon(
                          onPressed: () => openLinkOrSay(
                            context,
                            ref,
                            AppConfig.osmNewNote(at.latitude, at.longitude),
                          ),
                          icon: const Icon(Icons.open_in_new),
                          label: Text(l10n.mosqueAddOnWeb),
                        ),
                    ],
                    const SizedBox(height: AppTokens.spaceMedium),
                    FilledButton.icon(
                      onPressed:
                          at == null || _sending || _name.text.trim().isEmpty
                          ? null
                          : () => _send(at),
                      icon: const Icon(Icons.send_outlined),
                      label: Text(l10n.mosqueAddSend),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
