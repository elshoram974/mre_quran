import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/dhikr.dart';

/// Whom the duas said for another person are said for, a man or a woman. It
/// lasts while the app is open: each opening starts with a man, the words as
/// the evidence gives them.
final duaAddresseeProvider =
    NotifierProvider<DuaAddresseeNotifier, DuaAddressee>(
      DuaAddresseeNotifier.new,
    );

/// Owns [duaAddresseeProvider].
class DuaAddresseeNotifier extends Notifier<DuaAddressee> {
  @override
  DuaAddressee build() => DuaAddressee.man;

  /// Says the duas for [addressee].
  void choose(DuaAddressee addressee) => state = addressee;
}
