// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonClose => 'Fermer';

  @override
  String get commonDone => 'Terminé';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonTryAgain => 'Réessayer';

  @override
  String get commonCopy => 'Copier';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonContinue => 'Continuer';

  @override
  String get commonBack => 'Retour';

  @override
  String get commonOpenSettings => 'Ouvrir les paramètres';

  @override
  String get commonLoading => 'Chargement';

  @override
  String get commonApply => 'Appliquer';

  @override
  String get commonClear => 'Effacer';

  @override
  String get commonUndo => 'Annuler';

  @override
  String get commonPin => 'Épingler';

  @override
  String get commonEnable => 'Activer';

  @override
  String get commonChoose => 'Choisir';

  @override
  String get commonListSeparator => ', ';

  @override
  String get commonDetailSeparator => ' · ';

  @override
  String get settingsLanguageTitle => 'Langue';

  @override
  String get settingsLanguageDescription =>
      'Choisissez la langue de l’interface de CopyPaste.';

  @override
  String get settingsLanguageSystem => 'Langue du système';

  @override
  String get settingsLanguageKeywords =>
      'langue paramètres régionaux traduction interface language locale translation interface';

  @override
  String get settingsRuntimeLaunchAtLoginUpdateFailed =>
      'Impossible de modifier le lancement à l’ouverture de session. Réessayez.';

  @override
  String get settingsRuntimeStartupSettingsOpenFailed =>
      'Impossible d’ouvrir les paramètres de démarrage du système.';

  @override
  String get settingsRuntimeRefreshFailed =>
      'Impossible d’actualiser les paramètres. Réessayez.';

  @override
  String get settingsRuntimeAppAlreadyExcluded => 'Cette app est déjà exclue.';

  @override
  String get settingsRuntimeChangeFailed =>
      'Impossible d’effectuer la modification demandée.';

  @override
  String get settingsRuntimeCapturePermissionsIncomplete =>
      'Accordez toutes les autorisations de capture du presse-papiers pour pouvoir reprendre la capture.';

  @override
  String get settingsRuntimeCaptureStopUnconfirmed =>
      'La capture du presse-papiers est en pause. Le service de capture Android n’a pas confirmé son arrêt.';

  @override
  String get settingsRuntimeNotificationPermissionRequired =>
      'L’autorisation des notifications est requise pour activer les notifications de capture.';

  @override
  String get settingsRuntimeSavedSettingsUnreadable =>
      'CopyPaste n’a pas pu lire les paramètres enregistrés. Des valeurs de protection sont appliquées ; vérifiez et enregistrez vos préférences pour les réparer.';

  @override
  String get settingsRuntimeSettingsRecovered =>
      'CopyPaste a remplacé des paramètres illisibles par des valeurs de protection. Vérifiez et enregistrez vos préférences pour les réparer.';

  @override
  String get settingsRuntimeExcludedAppIdInvalid =>
      'Les identifiants d’app ne doivent pas être vides et ne doivent pas dépasser 256 octets.';

  @override
  String get settingsRuntimeExcludedAppsLimit =>
      'Vous pouvez exclure jusqu’à 256 apps.';

  @override
  String get settingsRuntimeAutoPasteUpdateFailed =>
      'Impossible de modifier le collage automatique.';

  @override
  String get settingsRuntimeShortcutRegisterFailed =>
      'Impossible d’enregistrer ce raccourci.';

  @override
  String get settingsRuntimeShortcutPauseFailed =>
      'Impossible de suspendre le raccourci actuel.';

  @override
  String get settingsRuntimeShortcutRestoreFailed =>
      'Impossible de rétablir le raccourci.';

  @override
  String get settingsRuntimeQuickPasteOpenFailed =>
      'Impossible d’ouvrir Quick Paste.';

  @override
  String get settingsRuntimeAccessibilityRequestFailed =>
      'Impossible de demander l’autorisation Accessibilité.';

  @override
  String get settingsRuntimeLinuxIntegrationRefreshFailed =>
      'Impossible d’actualiser l’état de l’intégration Linux.';

  @override
  String get settingsRuntimeClipboardInputNotGranted =>
      'L’autorisation de saisie du presse-papiers n’a pas été accordée.';

  @override
  String get settingsRuntimeClipboardInputRequestFailed =>
      'Impossible de demander l’autorisation de saisie du presse-papiers.';

  @override
  String get settingsRuntimeDesktopIntegrationSetupOpenFailed =>
      'Impossible d’ouvrir la configuration de l’intégration au bureau.';

  @override
  String get settingsRuntimeTextHistoryFileType => 'Historique texte CopyPaste';

  @override
  String get settingsRuntimeEncryptedBackupFileType =>
      'Sauvegarde chiffrée CopyPaste';

  @override
  String get settingsPortableBackupFileType => 'Sauvegarde portable CopyPaste';

  @override
  String get settingsRuntimeNotificationImage => 'Image';

  @override
  String settingsRuntimeNotificationImageSize(int width, int height) {
    return 'Image · $width × $height';
  }

  @override
  String get settingsRuntimeNotificationFile => 'Fichier';

  @override
  String get updateRestoreInstallationFailed =>
      'CopyPaste n’a pas pu rétablir l’installation de la mise à jour.';

  @override
  String get updateLinuxAutomaticUnsupported =>
      'Cette installation Linux ne peut pas se mettre à jour automatiquement.';

  @override
  String get updateMacosPackageMissing =>
      'Cette version ne comporte aucun paquet de mise à jour macOS signé.';

  @override
  String get updateInstalledVersionInvalid =>
      'La version installée de CopyPaste n’est pas valide.';

  @override
  String get updateCheckUnreachable =>
      'CopyPaste n’a pas pu joindre GitHub pour rechercher des mises à jour.';

  @override
  String get updateCheckTimedOut =>
      'Le délai de recherche de mises à jour a expiré.';

  @override
  String get updateCheckDeviceFailed =>
      'CopyPaste n’a pas pu rechercher de mises à jour sur cet appareil.';

  @override
  String get updateCheckFailed =>
      'CopyPaste n’a pas pu rechercher de mises à jour.';

  @override
  String get updateDownloadFailed =>
      'CopyPaste n’a pas pu télécharger la mise à jour.';

  @override
  String get updateDownloadTimedOut =>
      'Le délai de téléchargement de la mise à jour a expiré.';

  @override
  String get updateInstallFailed =>
      'CopyPaste n’a pas pu installer la mise à jour.';

  @override
  String get updateContinueInAndroidInstaller =>
      'Poursuivez dans le programme d’installation du système Android.';

  @override
  String get updateContinueInPackageManager =>
      'Poursuivez dans le gestionnaire de paquets de votre système.';

  @override
  String get updateInstallerStarting => 'Le programme d’installation démarre.';

  @override
  String get updatePermissionRequiredAndroid =>
      'Autorisez CopyPaste à installer des applications dans les paramètres Android, puis continuez.';

  @override
  String get updatePermissionRequiredLinux =>
      'Authentifiez-vous dans le gestionnaire de paquets de votre système pour installer cette mise à jour.';

  @override
  String get updatePermissionRequired =>
      'Autorisez CopyPaste à installer cette mise à jour, puis continuez.';

  @override
  String get updateRestartRequired =>
      'La mise à jour est installée. Redémarrez CopyPaste pour l’utiliser.';

  @override
  String get updateRestarting => 'Redémarrage de CopyPaste.';

  @override
  String get updateRestartFailed =>
      'CopyPaste n’a pas pu redémarrer. Réessayez.';

  @override
  String get updateReleasePageOpenFailed =>
      'CopyPaste n’a pas pu ouvrir la page de la version.';

  @override
  String get updatePackageInvalid =>
      'La mise à jour téléchargée n’est pas un paquet CopyPaste valide.';

  @override
  String get updateSignatureInvalid =>
      'La signature de la mise à jour téléchargée n’est pas valide.';

  @override
  String get updateDowngradeRefused =>
      'Le paquet téléchargé n’est pas plus récent que cette version.';

  @override
  String get updateHomebrewRequired =>
      'Installez CopyPaste avec Homebrew pour pouvoir le mettre à jour ici.';

  @override
  String get updateInstallationCancelled =>
      'L’installation de la mise à jour a été annulée.';

  @override
  String get updateInstallationBlocked =>
      'La protection de l’appareil (Play Protect, Auto Blocker) a bloqué cette mise à jour. Autorisez-la à cet endroit, puis recherchez à nouveau.';

  @override
  String get updateAutoBlockerBlocked =>
      'Samsung Auto Blocker a bloqué cette mise à jour.';

  @override
  String get updateAutoBlockerTitle => 'Désactivez Auto Blocker';

  @override
  String get updateAutoBlockerDescription =>
      'Réactivez-le après la mise à jour.';

  @override
  String get updateDeveloperUnverified =>
      'Android a bloqué cette mise à jour : développeur non vérifié.';

  @override
  String get updateVerificationUnavailable =>
      'Android n’a pas pu vérifier cette mise à jour. Réessayez en ligne.';

  @override
  String get updateUnverifiedAllowTitle =>
      'Autoriser les applis de développeurs non vérifiés';

  @override
  String get updateUnverifiedAllowDescription =>
      'Dans les Options pour les développeurs. Android attend 24 h une fois.';

  @override
  String get updateInstallGuideAction => 'Guide d’installation';

  @override
  String get updateAdbInstallTitle => 'Installer depuis un ordinateur';

  @override
  String get updateInstallationConflict =>
      'La mise à jour est en conflit avec l’application installée.';

  @override
  String get updateInstallationIncompatible =>
      'La mise à jour n’est pas compatible avec cet appareil.';

  @override
  String get updateInstallationStorage =>
      'Libérez de l’espace de stockage pour installer la mise à jour.';

  @override
  String get updateInstallationInterrupted =>
      'L’installation de la mise à jour a été interrompue. Réessayez.';

  @override
  String get updateInstallationBusy =>
      'Une installation de mise à jour est déjà en cours.';

  @override
  String get updatePackageDetailsInvalid =>
      'Les informations du paquet de mise à jour ne sont pas valides.';

  @override
  String get updateIntegrityCheckFailed =>
      'La mise à jour téléchargée n’a pas réussi la vérification d’intégrité.';

  @override
  String get updateInstallerLaunchFailed =>
      'CopyPaste n’a pas pu lancer le programme d’installation du système.';

  @override
  String get updateInstallLocationTranslocated =>
      'Déplacez CopyPaste dans le dossier Applications et ouvrez-le depuis cet emplacement pour le mettre à jour.';

  @override
  String get updateInstallLocationUnwritable =>
      'CopyPaste ne peut pas se remplacer dans son dossier actuel. Utilisez la page de la version pour le mettre à jour.';

  @override
  String get updateReplacementBlocked =>
      'macOS a bloqué le remplacement de CopyPaste. Autorisez-le dans les réglages Gestion des apps ou utilisez la page de la version.';

  @override
  String get updatePackageNotDownloadable =>
      'Cette plateforme n’utilise pas de paquet de mise à jour téléchargeable.';

  @override
  String get updatePackageSizeInvalid =>
      'La taille du paquet de mise à jour n’est pas valide.';

  @override
  String get updateUpdaterSignatureInvalid =>
      'La signature du programme de mise à jour de la mise à jour téléchargée n’est pas valide.';

  @override
  String get updatePackageUrlUntrusted =>
      'L’URL du paquet de mise à jour n’est pas fiable.';

  @override
  String get updateDownloadLeftGitHub =>
      'Le téléchargement de la mise à jour a quitté GitHub.';

  @override
  String get updateDownloadTooManyRedirects =>
      'Le téléchargement de la mise à jour a subi trop de redirections.';

  @override
  String get updatePackageTooLarge =>
      'Le paquet de mise à jour est trop volumineux.';

  @override
  String get updateSignatureSizeInvalid =>
      'La taille de la signature du programme de mise à jour n’est pas valide.';

  @override
  String get updateMetadataInvalid =>
      'GitHub a renvoyé des métadonnées de mise à jour non valides.';

  @override
  String get updateMetadataTooLarge =>
      'Les métadonnées de mise à jour sont trop volumineuses.';

  @override
  String get quickPasteActionFailedTitle => 'Échec de l’action';

  @override
  String get quickPasteOpenAppSemantics => 'Ouvrir CopyPaste';

  @override
  String get quickPasteToggleClipDetails =>
      'Afficher ou masquer les détails de l’élément';

  @override
  String get quickPasteSearchPlaceholder => 'Tapez pour rechercher…';

  @override
  String get quickPasteHistoryUnavailable =>
      'L’historique n’est pas disponible';

  @override
  String get quickPasteNoClipsFound => 'Aucun élément trouvé';

  @override
  String get quickPasteLoadMore => 'Charger plus';

  @override
  String get quickPasteTransferFailed => 'Échec';

  @override
  String get quickPasteClipUnavailable => 'Élément indisponible';

  @override
  String get quickPasteFileFallbackName => 'Fichier';

  @override
  String get quickPastePathUnavailable => 'Chemin indisponible';

  @override
  String get quickPasteSettings => 'Paramètres…';

  @override
  String get quickPasteAbout => 'À propos';

  @override
  String get quickPasteQuit => 'Quitter';

  @override
  String get quickPasteClearHistory => 'Effacer l’historique…';

  @override
  String get quickPasteClearHistoryTitle => 'Effacer l’historique ?';

  @override
  String get quickPasteClearHistoryMessage =>
      'Les éléments épinglés restent. Effacé aussi sur vos appareils associés.';

  @override
  String get quickPasteClearHistoryFailed =>
      'Impossible de supprimer l’historique.';

  @override
  String get quickPasteAboutDescription =>
      'Historique privé du presse-papiers sur macOS, Android, Windows et Linux.';

  @override
  String get quickPasteMoreActions => 'Plus d’actions';

  @override
  String get quickPasteHintPaste => 'Coller';

  @override
  String get quickPasteHintPlainText => 'Texte brut';

  @override
  String get quickPasteHintTransform => 'Transformer';

  @override
  String get transfersTitle => 'Transferts';

  @override
  String transfersActiveTooltip(int count, String written, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferts actifs',
      many: '$count transferts actifs',
      one: '$count transfert actif',
    );
    return '$_temp0 · $written / $total';
  }

  @override
  String transfersActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en cours',
      many: '$count en cours',
      one: '$count en cours',
    );
    return '$_temp0';
  }

  @override
  String get transfersShowLatest => 'Récents';

  @override
  String get transfersShowEarlier => 'Plus anciens';

  @override
  String get transfersClearCompletedHistory => 'Effacer l’historique';

  @override
  String get transfersEmptyTitle => 'Aucun transfert';

  @override
  String get transfersEmptyMessage =>
      'Les importations de fichiers, les téléchargements et les transferts sortants s’affichent ici.';

  @override
  String transfersSpeed(String size) {
    return '$size/s';
  }

  @override
  String transfersBytesProgress(String written, String total) {
    return '$written / $total';
  }

  @override
  String transfersProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String transfersStatusSize(String status, String size) {
    return '$status · $size';
  }

  @override
  String transfersStatusProgress(String status, String written, String total) {
    return '$status · $written / $total';
  }

  @override
  String get transfersRemoveFromHistory => 'Retirer de l’historique';

  @override
  String get transfersCancelDownload => 'Annuler le téléchargement';

  @override
  String get transfersShowFile => 'Afficher le fichier';

  @override
  String get transfersHiddenFile => 'Fichier masqué';

  @override
  String get transfersPhaseSending => 'Envoi';

  @override
  String get transfersPhaseDownloading => 'Téléchargement';

  @override
  String get transfersPhaseAdding => 'Ajout';

  @override
  String get transfersPhaseAdded => 'Ajouté';

  @override
  String get transfersPhaseSent => 'Envoyé';

  @override
  String get transfersPhaseCompleted => 'Terminé';

  @override
  String get transfersPhaseCancelled => 'Annulé';

  @override
  String get transfersPhaseInterrupted => 'Interrompu';

  @override
  String get transfersPhaseFailed => 'Échec';

  @override
  String get transfersUpdatesUnavailable =>
      'La progression des transferts n’est plus disponible. Rouvrez pour actualiser.';

  @override
  String get transfersUpdatesLoadFailed =>
      'Impossible de charger l’état des transferts.';

  @override
  String get transfersRetryFailed => 'Impossible de relancer ce fichier.';

  @override
  String get transfersClearHistoryFailed =>
      'Impossible d’effacer l’historique des transferts.';

  @override
  String get transfersRemoveRecordFailed =>
      'Impossible de retirer cette entrée de l’historique.';

  @override
  String get transfersCancelFailed =>
      'Impossible d’annuler le transfert. Il est peut-être toujours en cours.';

  @override
  String get transfersSavedFileUnavailable =>
      'Le fichier enregistré n’est pas disponible. Il a peut-être été déplacé ou supprimé.';

  @override
  String notificationsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notifications non lues',
      many: '$count notifications non lues',
      one: '$count notification non lue',
      zero: 'Notifications',
    );
    return '$_temp0';
  }

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsClearRead => 'Effacer les notifications lues';

  @override
  String get notificationsEmptyTitle => 'Aucune notification';

  @override
  String get notificationsEmptyMessage =>
      'Les demandes d’association et leurs résultats s’affichent ici.';

  @override
  String get notificationsSystemAlertTitle => 'Notifications du système';

  @override
  String get notificationsReview => 'Examiner';

  @override
  String get notificationsConnectionRequest => 'Demande d’association';

  @override
  String get notificationsConfirmConnection => 'Confirmer l’association';

  @override
  String get notificationsDeviceConnected => 'Appareil associé';

  @override
  String get notificationsConnectionRejected => 'Association refusée';

  @override
  String get notificationsConnectionCancelled => 'Association annulée';

  @override
  String get notificationsConnectionRequestExpired =>
      'Demande d’association expirée';

  @override
  String get notificationsConnectionFailed => 'Échec de l’association';

  @override
  String get notificationsNearbyDevice => 'Appareil à proximité';

  @override
  String get notificationsPermissionDenied =>
      'Autorisez les notifications dans les paramètres de votre système pour recevoir les demandes en arrière-plan.';

  @override
  String get notificationsAllow => 'Autoriser les notifications';

  @override
  String get notificationsSystemUnavailable =>
      'Les notifications du système ne sont pas disponibles. Les demandes d’association restent ici.';

  @override
  String get platformCaptureStateUnavailable => 'Indisponible';

  @override
  String get platformCaptureStatePaused => 'En pause';

  @override
  String get platformCaptureStateRunning => 'Capture en cours';

  @override
  String get platformCaptureStateHeld => 'Bloquée';

  @override
  String get platformCaptureStateStopped => 'À l’arrêt';

  @override
  String get platformCaptureActionUnavailable => 'Capture indisponible';

  @override
  String get platformCaptureActionResume => 'Reprendre la capture';

  @override
  String get platformCaptureActionPause => 'Suspendre la capture';

  @override
  String get platformCaptureActionShowCause =>
      'Afficher pourquoi la capture est bloquée';

  @override
  String get platformCaptureActionResumeStopped =>
      'Reprendre la capture (à l’arrêt)';

  @override
  String get platformTraySettings => 'Paramètres';

  @override
  String get platformTrayQuit => 'Quitter';

  @override
  String get platformWindowControlsUnavailable =>
      'Les commandes de fenêtre du bureau ne sont pas disponibles. CopyPaste restera visible.';

  @override
  String get platformTrayUnavailable =>
      'La zone de notification n’est pas disponible. Laissez CopyPaste ouvert, puis réessayez ou quittez.';

  @override
  String get platformQuitFailed => 'CopyPaste n’a pas pu quitter.';

  @override
  String get platformVisibilityChangeFailed =>
      'Impossible de modifier la visibilité de l’app. Réessayez.';

  @override
  String get platformCaptureNotificationTitle => 'Presse-papiers enregistré';

  @override
  String get platformCaptureNotificationBody =>
      'Un nouvel élément a été ajouté à CopyPaste.';

  @override
  String get captureTooLargeTitle => 'Copie non enregistrée : trop volumineuse';

  @override
  String get platformPairingNotificationTitle => 'Demande d’association';

  @override
  String platformPairingNotificationBody(String peerName) {
    return '$peerName souhaite s’associer. Ouvrez CopyPaste pour comparer le code et confirmer.';
  }

  @override
  String get platformPairingNotificationChannelName =>
      'Demandes d’association d’appareils';

  @override
  String get platformPairingNotificationChannelDescription =>
      'Demandes d’association d’appareils à proximité';

  @override
  String get platformNotificationDefaultAction => 'Ouvrir';

  @override
  String get platformFilesSelectionFailed =>
      'Impossible de sélectionner les fichiers.';

  @override
  String get platformFilesOnlyRegular =>
      'Seuls les fichiers standard peuvent être importés.';

  @override
  String get platformFilePickerBusy =>
      'Le sélecteur de fichiers est déjà ouvert.';

  @override
  String get platformFilePickerClosed =>
      'Le sélecteur de fichiers a été fermé.';

  @override
  String get platformFolderSelectionFailed =>
      'Impossible de sélectionner un dossier.';

  @override
  String get platformFolderUnavailable =>
      'Impossible d’utiliser le dossier sélectionné.';

  @override
  String get platformFileOverSizeLimit =>
      'Le fichier dépasse la taille maximale définie dans les Paramètres.';

  @override
  String get platformFileReadFailed =>
      'Impossible de lire le fichier. Vérifiez l’accès et l’espace libre.';

  @override
  String get platformSelectedFilesUnreadable =>
      'Impossible de lire les fichiers sélectionnés.';

  @override
  String get platformModulesUnavailable =>
      'Les modules ne sont pas disponibles sur cet appareil.';

  @override
  String get platformSmsAccessConfigureFailed =>
      'Impossible de configurer l’accès aux SMS.';

  @override
  String get platformSmsAccessVerifyFailed =>
      'Impossible de vérifier l’accès aux SMS.';

  @override
  String get platformSmsAppMissing => 'Installez d’abord CopyPaste SMS.';

  @override
  String get platformSmsShizukuUnavailable =>
      'Démarrez Shizuku ou utilisez les commandes ADB.';

  @override
  String get platformSmsAccessDenied =>
      'L’accès aux SMS n’a pas été accordé. Vérifiez les autorisations ou utilisez ADB.';

  @override
  String get platformSmsAppDownloadFailed =>
      'Impossible d’ouvrir le téléchargement de CopyPaste SMS.';

  @override
  String get platformUpdatesUnavailableHere =>
      'Les mises à jour de l’app ne sont pas disponibles ici.';

  @override
  String get platformUpdateVersionUnavailable =>
      'La version installée n’est pas disponible.';

  @override
  String get platformUpdatesUnavailableInstallation =>
      'Les mises à jour de l’app ne sont pas disponibles pour cette installation.';

  @override
  String get platformUpdateLinuxUnsupported =>
      'Cette installation Linux ne peut pas se mettre à jour automatiquement.';

  @override
  String get platformUpdateLinuxArchitectureMismatch =>
      'Cette mise à jour Linux ne correspond pas à l’architecture utilisée.';

  @override
  String get platformUpdateMacosUnsupported =>
      'Cette installation macOS ne peut pas se mettre à jour automatiquement.';

  @override
  String get platformUpdateUnsignedInstallation =>
      'Installez une version signée de CopyPaste pour la mettre à jour ici.';

  @override
  String get platformUpdateAppImageNotWritable =>
      'Installez CopyPaste en AppImage modifiable pour le mettre à jour ici.';

  @override
  String get platformUpdateArchitectureUnsupported =>
      'Les mises à jour automatiques ne sont pas disponibles pour cette architecture.';

  @override
  String get platformUpdatePackageSourceMissing =>
      'Cette installation n’a pas de source de paquet fiable.';

  @override
  String get platformUpdatePackageSourceInvalid =>
      'Les informations de paquet de cette installation ne sont pas valides.';

  @override
  String get platformUpdatePackageKitUnavailable =>
      'Le service PackageKit est indisponible.';

  @override
  String get platformUpdatePackageKitUnsupported =>
      'PackageKit ne peut pas installer de paquets locaux sur ce système.';

  @override
  String get platformUpdateStartFailed =>
      'CopyPaste n’a pas pu lancer la mise à jour.';

  @override
  String get platformGlobalShortcutDescription => 'Ouvrir Quick Paste';

  @override
  String get settingsSectionGeneral => 'Général';

  @override
  String get settingsSectionAppearance => 'Apparence';

  @override
  String get settingsThemeTitle => 'Thème';

  @override
  String get settingsThemeDescription => 'Clair, sombre ou comme le système.';

  @override
  String get settingsThemeKeywords => 'mode sombre mode clair palette';

  @override
  String get settingsThemeSystem => 'Système';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsAccentTitle => 'Couleur d’accentuation';

  @override
  String get settingsAccentDescription =>
      'Met en évidence la sélection et l’emplacement actuel.';

  @override
  String get settingsAccentKeywords => 'couleur de surbrillance teinte';

  @override
  String get settingsAccentSystem => 'Système';

  @override
  String get settingsAccentStandard => 'Par défaut';

  @override
  String get settingsAccentPurple => 'Violet';

  @override
  String get settingsAccentPink => 'Rose';

  @override
  String get settingsAccentRed => 'Rouge';

  @override
  String get settingsAccentOrange => 'Orange';

  @override
  String get settingsAccentYellow => 'Jaune';

  @override
  String get settingsAccentGreen => 'Vert';

  @override
  String get settingsAccentTeal => 'Turquoise';

  @override
  String get settingsAccentGraphite => 'Graphite';

  @override
  String get settingsSectionClipboard => 'Presse-papiers';

  @override
  String get settingsSectionPrivacy => 'Confidentialité';

  @override
  String get settingsSectionQuickPaste => 'Quick Paste';

  @override
  String get settingsSectionSync => 'Synchronisation';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsSectionData => 'Données';

  @override
  String get settingsSectionModules => 'Modules';

  @override
  String get settingsSectionRules => 'Règles de contenu';

  @override
  String get settingsSectionRulesSummary =>
      'Étiqueter, ignorer, protéger ou faire expirer les éléments automatiquement.';

  @override
  String get settingsSectionQuickAccess => 'Accès rapide';

  @override
  String get settingsSectionTransforms => 'Transformations de texte';

  @override
  String get settingsGroupApp => 'Application';

  @override
  String get settingsGroupCapture => 'Capture';

  @override
  String get settingsGroupPasting => 'Collage';

  @override
  String get settingsGroupSyncAndData => 'Synchronisation et données';

  @override
  String get settingsGroupExtensions => 'Extensions';

  @override
  String get settingsGroupSupport => 'Assistance';

  @override
  String get pasteQueueSettingsTitle => 'Paste Queue';

  @override
  String get pasteQueueSettingsSummary =>
      'Rassembler plusieurs éléments et les coller dans l’ordre.';

  @override
  String pasteQueuePasted(int position, int total) {
    return '$position sur $total collé';
  }

  @override
  String pasteQueueCopied(int position, int total) {
    return 'L\'élément $position sur $total est dans le presse-papiers';
  }

  @override
  String pasteQueuePastedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments collés',
      one: '1 élément collé',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueCopiedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments sont dans le presse-papiers',
      one: '1 élément est dans le presse-papiers',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueFinished => 'File terminée';

  @override
  String pasteQueueAdded(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Ajouté, $total dans la file',
      one: 'Ajouté, 1 dans la file',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueNothingToPaste => 'File vide, rien n\'a été collé';

  @override
  String get pasteQueueMixed =>
      'Tout coller fonctionne avec des files contenant uniquement du texte ou uniquement des fichiers';

  @override
  String get pasteQueueSeveralFiles => 'Collez les fichiers un par un.';

  @override
  String pasteQueueUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments ne sont plus disponibles',
      one: '1 élément n\'est plus disponible',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCopyOnlyTitle => 'Coller le suivant ne fait que copier';

  @override
  String get pasteQueueAccessibilityMessage =>
      'Élément copié. Autorisez l’accessibilité pour coller automatiquement.';

  @override
  String get pasteQueuePasteUnsupported =>
      'Collage automatique impossible. L’élément a été copié.';

  @override
  String get pasteQueueTargetElevated =>
      'Impossible de coller dans une app administrateur. L’élément a été copié.';

  @override
  String get pasteQueueNoTarget =>
      'Aucune app où coller. L’élément a été copié.';

  @override
  String get pasteQueueCollectingStarted => 'Collecte des éléments';

  @override
  String get pasteQueueCollectingStopped => 'Collecte arrêtée';

  @override
  String get pasteQueueFailed =>
      'Impossible de terminer l\'action de Paste Queue';

  @override
  String pasteQueueSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en attente',
      one: '1 en attente',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueSummaryCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en attente · Collecte',
      one: '1 en attente · Collecte',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCollectingLabel => 'Collecte';

  @override
  String get pasteQueueFinishedSummary => 'Terminée';

  @override
  String pasteQueueFull(int max) {
    return 'File pleine ($max)';
  }

  @override
  String get pasteQueueFullMessage =>
      'Les nouveaux éléments ne sont plus ajoutés.';

  @override
  String get pasteQueueEmptyTitle => 'Paste Queue est vide';

  @override
  String get pasteQueueEmptyMessage =>
      'Rassemblez des éléments ou ajoutez-en depuis l’historique.';

  @override
  String get pasteQueueCollectingEmptyTitle =>
      'Copiez des éléments pour les ajouter';

  @override
  String get pasteQueueStartCollecting => 'Commencer la collecte';

  @override
  String get pasteQueueStopCollecting => 'Arrêter la collecte';

  @override
  String get pasteQueueLoadFailed => 'Impossible de charger la file';

  @override
  String get pasteQueuePasteNext => 'Coller le suivant';

  @override
  String get pasteQueueCopyNext => 'Copier le suivant';

  @override
  String get pasteQueuePasteAll => 'Tout coller';

  @override
  String get pasteQueueCopyAll => 'Tout copier';

  @override
  String get pasteQueueReverse => 'Inverser l\'ordre';

  @override
  String get pasteQueueStepBack => 'Revenir en arrière';

  @override
  String get pasteQueueSkip => 'Ignorer';

  @override
  String get pasteQueueRemovePasted => 'Retirer les éléments collés';

  @override
  String get pasteQueueCleared => 'File vidée';

  @override
  String get pasteQueueUndo => 'Annuler';

  @override
  String get pasteQueueStartFresh => 'Repartir de zéro';

  @override
  String get pasteQueueAppend => 'Ajouter à la suite';

  @override
  String get pasteQueueRestartTitle => 'Commencer une nouvelle collecte ?';

  @override
  String get pasteQueueRestartMessage =>
      'Repartir de zéro retire les éléments collés. Ajouter à la suite les conserve.';

  @override
  String pasteQueueStale(String time) {
    return 'File du $time';
  }

  @override
  String get pasteQueueStatusPasted => 'Collé';

  @override
  String get pasteQueueStatusSkipped => 'Ignoré';

  @override
  String get pasteQueueStatusUnavailable => 'Plus disponible';

  @override
  String get pasteQueueEdited => 'Modifié';

  @override
  String get pasteQueueSecret => 'Secret';

  @override
  String get pasteQueueKindImage => 'Image';

  @override
  String get pasteQueueKindFiles => 'Fichiers';

  @override
  String pasteQueueRenderedAt(String time) {
    return 'Généré à $time';
  }

  @override
  String pasteQueueRowLabel(String position, String content) {
    return 'Élément $position : $content';
  }

  @override
  String pasteQueueMoved(int position) {
    return 'Déplacé en position $position';
  }

  @override
  String get pasteQueueMoveUp => 'Monter';

  @override
  String get pasteQueueMoveDown => 'Descendre';

  @override
  String get pasteQueueMoveToTop => 'Placer en premier';

  @override
  String get pasteQueueMoveToBottom => 'Placer en dernier';

  @override
  String get pasteQueueReorder => 'Faites glisser pour réorganiser';

  @override
  String get pasteQueueMoreActions => 'Plus d\'actions';

  @override
  String get pasteQueuePasteNow => 'Coller maintenant';

  @override
  String get pasteQueueEdit => 'Modifier le texte';

  @override
  String get pasteQueueUseOriginal => 'Utiliser le texte d\'origine';

  @override
  String get pasteQueueRemove => 'Retirer de la file';

  @override
  String get pasteQueueEditTitle => 'Modifier le texte de la file';

  @override
  String get pasteQueueEditMessage =>
      'Les modifications ne s’appliquent qu’à cette file.';

  @override
  String get pasteQueueShortcutPromptTitle => 'Définir des raccourcis';

  @override
  String get pasteQueueShortcutPromptMessage =>
      'Rassemblez et collez sans ouvrir CopyPaste.';

  @override
  String get pasteQueueShortcutToggleCollecting =>
      'Démarrer ou arrêter la collecte';

  @override
  String get pasteQueueShortcutPasteNextPlain =>
      'Coller le suivant en texte brut';

  @override
  String get pasteQueueShortcutDescription =>
      'Un raccourci global qui fonctionne dans toutes les apps.';

  @override
  String get pasteQueueShortcutHeldByApp =>
      'Un autre raccourci CopyPaste utilise cette combinaison. Le précédent est conservé.';

  @override
  String get pasteQueueShortcutInUse =>
      'Une autre app utilise cette combinaison.';

  @override
  String get pasteQueueShortcutRejected =>
      'Le système a refusé cette combinaison. La précédente est conservée.';

  @override
  String get pasteQueueShortcutAltGr =>
      'Ctrl+Alt saisit des caractères sur de nombreuses dispositions. Choisissez-en une autre.';

  @override
  String get pasteQueueShortcutUnavailable =>
      'Les raccourcis globaux ne sont pas disponibles dans cette session.';

  @override
  String get pasteQueueShortcutFailed => 'Impossible de définir ce raccourci.';

  @override
  String get pasteQueueEnableTitle => 'Activer Paste Queue';

  @override
  String get pasteQueueEnableDescription =>
      'Désactivée, les raccourcis et la collecte s’arrêtent.';

  @override
  String get pasteQueuePasteNextStyleTitle => 'Coller le suivant';

  @override
  String get pasteQueuePasteIntoApp => 'Coller dans l\'app au premier plan';

  @override
  String get pasteQueueClipboardOnly => 'Presse-papiers uniquement';

  @override
  String get pasteQueueInsertTitle => 'Les nouveaux éléments vont';

  @override
  String get pasteQueueInsertEnd => 'À la fin (premier entré, premier sorti)';

  @override
  String get pasteQueueInsertStart => 'Au début (dernier entré, premier sorti)';

  @override
  String get pasteQueueEndBehaviorTitle => 'Après le dernier élément';

  @override
  String get pasteQueueEndStop => 'Arrêter';

  @override
  String get pasteQueueEndLoop => 'Recommencer';

  @override
  String get pasteQueueEndKeepLast => 'Continuer à coller le dernier';

  @override
  String get pasteQueueSeparatorTitle => 'Séparateur de Tout coller';

  @override
  String get pasteQueueSeparatorDescription =>
      'Placé entre les éléments lorsqu\'ils sont tous collés d\'un coup.';

  @override
  String get pasteQueueSeparatorNewLine => 'Nouvelle ligne';

  @override
  String get pasteQueueSeparatorBlankLine => 'Ligne vide';

  @override
  String get pasteQueueSeparatorTab => 'Tabulation';

  @override
  String get pasteQueueSeparatorSpace => 'Espace';

  @override
  String get pasteQueueSeparatorComma => 'Virgule';

  @override
  String get pasteQueueSeparatorCommaSpace => 'Virgule et espace';

  @override
  String get pasteQueueSeparatorNone => 'Aucun';

  @override
  String get pasteQueueSeparatorCustom => 'Personnalisé';

  @override
  String get pasteQueueCustomSeparatorPlaceholder =>
      'Jusqu\'à 32 caractères ; \\n et \\t autorisés';

  @override
  String get pasteQueuePlainTextTitle => 'Toujours coller en texte brut';

  @override
  String get pasteQueueIdleStopTitle => 'Arrêter la collecte après';

  @override
  String get pasteQueueIdleStopDescription => 'Durée sans nouvel élément.';

  @override
  String pasteQueueIdleMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get pasteQueueIdleNever => 'Jamais';

  @override
  String get pasteQueueMaxEntriesTitle => 'Taille maximale de la file';

  @override
  String get pasteQueueMaxEntriesDescription =>
      'Une fois pleine, les nouveaux éléments ne sont plus ajoutés.';

  @override
  String get pasteQueueRestoreTitle =>
      'Restaurer le presse-papiers précédent à la fin';

  @override
  String get pasteQueueSettingsKeywords =>
      'paste queue file collecter ordre raccourci séparateur';

  @override
  String get settingsSectionAbout => 'À propos';

  @override
  String get settingsModulesDescription =>
      'Fonctionnalités facultatives pour CopyPaste.';

  @override
  String get settingsQuickPasteDescription =>
      'Ouvrez l’historique du presse-papiers depuis n’importe quelle app.';

  @override
  String get settingsUnavailableTitle =>
      'Les paramètres ne sont pas disponibles';

  @override
  String get settingsNoResultsTitle => 'Aucun paramètre trouvé';

  @override
  String get settingsNoResultsMessage => 'Essayez une autre recherche.';

  @override
  String get settingsAttentionTitle =>
      'Les paramètres requièrent votre attention';

  @override
  String get settingsSearchPlaceholder => 'Rechercher dans les paramètres';

  @override
  String get settingsBackToSettings => 'Retour aux paramètres';

  @override
  String get settingsStartOnBootTitle => 'Lancer au démarrage de l’appareil';

  @override
  String get settingsStartAtLoginTitle => 'Lancer à l’ouverture de session';

  @override
  String get settingsStartupSearchDescription =>
      'Lancer CopyPaste automatiquement.';

  @override
  String get settingsStartupKeywords =>
      'démarrage ouverture session connexion lancer automatiquement startup login boot launch automatically autostart';

  @override
  String get settingsStartupWindowsApproval =>
      'Désactivé dans le Gestionnaire des tâches. Activez CopyPaste dans Paramètres → Applications → Démarrage.';

  @override
  String get settingsStartupMacApproval =>
      'Autorisez CopyPaste dans Réglages Système → Général → Ouverture.';

  @override
  String get settingsStartupUnavailable =>
      'Le lancement automatique n’est pas disponible dans cette installation.';

  @override
  String get settingsStartupAndroidDescription =>
      'Reprendre les services en arrière-plan après un redémarrage.';

  @override
  String get settingsShowInDock => 'Afficher dans le Dock';

  @override
  String get settingsShowInTaskbar => 'Afficher dans la barre des tâches';

  @override
  String get settingsTaskbarVisibilityDescription =>
      'Afficher l’icône de l’app pour passer d’une fenêtre à l’autre.';

  @override
  String get settingsTaskbarVisibilityKeywords =>
      'dock barre des tâches application icône visibilité dock taskbar application icon visibility';

  @override
  String get settingsShowInMenuBar => 'Afficher dans la barre des menus';

  @override
  String get settingsShowInSystemTray =>
      'Afficher dans la zone de notification';

  @override
  String get settingsTrayVisibilityDescription =>
      'Afficher un accès rapide à CopyPaste et aux commandes de capture.';

  @override
  String get settingsTrayVisibilityKeywords =>
      'zone de notification barre des menus état icône visibilité tray menu bar menubar status icon visibility';

  @override
  String get settingsLightweightModeTitle => 'Mode léger';

  @override
  String get settingsLightweightModeDescription =>
      'Fermer la fenêtre arrête tout sauf la capture et la synchronisation.';

  @override
  String get settingsLightweightModeKeywords =>
      'léger fermer quitter arrière-plan mémoire lightweight close quit background memory';

  @override
  String get settingsModulesSearchDescription =>
      'Installer, mettre à jour et supprimer des modules facultatifs.';

  @override
  String get settingsModulesKeywords =>
      'fonctionnalités commandes extensions features commands extensions';

  @override
  String get settingsAndroidCaptureTitle => 'Capture en arrière-plan Android';

  @override
  String get settingsAndroidCaptureSearchDescription =>
      'Capture complète ou limitée, configurée avec Shizuku ou ADB.';

  @override
  String get settingsAndroidCaptureKeywords =>
      'arrière-plan autorisations configuration background permissions setup';

  @override
  String get settingsAndroidCaptureDescription =>
      'Mode Complet ou Limité et configuration unique via Shizuku ou ADB.';

  @override
  String get settingsOpenSetup => 'Ouvrir la configuration';

  @override
  String get settingsSaveScreenshotsTitle => 'Enregistrer les captures d’écran';

  @override
  String get settingsSaveScreenshotsSearchDescription =>
      'Enregistrer automatiquement les nouvelles captures d’écran Android dans l’Historique.';

  @override
  String get settingsSaveScreenshotsKeywords =>
      'images photos capture autorisations images photos capture permissions';

  @override
  String get settingsSaveScreenshotsDescription =>
      'Ajouter automatiquement les nouvelles captures d’écran à l’Historique.';

  @override
  String get settingsScreenshotAccessTitle => 'Accès aux captures d’écran';

  @override
  String get settingsScreenshotAccessDescription =>
      'Nécessaire pour enregistrer les captures en arrière-plan.';

  @override
  String get settingsAllowAccess => 'Autoriser l’accès';

  @override
  String get settingsScreenshotCaptureStoppedTitle =>
      'L’enregistrement des captures d’écran est à l’arrêt';

  @override
  String get settingsScreenshotCaptureStoppedMessage =>
      'Les nouvelles captures d’écran ne sont pas enregistrées. Reprenez la capture pour relancer le service.';

  @override
  String get settingsResumeCapture => 'Reprendre la capture';

  @override
  String get settingsClipboardCaptureTitle => 'Capture du presse-papiers';

  @override
  String get settingsClipboardCaptureSearchDescription =>
      'Suspendre ou reprendre la capture du presse-papiers.';

  @override
  String get settingsPasteAccessSearchDescription =>
      'Permettre à CopyPaste d’enregistrer les copies d’autres apps.';

  @override
  String get settingsCaptureStateUnavailable => 'État indisponible';

  @override
  String get settingsCaptureStoppedTitle => 'La capture est à l’arrêt';

  @override
  String get settingsCaptureStoppedMessage =>
      'CopyPaste ne reçoit actuellement pas les modifications du presse-papiers sur cet appareil.';

  @override
  String get settingsLinuxClipboardAccessTitle => 'Accès au presse-papiers';

  @override
  String get settingsLinuxClipboardAccessReady => 'Prêt.';

  @override
  String get settingsCaptureCheckAgain => 'Vérifier à nouveau';

  @override
  String get settingsRetentionTitle => 'Conservation';

  @override
  String get settingsRetentionDescription =>
      'Supprimer automatiquement les anciens éléments non épinglés.';

  @override
  String get settingsRetentionForever => 'Conserver indéfiniment';

  @override
  String settingsRetentionForeverQuotaHint(String quota) {
    return 'Les éléments non épinglés ne sont supprimés qu’au-delà de $quota.';
  }

  @override
  String settingsRetentionForeverLimitsHint(String quota, String items) {
    return 'Les éléments non épinglés ne sont supprimés qu’au-delà de $quota ou $items.';
  }

  @override
  String get settingsHistoryLimitTitle => 'Limite d’éléments';

  @override
  String get settingsHistoryLimitDescription =>
      'Nombre maximal d’éléments conservés dans l’historique.';

  @override
  String get settingsHistoryLimitKeywords =>
      'éléments nombre maximum items count clips maximum';

  @override
  String get settingsHistoryLimitNone => 'Aucune limite';

  @override
  String settingsHistoryLimitItems(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString éléments',
      many: '$countString éléments',
      one: '$countString élément',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageQuotaTitle => 'Quota de stockage';

  @override
  String get settingsStorageQuotaDescription =>
      'Espace de stockage local maximal utilisé par l’historique non épinglé.';

  @override
  String get settingsStorageQuotaKeywords =>
      'disque espace limite disk space limit';

  @override
  String get settingsMaxFileSizeTitle => 'Taille de fichier maximale';

  @override
  String get settingsMaxFileSizeSearchDescription =>
      'Limite pour l’ajout et le téléchargement de fichiers.';

  @override
  String get settingsMaxFileSizeKeywords =>
      'importer télécharger transfert taille limite import download transfer size limit';

  @override
  String get settingsMaxFileSizeDescription =>
      'Taille maximale des fichiers à ajouter ou télécharger.';

  @override
  String get settingsFileStorageTitle => 'Stockage des fichiers';

  @override
  String get settingsFileStorageDescription =>
      'Un lien a besoin du fichier d’origine ; une copie garde le sien.';

  @override
  String get settingsFileStorageKeywords =>
      'fichiers copie lien original conserver stocker hors ligne files copy link original keep store offline';

  @override
  String get settingsFileStorageLink => 'Lien vers l’original';

  @override
  String get settingsFileStorageCopy => 'Conserver une copie';

  @override
  String get settingsSaveFolderTitle => 'Enregistrer les fichiers dans';

  @override
  String get settingsSaveFolderAsk => 'Demander à chaque fois';

  @override
  String get settingsSaveFolderAskAction => 'Demander à chaque fois';

  @override
  String get settingsSaveFolderChooseAction => 'Choisir un dossier';

  @override
  String get settingsSaveFolderSearchDescription =>
      'Dossier des fichiers téléchargés.';

  @override
  String get settingsSaveFolderKeywords =>
      'téléchargement dossier destination répertoire enregistrer emplacement download folder destination directory save location';

  @override
  String get settingsAutoDownloadTitle => 'Télécharger les fichiers reçus';

  @override
  String get settingsAutoDownloadDescription =>
      'Enregistre les fichiers des autres appareils lorsqu’ils sont en ligne.';

  @override
  String get settingsAutoDownloadNeedsFolder =>
      'Choisissez d’abord un dossier d’enregistrement.';

  @override
  String get settingsAutoDownloadKeywords =>
      'automatique télécharger recevoir synchroniser fichiers automatic download receive sync files';

  @override
  String get settingsHistoryFilesTitle => 'Fichiers d’historique';

  @override
  String get settingsHistoryFilesSearchDescription =>
      'Exporter l’historique, créer des sauvegardes ou restaurer une sauvegarde.';

  @override
  String get settingsHistoryFilesKeywords =>
      'texte chiffré sauvegarde données text encrypted backup data';

  @override
  String get settingsExportTextTitle => 'Exporter l’historique texte';

  @override
  String get settingsExportTextDescription =>
      'Enregistrer les éléments texte dans un fichier JSON.';

  @override
  String get settingsExportAction => 'Exporter';

  @override
  String get settingsBackupTitle => 'Sauvegarde chiffrée';

  @override
  String get settingsBackupDescription =>
      'Enregistrer l’historique local complet de cet appareil.';

  @override
  String get settingsCreateBackupAction => 'Sauvegarder';

  @override
  String get settingsRestoreTitle => 'Restaurer une sauvegarde';

  @override
  String get settingsRestoreDescription =>
      'Remplacer l’historique local par une sauvegarde chiffrée.';

  @override
  String get settingsRestoreAction => 'Restaurer';

  @override
  String get settingsRestoreDialogTitle => 'Remplacer l’historique local ?';

  @override
  String get settingsRestoreDialogMessage =>
      'La sauvegarde remplace l’historique de cet appareil. Les réglages sont conservés.';

  @override
  String get settingsClearHistoryTitle => 'Effacer l’historique';

  @override
  String get settingsClearHistoryDescription =>
      'Supprimer tous les éléments non épinglés.';

  @override
  String get settingsRestoreFailed => 'Impossible de restaurer la sauvegarde.';

  @override
  String get settingsImportHistoryTitle => 'Importer l\'historique';

  @override
  String get settingsImportHistoryDescription =>
      'Ajouter des éléments d\'une autre app de presse-papiers ou d\'un export.';

  @override
  String get settingsImportHistoryAndroidDescription =>
      'Ajouter des éléments d\'un export texte CopyPaste.';

  @override
  String get settingsImportAction => 'Importer';

  @override
  String get historyImportChooseFile => 'Choisir un fichier…';

  @override
  String get historyImportNoSources =>
      'Aucune autre app de presse-papiers trouvée';

  @override
  String get historyImportReading => 'Lecture des éléments…';

  @override
  String historyImportClipCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString éléments',
      many: '$countString éléments',
      one: '$countString élément',
    );
    return '$_temp0';
  }

  @override
  String get historyImportNothing => 'Aucun élément à importer';

  @override
  String historyImportProgress(int processed, int total) {
    final intl.NumberFormat processedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String processedString = processedNumberFormat.format(processed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$processedString sur $totalString';
  }

  @override
  String get historyImportFailed => 'Impossible d\'importer l\'historique';

  @override
  String get historyImportNotFound =>
      'Cet historique de presse-papiers est introuvable.';

  @override
  String get historyImportUnsupported =>
      'CopyPaste ne peut pas importer ce fichier.';

  @override
  String get historyImportPermission =>
      'Autorisez CopyPaste à lire les données d\'autres apps, puis réessayez.';

  @override
  String get historyImportFileType => 'Historique du presse-papiers';

  @override
  String get settingsPortableBackupTitle => 'Sauvegarde portable';

  @override
  String get settingsPortableBackupDescription =>
      'Protégée par une phrase secrète ; restaurable sur tout appareil.';

  @override
  String get settingsPortableBackupKeywords =>
      'portable phrase secrète déplacer transférer nouvel appareil restaurer planifier portable passphrase move transfer new device restore schedule';

  @override
  String get settingsPortableRestoreTitle =>
      'Restaurer une sauvegarde portable';

  @override
  String get settingsPortableRestoreDescription =>
      'Ajouter à cet appareil les éléments d’une sauvegarde portable.';

  @override
  String get settingsPortableBackupDialogTitle => 'Choisir une phrase secrète';

  @override
  String get settingsPortableBackupDialogMessage =>
      'Elle est nécessaire pour restaurer et ne peut pas être récupérée.';

  @override
  String get settingsPortableRestoreDialogTitle => 'Saisir la phrase secrète';

  @override
  String get settingsPassphraseField => 'Phrase secrète';

  @override
  String get settingsPassphraseRepeatField => 'Répéter la phrase secrète';

  @override
  String get settingsPassphraseMismatch =>
      'Les phrases secrètes ne correspondent pas.';

  @override
  String get settingsPortableBackupFailed =>
      'Impossible de créer la sauvegarde portable.';

  @override
  String get settingsPortableRestoreFailed =>
      'Impossible de restaurer la sauvegarde portable.';

  @override
  String get settingsPortableWrongPassphrase =>
      'La phrase secrète n’ouvre pas cette sauvegarde.';

  @override
  String get settingsPortableDamaged =>
      'Le fichier de sauvegarde est endommagé.';

  @override
  String get settingsPortableNotBackup =>
      'Ce n’est pas une sauvegarde portable CopyPaste.';

  @override
  String get settingsPortableNewer =>
      'Créée par un CopyPaste plus récent. Mettez à jour pour la restaurer.';

  @override
  String settingsPortableRestoreDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString éléments ajoutés',
      many: '$countString éléments ajoutés',
      one: '$countString élément ajouté',
      zero: 'Rien de nouveau à ajouter',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackupScheduleTitle => 'Sauvegardes planifiées';

  @override
  String get settingsBackupScheduleDescription =>
      'Sauvegardes portables dans le dossier de votre choix.';

  @override
  String settingsBackupScheduleLast(String date) {
    return 'Dernière sauvegarde : $date';
  }

  @override
  String get settingsBackupScheduleNoneYet =>
      'Aucune sauvegarde pour l’instant';

  @override
  String get settingsBackupScheduleFailed =>
      'Échec de la dernière sauvegarde. Vérifiez le dossier.';

  @override
  String get settingsBackupIntervalOff => 'Désactivé';

  @override
  String get settingsBackupIntervalDaily => 'Quotidienne';

  @override
  String get settingsBackupIntervalWeekly => 'Hebdomadaire';

  @override
  String get settingsBackupFolderTitle => 'Dossier des sauvegardes';

  @override
  String get settingsBackupKeepTitle => 'Copies conservées';

  @override
  String get settingsBackupKeepDescription =>
      'Les copies planifiées plus anciennes sont supprimées.';

  @override
  String get settingsBackupScheduleDialogTitle =>
      'Activer les sauvegardes planifiées';

  @override
  String get settingsBackupScheduleDialogMessage =>
      'Les copies utilisent cette phrase secrète, nécessaire pour restaurer.';

  @override
  String get settingsBackupScheduleAction => 'Activer';

  @override
  String get settingsSyncSwitchTitle => 'Synchronisation';

  @override
  String get settingsSyncSwitchDescription =>
      'Synchroniser l’historique avec les appareils associés.';

  @override
  String get settingsSyncSearchDescription =>
      'Synchronisation des appareils associés.';

  @override
  String get settingsInstantClipboardTitle => 'Presse-papiers instantané';

  @override
  String get settingsInstantClipboardSearchDescription =>
      'Copier automatiquement les nouveaux éléments provenant d’autres appareils.';

  @override
  String get settingsInstantClipboardKeywords =>
      'automatique copier coller synchronisation reçu automatic copy paste sync received';

  @override
  String get settingsInstantClipboardDescription =>
      'Copier ici les nouveaux éléments des autres appareils.';

  @override
  String get settingsLanVisibilityTitle => 'Visibilité sur le réseau local';

  @override
  String get settingsLanVisibilityDescription =>
      'Permettre aux appareils à proximité de détecter cet appareil.';

  @override
  String get settingsLanVisibilityKeywords =>
      'réseau local détection local network discovery';

  @override
  String get settingsAwayTitle => 'Hors de chez vous';

  @override
  String get settingsAwayDescription =>
      'Synchroniser des appareils sur des réseaux différents.';

  @override
  String get settingsAwayKeywords =>
      'extérieur internet distant réseau relais cloud routeur away internet remote network relay cloud router';

  @override
  String get settingsRelayTitle => 'Votre propre relais';

  @override
  String get settingsRelayDescription =>
      'Un petit serveur que vous gérez. Collez son adresse ou son lien.';

  @override
  String get settingsRelayKeywords =>
      'relais serveur distant internet réseau relay server remote internet network websocket';

  @override
  String get settingsRelayPlaceholder => 'wss://relay.example.com';

  @override
  String get settingsRelayConnecting => 'Connexion au relais…';

  @override
  String get settingsRelayConnected => 'Connecté au relais.';

  @override
  String get settingsRelayUnauthorized =>
      'Le relais a refusé le jeton d’accès.';

  @override
  String get settingsRelayUnreachable => 'Impossible de joindre le relais.';

  @override
  String get settingsRelayTest => 'Tester';

  @override
  String get settingsRelayScan => 'Scanner un code QR';

  @override
  String get settingsRelayTesting => 'Test du relais…';

  @override
  String get settingsRelayWorks => 'Le relais fonctionne.';

  @override
  String get settingsRelayInvalid =>
      'Saisissez une adresse wss:// ou un lien de relais.';

  @override
  String get settingsRelayInsecure =>
      'Utilisez wss:// pour un relais hors de votre réseau.';

  @override
  String get settingsRelayScanInvalid =>
      'Ce code QR n\'est pas un lien de relais.';

  @override
  String get settingsRelayScanUnavailable =>
      'Le scanner ne s\'ouvre pas. Collez l\'adresse.';

  @override
  String get settingsRelayOfferTitle =>
      'Votre autre appareil utilise un relais';

  @override
  String get settingsRelayLinkTitle => 'Relais trouvé';

  @override
  String settingsRelayProposalMessage(String host) {
    return 'Utiliser $host pour la synchronisation sur cet appareil ?';
  }

  @override
  String get settingsRelayProposalUse => 'Utiliser le relais';

  @override
  String get settingsCloudModuleTitle => 'Module cloud';

  @override
  String get settingsCloudModuleDescription =>
      'Synchronise via votre Supabase, même si les appareils sont hors ligne.';

  @override
  String get settingsCloudModuleKeywords =>
      'cloud supabase module internet hors ligne cloud supabase module internet offline';

  @override
  String get settingsCloudModuleOpen => 'Ouvrir les modules';

  @override
  String get settingsPortMappingTitle => 'Redirection de port du routeur';

  @override
  String get settingsPortMappingDescription =>
      'Demande au routeur (UPnP) d’ouvrir brièvement un port pour la synchronisation directe.';

  @override
  String get settingsPortMappingKeywords =>
      'routeur port redirection directe router port mapping upnp nat forwarding direct';

  @override
  String get settingsExcludedAppsTitle => 'Apps exclues';

  @override
  String get settingsExcludedAppsSearchDescription =>
      'Ignorer la capture automatique depuis les apps exclues.';

  @override
  String get settingsExcludedAppsKeywords =>
      'confidentialité app identifiants privacy app identifiers';

  @override
  String get settingsExcludedAppsDesktopDescription =>
      'Ignorer la capture automatique de ces applications.';

  @override
  String get settingsExcludedAppsAndroidDescription =>
      'La capture par l’accessibilité ignore ces apps ; les autres méthodes s’arrêtent.';

  @override
  String get settingsExcludedAppsUnsupportedDescription =>
      'Disponible sur macOS, Windows, Android et Linux.';

  @override
  String get settingsExcludedAppsAdd => 'Ajouter';

  @override
  String get settingsExcludedAppsEmpty => 'Aucune app n’est exclue.';

  @override
  String settingsExcludedAppsRemove(String app) {
    return 'Retirer $app';
  }

  @override
  String get applicationPickerSearch => 'Rechercher des apps';

  @override
  String get applicationPickerEmpty => 'Aucune app trouvée';

  @override
  String get settingsSkipSecretTitle => 'Ignorer le presse-papiers secret';

  @override
  String get settingsSkipSecretDescription =>
      'Ne pas enregistrer les éléments marqués secrets par les apps.';

  @override
  String get settingsSkipSecretKeywords =>
      'secret mot de passe sensible masqué spoiler secret password sensitive concealed spoiler';

  @override
  String get settingsSecretUnlockTitle => 'Vérifier pour voir les secrets';

  @override
  String get settingsSecretUnlockDescription =>
      'Quand les éléments secrets demandent votre empreinte ou mot de passe.';

  @override
  String get settingsSecretUnlockKeywords =>
      'secret mot de passe empreinte biométrie déverrouiller vérifier verrouiller secret password fingerprint touch id biometrics unlock verify lock';

  @override
  String get settingsSecretUnlockAlways => 'À chaque fois';

  @override
  String get settingsSecretUnlockSession => 'Une fois par session';

  @override
  String settingsSecretUnlockMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pendant $count minutes',
      one: 'Pendant 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get settingsSecretUnlockOneHour => 'Pendant 1 heure';

  @override
  String get settingsSecretUnlockNever => 'Jamais';

  @override
  String get settingsAppLockTitle => 'Verrouillage de l’app';

  @override
  String get settingsAppLockDescription =>
      'Quand CopyPaste demande votre empreinte ou mot de passe à l’ouverture.';

  @override
  String get settingsAppLockKeywords =>
      'app verrouillage mot de passe empreinte biométrie ouvrir protéger app lock password fingerprint touch id windows hello biometrics open protect';

  @override
  String get settingsAppLockOff => 'Désactivé';

  @override
  String get settingsAppLockImmediately => 'À chaque fois';

  @override
  String settingsAppLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Après $count minutes',
      one: 'Après 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get settingsAppLockAfterOneHour => 'Après 1 heure';

  @override
  String get settingsSkipTransientTitle =>
      'Ignorer le presse-papiers temporaire';

  @override
  String get settingsSkipTransientDescription =>
      'Ne pas enregistrer les éléments marqués temporaires par les apps.';

  @override
  String get settingsSkipTransientKeywords =>
      'transitoire temporaire confidentialité transient temporary privacy';

  @override
  String get settingsBlockScreenshotsTitle => 'Bloquer les captures d’écran';

  @override
  String get settingsBlockScreenshotsDescription =>
      'Empêcher les captures et les enregistrements d’écran de CopyPaste.';

  @override
  String get settingsBlockScreenshotsUnsupported =>
      'Le blocage des captures d’écran n’est pas disponible sur cette plateforme.';

  @override
  String get settingsBlockScreenshotsKeywords =>
      'confidentialité écran capture protection association qr sécurité code privacy screen capture protection pairing qr security code';

  @override
  String get settingsNotifyOnCopyTitle => 'Notification lors de la copie';

  @override
  String get settingsNotifyOnCopyDescription =>
      'Afficher une notification après une capture en arrière-plan.';

  @override
  String get settingsNotificationPreviewTitle =>
      'Afficher le contenu du presse-papiers';

  @override
  String get settingsNotificationPreviewDescription =>
      'Inclure un aperçu de l’élément dans les notifications de copie.';

  @override
  String get settingsNotificationPreviewKeywords =>
      'notification aperçu texte image confidentialité notification preview text image privacy';

  @override
  String get settingsSoundOnCopyTitle => 'Son lors de la copie';

  @override
  String get settingsSoundOnCopyDescription =>
      'Émettre le signal du système après une capture réussie.';

  @override
  String get settingsVersionTitle => 'Version';

  @override
  String get settingsVersionUnavailable => 'Indisponible';

  @override
  String get settingsUpdatesTitle => 'Mises à jour de l’app';

  @override
  String get settingsUpdatesSearchDescription =>
      'Rechercher et installer les mises à jour de CopyPaste.';

  @override
  String get settingsUpdatesKeywords =>
      'version github publication version github release';

  @override
  String get settingsUpdateChecking => 'Recherche de mises à jour.';

  @override
  String get settingsUpdateUpToDate => 'CopyPaste est à jour.';

  @override
  String settingsUpdateVersionUpToDate(String version) {
    return 'La version $version est à jour.';
  }

  @override
  String settingsUpdateVersion(String version) {
    return 'Version $version';
  }

  @override
  String settingsUpdateAvailable(String available, String current) {
    return 'La version $available est disponible. Cet appareil dispose de la version $current.';
  }

  @override
  String settingsUpdateDownloading(String version, int percent) {
    return 'Téléchargement de la version $version · $percent %.';
  }

  @override
  String get settingsUpdatePreparingModules =>
      'Préparation des mises à jour des modules installés.';

  @override
  String settingsUpdateInstalling(String version) {
    return 'Installation de la version $version.';
  }

  @override
  String get settingsUpdateNeedsAttention =>
      'Les mises à jour de l’app requièrent votre attention.';

  @override
  String get settingsUpdateNowAction => 'Mettre à jour';

  @override
  String get settingsUpdateOpenReleaseAction => 'Ouvrir la page de la version';

  @override
  String get settingsUpdateCheckingAction => 'Recherche';

  @override
  String get settingsUpdateDownloadingAction => 'Téléchargement';

  @override
  String get settingsUpdateInstallingAction => 'Installation';

  @override
  String get settingsUpdateRestartAction => 'Redémarrer CopyPaste';

  @override
  String get settingsUpdateCheckAgainAction => 'Rechercher à nouveau';

  @override
  String get settingsUpdateCheckAction => 'Rechercher';

  @override
  String get settingsUpdateNoneTitle => 'Aucune mise à jour disponible';

  @override
  String get settingsUpdateAvailableTitle => 'Mise à jour disponible';

  @override
  String get settingsUpdateUnavailableTitle => 'Mise à jour indisponible';

  @override
  String get settingsUpdateUnavailableMessage =>
      'Cette installation ne peut pas se mettre à jour automatiquement.';

  @override
  String get settingsUpdateCheckFailedTitle =>
      'Échec de la recherche de mises à jour';

  @override
  String get settingsQuickPasteSetupTitle => 'Configurer Quick Paste';

  @override
  String get settingsQuickPasteSetupMessage =>
      'Activez le compagnon signé GNOME ou KDE et autorisez le contrôle du clavier pour revenir à l’app précédente.';

  @override
  String get settingsQuickPasteDesktopIntegration => 'Intégration au bureau';

  @override
  String get settingsQuickPasteAllowKeyboard =>
      'Autoriser le contrôle du clavier';

  @override
  String get settingsQuickPasteCheckAgain => 'Vérifier à nouveau';

  @override
  String get settingsQuickPasteUnavailableTitle =>
      'Quick Paste n’est pas disponible';

  @override
  String get settingsQuickPasteUnavailableMessage =>
      'Cet appareil ne propose pas la fenêtre Quick Paste.';

  @override
  String get settingsQuickPasteShortcutTitle => 'Ouvrir Quick Paste';

  @override
  String get settingsQuickPasteShortcutSearchDescription =>
      'Configurer le raccourci global de Quick Paste.';

  @override
  String get settingsQuickPasteShortcutKeywords =>
      'clavier raccourci keyboard hotkey';

  @override
  String get settingsQuickPasteShortcutDescription =>
      'Fonctionne tant que CopyPaste tourne en arrière-plan.';

  @override
  String settingsQuickPasteRegisteredShortcut(String shortcut) {
    return 'Raccourci enregistré : $shortcut';
  }

  @override
  String get settingsAutoPasteTitle => 'Coller automatiquement';

  @override
  String get settingsAutoPasteSearchDescription =>
      'Coller l’élément sélectionné dans l’app précédente.';

  @override
  String get settingsAutoPasteKeywords =>
      'accessibilité automatique accessibility automatic';

  @override
  String get settingsAutoPasteDescription =>
      'Sélectionner un élément ramène à l’app précédente et l’y colle.';

  @override
  String get settingsMaskPasswordFieldsTitle =>
      'Masquer les aperçus dans les champs de mot de passe';

  @override
  String get settingsMaskPasswordFieldsDescription =>
      'Masque les éléments tant qu’un champ de mot de passe est actif.';

  @override
  String get settingsQuickPasteQueueTabTitle => 'Onglet File';

  @override
  String get settingsQuickPasteQueueTabDescription =>
      'Affiche Paste Queue dans Quick Paste.';

  @override
  String get settingsQuickPastePlacementTitle => 'Ouvrir à';

  @override
  String get settingsQuickPastePlacementDescription =>
      'Où Quick Paste s’affiche.';

  @override
  String get settingsQuickPastePlacementCaret => 'Curseur de texte';

  @override
  String get settingsQuickPastePlacementPointer => 'Pointeur de la souris';

  @override
  String get settingsQuickPastePlacementCenter => 'Centre de l’écran';

  @override
  String get settingsAccessibilityRequiredTitle =>
      'L’autorisation Accessibilité est requise';

  @override
  String get settingsAccessibilityRequiredMessage =>
      'Tant que l’autorisation n’est pas accordée, sélectionner un élément le copie sans le coller.';

  @override
  String get settingsQuickPasteAttentionTitle =>
      'Quick Paste requiert votre attention';

  @override
  String get settingsShortcutRecording => 'Appuyez sur le raccourci…';

  @override
  String get settingsShortcutNotSet => 'Non défini';

  @override
  String get settingsShortcutReset => 'Réinitialiser le raccourci';

  @override
  String settingsRetentionDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      many: '$count jours',
      one: '$count jour',
    );
    return '$_temp0';
  }

  @override
  String get devicesUnavailableTitle => 'Les appareils ne sont pas disponibles';

  @override
  String get devicesNearbyTitle => 'Appareils à proximité';

  @override
  String get devicesScan => 'Rechercher';

  @override
  String get devicesScanInvalidTitle => 'Mauvais code QR';

  @override
  String get devicesScanning => 'Recherche…';

  @override
  String get devicesNoneNearby => 'Aucun appareil à proximité';

  @override
  String get devicesThisDevice => 'Cet appareil';

  @override
  String get devicesTrusted => 'Approuvé';

  @override
  String get devicesConnect => 'Associer';

  @override
  String devicesCardPing(String ping) {
    return 'Ping : $ping';
  }

  @override
  String devicesCardPingStacked(String ping) {
    return 'Ping :\n$ping';
  }

  @override
  String get devicesRenameDialogTitle => 'Renommer cet appareil';

  @override
  String get devicesNamePlaceholder => 'Nom de l’appareil';

  @override
  String get devicesRenameFailed =>
      'Impossible d’enregistrer le nom de l’appareil.';

  @override
  String get devicesActionFailedMessage =>
      'Impossible d’effectuer l’action sur l’appareil.';

  @override
  String get devicesCloseDetails => 'Fermer les détails de l’appareil';

  @override
  String get devicesDetailType => 'Type d’appareil';

  @override
  String get devicesDetailOperatingSystem => 'Système d’exploitation';

  @override
  String get devicesDetailModel => 'Modèle';

  @override
  String get devicesDetailAppVersion => 'Version de CopyPaste';

  @override
  String get devicesDetailProtocolVersion => 'Version du protocole';

  @override
  String get devicesDetailStatus => 'État';

  @override
  String get devicesDetailPing => 'Ping';

  @override
  String get devicesDetailMeasured => 'Date de mesure';

  @override
  String get devicesDetailLastSeen => 'Vu pour la dernière fois';

  @override
  String get devicesDetailLanEndpoint => 'Adresse sur le réseau local';

  @override
  String get devicesDetailDeviceId => 'Identifiant de l’appareil';

  @override
  String get devicesDetailPairingId => 'Identifiant de l’association';

  @override
  String get devicesDetailProfileProvenance => 'Provenance du profil';

  @override
  String get devicesDetailProfileTrust => 'Fiabilité du profil';

  @override
  String get devicesDetailProfileUpdated => 'Profil mis à jour';

  @override
  String get devicesDetailAdvanced => 'Avancé';

  @override
  String get devicesValueUnavailable => 'Indisponible';

  @override
  String get devicesRenameDevice => 'Renommer l’appareil';

  @override
  String get devicesSyncNow => 'Synchroniser maintenant';

  @override
  String get devicesSyncTitle => 'Synchronisation';

  @override
  String get devicesSyncDescription =>
      'Désactiver une option conserve les éléments déjà enregistrés.';

  @override
  String get devicesSyncThisDevice => 'Synchroniser cet appareil';

  @override
  String get devicesSyncPeer => 'Synchroniser avec cet appareil';

  @override
  String get devicesSyncPause => 'Suspendre la synchronisation automatique';

  @override
  String get devicesSyncText => 'Texte';

  @override
  String get devicesSyncImages => 'Images';

  @override
  String get devicesSyncFiles => 'Fichiers';

  @override
  String get devicesSyncAfterFirstSync =>
      'Les réglages apparaissent après la première synchronisation avec cet appareil.';

  @override
  String get devicesLocal => 'Local';

  @override
  String get devicesTrustAuthenticated => 'Authentifié';

  @override
  String get devicesTrustUnverified => 'Non vérifié';

  @override
  String get devicesProvenanceSelfReported => 'Déclaré par l’appareil';

  @override
  String get devicesProvenanceObserved => 'Observé';

  @override
  String get devicesProvenanceMeasured => 'Mesuré';

  @override
  String get devicesConnectionOnline => 'En ligne';

  @override
  String get devicesConnectionOffline => 'Hors ligne';

  @override
  String get devicesConnectionVisible => 'Visible';

  @override
  String get devicesConnectionNotSeen => 'Non détecté';

  @override
  String get devicesConnectionUnknown => 'Inconnu';

  @override
  String get devicesPingUnavailable => '— ms';

  @override
  String get devicesPingUnderOneMillisecond => '<1 ms';

  @override
  String devicesPingMilliseconds(int milliseconds) {
    return '$milliseconds ms';
  }

  @override
  String get devicesClassDesktop => 'Ordinateur de bureau';

  @override
  String get devicesClassLaptop => 'Ordinateur portable';

  @override
  String get devicesClassPhone => 'Téléphone';

  @override
  String get devicesClassTablet => 'Tablette';

  @override
  String get devicesClassUnknown => 'Appareil';

  @override
  String get devicesUnknownOs => 'Système inconnu';

  @override
  String get devicesAddDevice => 'Ajouter un appareil';

  @override
  String get devicesScanQr => 'Scanner un code QR';

  @override
  String get devicesEnterCode => 'Saisir un code';

  @override
  String get devicesScannerUnavailableTitle => 'Scanner indisponible';

  @override
  String get devicesActionFailedTitle => 'Échec de l’action';

  @override
  String get devicesRefreshFailedTitle =>
      'Échec de l’actualisation des appareils';

  @override
  String get devicesNearbyPairingUnavailable =>
      'L’association à proximité n’est pas disponible.';

  @override
  String get devicesNearbyPairingUnavailableUseAddDevice =>
      'L’association à proximité n’est pas disponible. Utilisez « Ajouter un appareil » pour afficher un code d’association.';

  @override
  String get pairingTitle => 'Association';

  @override
  String get pairingPairDevice => 'Associer un appareil';

  @override
  String get pairingScanQrCode => 'Scanner un code QR';

  @override
  String get pairingEnterPairingCode => 'Saisir le code d’association';

  @override
  String get pairingConnectNearbyDevice => 'Associer un appareil à proximité';

  @override
  String get pairingSendingRequest => 'Envoi de la demande d’association…';

  @override
  String get pairingNearbyOpenAddDevice =>
      'Ouvrez « Ajouter un appareil » sur l’autre appareil, puis réessayez.';

  @override
  String get pairingCreatingInvitation =>
      'Création d’une invitation d’association.';

  @override
  String get pairingCode => 'Code d’association';

  @override
  String get pairingCodeHint => 'Affiché sur l’autre appareil.';

  @override
  String get pairingDeviceAddress => 'Adresse de l’appareil';

  @override
  String get pairingDeviceAddressHint =>
      'Utilisez l’adresse host:port affichée sur l’autre appareil.';

  @override
  String get pairingCheckDetailsTitle =>
      'Vérifiez les informations d’association';

  @override
  String get pairingActionFailed => 'Échec de l’action d’association';

  @override
  String get pairingConnectingDevice => 'Association de l’appareil…';

  @override
  String get pairingCameraPreviewPlaceholder =>
      'L’aperçu de la caméra s’affiche ici.';

  @override
  String get pairingCodeIncomplete =>
      'Saisissez le code d’association complet à 8 caractères.';

  @override
  String get pairingAddressMissing =>
      'Saisissez l’adresse host:port de l’appareil ou configurez un serveur relais dans les réglages.';

  @override
  String get pairingWaitingForOtherDevice => 'En attente de l’autre appareil';

  @override
  String get pairingReplacesExisting =>
      'Déjà associé. Accepter remplace l’ancienne association.';

  @override
  String get pairingInviteInstructions =>
      'Sur l’autre appareil, choisissez « Saisir un code » ou « Scanner un code QR ».';

  @override
  String get pairingAddress => 'Adresse';

  @override
  String get pairingVerificationCode => 'Code de vérification';

  @override
  String get pairingVerificationCodeHint =>
      'Ne confirmez que si ce code est identique sur les deux appareils.';

  @override
  String get pairingReject => 'Refuser';

  @override
  String get pairingConfirm => 'Confirmer';

  @override
  String get pairingJoinDevice => 'Associer l’appareil';

  @override
  String get pairingStartScanner => 'Lancer le scanner';

  @override
  String get pairingStateHandshaking => 'Vérification de l’appareil';

  @override
  String get pairingStateAwaitingConfirmation =>
      'Confirmez sur les deux appareils';

  @override
  String get pairingStateConfirmed => 'Appareil associé';

  @override
  String get pairingStateRejected => 'Association refusée';

  @override
  String get pairingStateCancelled => 'Association annulée';

  @override
  String get pairingStateTimedOut => 'Association expirée';

  @override
  String get pairingStateFailed => 'Échec de l’association';

  @override
  String get pairingHandshakingDescription =>
      'Les appareils établissent un canal sécurisé.';

  @override
  String get pairingConfirmedDescription =>
      'Les autres appareils de votre espace se connectent automatiquement.';

  @override
  String get pairingNoDeviceAdded => 'Aucun appareil n’a été ajouté.';

  @override
  String get pairingTimedOutDescription =>
      'Lancez une nouvelle tentative d’association pour continuer.';

  @override
  String get pairingIdleDescription =>
      'Lancez l’association pour ajouter un appareil.';

  @override
  String get pairingClose => 'Fermer l’association';

  @override
  String get pairingProtectedWaitingDescription =>
      'Affichez un code QR, scannez-en un ou saisissez un code d’association dans cette fenêtre protégée.';

  @override
  String pairingExpiresInSeconds(int seconds) {
    return 'Expire dans $seconds s';
  }

  @override
  String get pairingInvalidQr => 'Scannez un code QR d’association CopyPaste.';

  @override
  String get pairingGoogleScannerUnavailable =>
      'Le scanner Google n’est pas disponible. Saisissez plutôt le code d’association.';

  @override
  String get pairingScannerCouldNotOpen =>
      'Impossible d’ouvrir le scanner. Saisissez plutôt le code d’association.';

  @override
  String get pairingSecurePresentationUnavailable =>
      'L’affichage sécurisé de l’association n’est pas disponible.';

  @override
  String get pairingLocalNetworkDenied =>
      'Autorisez « Appareils à proximité » pour associer via ce Wi-Fi.';

  @override
  String get pairingVerificationCodeRequired =>
      'Affichez et comparez d’abord le code de vérification.';

  @override
  String get syncStatusUnavailable => 'État de la synchronisation indisponible';

  @override
  String get syncStatusOff => 'Synchronisation désactivée';

  @override
  String get syncStatusWaitingForSync => 'En attente de synchronisation';

  @override
  String get syncStatusSyncing => 'Synchronisation en cours';

  @override
  String get syncStatusUpToDate => 'À jour';

  @override
  String get syncStatusInterrupted => 'Synchronisation interrompue';

  @override
  String get syncStatusPartiallySynchronized => 'Partiellement synchronisé';

  @override
  String get syncStatusRetrying => 'Nouvelle tentative';

  @override
  String get syncStatusWaitingToSync => 'Synchronisation en attente';

  @override
  String get syncStatusWaitingForDevice => 'En attente de l’appareil';

  @override
  String get syncStatusNoPairedDevices => 'Aucun appareil associé';

  @override
  String get syncStatusDevicesOffline => 'Appareils hors ligne';

  @override
  String syncStatusWithActivityLogUnavailable(String status) {
    return '$status · journal d’activité indisponible';
  }

  @override
  String syncStatusOffWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Synchronisation désactivée · $count problèmes',
      many: 'Synchronisation désactivée · $count problèmes',
      one: 'Synchronisation désactivée · $count problème',
    );
    return '$_temp0';
  }

  @override
  String syncStatusWithOfflineDevices(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$status · $count hors ligne',
      many: '$status · $count hors ligne',
      one: '$status · $count hors ligne',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesNeedAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils requièrent votre attention',
      many: '$count appareils requièrent votre attention',
      one: '$count appareil requiert votre attention',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesOfflineWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Appareils hors ligne · $count problèmes',
      many: 'Appareils hors ligne · $count problèmes',
      one: 'Appareils hors ligne · $count problème',
    );
    return '$_temp0';
  }

  @override
  String get syncConnectionChecking => 'Vérification de la connexion';

  @override
  String get syncConnectionUnknown => 'Connexion inconnue';

  @override
  String get syncLogDeviceOffline => 'L’appareil est passé hors ligne.';

  @override
  String get syncLogConnectionRestored => 'Connexion rétablie.';

  @override
  String get syncLogProblemDetected => 'Problème de synchronisation détecté.';

  @override
  String get syncLogProblemResolved => 'Problème de synchronisation résolu.';

  @override
  String get syncLogFailed => 'Échec de la synchronisation.';

  @override
  String get syncLogRecovered => 'Synchronisation rétablie.';

  @override
  String syncLogClipsTransferred(int sent, int received) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent éléments envoyés',
      many: '$sent éléments envoyés',
      one: '$sent élément envoyé',
    );
    String _temp1 = intl.Intl.pluralLogic(
      received,
      locale: localeName,
      other: '$received éléments reçus',
      many: '$received éléments reçus',
      one: '$received élément reçu',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get syncIssueVersionMismatchTitle => 'Versions incompatibles';

  @override
  String get syncIssueVersionMismatchMessage =>
      'Mettez à jour CopyPaste sur les deux appareils.';

  @override
  String get syncIssueConnectionLostTitle => 'Connexion interrompue';

  @override
  String get syncIssueConnectionLostMessage =>
      'La connexion s’est arrêtée avant la fin de la synchronisation.';

  @override
  String get syncIssueSecureChannelInterruptedTitle =>
      'Connexion sécurisée interrompue';

  @override
  String get syncIssueSecureChannelInterruptedMessage =>
      'Impossible de vérifier la connexion chiffrée.';

  @override
  String get syncIssueTimedOutTitle => 'L’appareil n’a pas répondu';

  @override
  String get syncIssueTimedOutMessage => 'L’appareil n’a pas répondu à temps.';

  @override
  String get syncIssueHistoryBusyTitle => 'Historique occupé';

  @override
  String get syncIssueHistoryBusyMessage =>
      'L’historique est occupé. La synchronisation reprendra seule.';

  @override
  String get syncIssueResourcesUnavailableTitle => 'Ressources indisponibles';

  @override
  String get syncIssueResourcesUnavailableMessage =>
      'Cet appareil n’a pas pu allouer de ressources à la synchronisation.';

  @override
  String get syncIssueHistoryUnavailableTitle => 'Historique indisponible';

  @override
  String get syncIssueHistoryUnavailableMessage =>
      'Impossible de lire ou d’enregistrer l’historique sur cet appareil.';

  @override
  String get syncIssueStorageFullTitle => 'Stockage plein';

  @override
  String get syncIssueStorageFullMessage =>
      'Libérez de l’espace sur cet appareil pour continuer la synchronisation.';

  @override
  String get syncIssueStoragePermissionDeniedTitle =>
      'Accès au stockage refusé';

  @override
  String get syncIssueStoragePermissionDeniedMessage =>
      'Rétablissez l’accès de CopyPaste au stockage sur cet appareil.';

  @override
  String get syncIssueHistoryLockedTitle => 'Historique verrouillé';

  @override
  String get syncIssueHistoryLockedMessage =>
      'Déverrouillez le stockage sécurisé de cet appareil pour continuer.';

  @override
  String get syncIssueHistoryCorruptTitle =>
      'Problème d’intégrité de l’historique';

  @override
  String get syncIssueHistoryCorruptMessage =>
      'L’historique a échoué au contrôle d’intégrité sur cet appareil.';

  @override
  String get syncIssueHistoryIncompatibleTitle =>
      'Version de l’historique non prise en charge';

  @override
  String get syncIssueHistoryIncompatibleMessage =>
      'Cet historique nécessite une version compatible de CopyPaste.';

  @override
  String get syncIssueLocalPayloadInvalidTitle =>
      'Impossible d’ouvrir les données de l’historique';

  @override
  String get syncIssueLocalPayloadInvalidMessage =>
      'Les données enregistrées du presse-papiers n’ont pas pu être vérifiées ni ouvertes.';

  @override
  String get syncIssueEncryptionUnavailableTitle => 'Chiffrement indisponible';

  @override
  String get syncIssueEncryptionUnavailableMessage =>
      'Le stockage sécurisé n’a pas pu chiffrer les données du presse-papiers.';

  @override
  String get syncIssueMembershipUnavailableTitle =>
      'Groupe d’appareils indisponible';

  @override
  String get syncIssueMembershipUnavailableMessage =>
      'Impossible de lire ou d’enregistrer le groupe d’appareils associés.';

  @override
  String get syncIssueMembershipRejectedTitle => 'Groupe d’appareils refusé';

  @override
  String get syncIssueMembershipRejectedMessage =>
      'Impossible de vérifier la mise à jour du groupe d’appareils.';

  @override
  String get syncIssueInvalidPeerDataTitle => 'Données reçues non valides';

  @override
  String get syncIssueInvalidPeerDataMessage =>
      'Impossible de valider les données de cet appareil.';

  @override
  String get syncIssueProtocolLimitTitle =>
      'Limite de synchronisation dépassée';

  @override
  String get syncIssueProtocolLimitMessage =>
      'Les données de cet appareil dépassent les limites de synchronisation.';

  @override
  String get syncIssueLocalProtocolErrorTitle =>
      'Données de synchronisation non préparées';

  @override
  String get syncIssueLocalProtocolErrorMessage =>
      'Cet appareil n’a pas pu préparer les éléments à synchroniser.';

  @override
  String get syncIssueItemsTooLargeTitle => 'Éléments trop volumineux';

  @override
  String get syncIssueItemsTooLargeMessage =>
      'Ces éléments dépassent la taille maximale de synchronisation.';

  @override
  String get syncIssueItemsUnavailableTitle =>
      'Certains éléments sont indisponibles';

  @override
  String get syncIssueItemsUnavailableMessage =>
      'Certains éléments demandés n’ont pas été envoyés.';

  @override
  String get syncIssueItemsRejectedTitle =>
      'Certains éléments n’ont pas été validés';

  @override
  String get syncIssueItemsRejectedMessage =>
      'Impossible de valider certains éléments.';

  @override
  String get syncIssueClockSkewTitle => 'Vérifiez l’heure des appareils';

  @override
  String get syncIssueClockSkewMessage =>
      'Certains éléments sont datés dans le futur. Vérifiez les deux horloges.';

  @override
  String get syncIssueMorePendingTitle => 'D’autres éléments en attente';

  @override
  String get syncIssueMorePendingMessage => 'En attente du lot suivant.';

  @override
  String get syncIssueUnknownFailureTitle => 'Synchronisation interrompue';

  @override
  String get syncIssueUnknownFailureMessage =>
      'La synchronisation n’a pas abouti. Aucune cause n’a été signalée.';

  @override
  String syncHeaderSemanticsLabel(String status) {
    return 'Synchronisation : $status';
  }

  @override
  String get syncDetailsTitle => 'Synchronisation';

  @override
  String get syncDetailsClose => 'Fermer les détails de la synchronisation';

  @override
  String get syncNoPairedDevicesMessage =>
      'Associez un appareil pour synchroniser l’historique du presse-papiers.';

  @override
  String get syncActivityLogUnavailableTitle =>
      'Journal d’activité indisponible';

  @override
  String get syncActivityLogUnavailableMessage =>
      'Impossible de lire ou d’enregistrer l’activité de synchronisation.';

  @override
  String get syncDetailsDevicesHeading => 'Appareils';

  @override
  String get syncDetailsActivityHeading => 'Activité';

  @override
  String get syncDetailsNoRecentProblems =>
      'Aucun problème de synchronisation récent';

  @override
  String get syncDetailsUnknownPeer => 'Appareil associé';

  @override
  String get syncPeerConnection => 'Connexion';

  @override
  String get syncPeerLastCheckStarted => 'Début de la dernière vérification';

  @override
  String get syncPeerItemsOverSizeLimit =>
      'Éléments dépassant la limite de taille';

  @override
  String syncPeerLastSeen(String time) {
    return 'Dernière activité : $time';
  }

  @override
  String syncPeerLastSynced(String time) {
    return 'Dernière synchronisation : $time';
  }

  @override
  String get syncPeerLastSuccessfulSync => 'Dernière synchronisation réussie';

  @override
  String get syncPeerConnectionDetails => 'Détails de la connexion';

  @override
  String syncPeerConnectionDetailsFor(String device) {
    return 'Détails de la connexion de $device';
  }

  @override
  String get historyKindText => 'Texte';

  @override
  String get historyKindLink => 'Lien';

  @override
  String get historyKindEmail => 'E-mail';

  @override
  String get historyKindColor => 'Couleur';

  @override
  String get historyKindPhone => 'Téléphone';

  @override
  String get historyKindCode => 'Code';

  @override
  String get historyKindPath => 'Chemin';

  @override
  String get historyKindCredentials => 'Identifiants';

  @override
  String get historyKindImage => 'Image';

  @override
  String get historyKindFile => 'Fichier';

  @override
  String get historyKindOther => 'Autre';

  @override
  String get historySortNewest => 'Plus récents d’abord';

  @override
  String get historySortOldest => 'Plus anciens d’abord';

  @override
  String get historySortRelevance => 'Pertinence';

  @override
  String get historyErrorUpdatesUnavailable =>
      'Les mises à jour de l’historique sont temporairement indisponibles.';

  @override
  String get historyErrorBulkDelete =>
      'Impossible de supprimer certains éléments sélectionnés. Réessayez.';

  @override
  String get historyErrorBulkPin =>
      'Impossible de modifier l’épinglage de certains éléments sélectionnés. Réessayez.';

  @override
  String get historyErrorRefresh =>
      'Impossible d’actualiser l’historique. Réessayez.';

  @override
  String get historyErrorLoadMore =>
      'Impossible de charger les éléments plus anciens.';

  @override
  String get historyErrorLoadEarlier =>
      'Impossible de charger l’historique précédent.';

  @override
  String get historyErrorOpenClip => 'Impossible d’ouvrir cet élément.';

  @override
  String get historyErrorCopyPlainText => 'Impossible de copier le texte brut.';

  @override
  String get historyErrorCopyClip => 'Impossible de copier cet élément.';

  @override
  String get historyErrorCopyText => 'Impossible de copier ce texte.';

  @override
  String get historyErrorPrepareFile =>
      'Impossible de télécharger ce fichier. Vérifiez l’appareil source et réessayez.';

  @override
  String get historyErrorDownloadFile =>
      'Impossible de télécharger ce fichier.';

  @override
  String get historyErrorSelectFiles =>
      'Impossible de sélectionner les fichiers. Réessayez.';

  @override
  String get historyErrorReadSelectedFile =>
      'Impossible de lire le fichier sélectionné. Vérifiez l’accès et l’espace de stockage disponible.';

  @override
  String historyErrorImportFiles(
    int total,
    int failed,
    String name,
    String reason,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other:
          'Échec de l’importation : $failed sur $total fichiers. Premier : $name. $reason',
      many:
          'Échec de l’importation : $failed sur $total fichiers. Premier : $name. $reason',
      one:
          'Échec de l’importation de $failed fichier sur $total. Premier : $name. $reason',
    );
    return '$_temp0';
  }

  @override
  String get historyErrorSecrecyUpdate =>
      'Impossible de modifier le marquage comme secret.';

  @override
  String get historyErrorPinUpdate => 'Impossible de modifier l’épinglage.';

  @override
  String get historyErrorPinnedOrderSave =>
      'Impossible d’enregistrer l’ordre des éléments épinglés. Réessayez.';

  @override
  String get historyErrorPinnedOrderRefresh =>
      'L’ordre a été enregistré, mais l’historique n’a pas pu être actualisé.';

  @override
  String get historyErrorDeleteClip => 'Impossible de supprimer cet élément.';

  @override
  String get historyErrorDeleteAll => 'Impossible de supprimer l’historique.';

  @override
  String get historyErrorBulkDeleteFallback =>
      'Impossible de supprimer les éléments sélectionnés.';

  @override
  String get historyOcrErrorUnavailable =>
      'L’OCR n’est pas disponible. Vérifiez le module dans Paramètres et réessayez.';

  @override
  String get historyOcrErrorStart => 'Impossible de lancer l’OCR.';

  @override
  String get historyOcrErrorRecognize =>
      'Impossible de reconnaître le texte de l’image.';

  @override
  String get historyOcrRecognizing => 'Reconnaissance du texte de l’image.';

  @override
  String get historyOcrFailedTitle => 'Échec de l’OCR';

  @override
  String get historyOcrNoText => 'Aucun texte trouvé';

  @override
  String get historyOcrTitle => 'Texte de l’image';

  @override
  String get historyOcrCopyError => 'Impossible de copier le texte. Réessayez.';

  @override
  String get historyTagsErrorLoad =>
      'Impossible de charger les étiquettes. Réessayez.';

  @override
  String get historyTagsErrorSave =>
      'Impossible d’enregistrer la modification de l’étiquette. Utilisez un nom unique de 64 caractères maximum (500 étiquettes au plus) et sélectionnez des éléments épinglés.';

  @override
  String get historyTags => 'Étiquettes';

  @override
  String get historyTagsUpdateErrorTitle =>
      'Impossible de modifier les étiquettes';

  @override
  String get historyTagsEmpty => 'Aucune étiquette';

  @override
  String get historyTagRename => 'Renommer';

  @override
  String get historyTagActions => 'Actions de l’étiquette';

  @override
  String get historyTagNamePlaceholder => 'Nom de l’étiquette';

  @override
  String get historyCreateTag => 'Créer l’étiquette';

  @override
  String get historySaveTag => 'Enregistrer l’étiquette';

  @override
  String get historyTagsFilterAll => 'Toutes les étiquettes';

  @override
  String historyTagsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étiquettes',
      many: '$count étiquettes',
      one: '$count étiquette',
    );
    return '$_temp0';
  }

  @override
  String historyTagsFilterTooltip(String selection) {
    return 'Filtrer par étiquettes : $selection';
  }

  @override
  String get historyManageTags => 'Gérer les étiquettes';

  @override
  String get historyTagsFilterSemantics =>
      'Filtrer les éléments épinglés par étiquettes';

  @override
  String get historyDownloadErrorCancelled =>
      'Le téléchargement du fichier a été annulé.';

  @override
  String get historyDownloadErrorServiceUnavailable =>
      'Le service de téléchargement n’est pas disponible. Rouvrez CopyPaste et réessayez.';

  @override
  String get historyDownloadErrorServiceTimeout =>
      'Le service de téléchargement ne s’est pas connecté. Réessayez.';

  @override
  String get historyFileErrorAccess =>
      'Impossible d’accéder au fichier sélectionné.';

  @override
  String get historySpoilerRevealSemantics => 'Contenu secret. Afficher';

  @override
  String get historyActionFailedTitle => 'Échec de l’action';

  @override
  String get historyUnavailableTitle => 'L’historique n’est pas disponible';

  @override
  String get historyEmptyTitle => 'Aucun élément pour l’instant';

  @override
  String get historyEmptyMessage =>
      'Copiez n’importe quoi : il apparaîtra ici.';

  @override
  String historyEmptyQuickPaste(String shortcut) {
    return 'Copiez un élément, puis appuyez sur $shortcut pour le coller.';
  }

  @override
  String get historyEmptyAndroid =>
      'Copiez un élément ou partagez-le avec CopyPaste.';

  @override
  String historySearchNoMatchesTitle(String query) {
    return 'Aucun élément ne correspond à « $query »';
  }

  @override
  String get historyFiltersNoMatchesTitle =>
      'Aucun élément ne correspond à ces filtres';

  @override
  String get historyClearSearch => 'Effacer la recherche';

  @override
  String get historyAttentionTitle => 'L’historique requiert votre attention';

  @override
  String get historyLoadMore => 'Charger plus';

  @override
  String get historySectionPinned => 'Épinglés';

  @override
  String get historySectionSimilar => 'Résultats similaires';

  @override
  String get historySearchSimilarBadge => 'Similaire';

  @override
  String get historySearchSimilarHint =>
      'Proche par le sens ou l’orthographe, pas une correspondance exacte du texte';

  @override
  String historySearchNoExactMatches(String query) {
    return 'Aucune correspondance exacte pour « $query ». Résultats similaires affichés.';
  }

  @override
  String historySearchActive(String query) {
    return 'Recherche : $query';
  }

  @override
  String get historySectionToday => 'Aujourd’hui';

  @override
  String get historySectionYesterday => 'Hier';

  @override
  String historySkippedRowsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments ignorés',
      many: '$count éléments ignorés',
      one: '$count élément ignoré',
    );
    return '$_temp0';
  }

  @override
  String get historySkippedRowsMessage =>
      'Certains éléments n’ont pas pu être lus et ne figurent pas dans cette liste.';

  @override
  String get historySearch => 'Rechercher dans l’historique';

  @override
  String get historySearchSuggestions => 'Suggestions de recherche';

  @override
  String get historySearchSuggestionRecent => 'Récent';

  @override
  String get historySearchSuggestionTag => 'Étiquette';

  @override
  String get historySearchSuggestionApp => 'App';

  @override
  String get historySearchSuggestionKind => 'Type';

  @override
  String get historySearchSuggestionDevice => 'Appareil';

  @override
  String get historySearchClearRecent => 'Effacer les recherches récentes';

  @override
  String get historyResetFilters => 'Réinitialiser les filtres';

  @override
  String get historyImportFiles => 'Importer des fichiers';

  @override
  String get historySelectClips => 'Sélectionner des éléments';

  @override
  String get historyCloseSearch => 'Fermer la recherche';

  @override
  String get historyFilterAllClips => 'Tous les éléments';

  @override
  String get historyFilterAllDevices => 'Tous les appareils';

  @override
  String get historyFilterAllApps => 'Toutes les apps';

  @override
  String get historyPinClip => 'Épingler l’élément';

  @override
  String get historyUnpinClip => 'Désépingler l’élément';

  @override
  String get historyReorderPinnedClip => 'Réorganiser l’élément épinglé';

  @override
  String get historyReorderPinnedHint =>
      'Faites glisser pour déplacer. Alt + Flèche haut ou Flèche bas déplace d’une position.';

  @override
  String get historyClipUnavailable => 'Élément indisponible';

  @override
  String historyClipKindSemantics(String kind) {
    return 'Type d’élément : $kind';
  }

  @override
  String get historyInspectorEmptyTitle => 'Sélectionnez un élément';

  @override
  String get historyInspectorEmptyMessage =>
      'Son contenu complet et ses actions s’affichent ici.';

  @override
  String get historyNoPreview => 'Aucun aperçu disponible.';

  @override
  String get historyCloseClipDetails => 'Fermer les détails de l’élément';

  @override
  String get historyCopyOptions => 'Options de copie';

  @override
  String get historyCopyPlainText => 'Copier en texte brut';

  @override
  String get historyPinnedButton => 'Épinglé';

  @override
  String get historyAddSpoiler => 'Marquer comme secret';

  @override
  String get historyRemoveSpoiler => 'Ne plus marquer comme secret';

  @override
  String get historyUpdateFailedTitle => 'Échec de la modification';

  @override
  String get historyRecognizeImageText => 'Reconnaître le texte de l’image';

  @override
  String get historyCopiedTitle => 'Copié';

  @override
  String get historyCopyFailedTitle => 'Échec de la copie';

  @override
  String get historyPlainTextCopied => 'En texte brut.';

  @override
  String get historyDownloadedTitle => 'Téléchargé';

  @override
  String get historyShare => 'Partager';

  @override
  String get historyErrorShareClip => 'Impossible de partager cet élément.';

  @override
  String get historyErrorShareClips =>
      'Impossible de partager les éléments sélectionnés.';

  @override
  String get historyBulkShare => 'Partager la sélection';

  @override
  String get historyBulkShareFilesOnlyTitle =>
      'Seuls les fichiers ont été partagés';

  @override
  String get historyBulkShareFilesOnly =>
      'Les éléments texte ont été ignorés, car ce système ne peut pas partager du texte avec des fichiers. Partagez-les séparément.';

  @override
  String get historyDownload => 'Télécharger';

  @override
  String get historyDownloading => 'Téléchargement…';

  @override
  String historyDownloadingPercent(int percent) {
    return 'Téléchargement : $percent %';
  }

  @override
  String historyDownloadProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get historyDownloadCancelling => 'Annulation…';

  @override
  String get historyDownloadCancellingTooltip => 'Annulation du téléchargement';

  @override
  String historyDownloadingCancelTooltip(int percent) {
    return 'Téléchargement : $percent % · Cliquez pour annuler';
  }

  @override
  String get historyDownloadFailedRetryTooltip =>
      'Échec du téléchargement. Cliquez pour réessayer.';

  @override
  String historyCancelDownloadSemantics(int percent) {
    return 'Annuler le téléchargement, $percent % effectués';
  }

  @override
  String get historyRetryDownload => 'Réessayer le téléchargement';

  @override
  String get historyShowFile => 'Afficher le fichier';

  @override
  String get historyMetadataCaptured => 'Date de capture';

  @override
  String get historyMetadataObservedApp => 'App source';

  @override
  String get historyMetadataDevice => 'Appareil';

  @override
  String get historyMetadataType => 'Type';

  @override
  String get historyMetadataFormats => 'Formats';

  @override
  String get historyFormatLinks => 'Liens';

  @override
  String get historyMetadataPath => 'Chemin';

  @override
  String get historyMetadataFile => 'Fichier';

  @override
  String get historyMetadataResolution => 'Résolution';

  @override
  String get historyMetadataSize => 'Taille';

  @override
  String get historyMetadataFiles => 'Fichiers';

  @override
  String get historyMetadataSync => 'Synchronisation';

  @override
  String get historyMetadataTooLargeToSync => 'Trop volumineux';

  @override
  String historyBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count éléments sélectionnés ?',
      many: 'Supprimer $count éléments sélectionnés ?',
      one: 'Supprimer $count élément sélectionné ?',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteClipTitle => 'Supprimer cet élément ?';

  @override
  String historyDeletedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments supprimés',
      one: 'Élément supprimé',
    );
    return '$_temp0';
  }

  @override
  String get historyDeletePairedDevices =>
      'Également supprimé sur vos appareils associés.';

  @override
  String get historyBulkTagTooltip =>
      'Étiqueter les éléments épinglés sélectionnés';

  @override
  String get historyBulkExit => 'Quitter la sélection';

  @override
  String get historyBulkSelectAll => 'Tout sélectionner';

  @override
  String get historyBulkPin => 'Épingler la sélection';

  @override
  String get historyBulkUnpin => 'Désépingler la sélection';

  @override
  String get historyBulkDelete => 'Supprimer la sélection';

  @override
  String historyBulkSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      many: '$count sélectionnés',
      one: '$count sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get historyDateFilter => 'Filtrer par date';

  @override
  String get historyDatePresetToday => 'Aujourd’hui';

  @override
  String get historyDatePresetYesterday => 'Hier';

  @override
  String historyDatePresetLastDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days derniers jours',
      many: '$days derniers jours',
      one: '$days dernier jour',
    );
    return '$_temp0';
  }

  @override
  String get historyDatePresetAllTime => 'Toutes les dates';

  @override
  String get appRuntimeStartFailed =>
      'CopyPaste n’a pas pu démarrer son service en arrière-plan.';

  @override
  String get appRuntimeWaiting =>
      'CopyPaste attend l’accès à l’historique protégé.';

  @override
  String get appHistoryUnavailableTitle => 'L’historique n’est pas disponible';

  @override
  String get appDevicesUnavailableTitle =>
      'Les appareils ne sont pas disponibles';

  @override
  String get appSettingsUnavailableTitle =>
      'Les paramètres ne sont pas disponibles';

  @override
  String get appQuit => 'Quitter CopyPaste';

  @override
  String get appWindowSetupTitle =>
      'La configuration de la fenêtre requiert votre attention';

  @override
  String get appOpenHistory => 'Ouvrir l’Historique';

  @override
  String get appDestinationHistory => 'Historique';

  @override
  String get appDestinationDevices => 'Appareils';

  @override
  String get appDestinationSettings => 'Paramètres';

  @override
  String get appActiveFilter => 'Filtre actif';

  @override
  String get appActionFailed => 'Échec de l’action';

  @override
  String get sharedAndroidVersionRequired =>
      'Android 11 ou version ultérieure requis';

  @override
  String get sharedUseAdbTab => 'Utilisez l’onglet ADB sur cet appareil.';

  @override
  String get sharedOneTimeAccessApplied => 'Accès unique appliqué';

  @override
  String get sharedInstallShizuku => 'Installer Shizuku';

  @override
  String get sharedPairAndStartShizuku => 'Associer et démarrer Shizuku';

  @override
  String get sharedAllowCopyPaste => 'Autoriser CopyPaste';

  @override
  String get sharedShizukuNoLongerNeeded => 'Shizuku n’est plus nécessaire.';

  @override
  String get sharedGetShizukuDescription => 'Shizuku applique l’accès unique.';

  @override
  String get sharedShizukuWirelessDebugging =>
      'Utilisez le débogage sans fil dans Shizuku, puis revenez.';

  @override
  String get sharedApproveInShizuku =>
      'Autorisez CopyPaste une fois dans Shizuku.';

  @override
  String get sharedGetShizuku => 'Obtenir Shizuku';

  @override
  String get sharedOpenShizuku => 'Ouvrir Shizuku';

  @override
  String get sharedRunOnComputer => 'À exécuter sur votre ordinateur';

  @override
  String get sharedCopyAllCommands => 'Copier toutes les commandes';

  @override
  String get sharedEnableUsbDebugging =>
      'Activez le débogage USB et connectez ce téléphone.';

  @override
  String get sharedAllow => 'Autoriser';

  @override
  String get sharedApply => 'Appliquer';

  @override
  String get sharedSetupCommandsCopyFailed =>
      'Impossible de copier les commandes de configuration.';

  @override
  String get sharedShizukuOpenFailed => 'Impossible d’ouvrir Shizuku.';

  @override
  String sharedSizeBytes(String size) {
    return '$size o';
  }

  @override
  String get onboardingTitle => 'Configurer CopyPaste';

  @override
  String get onboardingOptionalSetupTitle =>
      'Une configuration facultative requiert votre attention';

  @override
  String get onboardingOpenSystemSettings => 'Ouvrir les paramètres';

  @override
  String get onboardingSetupErrorTitle =>
      'La configuration requiert votre attention';

  @override
  String onboardingStateReadFailed(String platform) {
    return 'CopyPaste n’a pas pu lire l’état de la configuration de $platform.';
  }

  @override
  String get onboardingSaveProgressFailed =>
      'CopyPaste n’a pas pu enregistrer la progression de la configuration.';

  @override
  String get onboardingStartAtLogin => 'Lancer à l’ouverture de session';

  @override
  String get onboardingStartAtLoginSemantics =>
      'Lancer CopyPaste à l’ouverture de session';

  @override
  String get onboardingQuickPasteShortcutDescription =>
      'Depuis n’importe quelle app';

  @override
  String get onboardingTrustLine =>
      'Stockage chiffré. Secrets masqués. Excluez des apps dans Confidentialité.';

  @override
  String get onboardingStartAtLoginDescription =>
      'Capture vos copies dès l\'ouverture de session.';

  @override
  String get onboardingStartAtLoginEnableFailed =>
      'Impossible d’activer le lancement à l’ouverture de session. Vous pouvez continuer sans.';

  @override
  String get onboardingStartAtLoginUpdateFailed =>
      'Impossible de modifier le lancement à l’ouverture de session. Vous pouvez continuer sans.';

  @override
  String get onboardingMacosTitle => 'Configurer votre Mac';

  @override
  String get onboardingAccessibility => 'Accessibilité';

  @override
  String get onboardingAutoPasteEnabled => 'Collage automatique activé';

  @override
  String get onboardingAutoPasteOptional =>
      'Facultatif. Colle dans l\'app que vous utilisiez.';

  @override
  String get sharedPasteAccessTitle => 'Coller depuis d’autres apps';

  @override
  String get sharedPasteAccessAllowed =>
      'Autorisé : CopyPaste enregistre chaque copie';

  @override
  String get sharedPasteAccessNotAsked =>
      'Si macOS demande, choisissez Autoriser';

  @override
  String get sharedPasteAccessAsk =>
      'macOS demande à chaque copie. Réglez CopyPaste sur Autoriser';

  @override
  String get sharedPasteAccessDenied =>
      'Les copies ne sont pas enregistrées. Réglez CopyPaste sur Autoriser';

  @override
  String get sharedPasteAccessOpenFailed =>
      'Impossible d’ouvrir les réglages Confidentialité et sécurité.';

  @override
  String get onboardingMacosStartAtLoginUnavailable =>
      'Disponible dans l’app CopyPaste installée.';

  @override
  String get onboardingLoginItemApprovalTitle =>
      'L’approbation de l’élément d’ouverture est requise';

  @override
  String get onboardingLoginItemApprovalMessage =>
      'Autorisez CopyPaste dans Réglages Système, puis revenez.';

  @override
  String get onboardingMacosStateReadFailed =>
      'CopyPaste n’a pas pu lire l’état de la configuration de macOS.';

  @override
  String get onboardingMacosAccessibilityRequestFailed =>
      'Impossible de demander l’autorisation Accessibilité.';

  @override
  String get onboardingMacosStateRefreshFailed =>
      'CopyPaste n’a pas pu actualiser l’état de la configuration de macOS.';

  @override
  String get onboardingMacosAccessibilityRefreshFailed =>
      'Impossible d’actualiser l’état de l’autorisation Accessibilité.';

  @override
  String get onboardingMacosLoginItemsOpenFailed =>
      'Impossible d’ouvrir les réglages des éléments d’ouverture.';

  @override
  String get onboardingMacosStartAtLoginApproval =>
      'Le lancement à l’ouverture de session doit être approuvé dans Réglages Système.';

  @override
  String get onboardingMacosStartAtLoginDisableFailed =>
      'Impossible de désactiver le lancement à l’ouverture de session.';

  @override
  String get onboardingWindowsTitle => 'Configurer votre PC';

  @override
  String get onboardingWindowsStartAtLoginUnavailable =>
      'Indisponible dans cette installation. Vous pouvez continuer sans.';

  @override
  String get onboardingTaskManagerDisabledTitle =>
      'Désactivé dans le Gestionnaire des tâches';

  @override
  String get onboardingTaskManagerDisabledMessage =>
      'Activez CopyPaste dans les applications de démarrage de Windows, puis revenez.';

  @override
  String get onboardingWindowsTaskManagerDisabled =>
      'Le lancement à l’ouverture de session est désactivé dans le Gestionnaire des tâches. Vous pourrez l’activer plus tard dans les Paramètres Windows.';

  @override
  String get onboardingWindowsStartAtLoginUnavailableNotice =>
      'Le lancement à l’ouverture de session n’est pas disponible. Vous pouvez continuer sans.';

  @override
  String get onboardingWindowsStateReadFailed =>
      'CopyPaste n’a pas pu lire l’état de la configuration de Windows.';

  @override
  String get onboardingWindowsStartupSettingsFailed =>
      'Impossible d’ouvrir les paramètres de démarrage de Windows.';

  @override
  String get onboardingWindowsStartAtLoginChangeLater =>
      'Impossible de modifier le lancement à l’ouverture de session. Vous pourrez le changer plus tard dans Paramètres.';

  @override
  String get onboardingLinuxChecking =>
      'Vérification de votre session de bureau Linux.';

  @override
  String get onboardingLinuxTitle => 'Configurer votre bureau Linux';

  @override
  String get onboardingLinuxSubtitle =>
      'CopyPaste a besoin d’une intégration au bureau vérifiée pour identifier l’origine des copies et pour Quick Paste.';

  @override
  String get onboardingLinuxSession => 'Session de bureau';

  @override
  String get onboardingLinuxX11Detected => 'Session X11 détectée.';

  @override
  String get onboardingLinuxWaylandDetected => 'Session Wayland détectée.';

  @override
  String get onboardingLinuxSessionUnsupported =>
      'Aucune session de bureau X11 ou Wayland prise en charge n’a été détectée.';

  @override
  String get onboardingLinuxCapture => 'Capture du presse-papiers';

  @override
  String get onboardingLinuxCaptureReady => 'Prête.';

  @override
  String get onboardingLinuxCompanion => 'Compagnon GNOME ou KDE';

  @override
  String get onboardingLinuxCompanionReady => 'Prêt.';

  @override
  String get onboardingLinuxCompanionCapturePaused =>
      'La capture du presse-papiers est suspendue par les exclusions d’apps sources. Activez le compagnon signé pour la reprendre.';

  @override
  String get onboardingLinuxCompanionInstall =>
      'Inclus avec CopyPaste. Ouvrez la configuration pour l’activer, puis revenez ici.';

  @override
  String get onboardingLinuxCompanionNextLogin =>
      'Activé. Déconnectez-vous puis reconnectez-vous, et rouvrez CopyPaste.';

  @override
  String get onboardingLinuxOpenSetup => 'Ouvrir la configuration';

  @override
  String get onboardingLinuxKeyboardControl => 'Contrôle du clavier';

  @override
  String get onboardingLinuxKeyboardAllowed => 'Autorisé pour Quick Paste.';

  @override
  String get onboardingLinuxKeyboardUnsupported =>
      'Indisponible dans cette session de bureau.';

  @override
  String get onboardingLinuxAllowKeyboard => 'Autoriser le contrôle du clavier';

  @override
  String get onboardingLinuxQuickPasteReady => 'Prêt.';

  @override
  String get onboardingLinuxQuickPastePending =>
      'Prêt une fois l’intégration au bureau requise activée.';

  @override
  String get onboardingLinuxLinks => 'Liens CopyPaste';

  @override
  String get onboardingLinuxLinksRegistered => 'S’ouvrent dans cette app.';

  @override
  String get onboardingLinuxLinksUnregistered =>
      'Enregistrez les liens CopyPaste pour les invitations d’association.';

  @override
  String get onboardingLinuxRegisterLinks => 'Enregistrer les liens';

  @override
  String get onboardingLinuxScreenshotBlocking =>
      'Blocage des captures d’écran';

  @override
  String get onboardingLinuxScreenshotBlockingUnavailable =>
      'Indisponible sur Linux. Les données stockées restent chiffrées.';

  @override
  String get onboardingLinuxCheckAgain => 'Vérifier à nouveau';

  @override
  String get onboardingLinuxStatusReadFailed =>
      'CopyPaste n’a pas pu lire l’état de l’intégration Linux.';

  @override
  String get onboardingLinuxSetupOpenFailed =>
      'Impossible de configurer l’intégration au bureau.';

  @override
  String get onboardingLinuxKeyboardDenied =>
      'L’autorisation de contrôle du clavier n’a pas été accordée.';

  @override
  String get onboardingLinuxStartAtLoginFailed =>
      'Impossible de modifier le lancement à l’ouverture de session.';

  @override
  String get onboardingLinuxLinksFailed =>
      'Impossible d’enregistrer les liens CopyPaste.';

  @override
  String get onboardingLinuxStatusRefreshFailed =>
      'Impossible d’actualiser l’état de l’intégration Linux.';

  @override
  String get onboardingLinuxX11ClipboardUnavailable =>
      'L’accès au presse-papiers n’est pas disponible dans cette session X11.';

  @override
  String get onboardingLinuxSessionRequired =>
      'CopyPaste nécessite une session de bureau X11 ou Wayland.';

  @override
  String get onboardingAndroidFullCapture => 'Capture complète';

  @override
  String get onboardingAndroidBackgroundCapture => 'Capture en arrière-plan';

  @override
  String get onboardingAndroidFullCaptureDescription =>
      'Configurez une fois, puis vérifiez avec une vraie copie.';

  @override
  String get onboardingAndroidLimitedCapture => 'Capture limitée';

  @override
  String get onboardingAndroidLimitedCaptureDescription =>
      'Partagez vers CopyPaste ou revenez après avoir copié.';

  @override
  String get onboardingAndroidNotification => 'Notification de capture';

  @override
  String get onboardingAndroidNotificationDescription =>
      'Requise pendant la capture';

  @override
  String get onboardingAndroidBackgroundActivity => 'Activité en arrière-plan';

  @override
  String get onboardingAndroidBackgroundActivityDescription =>
      'Recommandé pour limiter les pertes de capture';

  @override
  String get onboardingAndroidOpen => 'Ouvrir';

  @override
  String get onboardingAndroidApplyAccess => 'Appliquer l’accès de capture';

  @override
  String get onboardingAndroidApplyAccessDescription =>
      'Une seule fois. Shizuku n’est plus nécessaire ensuite.';

  @override
  String get onboardingAndroidFullCaptureLater =>
      'Vous pourrez configurer la capture complète plus tard.';

  @override
  String get onboardingAndroidCaptureWorking =>
      'La capture en arrière-plan fonctionne';

  @override
  String get onboardingAndroidVerifyCopy => 'Vérifier avec une vraie copie';

  @override
  String get onboardingAndroidCopyReached =>
      'Un nouvel élément est arrivé dans votre Historique local.';

  @override
  String get onboardingAndroidCopyInstruction =>
      'Copiez quelque chose dans une autre app, puis revenez ici.';

  @override
  String get onboardingAndroidStartCapture => 'Démarrer la capture';

  @override
  String get onboardingAndroidStateReadFailed =>
      'CopyPaste n’a pas pu lire l’état de la configuration d’Android.';

  @override
  String get onboardingAndroidStateRefreshFailed =>
      'Impossible d’actualiser l’état de la capture Android.';

  @override
  String get onboardingAndroidMonitoringUnavailable =>
      'Le suivi de la configuration Android n’est pas disponible.';

  @override
  String get onboardingAndroidIntakeFailed =>
      'Impossible d’activer la capture du presse-papiers.';

  @override
  String get onboardingAndroidStopCaptureFailed =>
      'Impossible d’arrêter la capture en arrière-plan.';

  @override
  String get onboardingAndroidBatterySettingsFailed =>
      'Impossible d’ouvrir les paramètres de la batterie.';

  @override
  String get onboardingAndroidGrantsFailed =>
      'CopyPaste est autorisé dans Shizuku, mais l’accès de capture n’a pas pu être appliqué.';

  @override
  String get onboardingAndroidAllowInShizuku =>
      'Autorisez CopyPaste dans Shizuku pour appliquer l’accès de capture.';

  @override
  String get onboardingAndroidGrantAccessFirst =>
      'Accordez d’abord l’accès au presse-papiers en arrière-plan.';

  @override
  String get onboardingAndroidAllowNotificationsFirst =>
      'Autorisez les notifications avant de démarrer la capture en arrière-plan.';

  @override
  String get onboardingAndroidStartCaptureFailed =>
      'Impossible de démarrer la capture en arrière-plan.';

  @override
  String get onboardingAndroidSetupOpenFailed =>
      'Impossible d’ouvrir la configuration de la capture Android.';

  @override
  String get onboardingAndroidChoiceSaveFailed =>
      'Impossible d’enregistrer le choix de configuration Android.';

  @override
  String get modulesMarketplaceTab => 'Catalogue';

  @override
  String get modulesInstalledTab => 'Installés';

  @override
  String get modulesRefresh => 'Actualiser';

  @override
  String get modulesInstallFromFile => 'Installer depuis un fichier';

  @override
  String get modulesPackageFileType => 'Module CopyPaste';

  @override
  String get modulesSearchPlaceholder => 'Rechercher des modules';

  @override
  String get modulesOperationFailed => 'Échec de l’opération sur le module';

  @override
  String get modulesUnavailableTitle => 'Les modules ne sont pas disponibles';

  @override
  String get modulesNoneInstalled => 'Aucun module installé';

  @override
  String get modulesNoMatches => 'Aucun module correspondant';

  @override
  String get modulesChooseFromMarketplace =>
      'Choisissez un module dans le catalogue.';

  @override
  String get modulesTryDifferentSearch => 'Essayez une autre recherche.';

  @override
  String get modulesMarketplaceUnavailableTitle =>
      'Le catalogue n’est pas disponible';

  @override
  String get modulesNoneAvailable => 'Aucun module disponible';

  @override
  String get modulesNoneAvailableMessage =>
      'Les modules s’afficheront ici dès leur publication.';

  @override
  String modulesEnableModule(String module) {
    return 'Activer $module';
  }

  @override
  String get modulesInstall => 'Installer';

  @override
  String modulesUpdateTo(String version) {
    return 'Mettre à jour vers $version';
  }

  @override
  String get modulesRemoveModule => 'Supprimer le module';

  @override
  String get modulesModuleSettings => 'Paramètres du module';

  @override
  String modulesSettingsTitle(String module) {
    return 'Paramètres de $module';
  }

  @override
  String get modulesDownloadingModel => 'Téléchargement du modèle de langue…';

  @override
  String get modulesRun => 'Exécuter';

  @override
  String modulesRemoveTitle(String module) {
    return 'Supprimer $module ?';
  }

  @override
  String get modulesRemoveMessage =>
      'Le module et ses paramètres locaux seront supprimés.';

  @override
  String get modulesRemove => 'Supprimer';

  @override
  String get modulesRemoveFailed => 'Impossible de supprimer le module.';

  @override
  String get modulesCloseSettings => 'Fermer les paramètres du module';

  @override
  String get modulesRemoved => 'Module supprimé';

  @override
  String get modulesNoSettingsTitle => 'Aucun paramètre supplémentaire';

  @override
  String get modulesSetUpSmsAccess => 'Configurer l’accès aux SMS';

  @override
  String get modulesRestartApp => 'Redémarrer CopyPaste';

  @override
  String get modulesSmsAccessTitle => 'Accès aux SMS';

  @override
  String get modulesCloseSmsAccess => 'Fermer l’accès aux SMS';

  @override
  String get modulesSmsReady =>
      'L’accès est prêt. Activez Codes SMS pour commencer à copier les nouveaux codes.';

  @override
  String get modulesSmsAllowAccess =>
      'Autorisez l’accès pour copier les codes des nouveaux SMS.';

  @override
  String get modulesSmsNotification => 'Notification SMS';

  @override
  String get modulesSmsNotificationDescription =>
      'Requise pendant l’exécution de Codes SMS';

  @override
  String get modulesSmsConsent => 'Une touche par code';

  @override
  String get modulesSmsConsentDescription =>
      'Touchez Code SMS dans les Réglages rapides, puis Autoriser';

  @override
  String get modulesSmsConsentListening =>
      'Attente du prochain code pendant 5 minutes';

  @override
  String get modulesSmsConsentUnavailable =>
      'Nécessite les services Google Play. Utilisez CopyPaste SMS.';

  @override
  String get modulesSmsWaitForCode => 'Attendre un code';

  @override
  String get modulesSmsConsentFailed =>
      'Impossible de commencer à attendre un code.';

  @override
  String get modulesSmsAutomaticOptional =>
      'Facultatif : copier chaque code sans toucher';

  @override
  String get modulesSmsApp => 'CopyPaste SMS';

  @override
  String get modulesSmsAppDescription => 'App séparée, seule à lire les SMS';

  @override
  String get modulesSmsApplyAccess => 'Appliquer l’accès aux SMS';

  @override
  String get modulesSmsApplyAccessDescription => 'Nécessaire une seule fois.';

  @override
  String get modulesSmsSetupFailed => 'Échec de la configuration des SMS';

  @override
  String get modulesFileSelectionFailed => 'Échec de la sélection du fichier';

  @override
  String get modulesChooseFile => 'Choisir un fichier';

  @override
  String modulesModelReady(String model) {
    return 'Le modèle $model est prêt';
  }

  @override
  String modulesModelDownload(String model, String size) {
    return 'Modèle $model · téléchargement de $size Mio';
  }

  @override
  String get modulesPlatformsUnknown => 'Plateformes : inconnues';

  @override
  String modulesPlatforms(String platforms) {
    return 'Plateformes : $platforms';
  }

  @override
  String get modulesCatalogSignatureInvalid =>
      'La signature du catalogue de modules n’est pas valide.';

  @override
  String get modulesCatalogOutdated => 'Le catalogue de modules est obsolète.';

  @override
  String get modulesMarketplaceConnectFailed =>
      'Impossible de se connecter au catalogue de modules.';

  @override
  String get modulesMarketplaceTimeout =>
      'Le catalogue de modules n’a pas répondu.';

  @override
  String get modulesIncompatible =>
      'Ce module n’est pas compatible avec cet appareil.';

  @override
  String get modulesPackageSizeInvalid =>
      'La taille du paquet du module n’est pas valide.';

  @override
  String get modulesDownloadInterrupted =>
      'Le téléchargement du module a été interrompu.';

  @override
  String get modulesDownloadTimeout =>
      'Le téléchargement du module ne répond pas.';

  @override
  String get modulesPackageUrlUntrusted =>
      'L’URL du paquet du module n’est pas fiable.';

  @override
  String get modulesDownloadLeftGithub =>
      'Le téléchargement du module a quitté GitHub.';

  @override
  String get modulesDownloadTooManyRedirects =>
      'Le téléchargement du module a subi trop de redirections.';

  @override
  String get modulesDownloadTooLarge =>
      'Le téléchargement du module est trop volumineux.';

  @override
  String get modulesPackageIntegrityFailed =>
      'Le paquet du module n’a pas réussi la vérification d’intégrité.';

  @override
  String get modulesDownloadUnavailable =>
      'Le téléchargement de ce module est actuellement indisponible.';

  @override
  String get modulesMarketplaceUnavailableRetry =>
      'Le catalogue de modules n’est pas disponible. Réessayez.';

  @override
  String get modulesCatalogInvalid =>
      'Le catalogue de modules n’est pas valide.';

  @override
  String get modulesThisSystem => 'ce système';

  @override
  String modulesSystemRequirement(String system, String version) {
    return '$system $version ou version ultérieure';
  }

  @override
  String get modulesNotAvailableForDevice =>
      'Non disponible pour cet appareil.';

  @override
  String get modulesAppVersionUnverified =>
      'Impossible de vérifier la version installée de CopyPaste.';

  @override
  String modulesAppVersionUnsupported(String version) {
    return 'Ce module ne prend pas en charge CopyPaste $version.';
  }

  @override
  String modulesRequires(String requirement) {
    return 'Nécessite $requirement.';
  }

  @override
  String get modulesSmsSetupRequired =>
      'Configurez l’accès aux SMS avant d’activer ce module.';

  @override
  String get modulesSmsMonitoringStillEnabled =>
      'Impossible de démarrer la surveillance des SMS. Le module est toujours activé ; désactivez-le à nouveau pour réessayer.';

  @override
  String get modulesSmsMonitoringDisabled =>
      'Impossible de démarrer la surveillance des SMS. Le module a été désactivé.';

  @override
  String get modulesSmsMonitoringUnconfirmed =>
      'Impossible de démarrer la surveillance des SMS. L’état d’activation du module n’a pas pu être confirmé.';

  @override
  String get modulesSmsMonitoringFailed =>
      'Impossible de démarrer la surveillance des SMS.';

  @override
  String get modulesSmsAndroidOnly =>
      'L’accès aux SMS n’est disponible que sur Android.';

  @override
  String get modulesSmsMonitoringNeedsSetup =>
      'La surveillance des SMS doit être configurée.';

  @override
  String get modulesSmsMonitoringUnavailable =>
      'La surveillance des SMS n\'a pas pu être vérifiée.';

  @override
  String get modulesOperationIncomplete =>
      'Impossible de terminer l’opération sur le module.';

  @override
  String get modulesUnsupportedEvent =>
      'Le module utilise un événement non pris en charge.';

  @override
  String get modulesUnsupportedResult =>
      'Le module a renvoyé un résultat non pris en charge.';

  @override
  String get modulesUnsupportedField =>
      'Le module utilise un champ non pris en charge.';

  @override
  String get modulesResponseInvalid => 'La réponse du module n’est pas valide.';

  @override
  String get modulesFileSelectionUnavailable => 'Indisponible ici.';

  @override
  String modulesFileNotAccepted(String field) {
    return '$field n’est pas un fichier accepté.';
  }

  @override
  String get modulesSmsVerifyFailed =>
      'Impossible de vérifier l’accès aux SMS.';

  @override
  String get modulesSmsAllowNotifications =>
      'Autorisez les notifications pour que Codes SMS reste actif en arrière-plan.';

  @override
  String get modulesSmsNotGranted => 'L’accès aux SMS n’a pas été accordé.';

  @override
  String get modulesSmsConfigureFailed =>
      'Impossible de configurer l’accès aux SMS.';

  @override
  String get onboardingLinuxContinueBasic =>
      'Continuer avec la capture de base';

  @override
  String get onboardingLinuxCompanionOptional =>
      'Facultatif. Nécessaire pour Quick Paste et les exclusions d’apps sources.';

  @override
  String get onboardingLinuxKeyboardOptional =>
      'Facultatif. Nécessaire pour que Quick Paste puisse revenir à l’app précédente.';

  @override
  String get onboardingLinuxWaylandClipboardUnavailable =>
      'L’accès au presse-papiers n’est pas disponible dans cette session Wayland. Activez le compagnon signé GNOME ou KDE, puis vérifiez à nouveau.';

  @override
  String get sharedLinuxCaptureWaylandUnreachable =>
      'Affichage Wayland inaccessible. Redémarrez CopyPaste.';

  @override
  String get sharedLinuxCaptureXwaylandOnly =>
      'Seul XWayland est accessible. Lancez CopyPaste depuis le bureau.';

  @override
  String get sharedLinuxCaptureDataControlMissing =>
      'Ce compositeur bloque l’accès au presse-papiers. Utilisez une session X11.';

  @override
  String get sharedLinuxCaptureCompanionRequired =>
      'La capture nécessite le compagnon du bureau. Ouvrez la configuration, puis déconnectez-vous et reconnectez-vous si la capture ne démarre pas.';

  @override
  String get sharedLinuxCaptureCompanionOutdated =>
      'Le compagnon du bureau est obsolète. Ouvrez la configuration pour le mettre à jour, puis déconnectez-vous et reconnectez-vous.';

  @override
  String get sharedLinuxCaptureNoSeat =>
      'Le compositeur ne signale aucun poste d’entrée. Déconnectez-vous puis reconnectez-vous.';

  @override
  String get sharedLinuxCaptureSandboxed =>
      'Le bac à sable masque le presse-papiers. Installez le paquet deb ou l’AppImage.';

  @override
  String get sharedLinuxCaptureX11Unreachable =>
      'Impossible d’ouvrir l’affichage X11. Redémarrez CopyPaste.';

  @override
  String get sharedLinuxCaptureXfixesMissing =>
      'Le serveur X ne prend pas en charge XFixes 2. Mettez-le à jour ou utilisez Wayland.';

  @override
  String get sharedLinuxCaptureReconnecting =>
      'Connexion au presse-papiers perdue. Reconnexion…';

  @override
  String get sharedLinuxCaptureBasic =>
      'La capture de base est active. Les copies sont enregistrées sans leur app source.';

  @override
  String get sharedLinuxCaptureExclusionsUnsupported =>
      'La capture du presse-papiers est suspendue par les exclusions d’apps sources, car ce bureau n’indique pas les apps sources. Retirez les apps exclues pour la reprendre.';

  @override
  String get sharedLinuxCaptureGnomeUnsupported =>
      'CopyPaste ne prend pas encore en charge cette version de GNOME : la capture du presse-papiers et Quick Paste ne fonctionnent pas ici. Vérifiez s’il existe une mise à jour de CopyPaste.';

  @override
  String get sharedLinuxCaptureUnavailable =>
      'La capture du presse-papiers est indisponible. Vérifiez à nouveau.';

  @override
  String get historyMoreActions => 'Plus d’actions';

  @override
  String get historyTagsAction => 'Étiquettes…';

  @override
  String deviceAuthReasonUnlockSecrets(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'déverrouiller les éléments secrets',
      'other': 'Déverrouiller les éléments secrets',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonCopySecret(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'copier un élément secret',
      'other': 'Copier un élément secret',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonUnlockApp(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'déverrouiller CopyPaste',
      'other': 'Déverrouiller CopyPaste',
    });
    return '$_temp0';
  }

  @override
  String get appLockTitle => 'CopyPaste est verrouillé';

  @override
  String get appLockMessage => 'Déverrouillez pour voir votre historique.';

  @override
  String get appLockUnlock => 'Déverrouiller';

  @override
  String get commonOn => 'Activé';

  @override
  String get commonOff => 'Désactivé';

  @override
  String get settingsQuickPasteStartFailed =>
      'Impossible de démarrer Quick Paste, son raccourci ne fonctionne donc pas.';

  @override
  String settingsQuickPasteShortcutInUse(String shortcut) {
    return '$shortcut est utilisé par une autre application. Choisissez un autre raccourci.';
  }

  @override
  String get devicesEmptyTitle => 'Aucun autre appareil associé pour l’instant';

  @override
  String get devicesEmptyMessage =>
      'Associez un appareil du même réseau pour synchroniser l’historique.';

  @override
  String get pairingStateNotCompleted => 'Association non terminée';

  @override
  String get pairingStepInvite => 'Invitation';

  @override
  String get pairingStepScan => 'Scan';

  @override
  String get pairingStepCode => 'Code';

  @override
  String get pairingStepRequest => 'Demande';

  @override
  String get pairingStepConnect => 'Connexion';

  @override
  String get pairingStepConfirm => 'Confirmation';

  @override
  String get pairingStepPaired => 'Associé';

  @override
  String get pairingOtherDevice => 'Autre appareil';

  @override
  String get pairingDecisionNotConfirmed => 'Pas encore confirmé';

  @override
  String get pairingDecisionSending => 'Envoi de votre décision…';

  @override
  String get pairingDecisionConfirmed => 'Confirmé';

  @override
  String get pairingDecisionRejected => 'Refusé';

  @override
  String get pairingDecisionWaiting => 'En attente de confirmation';

  @override
  String get pairingDecisionUnknown => 'Réponse inconnue';

  @override
  String get pairingCodeNotAccepted =>
      'Code refusé. Il a peut-être expiré ; vérifiez l\'autre appareil.';

  @override
  String get pairingDecisionAfterLocalConfirm =>
      'Affiché après votre confirmation';

  @override
  String syncHeaderDeviceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils',
      many: '$count appareils',
      one: '$count appareil',
    );
    return '$_temp0';
  }

  @override
  String historyClipLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes',
      many: '$count lignes',
      one: '$count ligne',
    );
    return '$_temp0';
  }

  @override
  String get appNavigationLabel => 'Navigation principale';

  @override
  String sharedStepCounter(int step, int count) {
    return 'Étape $step sur $count';
  }

  @override
  String sharedStepSemantics(int step, int count, String name) {
    return 'Étape $step sur $count : $name';
  }

  @override
  String get modulesPhaseDownload => 'Téléchargement';

  @override
  String get modulesPhaseInstall => 'Installation';

  @override
  String modulesInstallingModule(String module) {
    return 'Installation de $module';
  }

  @override
  String modulesUpdatingModule(String module) {
    return 'Mise à jour de $module';
  }

  @override
  String get commonDismiss => 'Ignorer';

  @override
  String get settingsRetentionConfirmTitle =>
      'Supprimer l’historique plus ancien ?';

  @override
  String settingsRetentionConfirmMessage(String limit) {
    return 'Nouvelle limite : $limit. Les éléments non épinglés plus anciens sont supprimés définitivement.';
  }

  @override
  String get settingsStorageQuotaConfirmTitle =>
      'Réduire le quota de stockage ?';

  @override
  String settingsStorageQuotaConfirmMessage(String size) {
    return 'Nouveau quota : $size. Les plus anciens éléments non épinglés au-delà sont supprimés définitivement.';
  }

  @override
  String get settingsHistoryLimitConfirmTitle =>
      'Réduire la limite d’éléments ?';

  @override
  String settingsHistoryLimitConfirmMessage(String limit) {
    return 'Nouvelle limite : $limit. Les plus anciens éléments non épinglés au-delà sont supprimés définitivement.';
  }

  @override
  String get settingsLimitConfirmAction => 'Appliquer la limite';

  @override
  String get settingsHideEverywhereTitle => 'Masquer complètement CopyPaste ?';

  @override
  String get settingsHideEverywhereMessage =>
      'Si les deux sont désactivés, aucune icône n’est visible. Relancez CopyPaste pour l’ouvrir.';

  @override
  String settingsHideEverywhereShortcutMessage(String shortcut) {
    return 'Si les deux sont désactivés, aucune icône n’est visible. Pour l’ouvrir, appuyez sur $shortcut ou relancez CopyPaste.';
  }

  @override
  String get settingsHideEverywhereAction => 'Masquer';

  @override
  String get settingsExportDoneTitle => 'Historique texte exporté';

  @override
  String get settingsBackupDoneTitle => 'Sauvegarde créée';

  @override
  String get settingsRestoreDoneTitle => 'Historique restauré';

  @override
  String get historyImportDoneTitle => 'Historique importé';

  @override
  String get historyImportCancelledTitle => 'Importation arrêtée';

  @override
  String get historyImportCancelledMessage =>
      'Les éléments déjà ajoutés restent dans l\'historique.';

  @override
  String settingsExportedTextClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments texte',
      many: '$count éléments texte',
      one: '$count élément texte',
    );
    return '$_temp0';
  }

  @override
  String settingsExportUnreadableClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count illisibles',
      many: '$count illisibles',
      one: '$count illisible',
    );
    return '$_temp0';
  }

  @override
  String historyImportImportedClips(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString éléments importés',
      many: '$countString éléments importés',
      one: '$countString élément importé',
    );
    return '$_temp0';
  }

  @override
  String historyImportSkippedDuplicates(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString doublons ignorés',
      many: '$countString doublons ignorés',
      one: '$countString doublon ignoré',
    );
    return '$_temp0';
  }

  @override
  String historyImportSkippedClips(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ignorés',
      many: '$countString ignorés',
      one: '$countString ignoré',
    );
    return '$_temp0';
  }

  @override
  String settingsOutcomeDetail(String outcome, String detail) {
    return '$outcome · $detail';
  }

  @override
  String sharedSizeKibibytes(String size) {
    return '$size Kio';
  }

  @override
  String sharedSizeMebibytes(String size) {
    return '$size Mio';
  }

  @override
  String sharedSizeGibibytes(String size) {
    return '$size Gio';
  }

  @override
  String storageUsageOfQuota(String used, String quota) {
    return '$used utilisés sur $quota';
  }

  @override
  String storageUsageNoQuota(String used) {
    return '$used utilisés';
  }

  @override
  String get storageUsageOverQuota => 'Quota dépassé';

  @override
  String storageUsageOldestClip(String date) {
    return 'Élément le plus ancien : $date';
  }

  @override
  String storageUsageDetail(String usage, String detail) {
    return '$usage · $detail';
  }

  @override
  String settingsStorageQuotaConfirmRemovesMessage(String size, String used) {
    return 'Nouveau quota : $size. $used sont utilisés, donc les plus anciens éléments non épinglés sont supprimés définitivement.';
  }

  @override
  String historySectionClipCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments',
      many: '$count éléments',
      one: '$count élément',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenApp => 'Ouvrir CopyPaste';

  @override
  String get trayOpenQuickPaste => 'Ouvrir Quick Paste';

  @override
  String trayOpenQuickPasteWithShortcut(String shortcut) {
    return 'Ouvrir Quick Paste ($shortcut)';
  }

  @override
  String get trayRecent => 'Récents';

  @override
  String get trayRecentLoading => 'Chargement…';

  @override
  String get trayRecentFailed => 'Impossible de charger les éléments';

  @override
  String get trayRecentEmpty => 'Aucun élément pour l\'instant';

  @override
  String trayRecentHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments récents masqués',
      one: '1 élément récent masqué',
    );
    return '$_temp0';
  }

  @override
  String get trayRecentSecret => 'Secret';

  @override
  String get trayCopyLatestFromOtherDevice =>
      'Copier le dernier élément d\'un autre appareil';

  @override
  String get trayCaptureNow => 'Capturer maintenant';

  @override
  String trayPausedUntil(String time) {
    return 'En pause jusqu\'à $time';
  }

  @override
  String get trayPauseFor => 'Suspendre pendant…';

  @override
  String get trayPauseFor15Minutes => '15 minutes';

  @override
  String get trayPauseForOneHour => '1 heure';

  @override
  String get trayPauseUntilResumed => 'Jusqu\'à la reprise';

  @override
  String trayPasteQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paste Queue : $count éléments',
      one: 'Paste Queue : 1 élément',
    );
    return '$_temp0';
  }

  @override
  String trayPasteQueueCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Collecte : $count éléments',
      one: 'Collecte : 1 élément',
    );
    return '$_temp0';
  }

  @override
  String trayRecentlySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ignorés récemment ($count)',
      many: 'Ignorés récemment ($count)',
      one: 'Ignoré récemment ($count)',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenContentRules => 'Ouvrir les règles de contenu';

  @override
  String get trayRecentSettingsTitle =>
      'Barre des menus et zone de notification';

  @override
  String get trayRecentSettingsDescription =>
      'Ce que le menu de la barre des menus ou de la zone de notification affiche sous Récents.';

  @override
  String get trayRecentCountTitle => 'Éléments récents';

  @override
  String get trayRecentCountDescription =>
      'Nombre d’éléments les plus récents affichés dans le menu.';

  @override
  String get trayRecentPreviewTitle => 'Aperçu des éléments récents';

  @override
  String get trayRecentPreviewDescription =>
      'Quantité de texte des éléments affichée dans le menu.';

  @override
  String get trayRecentPreviewFull => 'Aperçu complet';

  @override
  String get trayRecentPreviewTitles => 'Type et source uniquement';

  @override
  String get trayRecentPreviewHidden => 'Masqué';

  @override
  String get trayRecentSettingsKeywords =>
      'zone de notification barre des menus récents aperçu confidentialité nombre';

  @override
  String get transformsPaletteTitle => 'Transformer le texte';

  @override
  String get transformsFilterPlaceholder => 'Filtrer les transformations';

  @override
  String get transformsNoMatches => 'Aucune transformation ne correspond';

  @override
  String get transformsGroupResults => 'Résultats';

  @override
  String get transformsGroupSuggested => 'Suggestions';

  @override
  String get transformsGroupRecent => 'Récentes';

  @override
  String get transformsGroupFavorites => 'Favoris';

  @override
  String get transformsGroupPipelines => 'Chaînes';

  @override
  String get transformsCategoryStructure => 'JSON, YAML, CSV et XML';

  @override
  String get transformsCategoryEncode => 'Encoder et décoder';

  @override
  String get transformsCategoryCase => 'Casse';

  @override
  String get transformsCategoryHash => 'Hachages';

  @override
  String get transformsCategoryLines => 'Lignes et espaces';

  @override
  String get transformsCategoryClean => 'Nettoyer';

  @override
  String get transformsCategoryUrl => 'Liens';

  @override
  String get transformsCategoryMarkup => 'Texte enrichi et Markdown';

  @override
  String get transformsCategoryDev => 'Développeur';

  @override
  String get transformsCategoryOther => 'Autres';

  @override
  String transformsStepLabel(int step, String name) {
    return '$step · $name';
  }

  @override
  String transformsThenLabel(String name) {
    return 'Puis : $name';
  }

  @override
  String get transformsStepEnabled => 'Exécuter cette étape';

  @override
  String get transformsMoveEarlier => 'Monter';

  @override
  String get transformsMoveLater => 'Descendre';

  @override
  String get transformsRemoveStep => 'Supprimer l\'étape';

  @override
  String get transformsSavePipeline => 'Enregistrer comme chaîne';

  @override
  String get transformsSavePipelineTitle => 'Enregistrer la chaîne';

  @override
  String get transformsSavePipelineFailed =>
      'Impossible d\'enregistrer la chaîne.';

  @override
  String get transformsPipelineNameLabel => 'Nom';

  @override
  String get transformsPipelineDescriptionLabel => 'Description (facultatif)';

  @override
  String get transformsPipelineStepsLabel => 'Étapes';

  @override
  String get transformsPipelineNoSteps => 'Ajoutez au moins une étape.';

  @override
  String get transformsPipelineNameRequired => 'Saisissez un nom.';

  @override
  String get transformsPipelineNameTooLong => '80 caractères au maximum.';

  @override
  String get transformsPipelineNameTaken =>
      'Une autre chaîne porte déjà ce nom.';

  @override
  String get transformsPipelineSavedTitle => 'Chaîne enregistrée';

  @override
  String transformsPipelineSavedMessage(String name) {
    return '$name est maintenant dans Chaînes.';
  }

  @override
  String transformsPipelineSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étapes',
      many: '$count étapes',
      one: '$count étape',
    );
    return '$_temp0';
  }

  @override
  String transformsPipelineCopyName(String name, int index) {
    return '$name ($index)';
  }

  @override
  String get transformsRemovedPipeline => 'Chaîne supprimée';

  @override
  String get transformsNeedsNewerVersion =>
      'Nécessite une version plus récente de CopyPaste';

  @override
  String get transformsLoadFailed =>
      'Impossible de charger les transformations.';

  @override
  String get transformsNotTextTitle =>
      'Les transformations s\'appliquent au texte';

  @override
  String get transformsNotTextMessage =>
      'Cet élément est une image, un fichier ou une couleur. Choisissez un élément texte ou copiez du texte.';

  @override
  String get transformsPlainTextHint =>
      'Le résultat est du texte brut, sans mise en forme.';

  @override
  String get transformsNothingTitle => 'Rien à transformer';

  @override
  String get transformsNothingMessage =>
      'Copiez du texte ou choisissez un élément de l\'historique.';

  @override
  String get transformsPickTransform => 'Choisissez une transformation';

  @override
  String get transformsPickTransformHint =>
      'Tab l\'ajoute comme étape. Entrée applique le résultat.';

  @override
  String get transformsPreviewing => 'Mise à jour de l\'aperçu…';

  @override
  String transformsCounts(int lines, int words, int chars) {
    return 'Lignes : $lines · Mots : $words · Caractères : $chars';
  }

  @override
  String get transformsNoChanges => 'Aucun changement';

  @override
  String transformsTruncated(String size) {
    return 'Affichage des 64 premiers Kio sur $size';
  }

  @override
  String get transformsRandom => 'Aléatoire';

  @override
  String get transformsNotRun => 'Non exécutée';

  @override
  String get transformsSensitiveHidden => 'Le résultat est sensible et masqué.';

  @override
  String get transformsReveal => 'Afficher';

  @override
  String get transformsPaneOutput => 'Sortie';

  @override
  String get transformsPaneInput => 'Entrée';

  @override
  String get transformsPaneChanges => 'Modifications';

  @override
  String get transformsCannotTransform => 'Impossible de transformer ce texte';

  @override
  String transformsStepFailed(int step, String name, String message) {
    return 'Étape $step · $name : $message';
  }

  @override
  String get transformsUseHexOutput => 'Afficher en hexadécimal';

  @override
  String get transformsActionPaste => 'Coller';

  @override
  String get transformsActionSave => 'Enregistrer comme nouvel élément';

  @override
  String get transformsCopiedMessage =>
      'Le résultat est aussi dans l’historique.';

  @override
  String get transformsSavedTitle => 'Enregistré';

  @override
  String get transformsSavedMessage =>
      'Le résultat est un nouvel élément de l’historique.';

  @override
  String get transformsPasteFailedTitle => 'Collage impossible';

  @override
  String get transformsPasteFailedMessage =>
      'Le résultat est dans le presse-papiers. Collez-le manuellement.';

  @override
  String transformsErrorAt(String message, int line, int column) {
    return '$message à la ligne $line, colonne $column';
  }

  @override
  String get transformsErrorBinary =>
      'Les données décodées sont binaires, pas du texte';

  @override
  String get transformsErrorTooLarge => 'Trop volumineux pour être transformé';

  @override
  String get transformsErrorInvalidParam =>
      'Un réglage de cette étape n\'est pas valide';

  @override
  String get transformsErrorCancelled => 'Annulé';

  @override
  String get transformsErrorTooExpensive => 'Motif trop coûteux';

  @override
  String get transformsErrorPattern => 'Le motif n\'est pas valide';

  @override
  String get transformsErrorTimestampUnit =>
      'Indiquez si le nombre est en secondes ou en millisecondes';

  @override
  String get transformsErrorTimeLimit => 'Délai dépassé';

  @override
  String get transformsErrorExternalEntity =>
      'Les entités externes ne sont pas autorisées';

  @override
  String get transformsErrorJwtEncrypted =>
      'Les jetons chiffrés ne peuvent pas être décodés';

  @override
  String get transformsErrorJson => 'JSON non valide';

  @override
  String get transformsErrorYaml => 'YAML non valide';

  @override
  String get transformsErrorXml => 'XML non valide';

  @override
  String get transformsErrorCsv => 'CSV non valide';

  @override
  String get transformsErrorBase64 => 'Base64 non valide';

  @override
  String get transformsErrorHex => 'Hexadécimal non valide';

  @override
  String get transformsErrorEscape => 'Séquence d\'échappement non valide';

  @override
  String get transformsErrorUrl => 'Encodage pourcent incorrect';

  @override
  String get transformsErrorJwt => 'JWT non valide';

  @override
  String get transformsErrorDate => 'Date ou horodatage non reconnu';

  @override
  String get transformsErrorGeneric =>
      'Cette étape ne peut pas transformer son entrée';

  @override
  String get transformsWarningSignedLink => 'Lien signé laissé inchangé';

  @override
  String get transformsWarningExpired => 'Expiré';

  @override
  String get transformsWarningNotYetValid => 'Pas encore valide';

  @override
  String get transformsWarningSignatureNotVerified => 'Signature non vérifiée';

  @override
  String get transformsWarningDuplicateKeys => 'Clés en double';

  @override
  String get transformsWarningLenientJson => 'JSON non standard accepté';

  @override
  String get transformsWarningDoubleEncoded => 'Le JSON était encodé deux fois';

  @override
  String get transformsWarningEscapes =>
      'Séquences d\'échappement inconnues conservées telles quelles';

  @override
  String get transformsWarningLocalZone => 'Fuseau horaire local supposé';

  @override
  String get transformsWarningNoMatches => 'Aucune correspondance';

  @override
  String get transformsWarningGeneric => 'Vérifiez le résultat';

  @override
  String get transformsRestoreTitle =>
      'Restaurer le presse-papiers après le collage';

  @override
  String get transformsRestoreDescription =>
      'Rétablir le presse-papiers précédent après le collage.';

  @override
  String get transformsDefaultTitle => 'Transformation par défaut au collage';

  @override
  String get transformsDefaultDescription =>
      'Appliquée au texte collé depuis Quick Paste.';

  @override
  String get transformsNoDefault => 'Aucune';

  @override
  String get transformsAppDefaultsTitle => 'Valeurs par défaut par app';

  @override
  String get transformsAppDefaultsDescription =>
      'Utiliser une autre valeur par défaut dans certaines apps.';

  @override
  String transformsOtherPlatform(String platform) {
    return 'uniquement sur $platform';
  }

  @override
  String get transformsAddApp => 'Ajouter une app';

  @override
  String get transformsRemove => 'Supprimer';

  @override
  String get transformsFavoritesTitle => 'Favoris';

  @override
  String get transformsFavoritesDescription =>
      'Affichés parmi les premiers quand vous transformez du texte.';

  @override
  String transformsFavoriteShortcut(String shortcut) {
    return '$shortcut dans « Transformer le texte »';
  }

  @override
  String get transformsAddFavorite => 'Ajouter un favori';

  @override
  String get transformsPipelinesTitle => 'Chaînes';

  @override
  String get transformsPipelinesDescription =>
      'Enchaînements de transformations enregistrés.';

  @override
  String get transformsNewPipeline => 'Nouvelle chaîne';

  @override
  String get transformsEditPipeline => 'Modifier la chaîne';

  @override
  String get transformsDuplicatePipeline => 'Dupliquer';

  @override
  String get transformsDeletePipeline => 'Supprimer';

  @override
  String transformsDeletePipelineTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get transformsDeletePipelineMessage =>
      'Les favoris et valeurs par défaut qui l’utilisent sont effacés.';

  @override
  String get transformsDeletePipelineFailed =>
      'Impossible de supprimer la chaîne.';

  @override
  String get transformsAddStep => 'Ajouter une étape';

  @override
  String get transformsHiddenTitle => 'Transformations masquées';

  @override
  String get transformsHiddenDescription => 'Ni affichées ni suggérées.';

  @override
  String get transformsHideTransform => 'Masquer une transformation';

  @override
  String get transformsShow => 'Afficher';

  @override
  String get transformsSuggestionsTitle => 'Suggestions';

  @override
  String get transformsSuggestionsDescription =>
      'Suggérer des transformations adaptées au texte.';

  @override
  String get transformsDetectorJson => 'JSON';

  @override
  String get transformsDetectorJwt => 'Jetons JSON Web';

  @override
  String get transformsDetectorBase64 => 'Base64';

  @override
  String get transformsDetectorTrackingUrl => 'Liens avec paramètres de suivi';

  @override
  String get transformsDetectorTimestamp => 'Horodatages';

  @override
  String get transformsDetectorHtml => 'HTML';

  @override
  String get transformsDetectorMarkdown => 'Markdown';

  @override
  String get transformsTrackingTitle => 'Paramètres de suivi';

  @override
  String get transformsTrackingDescription =>
      'Paramètres de lien à retirer aussi ou à toujours garder.';

  @override
  String get transformsTrackingRemoveLabel => 'Supprimer aussi';

  @override
  String get transformsTrackingAllowLabel => 'Toujours conserver';

  @override
  String get transformsTrackingPlaceholder => 'nom ou nom@domaine, puis Entrée';

  @override
  String get quickAccessUnavailableTitle =>
      'État de l\'accès rapide indisponible';

  @override
  String get quickAccessActionFailedTitle => 'Action impossible';

  @override
  String get quickAccessActionFailedMessage =>
      'Android n\'a pas ouvert l\'écran demandé ou n\'a pas enregistré la modification. Réessayez.';

  @override
  String get quickAccessKeyboardTitle => 'Clavier d\'éléments';

  @override
  String get quickAccessKeyboardDescription =>
      'Activez Éléments CopyPaste dans les paramètres du clavier.';

  @override
  String get quickAccessKeyboardOn => 'Activé';

  @override
  String get quickAccessKeyboardOff => 'Désactivé';

  @override
  String get quickAccessOpenKeyboardSettings =>
      'Ouvrir les paramètres du clavier';

  @override
  String get quickAccessKeyboardSearchDescription =>
      'Activer le clavier Éléments CopyPaste.';

  @override
  String get quickAccessKeyboardKeywords =>
      'clavier mode de saisie ime panneau activer';

  @override
  String get quickAccessSwitchKeyboardTitle => 'Passer au clavier d\'éléments';

  @override
  String get quickAccessSwitchKeyboardAction => 'Choisir le clavier';

  @override
  String get quickAccessKeyboardCurrent => 'Clavier actuel';

  @override
  String get quickAccessCaptureTierTitle => 'Mode de capture';

  @override
  String get quickAccessCaptureTierSearchDescription =>
      'Voir comment les éléments des autres applis sont enregistrés.';

  @override
  String get quickAccessCaptureTierKeywords =>
      'capture niveau complet panneau manuel shizuku collecter';

  @override
  String get quickAccessTierFull =>
      'Complet : chaque élément est enregistré en arrière-plan';

  @override
  String get quickAccessTierAccessibility =>
      'Accessibilité : enregistre les copies repérées avec leur app';

  @override
  String get quickAccessTierPanelCollecting =>
      'Clavier d’éléments : enregistre chaque élément tant qu’il est sélectionné';

  @override
  String get quickAccessTierPanelCatchUp =>
      'Clavier d’éléments : enregistre le presse-papiers à l’ouverture';

  @override
  String get quickAccessTierManual =>
      'Manuel : enregistrez depuis l\'appli, une vignette, le widget ou Partager';

  @override
  String get quickAccessTierPaused => 'Capture en pause';

  @override
  String get quickAccessAutoReturnTitle =>
      'Revenir au clavier précédent après l\'insertion';

  @override
  String get quickAccessAutoReturnDescription =>
      'Revenir après l’insertion d’un élément.';

  @override
  String get quickAccessAutoReturnKeywords =>
      'revenir clavier précédent automatique insérer';

  @override
  String get quickAccessFocusSearchTitle =>
      'Activer la recherche à l’ouverture du clavier d’éléments';

  @override
  String get quickAccessTilesTitle => 'Vignettes des Réglages rapides';

  @override
  String get quickAccessTilesSearchDescription =>
      'Ajouter les vignettes Enregistrer le presse-papiers et Capture du presse-papiers.';

  @override
  String get quickAccessTilesKeywords =>
      'réglages rapides vignette volet enregistrer pause';

  @override
  String get quickAccessTileInstructions =>
      'Balayez deux fois vers le bas, appuyez sur Modifier et ajoutez une vignette CopyPaste.';

  @override
  String get quickAccessSaveTileTitle =>
      'Vignette Enregistrer le presse-papiers';

  @override
  String get quickAccessSaveTileDescription =>
      'Enregistre le contenu du presse-papiers depuis les Réglages rapides.';

  @override
  String get quickAccessCaptureTileTitle =>
      'Vignette Capture du presse-papiers';

  @override
  String get quickAccessCaptureTileDescription =>
      'Met en pause et reprend la capture depuis les Réglages rapides.';

  @override
  String get quickAccessAddTile => 'Ajouter la vignette';

  @override
  String get quickAccessTileAdded => 'Ajoutée aux Réglages rapides';

  @override
  String get quickAccessWidgetTitle => 'Widget Éléments récents';

  @override
  String get quickAccessWidgetDescription =>
      'Éléments récents sur l’écran d’accueil, copiés d’un toucher.';

  @override
  String get quickAccessWidgetInstructions =>
      'Maintenez l’écran d’accueil, touchez Widgets et ajoutez Éléments récents.';

  @override
  String quickAccessWidgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count widgets ajoutés',
      one: '1 widget ajouté',
      zero: 'Non ajouté',
    );
    return '$_temp0';
  }

  @override
  String get quickAccessAddWidget => 'Ajouter le widget';

  @override
  String get quickAccessWidgetKeywords =>
      'écran d\'accueil widget lanceur récents';

  @override
  String get quickAccessShareTargetTitle => 'Paste Queue dans le menu Partager';

  @override
  String get quickAccessShareTargetDescription =>
      'Affiche « Ajouter à la file de collage » quand vous partagez du texte ou des images.';

  @override
  String get quickAccessShareTargetKeywords =>
      'partager menu envoyer file collage paste queue ajouter';

  @override
  String get snippetsClipTooLarge =>
      'Plus de 256 Ko : cet élément s\'ouvre en lecture seule.';

  @override
  String get snippetsConcealedConfirmAction => 'Continuer';

  @override
  String get snippetsConcealedConfirmMessage =>
      'Cet appareil ne peut pas vous vérifier. Continuez uniquement sur votre appareil.';

  @override
  String get snippetsConcealedConfirmTitle => 'Confirmez que c\'est vous';

  @override
  String get snippetsDiscard => 'Ignorer';

  @override
  String get snippetsEditClip => 'Modifier l\'élément';

  @override
  String get snippetsFormattingNotice =>
      'La mise en forme sera supprimée à l\'enregistrement.';

  @override
  String get snippetsNewText => 'Nouveau texte';

  @override
  String get snippetsReplaceOriginal => 'Remplacer l\'original';

  @override
  String get snippetsReplaceOriginalHint =>
      'Supprime l’élément d’origine après l’enregistrement.';

  @override
  String get snippetsSaveFailed => 'Échec de l\'enregistrement';

  @override
  String get snippetsUnsavedMessage =>
      'Enregistrer les modifications avant de fermer ?';

  @override
  String get snippetsUnsavedTitle => 'Modifications non enregistrées';

  @override
  String get quickPasteTabQueue => 'File';

  @override
  String get quickPasteMaskedMode => 'Champ de mot de passe : aperçus masqués';

  @override
  String quickPasteMaskedItem(String kind) {
    return 'Masqué : $kind';
  }

  @override
  String get quickPasteUnlockSecrets => 'Déverrouiller les éléments secrets';

  @override
  String quickPasteSelectedClip(
    int position,
    int count,
    String kind,
    String preview,
  ) {
    return '$position sur $count, $kind, $preview';
  }

  @override
  String quickPasteSelectedClipFromApp(
    int position,
    int count,
    String kind,
    String app,
    String preview,
  ) {
    return '$position sur $count, $kind de $app, $preview';
  }

  @override
  String quickPasteResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count résultats',
      one: '1 résultat',
      zero: 'Aucun résultat',
    );
    return '$_temp0';
  }

  @override
  String quickPasteResultCountMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Plus de $count résultats',
      one: 'Plus de 1 résultat',
    );
    return '$_temp0';
  }

  @override
  String get quickPasteAutoPasteNeedsAccessibility =>
      'Accessibilité désactivée : Entrée copie seulement';

  @override
  String get quickPasteAutoPasteNeedsKeyboard =>
      'Contrôle du clavier désactivé : Entrée copie seulement';

  @override
  String get quickPasteEnableAutoPaste => 'Activer le collage automatique';

  @override
  String quickPastePastingWith(String name) {
    return 'Collage avec : $name';
  }

  @override
  String quickPastePasteOriginalHint(String shortcut) {
    return '$shortcut colle l\'original';
  }

  @override
  String get quickPasteDefaultSkipped => 'Transformation par défaut ignorée';

  @override
  String get quickPasteDefaultSkippedMessage =>
      'L\'original a été utilisé à la place.';

  @override
  String get rulesLoadFailed => 'Impossible de charger les règles de contenu.';

  @override
  String get rulesNewRule => 'Nouvelle règle';

  @override
  String get rulesEditRule => 'Modifier la règle';

  @override
  String get rulesUntitled => 'Règle sans nom';

  @override
  String get rulesBuiltinCredentials => 'Identifiants détectés';

  @override
  String get rulesBuiltinPaymentCards => 'Numéros de carte bancaire';

  @override
  String get rulesBuiltinCredentialsExpiry =>
      'Supprimer les identifiants détectés';

  @override
  String get rulesPrivacyDefaultsTitle =>
      'Paramètres de confidentialité par défaut';

  @override
  String get rulesPrivacyDefaultsDescription =>
      'Les réglages de confidentialité s’appliquent avant toute règle.';

  @override
  String get rulesPrivacyDefaultsKeywords =>
      'confidentialité masqué temporaire apps exclues intégrées identifiants mots de passe cartes';

  @override
  String get rulesOpenPrivacy => 'Ouvrir Confidentialité';

  @override
  String get rulesMyRulesTitle => 'Mes règles';

  @override
  String get rulesMyRulesDescription =>
      'S’exécutent dans l’ordre sur les nouveaux éléments.';

  @override
  String get rulesMyRulesKeywords =>
      'règles automatisation étiquette ignorer secret expirer supprimer motif regex';

  @override
  String get rulesEmptyTitle => 'Aucune règle pour l’instant';

  @override
  String get rulesDeletedTitle => 'Supprimées récemment';

  @override
  String get rulesDeletedDescription => 'Restaurables pendant 30 jours.';

  @override
  String rulesDeletedAt(String time) {
    return 'Supprimée : $time';
  }

  @override
  String get rulesRestore => 'Restaurer';

  @override
  String get rulesDeletedToast => 'Règle supprimée';

  @override
  String get rulesDeletedToastMessage =>
      'Vous pouvez la restaurer pendant 30 jours.';

  @override
  String get rulesUndo => 'Annuler';

  @override
  String rulesConflictMessage(String rule, String device) {
    return 'Une modification simultanée de « $rule » depuis $device a été remplacée par une plus récente.';
  }

  @override
  String get rulesAnotherDevice => 'un autre appareil';

  @override
  String get rulesRestoreConflict => 'Utiliser cette version';

  @override
  String get rulesSkipLogTitle => 'Ignorés récemment';

  @override
  String get rulesSkipLogDescription =>
      'Éléments que vos règles n’ont pas enregistrés sur cet appareil.';

  @override
  String get rulesSkipLogKeywords => 'ignorés non enregistrés journal';

  @override
  String get rulesSkipLogShow => 'Afficher';

  @override
  String get rulesSkipLogEmpty => 'Aucun élément n’a été ignoré.';

  @override
  String get rulesUnknownApp => 'App inconnue';

  @override
  String get rulesMatchesEverything => 'Tout élément';

  @override
  String rulesSummary(String conditions, String actions) {
    return '$conditions → $actions';
  }

  @override
  String rulesSummaryStop(String summary) {
    return '$summary, puis arrêter';
  }

  @override
  String rulesConditionJoin(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': ' ou ',
      'other': ' et ',
    });
    return '$_temp0';
  }

  @override
  String rulesConditionSummary(
    String attribute,
    String operator,
    String value,
  ) {
    return '$attribute $operator $value';
  }

  @override
  String rulesActionSummary(String action, String value) {
    return '$action : $value';
  }

  @override
  String rulesRunsOn(String devices) {
    return 'S’exécute sur $devices';
  }

  @override
  String rulesNewFromDevice(String device) {
    return 'Nouvelle de $device';
  }

  @override
  String get rulesNeedsUpdateBadge => 'Mise à jour requise';

  @override
  String get rulesUpdateRequired =>
      'Mettez à jour CopyPaste pour exécuter cette règle.';

  @override
  String get rulesErrorBadge => 'Erreur';

  @override
  String rulesErrorHint(String problem) {
    return '$problem D’ici la correction, les correspondances sont enregistrées comme secrètes.';
  }

  @override
  String get rulesReorder => 'Faire glisser pour réorganiser';

  @override
  String get rulesMoreActions => 'Plus d’actions';

  @override
  String get rulesEdit => 'Modifier';

  @override
  String rulesMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'Monter',
      'down': 'Descendre',
      'top': 'Placer en haut',
      'other': 'Placer en bas',
    });
    return '$_temp0';
  }

  @override
  String get rulesApplyToItems => 'Appliquer aux éléments existants…';

  @override
  String get rulesResetBuiltin => 'Rétablir les valeurs par défaut';

  @override
  String get rulesNameLabel => 'Nom';

  @override
  String get rulesNamePlaceholder => 'Par exemple, Liens de travail';

  @override
  String get rulesWhenTitle => 'Quand';

  @override
  String rulesMatchMode(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': 'Une condition est remplie',
      'other': 'Toutes les conditions sont remplies',
    });
    return '$_temp0';
  }

  @override
  String get rulesNoConditions =>
      'Aucune condition : cette règle s’applique à tous les éléments.';

  @override
  String get rulesAddCondition => 'Ajouter une condition';

  @override
  String get rulesRemoveCondition => 'Supprimer la condition';

  @override
  String rulesConditionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'content_text': 'Texte',
      'content_type': 'Type de contenu',
      'detected_kind': 'Type détecté',
      'source_app': 'App source',
      'size': 'Taille',
      'privacy_marker': 'Marqueur de confidentialité',
      'capture_origin': 'Origine',
      'other': 'Condition inconnue',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'contient',
      'equals': 'est',
      'starts_with': 'commence par',
      'ends_with': 'se termine par',
      'matches_regex': 'correspond au motif',
      'other': 'correspond',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'ne contient pas',
      'equals': 'n’est pas',
      'starts_with': 'ne commence pas par',
      'ends_with': 'ne se termine pas par',
      'matches_regex': 'ne correspond pas au motif',
      'other': 'ne correspond pas',
    });
    return '$_temp0';
  }

  @override
  String rulesListOperator(String negate) {
    String _temp0 = intl.Intl.selectLogic(negate, {
      'true': 'n’est pas',
      'other': 'est',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'est inférieure à',
      'other': 'est supérieure à',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'n’est pas inférieure à',
      'other': 'n’est pas supérieure à',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'lines': 'lignes',
      'bytes': 'octets',
      'other': 'caractères',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeValue(int count, String unit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes',
      many: '$count lignes',
      one: '$count ligne',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count octets',
      many: '$count octets',
      one: '$count octet',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caractères',
      many: '$count caractères',
      one: '$count caractère',
    );
    String _temp3 = intl.Intl.selectLogic(unit, {
      'lines': '$_temp0',
      'bytes': '$_temp1',
      'other': '$_temp2',
    });
    return '$_temp3';
  }

  @override
  String rulesContentKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'plain_text': 'Texte brut',
      'rich_text': 'Texte enrichi',
      'image': 'Image',
      'files': 'Fichiers',
      'color': 'Couleur',
      'link': 'Lien',
      'other': 'Autre',
    });
    return '$_temp0';
  }

  @override
  String rulesDetectedKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'credential': 'Mot de passe ou secret',
      'url': 'Adresse web',
      'email': 'Adresse e-mail',
      'phone': 'Numéro de téléphone',
      'code': 'Code',
      'color': 'Valeur de couleur',
      'json': 'JSON',
      'file_path': 'Chemin de fichier',
      'number': 'Nombre',
      'one_time_code': 'Code à usage unique',
      'payment_card': 'Numéro de carte bancaire',
      'other': 'Autre',
    });
    return '$_temp0';
  }

  @override
  String rulesPrivacyMarker(String marker) {
    String _temp0 = intl.Intl.selectLogic(marker, {
      'concealed': 'Masqué',
      'transient': 'Temporaire',
      'auto_generated': 'Généré automatiquement',
      'excluded_from_history': 'Exclu de l’historique',
      'other': 'Autre',
    });
    return '$_temp0';
  }

  @override
  String rulesCaptureOrigin(String origin) {
    String _temp0 = intl.Intl.selectLogic(origin, {
      'local_copy': 'Copié sur cet appareil',
      'received': 'Reçu d’un autre appareil',
      'created_in_app': 'Créé dans CopyPaste',
      'other': 'Autre',
    });
    return '$_temp0';
  }

  @override
  String get rulesValuePlaceholder => 'Texte à rechercher';

  @override
  String get rulesPatternPlaceholder => 'Motif, par exemple ^ticket-[0-9]+';

  @override
  String get rulesPatternHint =>
      'Les assertions avant et arrière ainsi que les références arrière ne sont pas prises en charge.';

  @override
  String get rulesCaseSensitive => 'Respecter la casse';

  @override
  String get rulesUnknownConditionNotice =>
      'Cette condition provient d’une version plus récente de CopyPaste.';

  @override
  String get rulesSourceAppNotice =>
      'Sur Android, seules les captures du clavier ou de l’accessibilité correspondent.';

  @override
  String get rulesPrivacyMarkerNotice =>
      'Tous les systèmes ne signalent pas tous les marqueurs.';

  @override
  String get rulesThenTitle => 'Alors';

  @override
  String get rulesNoActions => 'Ajoutez au moins une action.';

  @override
  String get rulesAddAction => 'Ajouter une action';

  @override
  String get rulesRemoveAction => 'Supprimer l’action';

  @override
  String rulesActionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'dont_save': 'Ne pas enregistrer',
      'mark_secret': 'Marquer comme secret',
      'hide_from_integrations': 'Masquer aux intégrations',
      'delete_after': 'Supprimer après',
      'add_tags': 'Ajouter des étiquettes',
      'transform': 'Transformer',
      'other': 'Action inconnue',
    });
    return '$_temp0';
  }

  @override
  String rulesActionBlock(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'dont_save_alone':
          '« Ne pas enregistrer » ne peut pas être combiné à d’autres actions.',
      'present': 'Cette règle comporte déjà cette action.',
      'other': 'Une règle peut comporter jusqu’à 8 actions.',
    });
    return '$_temp0';
  }

  @override
  String get rulesUnknownActionNotice =>
      'Cette action provient d’une version plus récente de CopyPaste.';

  @override
  String get rulesDontSaveWarning =>
      'Les éléments correspondants ne sont jamais enregistrés, indexés ni synchronisés.';

  @override
  String rulesMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String rulesHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count heures',
      one: '1 heure',
    );
    return '$_temp0';
  }

  @override
  String rulesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String get rulesClearClipboardAtExpiry =>
      'Vider aussi le presse-papiers s’il contient encore cet élément.';

  @override
  String get rulesNoTags =>
      'Créez des étiquettes dans l’Historique pour les utiliser ici.';

  @override
  String get rulesNoTransforms => 'Aucune transformation disponible.';

  @override
  String get rulesReplaceClipboard =>
      'Remplacer aussi le presse-papiers par le résultat';

  @override
  String get rulesOptionsTitle => 'Options';

  @override
  String get rulesEnabledSwitch => 'Activée';

  @override
  String get rulesStopProcessing =>
      'Ne pas traiter les règles suivantes si celle-ci correspond';

  @override
  String get rulesRunsOnLabel => 'S’exécute sur';

  @override
  String get rulesAllDevices => 'Tous les appareils';

  @override
  String get rulesChosenDevices => 'Appareils choisis';

  @override
  String get rulesTestTitle => 'Tester';

  @override
  String get rulesSamplePlaceholder =>
      'Collez ou saisissez un exemple de texte';

  @override
  String get rulesTestFullSet => 'Tester avec toutes les règles';

  @override
  String get rulesRunTest => 'Lancer le test';

  @override
  String get rulesTestFailed => 'Le test n’a pas pu s’exécuter.';

  @override
  String get rulesPreviewHistory => 'Aperçu sur l’historique';

  @override
  String get rulesSaveFailed => 'Impossible d’enregistrer la règle.';

  @override
  String get rulesReadOnlyNotice =>
      'Créée par une version plus récente de CopyPaste. Mettez à jour pour la modifier ou l’exécuter.';

  @override
  String rulesProblem(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'invalid_definition': 'Impossible de lire la règle.',
      'unsupported_schema':
          'Cette règle nécessite une version plus récente de CopyPaste.',
      'unknown_condition_type':
          'Cette condition nécessite une version plus récente de CopyPaste.',
      'unknown_action_type':
          'Cette action nécessite une version plus récente de CopyPaste.',
      'too_many_conditions': 'Une règle peut comporter jusqu’à 20 conditions.',
      'too_many_actions': 'Une règle peut comporter jusqu’à 8 actions.',
      'too_many_rules': 'Seules les 200 premières règles s’exécutent.',
      'no_actions': 'Ajoutez au moins une action.',
      'conflicting_actions':
          '« Ne pas enregistrer » ne peut pas être combiné à d’autres actions.',
      'duplicate_action': 'Chaque action ne peut être utilisée qu’une fois.',
      'empty_value': 'Saisissez une valeur.',
      'empty_list': 'Choisissez au moins une valeur.',
      'too_many_values': 'Choisissez jusqu’à 64 valeurs.',
      'invalid_value': 'Cette valeur n’est pas valide.',
      'pattern_too_long':
          'Les motifs peuvent comporter jusqu’à 2 000 caractères.',
      'unsupported_look_around':
          'Les assertions avant et arrière ne sont pas prises en charge. Utilisez plutôt deux conditions avec « Toutes les conditions sont remplies ».',
      'unsupported_backreference':
          'Les références arrière ne sont pas prises en charge.',
      'pattern_too_large':
          'Ce motif est trop complexe. Simplifiez ses répétitions.',
      'invalid_pattern': 'Ce motif n’est pas valide.',
      'invalid_duration': 'Choisissez une durée de 1 minute à 90 jours.',
      'invalid_tags': 'Choisissez au moins une étiquette.',
      'invalid_transform': 'Choisissez une transformation.',
      'other': 'Cette règle présente un problème.',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceLine(String label, String result) {
    return '$label : $result';
  }

  @override
  String rulesTraceResult(String result) {
    String _temp0 = intl.Intl.selectLogic(result, {
      'matched': 'correspond',
      'not_matched': 'ne correspond pas',
      'unknown': 'inconnu',
      'skipped': 'non exécutée',
      'other': 'erreur',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceCondition(int number) {
    return 'Condition $number';
  }

  @override
  String get rulesTraceNoRules => 'Aucune règle n’a été évaluée.';

  @override
  String get rulesTraceStopped =>
      'Les règles suivantes n’ont pas été exécutées.';

  @override
  String get rulesTraceUnknownReason =>
      'Inconnu pour cet élément, donc pas de correspondance.';

  @override
  String get rulesTraceRuleError =>
      'Cette règle n’a pas pu s’exécuter, les correspondances sont donc enregistrées comme secrètes.';

  @override
  String get rulesTraceOutcomeTitle => 'Résultat';

  @override
  String get rulesTraceNoEffect => 'Aucune règle ne modifie cet élément.';

  @override
  String get rulesTraceSkipped => 'Non enregistré';

  @override
  String get rulesTraceSecret => 'Enregistré comme secret';

  @override
  String get rulesTraceHidden => 'Masqué aux intégrations';

  @override
  String rulesTraceExpires(String duration) {
    return 'Supprimé après $duration';
  }

  @override
  String rulesTraceTags(String tags) {
    return 'Étiqueté : $tags';
  }

  @override
  String rulesTraceTransforms(String names) {
    return 'Transformé avec $names';
  }

  @override
  String get rulesTraceOutput => 'Texte transformé';

  @override
  String get rulesTraceMatches => 'Texte correspondant';

  @override
  String get rulesPreviewTitle => 'Appliquer aux éléments existants';

  @override
  String rulesPreviewRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vérification des $count derniers éléments…',
      many: 'Vérification des $count derniers éléments…',
      one: 'Vérification du dernier élément…',
    );
    return '$_temp0';
  }

  @override
  String get rulesPreviewNone =>
      'Aucun élément récent ne correspond à cette règle.';

  @override
  String rulesPreviewMatched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments correspondent',
      one: '1 élément correspond',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seraient supprimés',
      one: '1 serait supprimé',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewSecret(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seraient marqués comme secrets',
      one: '1 serait marqué comme secret',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seraient masqués aux intégrations',
      one: '1 serait masqué aux intégrations',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewExpiring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recevraient une date de suppression',
      one: '1 recevrait une date de suppression',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seraient étiquetés',
      one: '1 serait étiqueté',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTruncated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seuls les $count derniers éléments ont été vérifiés.',
      many: 'Seuls les $count derniers éléments ont été vérifiés.',
      one: 'Seul le dernier élément a été vérifié.',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewMore(int count) {
    return 'et $count de plus';
  }

  @override
  String get rulesPreviewNote => 'Rien ne change avant que vous n’appliquiez.';

  @override
  String get rulesSecretItem => 'Élément secret';

  @override
  String get rulesPreviewCancelled => 'L’aperçu a été arrêté. Rien n’a changé.';

  @override
  String get rulesPreviewFailed => 'L’aperçu n’a pas pu s’exécuter.';

  @override
  String rulesApplyDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count éléments ?',
      one: 'Supprimer 1 élément ?',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyDeleteMessage =>
      'Les éléments correspondants sont supprimés sur tous vos appareils. Action irréversible.';

  @override
  String get rulesApplyDeleteConfirm => 'Supprimer et appliquer';

  @override
  String rulesApplyProgress(int done, int total) {
    return 'Application : $done sur $total';
  }

  @override
  String rulesApplyChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments modifiés',
      one: '1 élément modifié',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments supprimés',
      one: '1 élément supprimé',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments n’ont pas pu être modifiés',
      one: '1 élément n’a pas pu être modifié',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyCancelled =>
      'Arrêté. Les modifications déjà faites sont conservées.';

  @override
  String get historyActionEdit => 'Modifier';

  @override
  String get historyActionAddToQueue => 'Ajouter à Paste Queue';

  @override
  String get historyActionSendTo => 'Envoyer à…';

  @override
  String get historySendDialogTitle => 'Envoyer à l\'appareil';

  @override
  String get historySendDescription =>
      'Envoie maintenant, même si la synchronisation automatique est suspendue.';

  @override
  String get historySendNoDevices =>
      'Aucun appareil associé n\'a encore été synchronisé.';

  @override
  String get historySendAction => 'Envoyer';

  @override
  String get historySentTitle => 'Envoyé';

  @override
  String get historySendFailedTitle => 'Non envoyé';

  @override
  String historySendBlocked(String device) {
    return 'Les réglages de synchronisation de $device n\'autorisent pas cet élément.';
  }

  @override
  String historySendFailed(String device) {
    return '$device n\'a pas pu recevoir l\'élément. Vérifiez qu\'il est en ligne et réessayez.';
  }

  @override
  String get historySendUnavailable =>
      'L\'envoi n\'est pas disponible pour le moment.';

  @override
  String get historyActionTransform => 'Transformer…';

  @override
  String get historyActionExplain => 'Pourquoi est-ce ici ?';

  @override
  String get historyActionKeep => 'Conserver';

  @override
  String get historyActionHideFromIntegrations => 'Masquer aux intégrations';

  @override
  String get historyActionShowToIntegrations => 'Montrer aux intégrations';

  @override
  String get historyNewClip => 'Nouvel élément';

  @override
  String get historySavedTitle => 'Enregistré';

  @override
  String get historyEditSaved =>
      'Le texte modifié est un nouvel élément en haut de l\'historique.';

  @override
  String historyQueueAddedInOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments ont rejoint la file.',
      one: '1 élément a rejoint la file.',
    );
    return '$_temp0';
  }

  @override
  String get historyQueueAddFailed =>
      'Impossible d\'ajouter à Paste Queue. Vérifiez qu\'elle est activée.';

  @override
  String get historyKeepFailed => 'Impossible de conserver cet élément.';

  @override
  String get historyIntegrationsFailed =>
      'Impossible de modifier ce que voient les intégrations.';

  @override
  String get historyExplainFailed => 'Impossible de charger l\'explication.';

  @override
  String get historyDeletesSoon => 'Supprimé dans moins d’une minute';

  @override
  String historyDeletesInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimé dans $count min',
      one: 'Supprimé dans 1 min',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimé dans $count h',
      one: 'Supprimé dans 1 h',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimé dans $count jours',
      one: 'Supprimé dans 1 jour',
    );
    return '$_temp0';
  }

  @override
  String get historyProvenanceManual => 'Manuel';

  @override
  String get historyProvenanceEdited => 'Modifié';

  @override
  String get historyProvenanceTransformed => 'Transformé';

  @override
  String get historyProvenanceModule => 'Module';

  @override
  String historyRuleTag(String name) {
    return '$name (auto)';
  }

  @override
  String get historyMetadataExpiry => 'Suppression';

  @override
  String get historyMetadataRuleTags => 'Étiquettes automatiques';

  @override
  String modulesEnableTitle(String module) {
    return 'Activer $module ?';
  }

  @override
  String get modulesEnableAccess => 'Il pourra :';

  @override
  String modulesCapability(String capability) {
    String _temp0 = intl.Intl.selectLogic(capability, {
      'history_read': 'Lire votre historique du presse-papiers',
      'clipboard_write': 'Copier dans votre presse-papiers',
      'library_write': 'Enregistrer des extraits et épingler des éléments',
      'snippets': 'Lire vos extraits',
      'synced_records': 'Synchroniser ses données entre vos appareils',
      'local_state': 'Conserver ses données sur cet appareil',
      'prompts': 'Vous demander de confirmer des actions',
      'endpoints': 'Accepter les connexions d\'apps locales',
      'clipboard_read': 'Lire le texte de votre presse-papiers',
      'other': 'Utiliser un service CopyPaste',
    });
    return '$_temp0';
  }

  @override
  String modulesPromptFrom(String module) {
    return 'De $module';
  }

  @override
  String get modulesUnknownModule => 'Module inconnu';

  @override
  String get modulesPromptAnswerFailed => 'Votre réponse n\'a pas été envoyée.';

  @override
  String get modulesPromptNotificationBody => 'Ouvrez CopyPaste pour répondre.';

  @override
  String get clientApprovalTitle => 'Autoriser cette demande d’une autre app ?';

  @override
  String clientApprovalImportFile(String file) {
    return 'Importer $file dans l’historique.';
  }

  @override
  String get clientApprovalDeleteAll =>
      'Supprimer tous les éléments non épinglés.';

  @override
  String clientApprovalBackup(String file) {
    return 'Enregistrer une sauvegarde de l’historique sous $file.';
  }

  @override
  String clientApprovalRestore(String file) {
    return 'Remplacer l’historique par la sauvegarde $file.';
  }

  @override
  String clientApprovalSendClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Envoyer $count éléments à vos appareils associés.',
      one: 'Envoyer 1 élément à vos appareils associés.',
    );
    return '$_temp0';
  }

  @override
  String clientApprovalRestoreAdd(String file) {
    return 'Ajouter à l’historique les éléments de la sauvegarde $file.';
  }

  @override
  String clientApprovalImportHistory(String app) {
    return 'Importer l’historique du presse-papiers de $app.';
  }

  @override
  String get clientApprovalHint =>
      'N’autorisez que si vous l’avez lancé, par exemple dans un terminal.';

  @override
  String get clientApprovalAllow => 'Autoriser';

  @override
  String get clientApprovalDeny => 'Ne pas autoriser';

  @override
  String get modulesUnknownDevice => 'Appareil inconnu';

  @override
  String get modulesChooseDevices => 'Choisir des appareils';

  @override
  String get modulesAddApp => 'Ajouter une app';

  @override
  String modulesRemoveApp(String app) {
    return 'Retirer $app';
  }

  @override
  String get modulesNoApps => 'Aucune app choisie';

  @override
  String get settingsSectionDiagnostics => 'Diagnostic';

  @override
  String get settingsSectionDiagnosticsSummary =>
      'Journaux de dépannage. Le contenu du presse-papiers n’est jamais journalisé.';

  @override
  String get diagnosticsSearchPlaceholder => 'Rechercher dans les journaux';

  @override
  String get diagnosticsAllLevels => 'Tous les niveaux';

  @override
  String get diagnosticsAllProcesses => 'Tous les processus';

  @override
  String get diagnosticsLevelError => 'Erreur';

  @override
  String get diagnosticsLevelWarning => 'Avertissement';

  @override
  String get diagnosticsLevelInfo => 'Info';

  @override
  String get diagnosticsLevelDebug => 'Débogage';

  @override
  String get diagnosticsLevelTrace => 'Trace';

  @override
  String get diagnosticsProcessApp => 'App';

  @override
  String get diagnosticsProcessDaemon => 'Service en arrière-plan';

  @override
  String get diagnosticsRefresh => 'Actualiser';

  @override
  String get diagnosticsExport => 'Exporter';

  @override
  String get diagnosticsExportFileType => 'Fichier texte';

  @override
  String get diagnosticsExported => 'Diagnostic exporté';

  @override
  String get diagnosticsExportFailed => 'Échec de l’exportation';

  @override
  String get diagnosticsExportFailedMessage =>
      'Le fichier journal n’a pas pu être enregistré.';

  @override
  String get diagnosticsLoadFailed => 'Impossible de charger les journaux';

  @override
  String get diagnosticsEmpty => 'Aucune entrée de journal';

  @override
  String get diagnosticsLogLevelTitle => 'Niveau de journalisation';

  @override
  String get diagnosticsLogLevelDescription =>
      'Quantité de détails enregistrés sur cet appareil.';

  @override
  String get diagnosticsRecentProblemsTitle => 'Problèmes récents';

  @override
  String get diagnosticsRecentProblemsDescription =>
      'Échecs depuis le démarrage de CopyPaste, récents d’abord.';

  @override
  String get diagnosticsRecentProblemsEmpty =>
      'Aucun problème depuis le démarrage de CopyPaste';

  @override
  String get diagnosticsTooLargeTitle => 'Copies trop volumineuses';

  @override
  String get diagnosticsTooLargeDescription =>
      'Refusées pour la limite de taille depuis le dernier démarrage.';

  @override
  String get onboardingAndroidCaptureMethod => 'Méthode de détection';

  @override
  String get onboardingAndroidLogTrigger => 'Journal système (recommandé)';

  @override
  String get onboardingAndroidLogTriggerDescription =>
      'Instantané, sans consommation de batterie supplémentaire. Nécessite un accès Shizuku ou ADB une fois.';

  @override
  String get onboardingAndroidPolling => 'Interrogation';

  @override
  String get onboardingAndroidPollingDescription =>
      'Vérifie chaque seconde tant que l\'écran est allumé. Nécessite seulement l\'accès superposition ; consomme plus de batterie.';

  @override
  String get onboardingAndroidOverlay => 'Afficher par-dessus les autres apps';

  @override
  String get onboardingAndroidOverlayDescription =>
      'Permet à une fenêtre invisible de 1 pixel de lire le presse-papiers.';

  @override
  String get onboardingAndroidLogAccess => 'Accès aux journaux';

  @override
  String get onboardingAndroidLogAccessAsking =>
      'Quand Android le demande, autorisez l’accès unique';

  @override
  String get onboardingAndroidLogAccessDenied =>
      'Refusé. La vérification par superposition capture à la place.';

  @override
  String get onboardingAndroidRestrictedSettings => 'Interrupteur grisé ?';

  @override
  String get onboardingAndroidRestrictedSettingsDescription =>
      'Infos sur l’appli → ⋮ → Autoriser les paramètres restreints';

  @override
  String get onboardingAndroidAppInfo => 'Infos appli';

  @override
  String get onboardingAndroidAppInfoFailed =>
      'Impossible d’ouvrir les infos de l’appli.';

  @override
  String get onboardingAndroidScreenshotAccessFailed =>
      'Impossible de demander l’accès aux photos.';

  @override
  String get onboardingAndroidOverlaySettingsFailed =>
      'Impossible d\'ouvrir les paramètres de superposition.';

  @override
  String get onboardingAndroidAccessibility =>
      'Accessibilité (CopyPaste Access)';

  @override
  String get onboardingAndroidAccessibilityDescription =>
      'Sans ADB ni interrogation. Enregistre les copies repérées avec leur app.';

  @override
  String get onboardingAndroidAccessApp => 'CopyPaste Access';

  @override
  String get onboardingAndroidAccessAppDescription =>
      'App séparée, seule à utiliser l’accessibilité';

  @override
  String get onboardingAndroidAccessRestricted =>
      'Autoriser les paramètres restreints';

  @override
  String get onboardingAndroidAccessRestrictedDescription =>
      'Si bloqué : Infos sur l’appli → ⋮ → Autoriser les paramètres restreints';

  @override
  String get onboardingAndroidAccessService => 'Activer CopyPaste Access';

  @override
  String get onboardingAndroidAccessServiceDescription =>
      'Dans les paramètres d’accessibilité.';

  @override
  String get onboardingAndroidAccessTurnOn => 'Activer';

  @override
  String get onboardingAndroidAccessLimits =>
      'Voit l’app au premier plan et les appuis sur Copier ; peut manquer des copies.';

  @override
  String get onboardingAndroidAccessDisclosureTitle =>
      'Ce que lit CopyPaste Access';

  @override
  String get onboardingAndroidAccessDisclosureApp => 'L’app au premier plan.';

  @override
  String get onboardingAndroidAccessDisclosureLabels =>
      'Le libellé d’un bouton touché, pour repérer Copier.';

  @override
  String get onboardingAndroidAccessDisclosureNotices =>
      'Les avis « copié » d’Android et des apps.';

  @override
  String get onboardingAndroidAccessDisclosureNothingElse =>
      'Rien d’autre à l’écran, et il ne garde rien.';

  @override
  String get onboardingAndroidAccessDisclosureDevice =>
      'Les éléments restent sur cet appareil, sauf via votre propre synchronisation.';

  @override
  String get onboardingAndroidAccessDownloadFailed =>
      'Impossible d’ouvrir le téléchargement de CopyPaste Access.';

  @override
  String get onboardingAndroidAccessSettingsFailed =>
      'Impossible d’ouvrir les paramètres.';

  @override
  String get settingsBackgroundSyncTitle => 'Synchronisation en arrière-plan';

  @override
  String get settingsBackgroundSyncDescription =>
      'Continuer à synchroniser quand l\'app est fermée. Affiche une notification.';

  @override
  String get settingsBackgroundSyncKeywords =>
      'arrière-plan persistant service notification batterie keep alive persistent service notification battery';

  @override
  String get settingsBackgroundSyncStoppedTitle =>
      'La synchronisation en arrière-plan ne fonctionne pas';

  @override
  String get settingsBackgroundSyncStoppedMessage =>
      'Autorisez les notifications pour qu\'Android maintienne la synchronisation.';

  @override
  String get settingsBackgroundSyncResume => 'Reprendre la synchronisation';

  @override
  String get quickAccessSendShortcutTitle =>
      'Raccourci « Envoyer le presse-papiers »';

  @override
  String get quickAccessSendShortcutDescription =>
      'Enregistre le presse-papiers actuel et l\'envoie à vos appareils.';

  @override
  String get quickAccessTransformShortcutTitle =>
      'Raccourci « Transformer le presse-papiers »';

  @override
  String get quickAccessTransformShortcutDescription =>
      'Ouvre les transformations du presse-papiers actuel.';

  @override
  String get quickAccessAddToHomeScreen => 'Ajouter à l\'écran d\'accueil';

  @override
  String get quickAccessShortcutKeywords =>
      'raccourci écran d\'accueil lanceur icône shortcut home screen launcher icon';

  @override
  String fileSetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers',
      one: '$count fichier',
    );
    return '$_temp0';
  }

  @override
  String get fileSetShowFolder => 'Afficher le dossier';

  @override
  String get transfersResume => 'Reprendre';

  @override
  String get settingsStartInBackgroundTitle => 'Démarrer en arrière-plan';

  @override
  String get settingsStartInBackgroundDescription =>
      'Garde la fenêtre fermée au démarrage de session.';

  @override
  String get settingsWindowGlassTitle => 'Effet de verre';

  @override
  String get settingsWindowGlassDescription =>
      'Floute le bureau derrière la fenêtre si le système le permet.';

  @override
  String get settingsRestoreClipboardTitle =>
      'Restaurer le presse-papiers au démarrage';

  @override
  String get settingsRestoreClipboardDescription =>
      'Remet le dernier élément dans un presse-papiers vide, sauf s’il est secret.';

  @override
  String get settingsStorageUsageTitle => 'Stockage utilisé';

  @override
  String get settingsStorageUsageDescription =>
      'Espace utilisé par CopyPaste sur cet appareil.';

  @override
  String get settingsStorageUsageUnavailable =>
      'Impossible de lire le stockage utilisé.';

  @override
  String get settingsStorageHistory => 'Historique';

  @override
  String get settingsStorageFiles => 'Fichiers';

  @override
  String get settingsStorageCaches => 'Caches';

  @override
  String get settingsStorageUpgradeBackups => 'Sauvegardes de mise à niveau';

  @override
  String get settingsStorageOther => 'Journaux, modules et réglages';

  @override
  String get settingsStorageTotal => 'Total';

  @override
  String get settingsClearCacheTitle => 'Vider le cache';

  @override
  String get settingsClearCacheDescription =>
      'Supprime les aperçus et fichiers temporaires. L’historique est conservé.';

  @override
  String get settingsClearCacheAction => 'Vider';

  @override
  String get settingsClearCacheDoneTitle => 'Cache vidé';

  @override
  String get settingsClearCacheDoneMessage =>
      'Les aperçus sont recréés au besoin.';

  @override
  String get settingsClearCacheFailed => 'Impossible de vider le cache.';

  @override
  String get settingsDataFolderTitle => 'Dossier des données';

  @override
  String get settingsDataFolderDescription =>
      'Montre où sont gardés l’historique, les sauvegardes et les modules.';

  @override
  String get settingsLogsFolderTitle => 'Dossier des journaux';

  @override
  String get settingsOpenFolderAction => 'Ouvrir';

  @override
  String get settingsOpenFolderFailed => 'Impossible d’ouvrir le dossier.';

  @override
  String get settingsConfirmDeleteTitle => 'Confirmer avant de supprimer';

  @override
  String get settingsConfirmDeleteDescription =>
      'Demander avant de supprimer un élément. Supprimer plusieurs demande toujours.';

  @override
  String get settingsUpgradeBackupsTitle => 'Sauvegardes de mise à niveau';

  @override
  String get settingsUpgradeBackupsDescription =>
      'Sauvegardes chiffrées faites avant les mises à niveau des données. Les 5 dernières sont gardées.';

  @override
  String get settingsUpgradeBackupsEmpty =>
      'Aucune sauvegarde de mise à niveau.';

  @override
  String settingsUpgradeBackupEntry(String date, String size) {
    return '$date · $size';
  }

  @override
  String get settingsUpgradeBackupRestoreAction => 'Restaurer';

  @override
  String get settingsUpgradeBackupRestoreTitle =>
      'Restaurer cette sauvegarde ?';

  @override
  String settingsUpgradeBackupRestoreMessage(String date) {
    return 'L’historique est remplacé par la copie du $date. Les éléments ajoutés depuis sont supprimés.';
  }

  @override
  String get settingsDownloadUpdatesTitle =>
      'Télécharger les mises à jour en arrière-plan';

  @override
  String get settingsDownloadUpdatesDescription =>
      'Télécharge et vérifie les mises à jour à l’avance pour une installation immédiate.';

  @override
  String get settingsWhatsNewTitle => 'Nouveautés';

  @override
  String get settingsWhatsNewDescription => 'Notes de version de cette version';

  @override
  String get settingsDocumentationTitle => 'Documentation';

  @override
  String get settingsDocumentationDescription =>
      'Guides et réponses aux questions fréquentes';

  @override
  String get settingsReportProblemTitle => 'Signaler un problème';

  @override
  String get settingsReportProblemDescription =>
      'Ouvre un ticket GitHub prérempli ; vous choisissez quoi ajouter';

  @override
  String get settingsOpenPageAction => 'Ouvrir';

  @override
  String get settingsReportProblemAction => 'Signaler';

  @override
  String get settingsHelpKeywords =>
      'aide avis bogue changements help feedback bug issue changelog github';

  @override
  String get settingsPageOpenFailed =>
      'Impossible d\'ouvrir la page dans votre navigateur.';

  @override
  String settingsUpdateDownloadedReady(String available) {
    return 'CopyPaste $available est téléchargé et prêt à être installé.';
  }

  @override
  String get devicesSpaceTitle => 'Votre espace';

  @override
  String get devicesLocalNetworkTitle => 'Appareils à proximité';

  @override
  String get devicesLocalNetworkDescription =>
      'Requis pour associer et synchroniser sur ce Wi-Fi';

  @override
  String devicesSpaceSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils',
      one: 'Cet appareil uniquement',
    );
    return '$_temp0';
  }

  @override
  String get devicesSpaceKeyPending =>
      'Les appareils hors ligne recevront la nouvelle clé dès leur reconnexion.';

  @override
  String get devicesSpaceWaitingForKey => 'Nouvelle clé requise';

  @override
  String get devicesNewBadge => 'Nouveau';

  @override
  String devicesAddedBy(String name) {
    return 'Ajouté par $name';
  }

  @override
  String get devicesJoinedWithAccount => 'Ajouté via le compte cloud';

  @override
  String get devicesSpaceRemovedTitle => 'Hors espace';

  @override
  String get devicesSpaceRemovedMessage =>
      'Cet appareil a été retiré ou a quitté l’espace. Son historique reste ici.';

  @override
  String get devicesSpaceJoin => 'Rejoindre un espace';

  @override
  String get devicesRemoveFromSpace => 'Retirer de l\'espace';

  @override
  String devicesRemoveDialogTitle(String device) {
    return 'Retirer $device ?';
  }

  @override
  String get devicesRemoveDialogMessage =>
      'Il sera retiré de tous vos appareils et ne pourra plus rien lire de ce qui est synchronisé désormais.';

  @override
  String get devicesRemoveKeepPrompt =>
      'Ces appareils seront aussi retirés. Cochez ceux à garder.';

  @override
  String get devicesRemoveNewPassphrase =>
      'Nouvelle phrase de synchronisation, p. ex. quatre mots au hasard';

  @override
  String get devicesRemoveNewPassphraseHint =>
      'L\'appareil retiré connaît votre phrase et votre session.';

  @override
  String get devicesRemoveSignOutOthers =>
      'Déconnecter les autres appareils du compte cloud';

  @override
  String get devicesPassphraseTooShort => 'Au moins 12 caractères.';

  @override
  String get devicesLeaveSpace => 'Quitter l\'espace';

  @override
  String get devicesLeaveDialogTitle => 'Quitter cet espace ?';

  @override
  String get devicesLeaveDialogMessage =>
      'Vos autres appareils retireront celui-ci. Son historique reste ici.';

  @override
  String get devicesLeave => 'Quitter';

  @override
  String get onboardingSpaceTitle => 'Vos appareils';

  @override
  String get onboardingSpaceSubtitle =>
      'Synchronisez le presse-papiers entre vos propres appareils. Tout reste chiffré.';

  @override
  String get onboardingDevicesFirstTitle => 'C’est mon premier appareil';

  @override
  String get onboardingDevicesFirstDescription =>
      'Associez les autres plus tard dans Appareils.';

  @override
  String get onboardingDevicesPairTitle => 'Associer à un autre appareil';

  @override
  String get onboardingDevicesPairDescription =>
      'CopyPaste y est déjà installé.';

  @override
  String get onboardingSpaceLater => 'Plus tard';

  @override
  String get onboardingBadgeSetup => 'Configuration';

  @override
  String get onboardingBadgeDevices => 'Appareils';

  @override
  String get onboardingPairSkip => 'Plus tard';

  @override
  String get onboardingPairInterruptedTitle => 'L’association n’a pas abouti';

  @override
  String get onboardingPairInterruptedMessage =>
      'Réessayez, ou continuez et associez plus tard dans Appareils.';

  @override
  String get settingsSectionShortcuts => 'Raccourcis';

  @override
  String get settingsSectionShortcutsSummary =>
      'Raccourcis clavier globaux. Désactivez ceux que vous n’utilisez pas.';

  @override
  String get shortcutsTitle => 'Raccourcis clavier';

  @override
  String get shortcutsSettingDescription =>
      'Tous les raccourcis de l\'app dans une liste';

  @override
  String get shortcutsShowAction => 'Afficher';

  @override
  String get shortcutsRefresh => 'Actualiser';

  @override
  String get shortcutsCloseOverlay => 'Fermer le panneau ou la page';

  @override
  String get shortcutsFullScreen => 'Plein écran';

  @override
  String get shortcutsCloseWindow => 'Fermer la fenêtre';

  @override
  String get shortcutsMoveSelection => 'Élément précédent ou suivant';

  @override
  String get shortcutsFirstLast => 'Premier ou dernier élément';

  @override
  String get shortcutsPage => 'Page précédente ou suivante';

  @override
  String get shortcutsSelectAll => 'Tout sélectionner';

  @override
  String get shortcutsInvertPaste => 'Copier au lieu de coller, ou l\'inverse';

  @override
  String get shortcutsPickClip => 'Coller l\'élément 1 à 9';

  @override
  String get shortcutsNextTab => 'Onglet suivant ou précédent';

  @override
  String get settingsShortcutEnabledLabel => 'Désactiver ce raccourci';

  @override
  String get settingsWelcomeTourTitle => 'Visite de bienvenue';

  @override
  String get settingsWelcomeTourDescription =>
      'Refaire la configuration initiale.';

  @override
  String get settingsWelcomeTourAction => 'Afficher à nouveau';

  @override
  String get modulesDetails => 'Détails';

  @override
  String get modulesDetailsInstructions => 'Utilisation';

  @override
  String get modulesDetailsFeatures => 'Ce qu’il ajoute';

  @override
  String get modulesDetailsSearch =>
      'Trouve des extraits par leur sens avec un modèle local.';

  @override
  String get modulesDetailsPermissions => 'Autorisations';

  @override
  String get modulesDetailsPermissionsPending =>
      'Affichées après l’installation. Vous les confirmez en activant le module.';

  @override
  String get modulesDetailsNoPermissions => 'Aucune autorisation requise.';

  @override
  String get modulesDetailsInformation => 'Informations';

  @override
  String get modulesDetailsVersion => 'Version';

  @override
  String get modulesDetailsSize => 'Taille';

  @override
  String get modulesDetailsRequirements => 'Configuration requise';

  @override
  String get modulesDetailsStatus => 'État';

  @override
  String get errorUnexpected => 'Un problème est survenu. Réessayez.';

  @override
  String get errorRuntimeUnavailable =>
      'CopyPaste ne s\'exécute pas en arrière-plan. Redémarrez l\'app.';

  @override
  String get errorRuntimeStartFailed =>
      'CopyPaste n\'a pas pu démarrer son service d\'arrière-plan. Redémarrez l\'app.';

  @override
  String get errorRuntimeStarting =>
      'CopyPaste est en cours de démarrage. Réessayez dans un instant.';

  @override
  String get errorRuntimeTimeout =>
      'CopyPaste n\'a pas répondu à temps. Réessayez.';

  @override
  String get errorRuntimeMismatch =>
      'CopyPaste a été mis à jour. Redémarrez l\'app pour terminer.';

  @override
  String get errorPeerUnreachable =>
      'L\'autre appareil est injoignable. Vérifiez qu\'il est en ligne.';

  @override
  String get errorPeerVersion =>
      'L\'autre appareil utilise une version incompatible de CopyPaste. Mettez les deux appareils à jour.';

  @override
  String get errorRateLimited =>
      'Trop de tentatives. Patientez un instant et réessayez.';

  @override
  String get errorPairingLimit =>
      'Jusqu’à 16 appareils peuvent être associés. Retirez-en un d’abord.';

  @override
  String devicesSyncFailedWith(String devices) {
    return 'Impossible de synchroniser avec $devices.';
  }

  @override
  String get transfersUnavailableTitle =>
      'Impossible de charger les transferts';

  @override
  String get historyTagsLoadFailedTitle => 'Impossible de charger les tags';

  @override
  String get settingsEraseAllDataTitle => 'Supprimer toutes les données';

  @override
  String get settingsEraseAllDataDescription =>
      'Supprime l’historique, les paramètres et la clé de chiffrement, puis ferme CopyPaste.';

  @override
  String get settingsEraseAllDataAction => 'Tout supprimer';

  @override
  String get settingsEraseAllDataConfirmTitle =>
      'Supprimer toutes les données de CopyPaste ?';

  @override
  String get settingsEraseAllDataConfirmMessage =>
      'L’historique, les fichiers, les paramètres et la clé de chiffrement de cet appareil seront supprimés et CopyPaste se fermera. Les appareils associés et les copies dans le cloud sont conservés. Cette action est irréversible.';

  @override
  String get settingsEraseAllDataFailed =>
      'Certaines données de CopyPaste n’ont pas pu être supprimées.';
}
