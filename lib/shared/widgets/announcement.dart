import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

/// Speaks a new [message] to assistive technology (D-074).
///
/// The platforms disagree about the best route, so this follows the pattern
/// Flutter's own Material date picker uses:
///
/// * Where announcements are supported ([MediaQuery.maybeSupportsAnnounceOf]
///   is true — iOS, web and the desktop platforms), each new message is sent
///   once with [SemanticsService.sendAnnouncement].
/// * Elsewhere (Android, where TalkBack asks for live regions instead, and
///   widget tests by default), [child] is wrapped in a [Semantics] node marked
///   `liveRegion` that carries [message]. The node stays in the tree when the
///   message is empty, so a message arriving is a label change on an existing
///   live region rather than a new node.
///
/// A rebuild with the same message sends nothing, so the same text is never
/// spoken twice while it stays on screen. Clearing the message (`null` or
/// empty) lets the same text speak again when it comes back. The child is
/// never changed: the visible text, layout and colours stay as they are.
class Announcement extends StatefulWidget {
  const Announcement({super.key, required this.message, required this.child});

  /// What to say. `null` or an empty string means "nothing to announce".
  final String? message;

  /// The visible content, which stays on screen as it is.
  final Widget child;

  @override
  State<Announcement> createState() => _AnnouncementState();
}

class _AnnouncementState extends State<Announcement> {
  /// The last message sent with [SemanticsService.sendAnnouncement]. A rebuild
  /// or a repeated action that shows the same message compares equal to it, so
  /// only a new message speaks.
  String? _sent;

  @override
  void initState() {
    super.initState();
    // An opening message (the first turn, the round result) is spoken after
    // the first frame, when MediaQuery and Directionality are ready.
    WidgetsBinding.instance.addPostFrameCallback((_) => _announceIfNew());
  }

  @override
  void didUpdateWidget(Announcement oldWidget) {
    super.didUpdateWidget(oldWidget);
    _announceIfNew();
  }

  void _announceIfNew() {
    if (!mounted) {
      return;
    }
    final String message = widget.message ?? '';
    if (message.isEmpty) {
      _sent = null;
      return;
    }
    if (message == _sent) {
      return;
    }
    _sent = message;
    if (!(MediaQuery.maybeSupportsAnnounceOf(context) ?? false)) {
      // Android and other platforms that discourage announcements: the
      // liveRegion node built below carries the message instead.
      return;
    }
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    ).catchError((Object error, StackTrace stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'wordshift',
          context: ErrorDescription(
            'while sending a screen-reader announcement',
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool supportsAnnounce =
        MediaQuery.maybeSupportsAnnounceOf(context) ?? false;
    if (supportsAnnounce) {
      return widget.child;
    }
    // Android: a persistent live region whose label is the message. The child
    // keeps its look; its semantics are replaced by the same words.
    return Semantics(
      container: true,
      liveRegion: true,
      label: widget.message ?? '',
      child: ExcludeSemantics(child: widget.child),
    );
  }
}
