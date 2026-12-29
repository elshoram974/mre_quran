import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../application/custom_reminders_provider.dart';
import '../data/reminder_voices.dart';
import '../domain/reminder_voice.dart';

/// Which of the three sounds is chosen.
enum _Sound { phone, spoken, file }

/// A reminder's sound: the phone's own, words read out, or a file of the
/// person's. Nothing where this install cannot make sounds.
class ReminderVoiceEditor extends ConsumerStatefulWidget {
  /// Creates the editor, opening on [initial]; [title] is what is read out
  /// until the person writes it otherwise.
  const ReminderVoiceEditor({
    super.key,
    required this.initial,
    required this.title,
    required this.onChanged,
  });

  /// The sound the reminder has.
  final ReminderVoice? initial;

  /// The reminder's words.
  final String title;

  /// Called with the sound as it is now.
  final ValueChanged<ReminderVoice?> onChanged;

  @override
  ConsumerState<ReminderVoiceEditor> createState() =>
      ReminderVoiceEditorState();
}

/// The state, which the form asks for a [ready] sound before saving.
class ReminderVoiceEditorState extends ConsumerState<ReminderVoiceEditor>
    with AutomaticKeepAliveClientMixin {
  // Scrolled out of the form it keeps the choice made, and its sound.
  @override
  bool get wantKeepAlive => true;

  late _Sound _sound;
  late final TextEditingController _text;

  /// Whether the person wrote what is read otherwise than the title.
  late bool _written;

  /// The sound last made from words, and the file last picked.
  ReminderVoice? _made;
  ReminderVoice? _picked;
  bool _busy = false;
  String? _problem;
  late final ReminderVoices _voices;
  late final CustomRemindersNotifier _reminders;

  @override
  void initState() {
    super.initState();
    _voices = ref.read(reminderVoicesProvider);
    _reminders = ref.read(customRemindersProvider.notifier);
    final initial = widget.initial;
    _sound = switch (initial?.kind) {
      null => _Sound.phone,
      ReminderVoiceKind.spoken => _Sound.spoken,
      ReminderVoiceKind.file => _Sound.file,
    };
    if (_sound == _Sound.spoken) _made = initial;
    if (_sound == _Sound.file) _picked = initial;
    _written = _made != null && _made!.text != widget.title;
    _text = TextEditingController(text: _written ? _made!.text : widget.title);
  }

  @override
  void didUpdateWidget(ReminderVoiceEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_written && _text.text != widget.title) _text.text = widget.title;
  }

  @override
  void dispose() {
    unawaited(_quietly(_voices.stop));
    // What was only listened to is not kept.
    unawaited(_reminders.sweepSounds());
    _text.dispose();
    super.dispose();
  }

  static Future<void> _quietly(Future<void> Function() call) async {
    try {
      await call();
    } on ReminderVoiceException {
      // Nothing was playing that could be stopped.
    }
  }

  String get _words => _text.text.trim();

  /// The sound as chosen; one not made yet has no [ReminderVoice.sound].
  ReminderVoice? get _current => switch (_sound) {
    _Sound.phone => null,
    _Sound.spoken => ReminderVoice.spoken(
      text: _words,
      sound: _made?.text == _words ? _made!.sound : '',
    ),
    _Sound.file => _picked,
  };

  /// What the sound is listed under on the phone.
  String get _title =>
      widget.title.isEmpty ? context.l10n.customReminderChannel : widget.title;

  String _said(ReminderVoiceException error) => error.noVoice
      ? context.l10n.reminderSoundNoVoice
      : context.l10n.reminderSoundFailed;

  /// Whether [voice] is no longer on the phone.
  Future<bool> _lost(ReminderVoice voice) async {
    try {
      return !await _voices.exists(voice.sound);
    } on ReminderVoiceException {
      return false;
    }
  }

  /// Makes the chosen sound ready to be heard; false when it cannot be, and
  /// the person is told why.
  Future<bool> ready() async {
    if (ref.read(reminderVoiceSupportedProvider).value != true) return true;
    setState(() => _problem = null);
    // A phone restored from another has the reminder, not its sound.
    if (_sound == _Sound.file && _picked != null && await _lost(_picked!)) {
      _picked = null;
    }
    if (_sound == _Sound.spoken && _made != null && await _lost(_made!)) {
      _made = null;
    }
    if (!mounted) return false;
    if (_sound == _Sound.file && _picked == null) {
      setState(() => _problem = context.l10n.reminderSoundMissing);
      return false;
    }
    if (_sound == _Sound.spoken && _made?.text != _words) {
      if (_words.isEmpty) {
        setState(() => _problem = context.l10n.reminderSoundMissing);
        return false;
      }
      final words = _words;
      setState(() => _busy = true);
      try {
        final sound = await _voices.speak(words, title: _title);
        if (!mounted) return false;
        _made = ReminderVoice.spoken(text: words, sound: sound);
      } on ReminderVoiceException catch (error) {
        if (!mounted) return false;
        setState(() => _problem = _said(error));
        return false;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
    widget.onChanged(_current);
    return true;
  }

  Future<void> _listen() async {
    if (!await ready() || !mounted) return;
    final sound = _current?.sound;
    if (sound == null) return;
    try {
      await _voices.play(sound);
    } on ReminderVoiceException catch (error) {
      if (mounted) setState(() => _problem = _said(error));
    }
  }

  Future<void> _pick() async {
    setState(() {
      _problem = null;
      _busy = true;
    });
    try {
      final picked = await _voices.pick(title: _title);
      if (!mounted || picked == null) return;
      _picked = ReminderVoice.file(name: picked.name, sound: picked.sound);
      widget.onChanged(_current);
    } on ReminderVoiceException catch (error) {
      if (mounted) setState(() => _problem = _said(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (ref.watch(reminderVoiceSupportedProvider).value != true) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final listen = OutlinedButton.icon(
      key: const ValueKey('reminderListen'),
      onPressed: _busy ? null : _listen,
      icon: _busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.play_arrow_rounded),
      label: Text(l10n.reminderListen),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        AppSectionHeader(title: l10n.reminderSoundLabel),
        AppSegmentedControl<_Sound>(
          segments: {
            _Sound.phone: l10n.reminderSoundPhone,
            _Sound.spoken: l10n.reminderSoundSpoken,
            _Sound.file: l10n.reminderSoundFile,
          },
          value: _sound,
          onChanged: (value) {
            unawaited(_quietly(_voices.stop));
            setState(() {
              _sound = value;
              _problem = null;
            });
            widget.onChanged(_current);
          },
        ),
        if (_sound == _Sound.spoken) ...[
          const SizedBox(height: 12),
          MRETextField(
            controller: _text,
            labelText: l10n.reminderSpokenField,
            maxLines: 3,
            inputFormatters: [
              LengthLimitingTextInputFormatter(ReminderVoice.maxText),
            ],
            onChanged: (text) {
              setState(() => _written = text.trim() != widget.title);
              widget.onChanged(_current);
            },
          ),
          const SizedBox(height: 4),
          Text(
            l10n.reminderSpokenHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          listen,
        ],
        if (_sound == _Sound.file) ...[
          const SizedBox(height: 12),
          if (_picked case final picked?) ...[
            AppCard(
              child: Row(
                children: [
                  const Icon(Icons.library_music_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      picked.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            key: const ValueKey('reminderPickFile'),
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.folder_open_outlined),
            label: Text(l10n.reminderPickFile),
          ),
          if (_picked != null) ...[const SizedBox(height: 8), listen],
        ],
        if (_sound != _Sound.phone &&
            defaultTargetPlatform == TargetPlatform.iOS) ...[
          const SizedBox(height: 8),
          AppNotice(l10n.reminderSoundIphoneLimit, icon: Icons.info_outline),
        ],
        if (_problem case final problem?) ...[
          const SizedBox(height: 8),
          AppNotice(problem, error: true),
        ],
      ],
    );
  }
}
