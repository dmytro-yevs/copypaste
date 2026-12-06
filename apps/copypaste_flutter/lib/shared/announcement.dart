import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

/// Tells assistive technology about a change the user did not move focus to.
///
/// Where the platform discourages direct announcements, the changed content
/// is a live region instead; [send] then stays silent and [region] marks it.
abstract final class Announcement {
  static void send(BuildContext context, String message) {
    if (!MediaQuery.supportsAnnounceOf(context)) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      ),
    );
  }

  static Widget region(BuildContext context, {required Widget child}) =>
      MediaQuery.supportsAnnounceOf(context)
      ? child
      : Semantics(container: true, liveRegion: true, child: child);
}
