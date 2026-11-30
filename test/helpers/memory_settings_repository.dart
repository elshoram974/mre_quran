import 'package:mre_quran/features/settings/data/settings_repository.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

class MemorySettingsRepository implements SettingsRepository {
  /// Tests read the typeset text unless they say otherwise.
  AppSettings settings = const AppSettings(readerMode: ReaderMode.text);
  bool fail = false;

  @override
  Future<AppSettings> load() async {
    if (fail) throw StateError('Storage unavailable');
    return settings;
  }

  @override
  Future<void> save(AppSettings value, {AppSettings? previous}) async {
    if (fail) throw StateError('Storage unavailable');
    settings = value;
  }
}
