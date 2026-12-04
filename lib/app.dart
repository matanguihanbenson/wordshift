import 'package:flutter/material.dart';

import 'core/constants/app_strings.dart';
import 'core/models/game_snapshot.dart';
import 'core/storage/game_store.dart';
import 'core/theme/app_theme.dart';
import 'core/words/word_list_repository.dart';
import 'features/home/home_screen.dart';

/// The app root.
///
/// §4.2 loads the bundled list at startup and §12.1 reads the stored snapshot
/// in the same step, so Home knows whether to offer Resume without a second read
/// and no round ever starts against a half-loaded list.
class WordShiftApp extends StatefulWidget {
  const WordShiftApp({super.key});

  @override
  State<WordShiftApp> createState() => _WordShiftAppState();
}

class _WordShiftAppState extends State<WordShiftApp> {
  final GameStore _store = GameStore();
  final WordListRepository _repository = WordListRepository();
  final ThemeData _theme = buildAppTheme();
  late Future<_Bootstrap> _bootstrap = _load();

  Future<_Bootstrap> _load() async {
    final Set<String> words = await _repository.load();
    final Set<String> common = await _repository.loadCommon();
    final GameSnapshot snapshot = await _store.load();
    return _Bootstrap(words, common, snapshot);
  }

  void _retry() {
    setState(() {
      _bootstrap = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: _theme,
      home: FutureBuilder<_Bootstrap>(
        future: _bootstrap,
        builder: (BuildContext context, AsyncSnapshot<_Bootstrap> snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const Text(AppStrings.loadingFailed),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _retry,
                        child: const Text(AppStrings.retry),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          final _Bootstrap? data = snapshot.data;
          if (data == null) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return HomeScreen(
            store: _store,
            words: data.words,
            common: data.common,
            snapshot: data.snapshot,
          );
        },
      ),
    );
  }
}

/// What the first screen needs, loaded together so a round cannot start without
/// both the word list and the stored state.
class _Bootstrap {
  const _Bootstrap(this.words, this.common, this.snapshot);

  final Set<String> words;

  /// The words pairs are built from (D-032), loaded with the list so Setup never
  /// starts a search against half of what it needs.
  final Set<String> common;

  final GameSnapshot snapshot;
}
