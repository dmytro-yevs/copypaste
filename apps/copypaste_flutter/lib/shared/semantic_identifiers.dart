/// Stable, non-localized identifiers of top-level surfaces.
///
/// Accessibility bridges expose them where the platform supports it (Android
/// resource-id, Windows UI Automation AutomationId), so automation can find a
/// surface without depending on its copy. Never translate or rename casually.
abstract final class SemanticIdentifiers {
  static const onboarding = 'onboarding';
  static const appShell = 'app-shell';
}
