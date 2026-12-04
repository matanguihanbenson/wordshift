import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_snapshot.dart';

/// Reads and writes the single stored snapshot (§12.1, D-018).
///
/// One JSON string under one key: closing and reopening the app resumes the round
/// (§9.6, E-9) and nothing here touches the network.
class GameStore {
  static const String _key = 'wordshift.game.snapshot';

  /// Missing, unreadable or older-schema state is treated as "no game yet"
  /// rather than repaired, because the MVP has no migration and a guessed repair
  /// would silently change the player's round.
  Future<GameSnapshot> load() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? raw = preferences.getString(_key);
    if (raw == null) {
      return const GameSnapshot.empty();
    }
    try {
      final Map<String, dynamic> json = jsonDecode(raw) as Map<String, dynamic>;
      if (json['schemaVersion'] != GameSnapshot.schemaVersion) {
        return const GameSnapshot.empty();
      }
      return GameSnapshot.fromJson(json);
    } on Object {
      return const GameSnapshot.empty();
    }
  }

  Future<void> save(GameSnapshot snapshot) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString(_key, jsonEncode(snapshot.toJson()));
  }
}
