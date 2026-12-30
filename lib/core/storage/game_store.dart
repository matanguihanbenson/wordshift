import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_snapshot.dart';

/// Reads and writes the single stored snapshot (§12.1, D-018).
///
/// One JSON string under one key: closing and reopening the app resumes the round
/// (§9.6, E-9) and nothing here touches the network.
///
/// The store is the single source of truth for that snapshot, so it also
/// publishes the last one it loaded or saved: Home listens to [latest] and shows
/// the stored score and Resume state as soon as a round writes them, instead of
/// the copy it was built with at start (D-076).
class GameStore {
  /// Public so the tests can seed a corrupt or older record at the exact key
  /// the store reads, instead of duplicating the string.
  static const String storageKey = 'wordshift.game.snapshot';

  final ValueNotifier<GameSnapshot?> _latest = ValueNotifier<GameSnapshot?>(
    null,
  );

  /// The last snapshot this store loaded or saved; null until the first call.
  ValueListenable<GameSnapshot?> get latest => _latest;

  /// Missing, unreadable or older-schema state is treated as "no game yet"
  /// rather than repaired, because the MVP has no migration and a guessed repair
  /// would silently change the player's round.
  Future<GameSnapshot> load() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? raw = preferences.getString(storageKey);
    GameSnapshot snapshot = const GameSnapshot.empty();
    if (raw != null) {
      try {
        final Map<String, dynamic> json = jsonDecode(raw) as Map<String, dynamic>;
        if (json['schemaVersion'] == GameSnapshot.schemaVersion) {
          snapshot = GameSnapshot.fromJson(json);
        }
      } on Object {
        snapshot = const GameSnapshot.empty();
      }
    }
    _latest.value = snapshot;
    return snapshot;
  }

  Future<void> save(GameSnapshot snapshot) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString(storageKey, jsonEncode(snapshot.toJson()));
    // Published only after the write lands, so a listener never shows a score
    // that failed to store.
    _latest.value = snapshot;
  }
}
