import '../l10n/l10n.dart';
import '../platform/macos/macos_paste_access.dart';

/// One line on the macOS paste access setting, shared by setup and Settings.
String macosPasteAccessText(AppLocalizations l10n, MacosPasteAccess access) =>
    switch (access) {
      MacosPasteAccess.unrestricted ||
      MacosPasteAccess.allowed => l10n.sharedPasteAccessAllowed,
      MacosPasteAccess.notAsked => l10n.sharedPasteAccessNotAsked,
      MacosPasteAccess.ask => l10n.sharedPasteAccessAsk,
      MacosPasteAccess.denied => l10n.sharedPasteAccessDenied,
    };
