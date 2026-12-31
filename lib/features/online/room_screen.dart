import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/chunky_field.dart';
import '../../shared/widgets/content_frame.dart';
import '../../shared/widgets/focus_ring.dart';
import '../../shared/widgets/preview_badge.dart';
import '../../shared/widgets/primary_button.dart';

/// Room code, UI only (D-028).
///
/// Create and join sit on one screen because they are two halves of the same
/// action. The code is generated locally so the copy control has something real
/// to copy; nothing is registered on a server, and the waiting line is a
/// placeholder for the room state a later build will hold.
class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  /// No vowels and no look-alike characters: a code is read aloud and typed by
  /// someone else, so `0/O` and `1/I` would cause avoidable wrong rooms.
  static const String _alphabet = 'BCDFGHJKLMNPQRSTVWXYZ23456789';

  final TextEditingController _joinCode = TextEditingController();
  late final String _code = _generateCode();
  bool _copied = false;

  String _generateCode() {
    final Random random = Random();
    return List<String>.generate(
      6,
      (_) => _alphabet[random.nextInt(_alphabet.length)],
      growable: false,
    ).join();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _code));
    if (!mounted) {
      return;
    }
    setState(() => _copied = true);
  }

  @override
  void dispose() {
    _joinCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? const FocusBackButton()
            : null,
        title: const Text(AppStrings.roomCode),
        actions: const <Widget>[
          Padding(
            padding: EdgeInsets.only(right: DesignTokens.gap),
            child: Center(child: PreviewBadge()),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentFrame(
          padding: EdgeInsets.zero,
          child: ListView(
            padding: const EdgeInsets.all(DesignTokens.gap),
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(DesignTokens.gap),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        AppStrings.createRoom,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: DesignTokens.gap),
                      // A six-character code at a large text setting is wider
                      // than a small phone; scaling it down keeps the whole code
                      // readable instead of clipping it (rule 24).
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SelectableText(
                          _code,
                          style: theme.textTheme.displaySmall?.copyWith(
                            letterSpacing: 8,
                          ),
                        ),
                      ),
                      const SizedBox(height: DesignTokens.gap),
                      FocusRing(
                        borderRadius: BorderRadius.circular(
                          DesignTokens.tileRadius,
                        ),
                        child: OutlinedButton.icon(
                          onPressed: _copy,
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: Text(
                            _copied
                                ? AppStrings.codeCopied
                                : AppStrings.copyCode,
                          ),
                        ),
                      ),
                      const SizedBox(height: DesignTokens.gap / 2),
                      Text(
                        AppStrings.waitingForOpponent,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: DesignTokens.gap),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(DesignTokens.gap),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        AppStrings.joinRoom,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: DesignTokens.gap),
                      // The room lookup does not exist yet, so joining stays
                      // unavailable rather than pretending to search.
                      ChunkyField(
                        label: AppStrings.roomCodeLabel,
                        controller: _joinCode,
                        hintText: AppStrings.joinCodeHint,
                        maxLength: 6,
                        textCapitalization: TextCapitalization.characters,
                      ),
                      const SizedBox(height: DesignTokens.gap),
                      PrimaryButton(
                        label: AppStrings.joinRoom,
                        onPressed: null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: DesignTokens.gap),
              Text(
                AppStrings.previewNote,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
