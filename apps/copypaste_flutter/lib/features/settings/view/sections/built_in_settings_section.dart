import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../controller/settings_navigation_state.dart';
import '../settings_search_target.dart';

/// The keys settings navigation scrolls to, one per target id, kept for as
/// long as the settings screen lives.
class SettingsTargetKeys {
  final _keys = <String, GlobalKey>{};

  /// The key of the row a `result-…` id names.
  GlobalKey operator [](String id) =>
      _keys.putIfAbsent(id, () => GlobalKey(debugLabel: id));

  /// The key of a section's root.
  GlobalKey section(SettingsSectionId section) =>
      this['section-${section.slug}'];
}

/// A built-in settings section. It owns its rows, the keys search scrolls
/// to, the search targets of those rows and whether it shows at all; the
/// settings screen only places it, with feature contributions after it.
///
/// Sections are recreated with the screen's widget and hold no state of
/// their own: row keys live in [keys], and the screen keeps anything else.
abstract class BuiltInSettingsSection {
  const BuiltInSettingsSection({required this.keys});

  final SettingsTargetKeys keys;

  SettingsSectionId get id;

  /// The key of the section's root.
  GlobalKey get sectionKey => keys.section(id);

  /// Whether the section is listed, given whether features contribute rows
  /// to it. Platforms the section is not for are checked separately.
  bool isAvailable({required bool hasContributions}) => true;

  /// Whether feature contributions share one frame titled like [id] with
  /// this section's rows, which then come first, rather than following it.
  bool get sharesFrameWithContributions => false;

  /// Whether leaving the section may lose input it holds.
  bool get holdsInput => false;

  /// The rows settings search can reveal, each only while it is shown.
  List<SettingsSearchTarget> searchTargets(BuildContext context) => const [];

  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  });

  /// A search target in this section that reveals the row keyed by [id].
  @protected
  SettingsSearchTarget target(
    String id, {
    required String label,
    required String description,
    String keywords = '',
  }) => SettingsSearchTarget(
    id: id,
    section: this.id,
    label: label,
    description: description,
    keywords: keywords,
    targetKey: keys[id],
  );
}
