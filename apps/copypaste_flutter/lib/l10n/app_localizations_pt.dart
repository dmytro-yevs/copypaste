// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonClose => 'Fechar';

  @override
  String get commonDone => 'Concluído';

  @override
  String get commonRetry => 'Tentar novamente';

  @override
  String get commonTryAgain => 'Tentar novamente';

  @override
  String get commonCopy => 'Copiar';

  @override
  String get commonDelete => 'Excluir';

  @override
  String get commonSave => 'Salvar';

  @override
  String get commonContinue => 'Continuar';

  @override
  String get commonBack => 'Voltar';

  @override
  String get commonOpenSettings => 'Abrir configurações';

  @override
  String get commonLoading => 'Carregando';

  @override
  String get commonApply => 'Aplicar';

  @override
  String get commonClear => 'Limpar';

  @override
  String get commonUndo => 'Desfazer';

  @override
  String get commonPin => 'Fixar';

  @override
  String get commonEnable => 'Ativar';

  @override
  String get commonChoose => 'Escolher';

  @override
  String get commonListSeparator => ', ';

  @override
  String get commonDetailSeparator => ' · ';

  @override
  String get settingsLanguageTitle => 'Idioma';

  @override
  String get settingsLanguageDescription =>
      'Escolha o idioma da interface do CopyPaste.';

  @override
  String get settingsLanguageSystem => 'Padrão do sistema';

  @override
  String get settingsLanguageKeywords =>
      'idioma localidade tradução interface language locale translation interface';

  @override
  String get settingsRuntimeLaunchAtLoginUpdateFailed =>
      'Não foi possível atualizar a abertura ao iniciar sessão. Tente novamente.';

  @override
  String get settingsRuntimeStartupSettingsOpenFailed =>
      'Não foi possível abrir as configurações de inicialização do sistema.';

  @override
  String get settingsRuntimeRefreshFailed =>
      'Não foi possível atualizar as configurações. Tente novamente.';

  @override
  String get settingsRuntimeAppAlreadyExcluded =>
      'Esse app já está sendo ignorado.';

  @override
  String get settingsRuntimeChangeFailed =>
      'Não foi possível concluir a alteração solicitada.';

  @override
  String get settingsRuntimeCapturePermissionsIncomplete =>
      'Conceda todas as permissões de captura da área de transferência antes de retomar a captura.';

  @override
  String get settingsRuntimeCaptureStopUnconfirmed =>
      'A captura da área de transferência está pausada. O serviço de captura do Android não confirmou que parou.';

  @override
  String get settingsRuntimeNotificationPermissionRequired =>
      'É necessária a permissão de notificações para ativar as notificações de captura.';

  @override
  String get settingsRuntimeSavedSettingsUnreadable =>
      'O CopyPaste não conseguiu ler as configurações salvas. Valores de proteção estão ativos; revise e salve suas preferências para corrigi-las.';

  @override
  String get settingsRuntimeSettingsRecovered =>
      'O CopyPaste recuperou configurações ilegíveis com valores de proteção. Revise e salve suas preferências para corrigi-las.';

  @override
  String get settingsRuntimeExcludedAppIdInvalid =>
      'Os identificadores de app não podem estar vazios e devem ter no máximo 256 bytes.';

  @override
  String get settingsRuntimeExcludedAppsLimit =>
      'Você pode ignorar até 256 apps.';

  @override
  String get settingsRuntimeAutoPasteUpdateFailed =>
      'Não foi possível atualizar a colagem automática.';

  @override
  String get settingsRuntimeShortcutRegisterFailed =>
      'Não foi possível registrar esse atalho.';

  @override
  String get settingsRuntimeShortcutPauseFailed =>
      'Não foi possível pausar o atalho atual.';

  @override
  String get settingsRuntimeShortcutRestoreFailed =>
      'Não foi possível restaurar o atalho.';

  @override
  String get settingsRuntimeQuickPasteOpenFailed =>
      'Não foi possível abrir o Quick Paste.';

  @override
  String get settingsRuntimeAccessibilityRequestFailed =>
      'Não foi possível solicitar a permissão de Acessibilidade.';

  @override
  String get settingsRuntimeLinuxIntegrationRefreshFailed =>
      'Não foi possível atualizar o status da integração com o Linux.';

  @override
  String get settingsRuntimeClipboardInputNotGranted =>
      'A permissão de entrada da área de transferência não foi concedida.';

  @override
  String get settingsRuntimeClipboardInputRequestFailed =>
      'Não foi possível solicitar a permissão de entrada da área de transferência.';

  @override
  String get settingsRuntimeDesktopIntegrationSetupOpenFailed =>
      'Não foi possível abrir a configuração da integração com a área de trabalho.';

  @override
  String get settingsRuntimeTextHistoryFileType =>
      'Histórico de texto do CopyPaste';

  @override
  String get settingsRuntimeEncryptedBackupFileType =>
      'Backup criptografado do CopyPaste';

  @override
  String get settingsPortableBackupFileType => 'Backup portátil do CopyPaste';

  @override
  String get settingsRuntimeNotificationImage => 'Imagem';

  @override
  String settingsRuntimeNotificationImageSize(int width, int height) {
    return 'Imagem · $width × $height';
  }

  @override
  String get settingsRuntimeNotificationFile => 'Arquivo';

  @override
  String get updateRestoreInstallationFailed =>
      'O CopyPaste não pôde restaurar a instalação da atualização.';

  @override
  String get updateLinuxAutomaticUnsupported =>
      'Esta instalação do Linux não pode ser atualizada automaticamente.';

  @override
  String get updateMacosPackageMissing =>
      'Esta versão não tem um pacote de atualização assinado para macOS.';

  @override
  String get updateInstalledVersionInvalid =>
      'A versão instalada do CopyPaste é inválida.';

  @override
  String get updateCheckUnreachable =>
      'O CopyPaste não conseguiu acessar o GitHub para verificar atualizações.';

  @override
  String get updateCheckTimedOut => 'A verificação de atualizações expirou.';

  @override
  String get updateCheckDeviceFailed =>
      'O CopyPaste não pôde verificar atualizações neste dispositivo.';

  @override
  String get updateCheckFailed =>
      'O CopyPaste não pôde verificar atualizações.';

  @override
  String get updateDownloadFailed =>
      'O CopyPaste não pôde baixar a atualização.';

  @override
  String get updateDownloadTimedOut => 'O download da atualização expirou.';

  @override
  String get updateInstallFailed =>
      'O CopyPaste não pôde instalar a atualização.';

  @override
  String get updateContinueInAndroidInstaller =>
      'Continue no instalador do sistema Android.';

  @override
  String get updateContinueInPackageManager =>
      'Continue no gerenciador de pacotes do sistema.';

  @override
  String get updateInstallerStarting => 'O instalador está sendo iniciado.';

  @override
  String get updatePermissionRequiredAndroid =>
      'Permita que o CopyPaste instale apps nas configurações do Android e continue.';

  @override
  String get updatePermissionRequiredLinux =>
      'Autentique-se no gerenciador de pacotes do sistema para instalar esta atualização.';

  @override
  String get updatePermissionRequired =>
      'Permita que o CopyPaste instale esta atualização e continue.';

  @override
  String get updateRestartRequired =>
      'A atualização foi instalada. Reinicie o CopyPaste para usá-la.';

  @override
  String get updateRestarting => 'Reiniciando o CopyPaste.';

  @override
  String get updateRestartFailed =>
      'O CopyPaste não pôde reiniciar. Tente novamente.';

  @override
  String get updateReleasePageOpenFailed =>
      'O CopyPaste não pôde abrir a página da versão.';

  @override
  String get updatePackageInvalid =>
      'A atualização baixada não é um pacote válido do CopyPaste.';

  @override
  String get updateSignatureInvalid =>
      'A atualização baixada tem uma assinatura inválida.';

  @override
  String get updateDowngradeRefused =>
      'O pacote baixado não é mais recente que esta versão.';

  @override
  String get updateHomebrewRequired =>
      'Instale o CopyPaste com o Homebrew para atualizá-lo aqui.';

  @override
  String get updateInstallationCancelled =>
      'A instalação da atualização foi cancelada.';

  @override
  String get updateInstallationBlocked =>
      'A proteção do dispositivo (Play Protect, Auto Blocker) bloqueou esta atualização. Permita-a lá e verifique novamente.';

  @override
  String get updateAutoBlockerBlocked =>
      'O Samsung Auto Blocker bloqueou esta atualização.';

  @override
  String get updateAutoBlockerTitle => 'Desative o Auto Blocker';

  @override
  String get updateAutoBlockerDescription =>
      'Ative-o novamente após a atualização.';

  @override
  String get updateDeveloperUnverified =>
      'O Android bloqueou esta atualização: desenvolvedor não verificado.';

  @override
  String get updateVerificationUnavailable =>
      'O Android não conseguiu verificar esta atualização. Tente de novo online.';

  @override
  String get updateUnverifiedAllowTitle =>
      'Permitir apps de desenvolvedores não verificados';

  @override
  String get updateUnverifiedAllowDescription =>
      'Nas Opções do desenvolvedor. O Android espera 24 horas uma vez.';

  @override
  String get updateInstallGuideAction => 'Guia de instalação';

  @override
  String get updateAdbInstallTitle => 'Instalar pelo computador';

  @override
  String get updateInstallationConflict =>
      'A atualização entra em conflito com o app instalado.';

  @override
  String get updateInstallationIncompatible =>
      'A atualização é incompatível com este dispositivo.';

  @override
  String get updateInstallationStorage =>
      'Libere espaço de armazenamento para instalar a atualização.';

  @override
  String get updateInstallationInterrupted =>
      'A instalação da atualização foi interrompida. Tente novamente.';

  @override
  String get updateInstallationBusy =>
      'Já há uma instalação de atualização em andamento.';

  @override
  String get updatePackageDetailsInvalid =>
      'Os detalhes do pacote de atualização são inválidos.';

  @override
  String get updateIntegrityCheckFailed =>
      'A atualização baixada não passou na verificação de integridade.';

  @override
  String get updateInstallerLaunchFailed =>
      'O CopyPaste não pôde iniciar o instalador do sistema.';

  @override
  String get updateInstallLocationTranslocated =>
      'Mova o CopyPaste para a pasta Aplicativos e abra-o de lá para atualizar.';

  @override
  String get updateInstallLocationUnwritable =>
      'O CopyPaste não pode se substituir na pasta atual. Use a página da versão para atualizar.';

  @override
  String get updateReplacementBlocked =>
      'O macOS bloqueou a substituição do CopyPaste. Permita isso em Gerenciamento de Apps nos Ajustes do Sistema ou use a página da versão.';

  @override
  String get updatePackageNotDownloadable =>
      'Esta plataforma não usa um pacote de atualização para download.';

  @override
  String get updatePackageSizeInvalid =>
      'O tamanho do pacote de atualização é inválido.';

  @override
  String get updateUpdaterSignatureInvalid =>
      'A atualização baixada tem uma assinatura de atualizador inválida.';

  @override
  String get updatePackageUrlUntrusted =>
      'O URL do pacote de atualização não é confiável.';

  @override
  String get updateDownloadLeftGitHub =>
      'O download da atualização saiu do GitHub.';

  @override
  String get updateDownloadTooManyRedirects =>
      'O download da atualização usou redirecionamentos demais.';

  @override
  String get updatePackageTooLarge =>
      'O pacote de atualização é grande demais.';

  @override
  String get updateSignatureSizeInvalid =>
      'O tamanho da assinatura do atualizador é inválido.';

  @override
  String get updateMetadataInvalid =>
      'O GitHub retornou metadados de atualização inválidos.';

  @override
  String get updateMetadataTooLarge =>
      'Os metadados da atualização são grandes demais.';

  @override
  String get quickPasteActionFailedTitle => 'Falha na ação';

  @override
  String get quickPasteOpenAppSemantics => 'Abrir o CopyPaste';

  @override
  String get quickPasteToggleClipDetails =>
      'Mostrar ou ocultar detalhes do clipe';

  @override
  String get quickPasteSearchPlaceholder => 'Digite para buscar…';

  @override
  String get quickPasteHistoryUnavailable => 'O histórico não está disponível';

  @override
  String get quickPasteNoClipsFound => 'Nenhum clipe encontrado';

  @override
  String get quickPasteLoadMore => 'Carregar mais';

  @override
  String get quickPasteTransferFailed => 'Falhou';

  @override
  String get quickPasteClipUnavailable => 'Clipe indisponível';

  @override
  String get quickPasteFileFallbackName => 'Arquivo';

  @override
  String get quickPastePathUnavailable => 'Caminho indisponível';

  @override
  String get quickPasteSettings => 'Configurações…';

  @override
  String get quickPasteAbout => 'Sobre';

  @override
  String get quickPasteQuit => 'Encerrar';

  @override
  String get quickPasteClearHistory => 'Limpar o histórico…';

  @override
  String get quickPasteClearHistoryTitle => 'Limpar o histórico?';

  @override
  String get quickPasteClearHistoryMessage =>
      'Os clipes fixados continuam. Também é limpo nos dispositivos pareados.';

  @override
  String get quickPasteClearHistoryFailed =>
      'Não foi possível excluir o histórico.';

  @override
  String get quickPasteAboutDescription =>
      'Histórico privado da área de transferência no macOS, Android, Windows e Linux.';

  @override
  String get quickPasteMoreActions => 'Mais ações';

  @override
  String get quickPasteHintPaste => 'Colar';

  @override
  String get quickPasteHintPlainText => 'Texto simples';

  @override
  String get quickPasteHintTransform => 'Transformar';

  @override
  String get transfersTitle => 'Transferências';

  @override
  String transfersActiveTooltip(int count, String written, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferências ativas',
      many: '$count transferências ativas',
      one: '$count transferência ativa',
    );
    return '$_temp0 · $written / $total';
  }

  @override
  String transfersActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ativas',
      many: '$count ativas',
      one: '$count ativa',
    );
    return '$_temp0';
  }

  @override
  String get transfersShowLatest => 'Mais recentes';

  @override
  String get transfersShowEarlier => 'Anteriores';

  @override
  String get transfersClearCompletedHistory => 'Limpar histórico';

  @override
  String get transfersEmptyTitle => 'Nenhuma transferência';

  @override
  String get transfersEmptyMessage =>
      'Importações de arquivos, downloads e transferências enviadas aparecem aqui.';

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
    return '$percent%';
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
  String get transfersRemoveFromHistory => 'Remover do histórico';

  @override
  String get transfersCancelDownload => 'Cancelar download';

  @override
  String get transfersShowFile => 'Mostrar arquivo';

  @override
  String get transfersHiddenFile => 'Arquivo oculto';

  @override
  String get transfersPhaseSending => 'Enviando';

  @override
  String get transfersPhaseDownloading => 'Baixando';

  @override
  String get transfersPhaseAdding => 'Adicionando';

  @override
  String get transfersPhaseAdded => 'Adicionado';

  @override
  String get transfersPhaseSent => 'Enviado';

  @override
  String get transfersPhaseCompleted => 'Concluído';

  @override
  String get transfersPhaseCancelled => 'Cancelado';

  @override
  String get transfersPhaseInterrupted => 'Interrompido';

  @override
  String get transfersPhaseFailed => 'Falhou';

  @override
  String get transfersUpdatesUnavailable =>
      'As atualizações das transferências não estão disponíveis. Reabra para atualizar.';

  @override
  String get transfersUpdatesLoadFailed =>
      'Não foi possível carregar o estado das transferências.';

  @override
  String get transfersRetryFailed =>
      'Não foi possível tentar novamente este arquivo.';

  @override
  String get transfersClearHistoryFailed =>
      'Não foi possível limpar o histórico de transferências.';

  @override
  String get transfersRemoveRecordFailed =>
      'Não foi possível remover este registro do histórico.';

  @override
  String get transfersCancelFailed =>
      'Não foi possível cancelar a transferência. Ela ainda pode estar em andamento.';

  @override
  String get transfersSavedFileUnavailable =>
      'O arquivo salvo não está disponível. Ele pode ter sido movido ou excluído.';

  @override
  String notificationsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notificações não lidas',
      many: '$count notificações não lidas',
      one: '$count notificação não lida',
      zero: 'Notificações',
    );
    return '$_temp0';
  }

  @override
  String get notificationsTitle => 'Notificações';

  @override
  String get notificationsClearRead => 'Limpar notificações lidas';

  @override
  String get notificationsEmptyTitle => 'Nenhuma notificação';

  @override
  String get notificationsEmptyMessage =>
      'Solicitações de pareamento e seus resultados aparecem aqui.';

  @override
  String get notificationsSystemAlertTitle => 'Notificações do sistema';

  @override
  String get notificationsReview => 'Revisar';

  @override
  String get notificationsConnectionRequest => 'Solicitação de pareamento';

  @override
  String get notificationsConfirmConnection => 'Confirmar pareamento';

  @override
  String get notificationsDeviceConnected => 'Dispositivo pareado';

  @override
  String get notificationsConnectionRejected => 'Pareamento recusado';

  @override
  String get notificationsConnectionCancelled => 'Pareamento cancelado';

  @override
  String get notificationsConnectionRequestExpired =>
      'Solicitação de pareamento expirada';

  @override
  String get notificationsConnectionFailed => 'Falha no pareamento';

  @override
  String get notificationsNearbyDevice => 'Dispositivo próximo';

  @override
  String get notificationsPermissionDenied =>
      'Permita as notificações do sistema nas configurações do sistema operacional para receber solicitações em segundo plano.';

  @override
  String get notificationsAllow => 'Permitir notificações';

  @override
  String get notificationsSystemUnavailable =>
      'As notificações do sistema não estão disponíveis. As solicitações de pareamento continuam aqui.';

  @override
  String get platformCaptureStateUnavailable => 'Indisponível';

  @override
  String get platformCaptureStatePaused => 'Pausada';

  @override
  String get platformCaptureStateRunning => 'Capturando';

  @override
  String get platformCaptureStateHeld => 'Bloqueada';

  @override
  String get platformCaptureStateStopped => 'Parada';

  @override
  String get platformCaptureActionUnavailable => 'Captura indisponível';

  @override
  String get platformCaptureActionResume => 'Retomar captura';

  @override
  String get platformCaptureActionPause => 'Pausar captura';

  @override
  String get platformCaptureActionShowCause =>
      'Mostrar por que a captura está bloqueada';

  @override
  String get platformCaptureActionResumeStopped => 'Retomar captura (parada)';

  @override
  String get platformTraySettings => 'Configurações';

  @override
  String get platformTrayQuit => 'Encerrar';

  @override
  String get platformWindowControlsUnavailable =>
      'Os controles de janela da área de trabalho não estão disponíveis. O CopyPaste continuará visível.';

  @override
  String get platformTrayUnavailable =>
      'A bandeja do sistema não está disponível. Mantenha o CopyPaste aberto e tente novamente ou encerre.';

  @override
  String get platformQuitFailed => 'Não foi possível encerrar o CopyPaste.';

  @override
  String get platformVisibilityChangeFailed =>
      'Não foi possível alterar a visibilidade do app. Tente novamente.';

  @override
  String get platformCaptureNotificationTitle => 'Área de transferência salva';

  @override
  String get platformCaptureNotificationBody =>
      'Um novo clipe foi adicionado ao CopyPaste.';

  @override
  String get captureTooLargeTitle => 'Cópia não salva: grande demais';

  @override
  String get platformPairingNotificationTitle => 'Solicitação de pareamento';

  @override
  String platformPairingNotificationBody(String peerName) {
    return '$peerName quer parear. Abra o CopyPaste para comparar o código e confirmar.';
  }

  @override
  String get platformPairingNotificationChannelName =>
      'Solicitações de pareamento de dispositivos';

  @override
  String get platformPairingNotificationChannelDescription =>
      'Solicitações para parear dispositivos próximos';

  @override
  String get platformNotificationDefaultAction => 'Abrir';

  @override
  String get platformFilesSelectionFailed =>
      'Não foi possível selecionar os arquivos.';

  @override
  String get platformFilesOnlyRegular =>
      'Somente arquivos comuns podem ser importados.';

  @override
  String get platformFilePickerBusy => 'O seletor de arquivos já está aberto.';

  @override
  String get platformFilePickerClosed => 'O seletor de arquivos foi fechado.';

  @override
  String get platformFolderSelectionFailed =>
      'Não foi possível selecionar uma pasta.';

  @override
  String get platformFolderUnavailable =>
      'Não foi possível usar a pasta selecionada.';

  @override
  String get platformFileOverSizeLimit =>
      'O arquivo excede o limite de tamanho definido nas Configurações.';

  @override
  String get platformFileReadFailed =>
      'Não foi possível ler o arquivo. Verifique o acesso e o espaço livre.';

  @override
  String get platformSelectedFilesUnreadable =>
      'Não foi possível ler os arquivos selecionados.';

  @override
  String get platformModulesUnavailable =>
      'Os módulos não estão disponíveis neste dispositivo.';

  @override
  String get platformSmsAccessConfigureFailed =>
      'Não foi possível configurar o acesso a SMS.';

  @override
  String get platformSmsAccessVerifyFailed =>
      'Não foi possível verificar o acesso a SMS.';

  @override
  String get platformSmsAppMissing => 'Instale o CopyPaste SMS primeiro.';

  @override
  String get platformSmsShizukuUnavailable =>
      'Inicie o Shizuku ou use os comandos de configuração ADB.';

  @override
  String get platformSmsAccessDenied =>
      'O acesso a SMS não foi concedido. Verifique as permissões ou use ADB.';

  @override
  String get platformSmsAppDownloadFailed =>
      'Não foi possível abrir o download do CopyPaste SMS.';

  @override
  String get platformUpdatesUnavailableHere =>
      'As atualizações do app não estão disponíveis aqui.';

  @override
  String get platformUpdateVersionUnavailable =>
      'A versão instalada não está disponível.';

  @override
  String get platformUpdatesUnavailableInstallation =>
      'As atualizações do app não estão disponíveis nesta instalação.';

  @override
  String get platformUpdateLinuxUnsupported =>
      'Esta instalação do Linux não pode ser atualizada automaticamente.';

  @override
  String get platformUpdateLinuxArchitectureMismatch =>
      'Esta atualização do Linux não corresponde à arquitetura em execução.';

  @override
  String get platformUpdateMacosUnsupported =>
      'Esta instalação do macOS não pode ser atualizada automaticamente.';

  @override
  String get platformUpdateUnsignedInstallation =>
      'Instale uma versão assinada do CopyPaste para atualizá-la aqui.';

  @override
  String get platformUpdateAppImageNotWritable =>
      'Instale o CopyPaste como AppImage gravável para atualizá-lo aqui.';

  @override
  String get platformUpdateArchitectureUnsupported =>
      'Atualizações automáticas não estão disponíveis para esta arquitetura.';

  @override
  String get platformUpdatePackageSourceMissing =>
      'Esta instalação não tem uma origem de pacote confiável.';

  @override
  String get platformUpdatePackageSourceInvalid =>
      'Os dados do pacote desta instalação são inválidos.';

  @override
  String get platformUpdatePackageKitUnavailable =>
      'O serviço PackageKit está indisponível.';

  @override
  String get platformUpdatePackageKitUnsupported =>
      'O PackageKit não pode instalar pacotes locais neste sistema.';

  @override
  String get platformUpdateStartFailed =>
      'O CopyPaste não pôde iniciar a atualização.';

  @override
  String get platformGlobalShortcutDescription => 'Abrir o Quick Paste';

  @override
  String get settingsSectionGeneral => 'Geral';

  @override
  String get settingsSectionAppearance => 'Aparência';

  @override
  String get settingsThemeTitle => 'Tema';

  @override
  String get settingsThemeDescription => 'Claro, escuro ou igual ao sistema.';

  @override
  String get settingsThemeKeywords => 'modo escuro modo claro esquema de cores';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Escuro';

  @override
  String get settingsAccentTitle => 'Cor de destaque';

  @override
  String get settingsAccentDescription => 'Destaca a seleção e o local atual.';

  @override
  String get settingsAccentKeywords => 'cor de realce tom';

  @override
  String get settingsAccentSystem => 'Sistema';

  @override
  String get settingsAccentStandard => 'Padrão';

  @override
  String get settingsAccentPurple => 'Roxo';

  @override
  String get settingsAccentPink => 'Rosa';

  @override
  String get settingsAccentRed => 'Vermelho';

  @override
  String get settingsAccentOrange => 'Laranja';

  @override
  String get settingsAccentYellow => 'Amarelo';

  @override
  String get settingsAccentGreen => 'Verde';

  @override
  String get settingsAccentTeal => 'Turquesa';

  @override
  String get settingsAccentGraphite => 'Grafite';

  @override
  String get settingsSectionClipboard => 'Área de transferência';

  @override
  String get settingsSectionPrivacy => 'Privacidade';

  @override
  String get settingsSectionQuickPaste => 'Quick Paste';

  @override
  String get settingsSectionSync => 'Sincronização';

  @override
  String get settingsSectionNotifications => 'Notificações';

  @override
  String get settingsSectionData => 'Dados';

  @override
  String get settingsSectionModules => 'Módulos';

  @override
  String get settingsSectionRules => 'Regras de conteúdo';

  @override
  String get settingsSectionRulesSummary =>
      'Marque, ignore, proteja ou expire clipes automaticamente.';

  @override
  String get settingsSectionQuickAccess => 'Acesso rápido';

  @override
  String get settingsSectionTransforms => 'Transformações de texto';

  @override
  String get settingsGroupApp => 'App';

  @override
  String get settingsGroupCapture => 'Captura';

  @override
  String get settingsGroupPasting => 'Colagem';

  @override
  String get settingsGroupSyncAndData => 'Sincronização e dados';

  @override
  String get settingsGroupExtensions => 'Extensões';

  @override
  String get settingsGroupSupport => 'Suporte';

  @override
  String get pasteQueueSettingsTitle => 'Paste Queue';

  @override
  String get pasteQueueSettingsSummary =>
      'Reúna vários clipes e cole-os em ordem.';

  @override
  String pasteQueuePasted(int position, int total) {
    return 'Colado $position de $total';
  }

  @override
  String pasteQueueCopied(int position, int total) {
    return 'O clipe $position de $total está na área de transferência';
  }

  @override
  String pasteQueuePastedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes colados',
      one: '1 clipe colado',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueCopiedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes estão na área de transferência',
      one: '1 clipe está na área de transferência',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueFinished => 'Fila concluída';

  @override
  String pasteQueueAdded(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Adicionado, $total na fila',
      one: 'Adicionado, 1 na fila',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueNothingToPaste => 'Fila vazia, nada foi colado';

  @override
  String get pasteQueueMixed =>
      'Colar tudo funciona com filas só de texto ou só de arquivos';

  @override
  String get pasteQueueSeveralFiles => 'Cole os arquivos um de cada vez.';

  @override
  String pasteQueueUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes não estão mais disponíveis',
      one: '1 clipe não está mais disponível',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCopyOnlyTitle => 'Colar próximo apenas copia';

  @override
  String get pasteQueueAccessibilityMessage =>
      'Clipe copiado. Permita Acessibilidade para colar automaticamente.';

  @override
  String get pasteQueuePasteUnsupported =>
      'Não foi possível colar automaticamente. O clipe foi copiado.';

  @override
  String get pasteQueueTargetElevated =>
      'Não é possível colar em um app de administrador. O clipe foi copiado.';

  @override
  String get pasteQueueNoTarget =>
      'Nenhum app para colar. O clipe foi copiado.';

  @override
  String get pasteQueueCollectingStarted => 'Coletando clipes';

  @override
  String get pasteQueueCollectingStopped => 'Coleta interrompida';

  @override
  String get pasteQueueFailed =>
      'Não foi possível concluir a ação da Paste Queue';

  @override
  String pasteQueueSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pendentes',
      one: '1 pendente',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueSummaryCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pendentes · Coletando',
      one: '1 pendente · Coletando',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCollectingLabel => 'Coletando';

  @override
  String get pasteQueueFinishedSummary => 'Concluída';

  @override
  String pasteQueueFull(int max) {
    return 'Fila cheia ($max)';
  }

  @override
  String get pasteQueueFullMessage => 'Novos clipes não são mais adicionados.';

  @override
  String get pasteQueueEmptyTitle => 'A Paste Queue está vazia';

  @override
  String get pasteQueueEmptyMessage =>
      'Reúna clipes ou adicione-os do histórico.';

  @override
  String get pasteQueueCollectingEmptyTitle => 'Copie algo para adicioná-lo';

  @override
  String get pasteQueueStartCollecting => 'Começar a coletar';

  @override
  String get pasteQueueStopCollecting => 'Parar de coletar';

  @override
  String get pasteQueueLoadFailed => 'Não foi possível carregar a fila';

  @override
  String get pasteQueuePasteNext => 'Colar próximo';

  @override
  String get pasteQueueCopyNext => 'Copiar próximo';

  @override
  String get pasteQueuePasteAll => 'Colar tudo';

  @override
  String get pasteQueueCopyAll => 'Copiar tudo';

  @override
  String get pasteQueueReverse => 'Inverter ordem';

  @override
  String get pasteQueueStepBack => 'Voltar um passo';

  @override
  String get pasteQueueSkip => 'Pular';

  @override
  String get pasteQueueRemovePasted => 'Remover colados';

  @override
  String get pasteQueueCleared => 'Fila limpa';

  @override
  String get pasteQueueUndo => 'Desfazer';

  @override
  String get pasteQueueStartFresh => 'Começar do zero';

  @override
  String get pasteQueueAppend => 'Acrescentar';

  @override
  String get pasteQueueRestartTitle => 'Começar uma nova coleta?';

  @override
  String get pasteQueueRestartMessage =>
      'Começar do zero remove os clipes colados. Acrescentar os mantém.';

  @override
  String pasteQueueStale(String time) {
    return 'Fila de $time';
  }

  @override
  String get pasteQueueStatusPasted => 'Colado';

  @override
  String get pasteQueueStatusSkipped => 'Pulado';

  @override
  String get pasteQueueStatusUnavailable => 'Não disponível';

  @override
  String get pasteQueueEdited => 'Editado';

  @override
  String get pasteQueueSecret => 'Secreto';

  @override
  String get pasteQueueKindImage => 'Imagem';

  @override
  String get pasteQueueKindFiles => 'Arquivos';

  @override
  String pasteQueueRenderedAt(String time) {
    return 'Gerado às $time';
  }

  @override
  String pasteQueueRowLabel(String position, String content) {
    return 'Clipe $position: $content';
  }

  @override
  String pasteQueueMoved(int position) {
    return 'Movido para a posição $position';
  }

  @override
  String get pasteQueueMoveUp => 'Mover para cima';

  @override
  String get pasteQueueMoveDown => 'Mover para baixo';

  @override
  String get pasteQueueMoveToTop => 'Mover para o início';

  @override
  String get pasteQueueMoveToBottom => 'Mover para o fim';

  @override
  String get pasteQueueReorder => 'Arraste para reordenar';

  @override
  String get pasteQueueMoreActions => 'Mais ações';

  @override
  String get pasteQueuePasteNow => 'Colar agora';

  @override
  String get pasteQueueEdit => 'Editar texto';

  @override
  String get pasteQueueUseOriginal => 'Usar o texto original';

  @override
  String get pasteQueueRemove => 'Remover da fila';

  @override
  String get pasteQueueEditTitle => 'Editar texto da fila';

  @override
  String get pasteQueueEditMessage => 'As alterações valem só para esta fila.';

  @override
  String get pasteQueueShortcutPromptTitle => 'Definir atalhos';

  @override
  String get pasteQueueShortcutPromptMessage =>
      'Reúna e cole sem abrir o CopyPaste.';

  @override
  String get pasteQueueShortcutToggleCollecting => 'Iniciar ou parar a coleta';

  @override
  String get pasteQueueShortcutPasteNextPlain =>
      'Colar próximo como texto simples';

  @override
  String get pasteQueueShortcutDescription =>
      'Um atalho global que funciona em qualquer app.';

  @override
  String get pasteQueueShortcutHeldByApp =>
      'Outro atalho do CopyPaste usa esta combinação. O anterior foi mantido.';

  @override
  String get pasteQueueShortcutInUse => 'Outro app usa esta combinação.';

  @override
  String get pasteQueueShortcutRejected =>
      'O sistema recusou esta combinação. A anterior foi mantida.';

  @override
  String get pasteQueueShortcutAltGr =>
      'Ctrl+Alt digita caracteres em muitos layouts. Escolha outra.';

  @override
  String get pasteQueueShortcutUnavailable =>
      'Atalhos globais não estão disponíveis nesta sessão.';

  @override
  String get pasteQueueShortcutFailed =>
      'Não foi possível definir este atalho.';

  @override
  String get pasteQueueEnableTitle => 'Ativar a Paste Queue';

  @override
  String get pasteQueueEnableDescription =>
      'Quando desativada, os atalhos e a coleta param.';

  @override
  String get pasteQueuePasteNextStyleTitle => 'Colar próximo faz';

  @override
  String get pasteQueuePasteIntoApp => 'Colar no app em primeiro plano';

  @override
  String get pasteQueueClipboardOnly => 'Só na área de transferência';

  @override
  String get pasteQueueInsertTitle => 'Novos clipes vão para';

  @override
  String get pasteQueueInsertEnd => 'Fim (primeiro a entrar, primeiro a sair)';

  @override
  String get pasteQueueInsertStart =>
      'Início (último a entrar, primeiro a sair)';

  @override
  String get pasteQueueEndBehaviorTitle => 'Depois do último clipe';

  @override
  String get pasteQueueEndStop => 'Parar';

  @override
  String get pasteQueueEndLoop => 'Recomeçar';

  @override
  String get pasteQueueEndKeepLast => 'Continuar colando o último';

  @override
  String get pasteQueueSeparatorTitle => 'Separador de Colar tudo';

  @override
  String get pasteQueueSeparatorDescription =>
      'Colocado entre os clipes ao colar todos de uma vez.';

  @override
  String get pasteQueueSeparatorNewLine => 'Nova linha';

  @override
  String get pasteQueueSeparatorBlankLine => 'Linha em branco';

  @override
  String get pasteQueueSeparatorTab => 'Tabulação';

  @override
  String get pasteQueueSeparatorSpace => 'Espaço';

  @override
  String get pasteQueueSeparatorComma => 'Vírgula';

  @override
  String get pasteQueueSeparatorCommaSpace => 'Vírgula e espaço';

  @override
  String get pasteQueueSeparatorNone => 'Nenhum';

  @override
  String get pasteQueueSeparatorCustom => 'Personalizado';

  @override
  String get pasteQueueCustomSeparatorPlaceholder =>
      'Até 32 caracteres; \\n e \\t permitidos';

  @override
  String get pasteQueuePlainTextTitle => 'Sempre colar como texto simples';

  @override
  String get pasteQueueIdleStopTitle => 'Parar de coletar após';

  @override
  String get pasteQueueIdleStopDescription => 'Tempo sem novos clipes.';

  @override
  String pasteQueueIdleMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get pasteQueueIdleNever => 'Nunca';

  @override
  String get pasteQueueMaxEntriesTitle => 'Limite de tamanho da fila';

  @override
  String get pasteQueueMaxEntriesDescription =>
      'Quando cheia, novos clipes não são adicionados.';

  @override
  String get pasteQueueRestoreTitle =>
      'Restaurar a área de transferência anterior ao terminar';

  @override
  String get pasteQueueSettingsKeywords =>
      'paste queue fila coletar ordem atalho separador';

  @override
  String get settingsSectionAbout => 'Sobre';

  @override
  String get settingsModulesDescription =>
      'Recursos opcionais para o CopyPaste.';

  @override
  String get settingsQuickPasteDescription =>
      'Abra o histórico da área de transferência de qualquer app.';

  @override
  String get settingsUnavailableTitle =>
      'As configurações não estão disponíveis';

  @override
  String get settingsNoResultsTitle => 'Nenhuma configuração encontrada';

  @override
  String get settingsNoResultsMessage => 'Tente outra busca.';

  @override
  String get settingsAttentionTitle => 'As configurações precisam de atenção';

  @override
  String get settingsSearchPlaceholder => 'Buscar configurações';

  @override
  String get settingsBackToSettings => 'Voltar para Configurações';

  @override
  String get settingsStartOnBootTitle => 'Iniciar com o dispositivo';

  @override
  String get settingsStartAtLoginTitle => 'Abrir ao iniciar sessão';

  @override
  String get settingsStartupSearchDescription =>
      'Iniciar o CopyPaste automaticamente.';

  @override
  String get settingsStartupKeywords =>
      'inicialização sessão iniciar abrir automaticamente startup login boot launch automatically autostart';

  @override
  String get settingsStartupWindowsApproval =>
      'Desativado no Gerenciador de Tarefas. Ative o CopyPaste em Configurações → Aplicativos → Inicialização.';

  @override
  String get settingsStartupMacApproval =>
      'Permita o CopyPaste em Ajustes do Sistema → Geral → Itens de Início.';

  @override
  String get settingsStartupUnavailable =>
      'A inicialização automática não está disponível nesta instalação.';

  @override
  String get settingsStartupAndroidDescription =>
      'Retoma os serviços em segundo plano após reiniciar.';

  @override
  String get settingsShowInDock => 'Mostrar no Dock';

  @override
  String get settingsShowInTaskbar => 'Mostrar na barra de tarefas';

  @override
  String get settingsTaskbarVisibilityDescription =>
      'Mostrar o ícone do app para alternar entre janelas.';

  @override
  String get settingsTaskbarVisibilityKeywords =>
      'dock barra tarefas ícone app visibilidade dock taskbar application icon visibility';

  @override
  String get settingsShowInMenuBar => 'Mostrar na barra de menus';

  @override
  String get settingsShowInSystemTray => 'Mostrar na bandeja do sistema';

  @override
  String get settingsTrayVisibilityDescription =>
      'Mostrar acesso rápido ao CopyPaste e aos controles de captura.';

  @override
  String get settingsTrayVisibilityKeywords =>
      'bandeja barra menus status ícone visibilidade tray menu bar menubar status icon visibility';

  @override
  String get settingsLightweightModeTitle => 'Modo leve';

  @override
  String get settingsLightweightModeDescription =>
      'Fechar a janela encerra tudo, menos a captura e a sincronização.';

  @override
  String get settingsLightweightModeKeywords =>
      'leve fechar sair segundo plano memória lightweight close quit background memory';

  @override
  String get settingsModulesSearchDescription =>
      'Instale, atualize e remova módulos opcionais.';

  @override
  String get settingsModulesKeywords =>
      'recursos comandos extensões features commands extensions';

  @override
  String get settingsAndroidCaptureTitle =>
      'Captura em segundo plano no Android';

  @override
  String get settingsAndroidCaptureSearchDescription =>
      'Captura completa ou limitada com configuração via Shizuku ou ADB.';

  @override
  String get settingsAndroidCaptureKeywords =>
      'segundo plano permissões configuração background permissions setup';

  @override
  String get settingsAndroidCaptureDescription =>
      'Modo Completo ou Limitado e configuração única com Shizuku ou ADB.';

  @override
  String get settingsOpenSetup => 'Abrir configuração';

  @override
  String get settingsSaveScreenshotsTitle => 'Salvar capturas de tela';

  @override
  String get settingsSaveScreenshotsSearchDescription =>
      'Salvar automaticamente novas capturas de tela do Android no Histórico.';

  @override
  String get settingsSaveScreenshotsKeywords =>
      'imagens fotos captura permissões images photos capture permissions';

  @override
  String get settingsSaveScreenshotsDescription =>
      'Adicionar automaticamente novas capturas de tela ao Histórico.';

  @override
  String get settingsScreenshotAccessTitle => 'Acesso às capturas de tela';

  @override
  String get settingsScreenshotAccessDescription =>
      'Necessário para salvar capturas de tela em segundo plano.';

  @override
  String get settingsAllowAccess => 'Permitir acesso';

  @override
  String get settingsScreenshotCaptureStoppedTitle =>
      'O salvamento de capturas de tela não está em execução';

  @override
  String get settingsScreenshotCaptureStoppedMessage =>
      'Novas capturas de tela não estão sendo salvas. Retome a captura para iniciar o serviço novamente.';

  @override
  String get settingsResumeCapture => 'Retomar captura';

  @override
  String get settingsClipboardCaptureTitle =>
      'Captura da área de transferência';

  @override
  String get settingsClipboardCaptureSearchDescription =>
      'Pausar ou retomar a captura da área de transferência.';

  @override
  String get settingsPasteAccessSearchDescription =>
      'Permita que o CopyPaste guarde cópias de outros apps.';

  @override
  String get settingsCaptureStateUnavailable => 'Estado indisponível';

  @override
  String get settingsCaptureStoppedTitle => 'A captura não está em execução';

  @override
  String get settingsCaptureStoppedMessage =>
      'No momento, o CopyPaste não está recebendo alterações da área de transferência neste dispositivo.';

  @override
  String get settingsLinuxClipboardAccessTitle =>
      'Acesso à área de transferência';

  @override
  String get settingsLinuxClipboardAccessReady => 'Pronto.';

  @override
  String get settingsCaptureCheckAgain => 'Verificar novamente';

  @override
  String get settingsRetentionTitle => 'Retenção';

  @override
  String get settingsRetentionDescription =>
      'Remover automaticamente os clipes antigos não fixados.';

  @override
  String get settingsRetentionForever => 'Manter para sempre';

  @override
  String settingsRetentionForeverQuotaHint(String quota) {
    return 'Os clipes não fixados só são removidos além de $quota.';
  }

  @override
  String settingsRetentionForeverLimitsHint(String quota, String items) {
    return 'Os clipes não fixados só são removidos além de $quota ou $items.';
  }

  @override
  String get settingsHistoryLimitTitle => 'Limite de clipes';

  @override
  String get settingsHistoryLimitDescription =>
      'Número máximo de clipes mantidos no histórico.';

  @override
  String get settingsHistoryLimitKeywords =>
      'clipes quantidade máximo items count clips maximum';

  @override
  String get settingsHistoryLimitNone => 'Sem limite';

  @override
  String settingsHistoryLimitItems(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString clipes',
      many: '$countString clipes',
      one: '$countString clipe',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageQuotaTitle => 'Cota de armazenamento';

  @override
  String get settingsStorageQuotaDescription =>
      'Armazenamento local máximo usado pelo histórico não fixado.';

  @override
  String get settingsStorageQuotaKeywords =>
      'disco espaço limite disk space limit';

  @override
  String get settingsMaxFileSizeTitle => 'Tamanho máximo de arquivo';

  @override
  String get settingsMaxFileSizeSearchDescription =>
      'Limite para adicionar e baixar arquivos.';

  @override
  String get settingsMaxFileSizeKeywords =>
      'importar baixar transferência tamanho limite import download transfer size limit';

  @override
  String get settingsMaxFileSizeDescription =>
      'Maior arquivo que você pode adicionar ou baixar.';

  @override
  String get settingsFileStorageTitle => 'Armazenamento de arquivos';

  @override
  String get settingsFileStorageDescription =>
      'Um link precisa do arquivo original; uma cópia mantém o seu.';

  @override
  String get settingsFileStorageKeywords =>
      'arquivos cópia link original manter armazenar offline files copy link original keep store offline';

  @override
  String get settingsFileStorageLink => 'Link para o original';

  @override
  String get settingsFileStorageCopy => 'Manter uma cópia';

  @override
  String get settingsSaveFolderTitle => 'Salvar arquivos em';

  @override
  String get settingsSaveFolderAsk => 'Perguntar sempre';

  @override
  String get settingsSaveFolderAskAction => 'Perguntar sempre';

  @override
  String get settingsSaveFolderChooseAction => 'Escolher pasta';

  @override
  String get settingsSaveFolderSearchDescription =>
      'Pasta para arquivos baixados.';

  @override
  String get settingsSaveFolderKeywords =>
      'download pasta destino diretório salvar local download folder destination directory save location';

  @override
  String get settingsAutoDownloadTitle => 'Baixar arquivos recebidos';

  @override
  String get settingsAutoDownloadDescription =>
      'Salva os arquivos de outros dispositivos enquanto estiverem online.';

  @override
  String get settingsAutoDownloadNeedsFolder =>
      'Escolha primeiro uma pasta para salvar arquivos.';

  @override
  String get settingsAutoDownloadKeywords =>
      'automático baixar receber sincronizar arquivos automatic download receive sync files';

  @override
  String get settingsHistoryFilesTitle => 'Arquivos do histórico';

  @override
  String get settingsHistoryFilesSearchDescription =>
      'Exportar o histórico, criar backups ou restaurar um backup.';

  @override
  String get settingsHistoryFilesKeywords =>
      'texto criptografado backup dados text encrypted backup data';

  @override
  String get settingsExportTextTitle => 'Exportar histórico de texto';

  @override
  String get settingsExportTextDescription =>
      'Salve os clipes de texto em um arquivo JSON.';

  @override
  String get settingsExportAction => 'Exportar';

  @override
  String get settingsBackupTitle => 'Backup criptografado';

  @override
  String get settingsBackupDescription =>
      'Salve todo o histórico local deste dispositivo.';

  @override
  String get settingsCreateBackupAction => 'Backup';

  @override
  String get settingsRestoreTitle => 'Restaurar backup';

  @override
  String get settingsRestoreDescription =>
      'Substitua o histórico local por um backup criptografado.';

  @override
  String get settingsRestoreAction => 'Restaurar';

  @override
  String get settingsRestoreDialogTitle => 'Substituir o histórico local?';

  @override
  String get settingsRestoreDialogMessage =>
      'O backup substitui o histórico deste dispositivo. As configurações são mantidas.';

  @override
  String get settingsClearHistoryTitle => 'Limpar histórico';

  @override
  String get settingsClearHistoryDescription =>
      'Exclui todos os clipes não fixados.';

  @override
  String get settingsRestoreFailed => 'Não foi possível restaurar o backup.';

  @override
  String get settingsImportHistoryTitle => 'Importar histórico';

  @override
  String get settingsImportHistoryDescription =>
      'Adicione clipes de outro app de área de transferência ou de uma exportação.';

  @override
  String get settingsImportHistoryAndroidDescription =>
      'Adicione clipes de uma exportação de texto do CopyPaste.';

  @override
  String get settingsImportAction => 'Importar';

  @override
  String get historyImportChooseFile => 'Escolher arquivo…';

  @override
  String get historyImportNoSources =>
      'Nenhum outro app de área de transferência encontrado';

  @override
  String get historyImportReading => 'Lendo clipes…';

  @override
  String historyImportClipCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString clipes',
      many: '$countString clipes',
      one: '$countString clipe',
    );
    return '$_temp0';
  }

  @override
  String get historyImportNothing => 'Nenhum clipe para importar';

  @override
  String historyImportProgress(int processed, int total) {
    final intl.NumberFormat processedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String processedString = processedNumberFormat.format(processed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$processedString de $totalString';
  }

  @override
  String get historyImportFailed => 'Não foi possível importar o histórico';

  @override
  String get historyImportNotFound =>
      'Esse histórico da área de transferência não foi encontrado.';

  @override
  String get historyImportUnsupported =>
      'O CopyPaste não pode importar este arquivo.';

  @override
  String get historyImportPermission =>
      'Permita que o CopyPaste leia dados de outros apps e tente novamente.';

  @override
  String get historyImportFileType => 'Histórico da área de transferência';

  @override
  String get settingsPortableBackupTitle => 'Backup portátil';

  @override
  String get settingsPortableBackupDescription =>
      'Protegido por senha; restaura em qualquer dispositivo.';

  @override
  String get settingsPortableBackupKeywords =>
      'portátil senha mover transferir novo dispositivo restaurar agendar portable passphrase move transfer new device restore schedule';

  @override
  String get settingsPortableRestoreTitle => 'Restaurar backup portátil';

  @override
  String get settingsPortableRestoreDescription =>
      'Adiciona a este dispositivo os clipes de um backup portátil.';

  @override
  String get settingsPortableBackupDialogTitle =>
      'Defina uma senha para o backup';

  @override
  String get settingsPortableBackupDialogMessage =>
      'Ela é necessária para restaurar e não pode ser recuperada.';

  @override
  String get settingsPortableRestoreDialogTitle => 'Digite a senha do backup';

  @override
  String get settingsPassphraseField => 'Senha';

  @override
  String get settingsPassphraseRepeatField => 'Repita a senha';

  @override
  String get settingsPassphraseMismatch => 'As senhas não coincidem.';

  @override
  String get settingsPortableBackupFailed =>
      'Não foi possível criar o backup portátil.';

  @override
  String get settingsPortableRestoreFailed =>
      'Não foi possível restaurar o backup portátil.';

  @override
  String get settingsPortableWrongPassphrase => 'A senha não abre este backup.';

  @override
  String get settingsPortableDamaged => 'O arquivo de backup está danificado.';

  @override
  String get settingsPortableNotBackup =>
      'Não é um backup portátil do CopyPaste.';

  @override
  String get settingsPortableNewer =>
      'Criado por um CopyPaste mais recente. Atualize para restaurar.';

  @override
  String settingsPortableRestoreDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString itens adicionados',
      many: '$countString itens adicionados',
      one: '$countString item adicionado',
      zero: 'Nada novo para adicionar',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackupScheduleTitle => 'Backups agendados';

  @override
  String get settingsBackupScheduleDescription =>
      'Backups portáteis na pasta que você escolher.';

  @override
  String settingsBackupScheduleLast(String date) {
    return 'Último backup: $date';
  }

  @override
  String get settingsBackupScheduleNoneYet => 'Nenhum backup ainda';

  @override
  String get settingsBackupScheduleFailed =>
      'O último backup falhou. Verifique a pasta.';

  @override
  String get settingsBackupIntervalOff => 'Desativado';

  @override
  String get settingsBackupIntervalDaily => 'Diário';

  @override
  String get settingsBackupIntervalWeekly => 'Semanal';

  @override
  String get settingsBackupFolderTitle => 'Pasta de backups';

  @override
  String get settingsBackupKeepTitle => 'Cópias mantidas';

  @override
  String get settingsBackupKeepDescription =>
      'Cópias agendadas mais antigas são excluídas.';

  @override
  String get settingsBackupScheduleDialogTitle => 'Ativar backups agendados';

  @override
  String get settingsBackupScheduleDialogMessage =>
      'As cópias usam esta senha. Ela é necessária para restaurar.';

  @override
  String get settingsBackupScheduleAction => 'Ativar';

  @override
  String get settingsSyncSwitchTitle => 'Sincronização';

  @override
  String get settingsSyncSwitchDescription =>
      'Sincroniza o histórico com dispositivos pareados.';

  @override
  String get settingsSyncSearchDescription =>
      'Sincronização com dispositivos pareados.';

  @override
  String get settingsInstantClipboardTitle =>
      'Área de transferência instantânea';

  @override
  String get settingsInstantClipboardSearchDescription =>
      'Copiar automaticamente novos clipes de outros dispositivos.';

  @override
  String get settingsInstantClipboardKeywords =>
      'automático copiar colar sincronização recebido automatic copy paste sync received';

  @override
  String get settingsInstantClipboardDescription =>
      'Copia clipes novos de outros dispositivos para esta área de transferência.';

  @override
  String get settingsLanVisibilityTitle => 'Visibilidade na rede local';

  @override
  String get settingsLanVisibilityDescription =>
      'Permitir que dispositivos próximos encontrem este dispositivo.';

  @override
  String get settingsLanVisibilityKeywords =>
      'rede local descoberta LAN local network discovery';

  @override
  String get settingsAwayTitle => 'Fora de casa';

  @override
  String get settingsAwayDescription =>
      'Como sincronizar dispositivos em redes diferentes.';

  @override
  String get settingsAwayKeywords =>
      'fora casa internet remoto rede retransmissão nuvem roteador away internet remote network relay cloud router';

  @override
  String get settingsRelayTitle => 'Seu servidor de retransmissão';

  @override
  String get settingsRelayDescription =>
      'Um pequeno servidor que você mantém. Cole o endereço ou link.';

  @override
  String get settingsRelayKeywords =>
      'retransmissão servidor remoto internet rede relay server remote internet network websocket';

  @override
  String get settingsRelayPlaceholder => 'wss://relay.example.com';

  @override
  String get settingsRelayConnecting =>
      'Conectando ao servidor de retransmissão…';

  @override
  String get settingsRelayConnected =>
      'Conectado ao servidor de retransmissão.';

  @override
  String get settingsRelayUnauthorized =>
      'O servidor de retransmissão recusou o token de acesso.';

  @override
  String get settingsRelayUnreachable =>
      'Não é possível contatar o servidor de retransmissão.';

  @override
  String get settingsRelayTest => 'Testar';

  @override
  String get settingsRelayScan => 'Ler código QR';

  @override
  String get settingsRelayTesting => 'Testando o servidor de retransmissão…';

  @override
  String get settingsRelayWorks => 'O servidor de retransmissão funciona.';

  @override
  String get settingsRelayInvalid =>
      'Digite um endereço wss:// ou um link de retransmissão.';

  @override
  String get settingsRelayInsecure =>
      'Use wss:// para um servidor fora da sua rede.';

  @override
  String get settingsRelayScanInvalid =>
      'Esse código QR não é um link de retransmissão.';

  @override
  String get settingsRelayScanUnavailable =>
      'Não foi possível abrir o leitor. Cole o endereço.';

  @override
  String get settingsRelayOfferTitle =>
      'Seu outro dispositivo usa um servidor de retransmissão';

  @override
  String get settingsRelayLinkTitle => 'Servidor de retransmissão encontrado';

  @override
  String settingsRelayProposalMessage(String host) {
    return 'Usar $host para sincronizar neste dispositivo?';
  }

  @override
  String get settingsRelayProposalUse => 'Usar servidor';

  @override
  String get settingsCloudModuleTitle => 'Módulo de nuvem';

  @override
  String get settingsCloudModuleDescription =>
      'Sincroniza pelo seu Supabase, mesmo com dispositivos offline.';

  @override
  String get settingsCloudModuleKeywords =>
      'nuvem supabase módulo internet offline cloud supabase module internet offline';

  @override
  String get settingsCloudModuleOpen => 'Abrir módulos';

  @override
  String get settingsPortMappingTitle =>
      'Redirecionamento de porta do roteador';

  @override
  String get settingsPortMappingDescription =>
      'Pede ao roteador (UPnP) para abrir uma porta por instantes para a sincronização direta.';

  @override
  String get settingsPortMappingKeywords =>
      'roteador porta redirecionamento direta router port mapping upnp nat forwarding direct';

  @override
  String get settingsExcludedAppsTitle => 'Apps ignorados';

  @override
  String get settingsExcludedAppsSearchDescription =>
      'Não capturar automaticamente de apps ignorados.';

  @override
  String get settingsExcludedAppsKeywords =>
      'privacidade app identificadores ignorados privacy app identifiers';

  @override
  String get settingsExcludedAppsDesktopDescription =>
      'Ignora a captura automática destes apps.';

  @override
  String get settingsExcludedAppsAndroidDescription =>
      'A captura por Acessibilidade ignora estes apps; os outros métodos pausam.';

  @override
  String get settingsExcludedAppsUnsupportedDescription =>
      'Disponível no macOS, Windows, Android e Linux.';

  @override
  String get settingsExcludedAppsAdd => 'Adicionar';

  @override
  String get settingsExcludedAppsEmpty => 'Nenhum app está sendo ignorado.';

  @override
  String settingsExcludedAppsRemove(String app) {
    return 'Remover $app';
  }

  @override
  String get applicationPickerSearch => 'Pesquisar apps';

  @override
  String get applicationPickerEmpty => 'Nenhum app encontrado';

  @override
  String get settingsSkipSecretTitle => 'Ignorar conteúdo secreto';

  @override
  String get settingsSkipSecretDescription =>
      'Não salva clipes que os apps marcam como secretos.';

  @override
  String get settingsSkipSecretKeywords =>
      'segredo senha sensível oculto spoiler secret password sensitive concealed spoiler';

  @override
  String get settingsSecretUnlockTitle => 'Verificar para ver segredos';

  @override
  String get settingsSecretUnlockDescription =>
      'Quando clipes secretos pedem sua digital ou senha.';

  @override
  String get settingsSecretUnlockKeywords =>
      'secreto senha digital biometria desbloquear verificar bloquear secret password fingerprint touch id biometrics unlock verify lock';

  @override
  String get settingsSecretUnlockAlways => 'Sempre';

  @override
  String get settingsSecretUnlockSession => 'Uma vez por sessão';

  @override
  String settingsSecretUnlockMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Por $count minutos',
      one: 'Por 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get settingsSecretUnlockOneHour => 'Por 1 hora';

  @override
  String get settingsSecretUnlockNever => 'Nunca';

  @override
  String get settingsAppLockTitle => 'Bloqueio do app';

  @override
  String get settingsAppLockDescription =>
      'Quando o CopyPaste pede sua digital ou senha ao abrir.';

  @override
  String get settingsAppLockKeywords =>
      'app bloqueio senha digital biometria abrir proteger app lock password fingerprint touch id windows hello biometrics open protect';

  @override
  String get settingsAppLockOff => 'Desativado';

  @override
  String get settingsAppLockImmediately => 'Sempre';

  @override
  String settingsAppLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Após $count minutos',
      one: 'Após 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get settingsAppLockAfterOneHour => 'Após 1 hora';

  @override
  String get settingsSkipTransientTitle => 'Ignorar conteúdo temporário';

  @override
  String get settingsSkipTransientDescription =>
      'Não salva clipes que os apps marcam como temporários.';

  @override
  String get settingsSkipTransientKeywords =>
      'transitório temporário privacidade transient temporary privacy';

  @override
  String get settingsBlockScreenshotsTitle => 'Bloquear capturas de tela';

  @override
  String get settingsBlockScreenshotsDescription =>
      'Impedir capturas e gravações da tela do CopyPaste.';

  @override
  String get settingsBlockScreenshotsUnsupported =>
      'O bloqueio de capturas de tela não está disponível nesta plataforma.';

  @override
  String get settingsBlockScreenshotsKeywords =>
      'privacidade tela captura proteção pareamento qr segurança código privacy screen capture protection pairing qr security code';

  @override
  String get settingsNotifyOnCopyTitle => 'Notificar ao copiar';

  @override
  String get settingsNotifyOnCopyDescription =>
      'Mostrar uma notificação após uma captura em segundo plano.';

  @override
  String get settingsNotificationPreviewTitle =>
      'Mostrar conteúdo da área de transferência';

  @override
  String get settingsNotificationPreviewDescription =>
      'Incluir uma prévia do clipe nas notificações de cópia.';

  @override
  String get settingsNotificationPreviewKeywords =>
      'notificação prévia texto imagem privacidade notification preview text image privacy';

  @override
  String get settingsSoundOnCopyTitle => 'Som ao copiar';

  @override
  String get settingsSoundOnCopyDescription =>
      'Reproduzir o retorno do sistema após uma captura bem-sucedida.';

  @override
  String get settingsVersionTitle => 'Versão';

  @override
  String get settingsVersionUnavailable => 'Indisponível';

  @override
  String get settingsUpdatesTitle => 'Atualizações do app';

  @override
  String get settingsUpdatesSearchDescription =>
      'Verificar e instalar atualizações do CopyPaste.';

  @override
  String get settingsUpdatesKeywords =>
      'versão github lançamento version github release';

  @override
  String get settingsUpdateChecking => 'Verificando atualizações.';

  @override
  String get settingsUpdateUpToDate => 'O CopyPaste está atualizado.';

  @override
  String settingsUpdateVersionUpToDate(String version) {
    return 'A versão $version está atualizada.';
  }

  @override
  String settingsUpdateVersion(String version) {
    return 'Versão $version';
  }

  @override
  String settingsUpdateAvailable(String available, String current) {
    return 'A versão $available está disponível. Este dispositivo tem a versão $current.';
  }

  @override
  String settingsUpdateDownloading(String version, int percent) {
    return 'Baixando a versão $version · $percent%.';
  }

  @override
  String get settingsUpdatePreparingModules =>
      'Preparando as atualizações dos módulos instalados.';

  @override
  String settingsUpdateInstalling(String version) {
    return 'Instalando a versão $version.';
  }

  @override
  String get settingsUpdateNeedsAttention =>
      'As atualizações do app precisam de atenção.';

  @override
  String get settingsUpdateNowAction => 'Atualizar agora';

  @override
  String get settingsUpdateOpenReleaseAction => 'Abrir página da versão';

  @override
  String get settingsUpdateCheckingAction => 'Verificando';

  @override
  String get settingsUpdateDownloadingAction => 'Baixando';

  @override
  String get settingsUpdateInstallingAction => 'Instalando';

  @override
  String get settingsUpdateRestartAction => 'Reiniciar o CopyPaste';

  @override
  String get settingsUpdateCheckAgainAction => 'Verificar novamente';

  @override
  String get settingsUpdateCheckAction => 'Verificar agora';

  @override
  String get settingsUpdateNoneTitle => 'Nenhuma atualização disponível';

  @override
  String get settingsUpdateAvailableTitle => 'Atualização disponível';

  @override
  String get settingsUpdateUnavailableTitle => 'Atualização indisponível';

  @override
  String get settingsUpdateUnavailableMessage =>
      'Esta instalação não pode ser atualizada automaticamente.';

  @override
  String get settingsUpdateCheckFailedTitle =>
      'Falha ao verificar atualizações';

  @override
  String get settingsQuickPasteSetupTitle => 'Configurar o Quick Paste';

  @override
  String get settingsQuickPasteSetupMessage =>
      'Ative o complemento assinado para GNOME ou KDE e permita o controle do teclado para voltar ao app anterior.';

  @override
  String get settingsQuickPasteDesktopIntegration =>
      'Integração com a área de trabalho';

  @override
  String get settingsQuickPasteAllowKeyboard => 'Permitir controle do teclado';

  @override
  String get settingsQuickPasteCheckAgain => 'Verificar novamente';

  @override
  String get settingsQuickPasteUnavailableTitle =>
      'O Quick Paste não está disponível';

  @override
  String get settingsQuickPasteUnavailableMessage =>
      'Este dispositivo não oferece a janela do Quick Paste.';

  @override
  String get settingsQuickPasteShortcutTitle => 'Abrir o Quick Paste';

  @override
  String get settingsQuickPasteShortcutSearchDescription =>
      'Configurar o atalho global do Quick Paste.';

  @override
  String get settingsQuickPasteShortcutKeywords =>
      'teclado atalho tecla keyboard hotkey';

  @override
  String get settingsQuickPasteShortcutDescription =>
      'Funciona enquanto o CopyPaste roda em segundo plano.';

  @override
  String settingsQuickPasteRegisteredShortcut(String shortcut) {
    return 'Atalho registrado: $shortcut';
  }

  @override
  String get settingsAutoPasteTitle => 'Colar automaticamente';

  @override
  String get settingsAutoPasteSearchDescription =>
      'Colar o clipe selecionado no app anterior.';

  @override
  String get settingsAutoPasteKeywords =>
      'acessibilidade automático accessibility automatic';

  @override
  String get settingsAutoPasteDescription =>
      'Ao selecionar um clipe, o CopyPaste volta ao app anterior e cola o clipe.';

  @override
  String get settingsMaskPasswordFieldsTitle =>
      'Ocultar pré-visualizações em campos de senha';

  @override
  String get settingsMaskPasswordFieldsDescription =>
      'Oculta os clipes enquanto um campo de senha está em foco.';

  @override
  String get settingsQuickPasteQueueTabTitle => 'Aba Fila';

  @override
  String get settingsQuickPasteQueueTabDescription =>
      'Mostra a Paste Queue no Quick Paste.';

  @override
  String get settingsQuickPastePlacementTitle => 'Abrir em';

  @override
  String get settingsQuickPastePlacementDescription =>
      'Onde o Quick Paste aparece.';

  @override
  String get settingsQuickPastePlacementCaret => 'Cursor de texto';

  @override
  String get settingsQuickPastePlacementPointer => 'Ponteiro do mouse';

  @override
  String get settingsQuickPastePlacementCenter => 'Centro da tela';

  @override
  String get settingsAccessibilityRequiredTitle =>
      'É necessária a permissão de Acessibilidade';

  @override
  String get settingsAccessibilityRequiredMessage =>
      'Até que a permissão seja concedida, selecionar um clipe apenas o copia, sem colar.';

  @override
  String get settingsQuickPasteAttentionTitle =>
      'O Quick Paste precisa de atenção';

  @override
  String get settingsShortcutRecording => 'Pressione o atalho…';

  @override
  String get settingsShortcutNotSet => 'Não definido';

  @override
  String get settingsShortcutReset => 'Redefinir atalho';

  @override
  String settingsRetentionDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      many: '$count dias',
      one: '$count dia',
    );
    return '$_temp0';
  }

  @override
  String get devicesUnavailableTitle => 'Os dispositivos não estão disponíveis';

  @override
  String get devicesNearbyTitle => 'Dispositivos próximos';

  @override
  String get devicesScan => 'Procurar';

  @override
  String get devicesScanInvalidTitle => 'Código QR incorreto';

  @override
  String get devicesScanning => 'Procurando…';

  @override
  String get devicesNoneNearby => 'Nenhum dispositivo próximo';

  @override
  String get devicesThisDevice => 'Este dispositivo';

  @override
  String get devicesTrusted => 'Confiável';

  @override
  String get devicesConnect => 'Parear';

  @override
  String devicesCardPing(String ping) {
    return 'Ping: $ping';
  }

  @override
  String devicesCardPingStacked(String ping) {
    return 'Ping:\n$ping';
  }

  @override
  String get devicesRenameDialogTitle => 'Renomear este dispositivo';

  @override
  String get devicesNamePlaceholder => 'Nome do dispositivo';

  @override
  String get devicesRenameFailed =>
      'Não foi possível salvar o nome do dispositivo.';

  @override
  String get devicesActionFailedMessage =>
      'Não foi possível concluir a ação no dispositivo.';

  @override
  String get devicesCloseDetails => 'Fechar detalhes do dispositivo';

  @override
  String get devicesDetailType => 'Tipo de dispositivo';

  @override
  String get devicesDetailOperatingSystem => 'Sistema operacional';

  @override
  String get devicesDetailModel => 'Modelo';

  @override
  String get devicesDetailAppVersion => 'Versão do CopyPaste';

  @override
  String get devicesDetailProtocolVersion => 'Versão do protocolo';

  @override
  String get devicesDetailStatus => 'Status';

  @override
  String get devicesDetailPing => 'Ping';

  @override
  String get devicesDetailMeasured => 'Medido em';

  @override
  String get devicesDetailLastSeen => 'Visto por último';

  @override
  String get devicesDetailLanEndpoint => 'Endereço na rede local';

  @override
  String get devicesDetailDeviceId => 'ID do dispositivo';

  @override
  String get devicesDetailPairingId => 'ID do pareamento';

  @override
  String get devicesDetailProfileProvenance => 'Origem do perfil';

  @override
  String get devicesDetailProfileTrust => 'Confiabilidade do perfil';

  @override
  String get devicesDetailProfileUpdated => 'Perfil atualizado em';

  @override
  String get devicesDetailAdvanced => 'Avançado';

  @override
  String get devicesValueUnavailable => 'Indisponível';

  @override
  String get devicesRenameDevice => 'Renomear dispositivo';

  @override
  String get devicesSyncNow => 'Sincronizar agora';

  @override
  String get devicesSyncTitle => 'Sincronização';

  @override
  String get devicesSyncDescription => 'Desativar mantém os clipes já salvos.';

  @override
  String get devicesSyncThisDevice => 'Sincronizar este dispositivo';

  @override
  String get devicesSyncPeer => 'Sincronizar com este dispositivo';

  @override
  String get devicesSyncPause => 'Pausar a sincronização automática';

  @override
  String get devicesSyncText => 'Texto';

  @override
  String get devicesSyncImages => 'Imagens';

  @override
  String get devicesSyncFiles => 'Arquivos';

  @override
  String get devicesSyncAfterFirstSync =>
      'As configurações aparecem após a primeira sincronização com este dispositivo.';

  @override
  String get devicesLocal => 'Local';

  @override
  String get devicesTrustAuthenticated => 'Autenticado';

  @override
  String get devicesTrustUnverified => 'Não verificado';

  @override
  String get devicesProvenanceSelfReported => 'Informado pelo dispositivo';

  @override
  String get devicesProvenanceObserved => 'Observado';

  @override
  String get devicesProvenanceMeasured => 'Medido';

  @override
  String get devicesConnectionOnline => 'On-line';

  @override
  String get devicesConnectionOffline => 'Off-line';

  @override
  String get devicesConnectionVisible => 'Visível';

  @override
  String get devicesConnectionNotSeen => 'Não visto';

  @override
  String get devicesConnectionUnknown => 'Desconhecido';

  @override
  String get devicesPingUnavailable => '— ms';

  @override
  String get devicesPingUnderOneMillisecond => '<1 ms';

  @override
  String devicesPingMilliseconds(int milliseconds) {
    return '$milliseconds ms';
  }

  @override
  String get devicesClassDesktop => 'Computador de mesa';

  @override
  String get devicesClassLaptop => 'Notebook';

  @override
  String get devicesClassPhone => 'Celular';

  @override
  String get devicesClassTablet => 'Tablet';

  @override
  String get devicesClassUnknown => 'Dispositivo';

  @override
  String get devicesUnknownOs => 'SO desconhecido';

  @override
  String get devicesAddDevice => 'Adicionar dispositivo';

  @override
  String get devicesScanQr => 'Escanear QR';

  @override
  String get devicesEnterCode => 'Inserir código';

  @override
  String get devicesScannerUnavailableTitle => 'Leitor indisponível';

  @override
  String get devicesActionFailedTitle => 'Falha na ação';

  @override
  String get devicesRefreshFailedTitle => 'Falha ao atualizar os dispositivos';

  @override
  String get devicesNearbyPairingUnavailable =>
      'O pareamento com dispositivos próximos não está disponível.';

  @override
  String get devicesNearbyPairingUnavailableUseAddDevice =>
      'O pareamento com dispositivos próximos não está disponível. Use Adicionar dispositivo para mostrar um código de pareamento.';

  @override
  String get pairingTitle => 'Pareamento';

  @override
  String get pairingPairDevice => 'Parear um dispositivo';

  @override
  String get pairingScanQrCode => 'Escanear código QR';

  @override
  String get pairingEnterPairingCode => 'Inserir código de pareamento';

  @override
  String get pairingConnectNearbyDevice => 'Parear dispositivo próximo';

  @override
  String get pairingSendingRequest => 'Enviando solicitação de pareamento…';

  @override
  String get pairingNearbyOpenAddDevice =>
      'Abra “Adicionar dispositivo” no outro dispositivo e tente de novo.';

  @override
  String get pairingCreatingInvitation => 'Criando um convite de pareamento.';

  @override
  String get pairingCode => 'Código de pareamento';

  @override
  String get pairingCodeHint => 'Mostrado no outro dispositivo.';

  @override
  String get pairingDeviceAddress => 'Endereço do dispositivo';

  @override
  String get pairingDeviceAddressHint =>
      'Use o endereço host:port mostrado no outro dispositivo.';

  @override
  String get pairingCheckDetailsTitle => 'Verifique os dados de pareamento';

  @override
  String get pairingActionFailed => 'Falha na ação de pareamento';

  @override
  String get pairingConnectingDevice => 'Pareando dispositivo…';

  @override
  String get pairingCameraPreviewPlaceholder =>
      'A pré-visualização da câmera aparece aqui.';

  @override
  String get pairingCodeIncomplete =>
      'Insira o código de pareamento completo de 8 caracteres.';

  @override
  String get pairingAddressMissing =>
      'Insira o endereço host:port do dispositivo ou configure um servidor de retransmissão nas configurações.';

  @override
  String get pairingWaitingForOtherDevice => 'Aguardando o outro dispositivo';

  @override
  String get pairingReplacesExisting =>
      'Já pareado. Aceitar substitui o pareamento anterior.';

  @override
  String get pairingInviteInstructions =>
      'No outro dispositivo, escolha Inserir código ou Escanear QR.';

  @override
  String get pairingAddress => 'Endereço';

  @override
  String get pairingVerificationCode => 'Código de verificação';

  @override
  String get pairingVerificationCodeHint =>
      'Confirme apenas se este código for igual nos dois dispositivos.';

  @override
  String get pairingReject => 'Recusar';

  @override
  String get pairingConfirm => 'Confirmar';

  @override
  String get pairingJoinDevice => 'Parear dispositivo';

  @override
  String get pairingStartScanner => 'Iniciar leitor';

  @override
  String get pairingStateHandshaking => 'Verificando dispositivo';

  @override
  String get pairingStateAwaitingConfirmation =>
      'Confirme nos dois dispositivos';

  @override
  String get pairingStateConfirmed => 'Dispositivo pareado';

  @override
  String get pairingStateRejected => 'Pareamento recusado';

  @override
  String get pairingStateCancelled => 'Pareamento cancelado';

  @override
  String get pairingStateTimedOut => 'O pareamento expirou';

  @override
  String get pairingStateFailed => 'Falha no pareamento';

  @override
  String get pairingHandshakingDescription =>
      'Os dispositivos estão estabelecendo um canal seguro.';

  @override
  String get pairingConfirmedDescription =>
      'Os outros dispositivos do seu espaço se conectam automaticamente.';

  @override
  String get pairingNoDeviceAdded => 'Nenhum dispositivo foi adicionado.';

  @override
  String get pairingTimedOutDescription =>
      'Inicie uma nova tentativa de pareamento para continuar.';

  @override
  String get pairingIdleDescription =>
      'Inicie o pareamento para adicionar um dispositivo.';

  @override
  String get pairingClose => 'Fechar pareamento';

  @override
  String get pairingProtectedWaitingDescription =>
      'Revele um código QR, escaneie um ou insira um código de pareamento nesta janela protegida.';

  @override
  String pairingExpiresInSeconds(int seconds) {
    return 'Expira em $seconds s';
  }

  @override
  String get pairingInvalidQr =>
      'Escaneie um código QR de pareamento do CopyPaste.';

  @override
  String get pairingGoogleScannerUnavailable =>
      'O leitor do Google não está disponível. Insira o código de pareamento.';

  @override
  String get pairingScannerCouldNotOpen =>
      'Não foi possível abrir o leitor. Insira o código de pareamento.';

  @override
  String get pairingSecurePresentationUnavailable =>
      'A exibição segura do pareamento não está disponível.';

  @override
  String get pairingLocalNetworkDenied =>
      'Permita \"Dispositivos por perto\" para parear neste Wi-Fi.';

  @override
  String get pairingVerificationCodeRequired =>
      'Revele e compare o código de verificação primeiro.';

  @override
  String get syncStatusUnavailable => 'Estado da sincronização indisponível';

  @override
  String get syncStatusOff => 'Sincronização desativada';

  @override
  String get syncStatusWaitingForSync => 'Aguardando sincronização';

  @override
  String get syncStatusSyncing => 'Sincronizando';

  @override
  String get syncStatusUpToDate => 'Atualizado';

  @override
  String get syncStatusInterrupted => 'Sincronização interrompida';

  @override
  String get syncStatusPartiallySynchronized => 'Parcialmente sincronizado';

  @override
  String get syncStatusRetrying => 'Tentando novamente';

  @override
  String get syncStatusWaitingToSync => 'Aguardando para sincronizar';

  @override
  String get syncStatusWaitingForDevice => 'Aguardando o dispositivo';

  @override
  String get syncStatusNoPairedDevices => 'Nenhum dispositivo pareado';

  @override
  String get syncStatusDevicesOffline => 'Dispositivos off-line';

  @override
  String syncStatusWithActivityLogUnavailable(String status) {
    return '$status · registro de atividades indisponível';
  }

  @override
  String syncStatusOffWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sincronização desativada · $count problemas',
      many: 'Sincronização desativada · $count problemas',
      one: 'Sincronização desativada · $count problema',
    );
    return '$_temp0';
  }

  @override
  String syncStatusWithOfflineDevices(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$status · $count off-line',
      many: '$status · $count off-line',
      one: '$status · $count off-line',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesNeedAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos precisam de atenção',
      many: '$count dispositivos precisam de atenção',
      one: '$count dispositivo precisa de atenção',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesOfflineWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dispositivos off-line · $count problemas',
      many: 'Dispositivos off-line · $count problemas',
      one: 'Dispositivos off-line · $count problema',
    );
    return '$_temp0';
  }

  @override
  String get syncConnectionChecking => 'Verificando conexão';

  @override
  String get syncConnectionUnknown => 'Conexão desconhecida';

  @override
  String get syncLogDeviceOffline => 'O dispositivo ficou off-line.';

  @override
  String get syncLogConnectionRestored => 'Conexão restabelecida.';

  @override
  String get syncLogProblemDetected => 'Problema de sincronização detectado.';

  @override
  String get syncLogProblemResolved => 'Problema de sincronização resolvido.';

  @override
  String get syncLogFailed => 'Falha na sincronização.';

  @override
  String get syncLogRecovered => 'Sincronização restabelecida.';

  @override
  String syncLogClipsTransferred(int sent, int received) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent clipes',
      many: '$sent clipes',
      one: '$sent clipe',
    );
    String _temp1 = intl.Intl.pluralLogic(
      received,
      locale: localeName,
      other: '$received clipes',
      many: '$received clipes',
      one: '$received clipe',
    );
    return 'Enviados: $_temp0 · Recebidos: $_temp1';
  }

  @override
  String get syncIssueVersionMismatchTitle => 'Versões incompatíveis';

  @override
  String get syncIssueVersionMismatchMessage =>
      'Atualize o CopyPaste nos dois dispositivos.';

  @override
  String get syncIssueConnectionLostTitle => 'Conexão interrompida';

  @override
  String get syncIssueConnectionLostMessage =>
      'A conexão terminou antes do fim da sincronização.';

  @override
  String get syncIssueSecureChannelInterruptedTitle =>
      'Conexão segura interrompida';

  @override
  String get syncIssueSecureChannelInterruptedMessage =>
      'Não foi possível verificar a conexão criptografada.';

  @override
  String get syncIssueTimedOutTitle => 'O dispositivo não respondeu';

  @override
  String get syncIssueTimedOutMessage => 'O dispositivo não respondeu a tempo.';

  @override
  String get syncIssueHistoryBusyTitle => 'Histórico ocupado';

  @override
  String get syncIssueHistoryBusyMessage =>
      'O histórico está ocupado. A sincronização será repetida.';

  @override
  String get syncIssueResourcesUnavailableTitle => 'Recursos indisponíveis';

  @override
  String get syncIssueResourcesUnavailableMessage =>
      'Este dispositivo não conseguiu reservar recursos para sincronizar.';

  @override
  String get syncIssueHistoryUnavailableTitle => 'Histórico indisponível';

  @override
  String get syncIssueHistoryUnavailableMessage =>
      'Não foi possível ler ou salvar o histórico neste dispositivo.';

  @override
  String get syncIssueStorageFullTitle => 'Armazenamento cheio';

  @override
  String get syncIssueStorageFullMessage =>
      'Libere espaço neste dispositivo para continuar sincronizando.';

  @override
  String get syncIssueStoragePermissionDeniedTitle =>
      'Acesso ao armazenamento negado';

  @override
  String get syncIssueStoragePermissionDeniedMessage =>
      'Restaure o acesso do CopyPaste ao armazenamento neste dispositivo.';

  @override
  String get syncIssueHistoryLockedTitle => 'Histórico bloqueado';

  @override
  String get syncIssueHistoryLockedMessage =>
      'Desbloqueie o armazenamento seguro neste dispositivo para continuar.';

  @override
  String get syncIssueHistoryCorruptTitle =>
      'Problema de integridade do histórico';

  @override
  String get syncIssueHistoryCorruptMessage =>
      'O histórico falhou na verificação de integridade neste dispositivo.';

  @override
  String get syncIssueHistoryIncompatibleTitle =>
      'Versão do histórico não suportada';

  @override
  String get syncIssueHistoryIncompatibleMessage =>
      'Este histórico exige uma versão compatível do CopyPaste.';

  @override
  String get syncIssueLocalPayloadInvalidTitle =>
      'Não é possível abrir os dados do histórico';

  @override
  String get syncIssueLocalPayloadInvalidMessage =>
      'Não foi possível verificar ou abrir os dados salvos da área de transferência.';

  @override
  String get syncIssueEncryptionUnavailableTitle => 'Criptografia indisponível';

  @override
  String get syncIssueEncryptionUnavailableMessage =>
      'O armazenamento seguro não conseguiu criptografar os dados.';

  @override
  String get syncIssueMembershipUnavailableTitle =>
      'Grupo de dispositivos indisponível';

  @override
  String get syncIssueMembershipUnavailableMessage =>
      'Não foi possível ler ou salvar o grupo de dispositivos pareados.';

  @override
  String get syncIssueMembershipRejectedTitle =>
      'Grupo de dispositivos rejeitado';

  @override
  String get syncIssueMembershipRejectedMessage =>
      'Não foi possível verificar a atualização do grupo de dispositivos.';

  @override
  String get syncIssueInvalidPeerDataTitle => 'Dados recebidos inválidos';

  @override
  String get syncIssueInvalidPeerDataMessage =>
      'Não foi possível validar os dados deste dispositivo.';

  @override
  String get syncIssueProtocolLimitTitle => 'Limite de sincronização excedido';

  @override
  String get syncIssueProtocolLimitMessage =>
      'Os dados deste dispositivo excedem os limites de sincronização.';

  @override
  String get syncIssueLocalProtocolErrorTitle =>
      'Não foi possível preparar os dados';

  @override
  String get syncIssueLocalProtocolErrorMessage =>
      'Este dispositivo não conseguiu preparar os clipes para sincronizar.';

  @override
  String get syncIssueItemsTooLargeTitle => 'Clipes acima do limite de tamanho';

  @override
  String get syncIssueItemsTooLargeMessage =>
      'Estes clipes excedem o limite de tamanho da sincronização.';

  @override
  String get syncIssueItemsUnavailableTitle =>
      'Alguns clipes estão indisponíveis';

  @override
  String get syncIssueItemsUnavailableMessage =>
      'Alguns clipes solicitados não foram enviados.';

  @override
  String get syncIssueItemsRejectedTitle =>
      'Alguns clipes falharam na validação';

  @override
  String get syncIssueItemsRejectedMessage =>
      'Não foi possível validar alguns clipes.';

  @override
  String get syncIssueClockSkewTitle => 'Verifique a hora do dispositivo';

  @override
  String get syncIssueClockSkewMessage =>
      'Alguns clipes têm data futura. Verifique o relógio dos dois.';

  @override
  String get syncIssueMorePendingTitle => 'Mais clipes pendentes';

  @override
  String get syncIssueMorePendingMessage => 'Aguardando o próximo lote.';

  @override
  String get syncIssueUnknownFailureTitle => 'Sincronização interrompida';

  @override
  String get syncIssueUnknownFailureMessage =>
      'A sincronização não terminou. Nenhuma causa foi informada.';

  @override
  String syncHeaderSemanticsLabel(String status) {
    return 'Sincronização: $status';
  }

  @override
  String get syncDetailsTitle => 'Sincronização';

  @override
  String get syncDetailsClose => 'Fechar detalhes da sincronização';

  @override
  String get syncNoPairedDevicesMessage =>
      'Pareie um dispositivo para sincronizar o histórico da área de transferência.';

  @override
  String get syncActivityLogUnavailableTitle =>
      'Registro de atividades indisponível';

  @override
  String get syncActivityLogUnavailableMessage =>
      'Não foi possível ler ou salvar a atividade de sincronização.';

  @override
  String get syncDetailsDevicesHeading => 'Dispositivos';

  @override
  String get syncDetailsActivityHeading => 'Atividade';

  @override
  String get syncDetailsNoRecentProblems =>
      'Nenhum problema recente de sincronização';

  @override
  String get syncDetailsUnknownPeer => 'Dispositivo pareado';

  @override
  String get syncPeerConnection => 'Conexão';

  @override
  String get syncPeerLastCheckStarted => 'Início da última verificação';

  @override
  String get syncPeerItemsOverSizeLimit => 'Clipes acima do limite de tamanho';

  @override
  String syncPeerLastSeen(String time) {
    return 'Visto por último: $time';
  }

  @override
  String syncPeerLastSynced(String time) {
    return 'Última sincronização: $time';
  }

  @override
  String get syncPeerLastSuccessfulSync => 'Última sincronização bem-sucedida';

  @override
  String get syncPeerConnectionDetails => 'Detalhes da conexão';

  @override
  String syncPeerConnectionDetailsFor(String device) {
    return 'Detalhes da conexão de $device';
  }

  @override
  String get historyKindText => 'Texto';

  @override
  String get historyKindLink => 'Link';

  @override
  String get historyKindEmail => 'E-mail';

  @override
  String get historyKindColor => 'Cor';

  @override
  String get historyKindPhone => 'Telefone';

  @override
  String get historyKindCode => 'Código';

  @override
  String get historyKindPath => 'Caminho';

  @override
  String get historyKindCredentials => 'Credenciais';

  @override
  String get historyKindImage => 'Imagem';

  @override
  String get historyKindFile => 'Arquivo';

  @override
  String get historyKindOther => 'Outro';

  @override
  String get historySortNewest => 'Mais recentes primeiro';

  @override
  String get historySortOldest => 'Mais antigos primeiro';

  @override
  String get historySortRelevance => 'Mais relevantes';

  @override
  String get historyErrorUpdatesUnavailable =>
      'As atualizações do histórico estão temporariamente indisponíveis.';

  @override
  String get historyErrorBulkDelete =>
      'Não foi possível excluir alguns clipes selecionados. Tente novamente.';

  @override
  String get historyErrorBulkPin =>
      'Não foi possível atualizar a fixação de alguns clipes selecionados. Tente novamente.';

  @override
  String get historyErrorRefresh =>
      'Não foi possível atualizar o histórico. Tente novamente.';

  @override
  String get historyErrorLoadMore =>
      'Não foi possível carregar mais clipes do histórico.';

  @override
  String get historyErrorLoadEarlier =>
      'Não foi possível carregar o histórico anterior.';

  @override
  String get historyErrorOpenClip => 'Não foi possível abrir este clipe.';

  @override
  String get historyErrorCopyPlainText =>
      'Não foi possível copiar o texto simples.';

  @override
  String get historyErrorCopyClip => 'Não foi possível copiar este clipe.';

  @override
  String get historyErrorCopyText => 'Não foi possível copiar este texto.';

  @override
  String get historyErrorPrepareFile =>
      'Não foi possível baixar este arquivo. Verifique o dispositivo de origem e tente novamente.';

  @override
  String get historyErrorDownloadFile =>
      'Não foi possível baixar este arquivo.';

  @override
  String get historyErrorSelectFiles =>
      'Não foi possível selecionar os arquivos. Tente novamente.';

  @override
  String get historyErrorReadSelectedFile =>
      'Não foi possível ler o arquivo selecionado. Verifique o acesso e o armazenamento disponível.';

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
          'Não foi possível importar $failed de $total arquivos. Primeiro: $name. $reason',
      many:
          'Não foi possível importar $failed de $total arquivos. Primeiro: $name. $reason',
      one:
          'Não foi possível importar $failed de $total arquivo. Primeiro: $name. $reason',
    );
    return '$_temp0';
  }

  @override
  String get historyErrorSecrecyUpdate =>
      'Não foi possível atualizar a marca de secreto.';

  @override
  String get historyErrorPinUpdate => 'Não foi possível atualizar a fixação.';

  @override
  String get historyErrorPinnedOrderSave =>
      'Não foi possível salvar a ordem dos clipes fixados. Tente novamente.';

  @override
  String get historyErrorPinnedOrderRefresh =>
      'A ordem foi salva, mas não foi possível atualizar o histórico.';

  @override
  String get historyErrorDeleteClip => 'Não foi possível excluir este clipe.';

  @override
  String get historyErrorDeleteAll => 'Não foi possível excluir o histórico.';

  @override
  String get historyErrorBulkDeleteFallback =>
      'Não foi possível excluir os clipes selecionados.';

  @override
  String get historyOcrErrorUnavailable =>
      'O OCR não está disponível. Verifique o módulo em Configurações e tente novamente.';

  @override
  String get historyOcrErrorStart => 'Não foi possível iniciar o OCR.';

  @override
  String get historyOcrErrorRecognize =>
      'Não foi possível reconhecer o texto da imagem.';

  @override
  String get historyOcrRecognizing => 'Reconhecendo o texto da imagem.';

  @override
  String get historyOcrFailedTitle => 'Falha no OCR';

  @override
  String get historyOcrNoText => 'Nenhum texto encontrado';

  @override
  String get historyOcrTitle => 'Texto da imagem';

  @override
  String get historyOcrCopyError =>
      'Não foi possível copiar o texto. Tente novamente.';

  @override
  String get historyTagsErrorLoad =>
      'Não foi possível carregar as etiquetas. Tente novamente.';

  @override
  String get historyTagsErrorSave =>
      'Não foi possível salvar a alteração da etiqueta. Use um nome exclusivo de até 64 caracteres (no máximo 500 etiquetas) e selecione clipes fixados.';

  @override
  String get historyTags => 'Etiquetas';

  @override
  String get historyTagsUpdateErrorTitle =>
      'Não foi possível atualizar as etiquetas';

  @override
  String get historyTagsEmpty => 'Nenhuma etiqueta ainda';

  @override
  String get historyTagRename => 'Renomear';

  @override
  String get historyTagActions => 'Ações da etiqueta';

  @override
  String get historyTagNamePlaceholder => 'Nome da etiqueta';

  @override
  String get historyCreateTag => 'Criar etiqueta';

  @override
  String get historySaveTag => 'Salvar etiqueta';

  @override
  String get historyTagsFilterAll => 'Todas as etiquetas';

  @override
  String historyTagsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etiquetas',
      many: '$count etiquetas',
      one: '$count etiqueta',
    );
    return '$_temp0';
  }

  @override
  String historyTagsFilterTooltip(String selection) {
    return 'Filtrar por etiquetas: $selection';
  }

  @override
  String get historyManageTags => 'Gerenciar etiquetas';

  @override
  String get historyTagsFilterSemantics =>
      'Filtrar clipes fixados por etiquetas';

  @override
  String get historyDownloadErrorCancelled =>
      'O download do arquivo foi cancelado.';

  @override
  String get historyDownloadErrorServiceUnavailable =>
      'O serviço de download não está disponível. Reabra o CopyPaste e tente novamente.';

  @override
  String get historyDownloadErrorServiceTimeout =>
      'O serviço de download não se conectou. Tente novamente.';

  @override
  String get historyFileErrorAccess =>
      'Não foi possível acessar o arquivo selecionado.';

  @override
  String get historySpoilerRevealSemantics => 'Conteúdo secreto. Revelar';

  @override
  String get historyActionFailedTitle => 'Falha na ação';

  @override
  String get historyUnavailableTitle => 'O histórico não está disponível';

  @override
  String get historyEmptyTitle => 'Ainda não há clipes';

  @override
  String get historyEmptyMessage => 'Copie qualquer coisa e ela aparece aqui.';

  @override
  String historyEmptyQuickPaste(String shortcut) {
    return 'Copie algo e pressione $shortcut para colar.';
  }

  @override
  String get historyEmptyAndroid =>
      'Copie algo ou compartilhe com o CopyPaste.';

  @override
  String historySearchNoMatchesTitle(String query) {
    return 'Nenhum clipe corresponde a “$query”';
  }

  @override
  String get historyFiltersNoMatchesTitle =>
      'Nenhum clipe corresponde a estes filtros';

  @override
  String get historyClearSearch => 'Limpar busca';

  @override
  String get historyAttentionTitle => 'O histórico precisa de atenção';

  @override
  String get historyLoadMore => 'Carregar mais';

  @override
  String get historySectionPinned => 'Fixados';

  @override
  String get historySectionSimilar => 'Resultados semelhantes';

  @override
  String get historySearchSimilarBadge => 'Semelhante';

  @override
  String get historySearchSimilarHint =>
      'Semelhante em significado ou grafia, não uma correspondência exata do texto';

  @override
  String historySearchNoExactMatches(String query) {
    return 'Sem correspondências exatas para “$query”. A mostrar resultados semelhantes.';
  }

  @override
  String historySearchActive(String query) {
    return 'Pesquisa: $query';
  }

  @override
  String get historySectionToday => 'Hoje';

  @override
  String get historySectionYesterday => 'Ontem';

  @override
  String historySkippedRowsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes foram ignorados',
      many: '$count clipes foram ignorados',
      one: '$count clipe foi ignorado',
    );
    return '$_temp0';
  }

  @override
  String get historySkippedRowsMessage =>
      'Alguns clipes não puderam ser lidos e não aparecem nesta lista.';

  @override
  String get historySearch => 'Buscar no histórico';

  @override
  String get historySearchSuggestions => 'Sugestões de pesquisa';

  @override
  String get historySearchSuggestionRecent => 'Recente';

  @override
  String get historySearchSuggestionTag => 'Etiqueta';

  @override
  String get historySearchSuggestionApp => 'App';

  @override
  String get historySearchSuggestionKind => 'Tipo';

  @override
  String get historySearchSuggestionDevice => 'Dispositivo';

  @override
  String get historySearchClearRecent => 'Limpar pesquisas recentes';

  @override
  String get historyResetFilters => 'Redefinir filtros';

  @override
  String get historyImportFiles => 'Importar arquivos';

  @override
  String get historySelectClips => 'Selecionar clipes';

  @override
  String get historyCloseSearch => 'Fechar busca';

  @override
  String get historyFilterAllClips => 'Todos os clipes';

  @override
  String get historyFilterAllDevices => 'Todos os dispositivos';

  @override
  String get historyFilterAllApps => 'Todos os apps';

  @override
  String get historyPinClip => 'Fixar clipe';

  @override
  String get historyUnpinClip => 'Desafixar clipe';

  @override
  String get historyReorderPinnedClip => 'Reordenar clipe fixado';

  @override
  String get historyReorderPinnedHint =>
      'Arraste para mover. Alt + Seta para cima ou Seta para baixo move uma posição.';

  @override
  String get historyClipUnavailable => 'Clipe indisponível';

  @override
  String historyClipKindSemantics(String kind) {
    return 'Tipo de clipe: $kind';
  }

  @override
  String get historyInspectorEmptyTitle => 'Selecione um clipe';

  @override
  String get historyInspectorEmptyMessage =>
      'O conteúdo completo e as ações aparecem aqui.';

  @override
  String get historyNoPreview => 'Nenhuma prévia disponível.';

  @override
  String get historyCloseClipDetails => 'Fechar detalhes do clipe';

  @override
  String get historyCopyOptions => 'Opções de cópia';

  @override
  String get historyCopyPlainText => 'Copiar texto simples';

  @override
  String get historyPinnedButton => 'Fixado';

  @override
  String get historyAddSpoiler => 'Marcar como secreto';

  @override
  String get historyRemoveSpoiler => 'Desmarcar como secreto';

  @override
  String get historyUpdateFailedTitle => 'Falha na atualização';

  @override
  String get historyRecognizeImageText => 'Reconhecer texto da imagem';

  @override
  String get historyCopiedTitle => 'Copiado';

  @override
  String get historyCopyFailedTitle => 'Falha ao copiar';

  @override
  String get historyPlainTextCopied => 'Como texto simples.';

  @override
  String get historyDownloadedTitle => 'Baixado';

  @override
  String get historyShare => 'Compartilhar';

  @override
  String get historyErrorShareClip =>
      'Não foi possível compartilhar este clipe.';

  @override
  String get historyErrorShareClips =>
      'Não foi possível compartilhar os clipes selecionados.';

  @override
  String get historyBulkShare => 'Compartilhar selecionados';

  @override
  String get historyBulkShareFilesOnlyTitle =>
      'Somente arquivos compartilhados';

  @override
  String get historyBulkShareFilesOnly =>
      'Os clipes de texto foram deixados de fora porque este sistema não consegue compartilhar texto junto com arquivos. Compartilhe-os separadamente.';

  @override
  String get historyDownload => 'Baixar';

  @override
  String get historyDownloading => 'Baixando…';

  @override
  String historyDownloadingPercent(int percent) {
    return 'Baixando $percent%';
  }

  @override
  String historyDownloadProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get historyDownloadCancelling => 'Cancelando…';

  @override
  String get historyDownloadCancellingTooltip => 'Cancelando o download';

  @override
  String historyDownloadingCancelTooltip(int percent) {
    return 'Baixando $percent% · Clique para cancelar';
  }

  @override
  String get historyDownloadFailedRetryTooltip =>
      'Falha no download. Clique para tentar novamente.';

  @override
  String historyCancelDownloadSemantics(int percent) {
    return 'Cancelar download, $percent% concluído';
  }

  @override
  String get historyRetryDownload => 'Tentar baixar novamente';

  @override
  String get historyShowFile => 'Mostrar arquivo';

  @override
  String get historyMetadataCaptured => 'Capturado em';

  @override
  String get historyMetadataObservedApp => 'App de origem';

  @override
  String get historyMetadataDevice => 'Dispositivo';

  @override
  String get historyMetadataType => 'Tipo';

  @override
  String get historyMetadataFormats => 'Formatos';

  @override
  String get historyFormatLinks => 'Links';

  @override
  String get historyMetadataPath => 'Caminho';

  @override
  String get historyMetadataFile => 'Arquivo';

  @override
  String get historyMetadataResolution => 'Resolução';

  @override
  String get historyMetadataSize => 'Tamanho';

  @override
  String get historyMetadataFiles => 'Arquivos';

  @override
  String get historyMetadataSync => 'Sincronização';

  @override
  String get historyMetadataTooLargeToSync => 'Grande demais';

  @override
  String historyBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir $count clipes selecionados?',
      many: 'Excluir $count clipes selecionados?',
      one: 'Excluir $count clipe selecionado?',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteClipTitle => 'Excluir este clipe?';

  @override
  String historyDeletedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes excluídos',
      one: 'Clipe excluído',
    );
    return '$_temp0';
  }

  @override
  String get historyDeletePairedDevices =>
      'Também é excluído nos dispositivos pareados.';

  @override
  String get historyBulkTagTooltip => 'Etiquetar clipes fixados selecionados';

  @override
  String get historyBulkExit => 'Sair da seleção';

  @override
  String get historyBulkSelectAll => 'Selecionar tudo';

  @override
  String get historyBulkPin => 'Fixar selecionados';

  @override
  String get historyBulkUnpin => 'Desafixar selecionados';

  @override
  String get historyBulkDelete => 'Excluir selecionados';

  @override
  String historyBulkSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionados',
      many: '$count selecionados',
      one: '$count selecionado',
    );
    return '$_temp0';
  }

  @override
  String get historyDateFilter => 'Filtrar por data';

  @override
  String get historyDatePresetToday => 'Hoje';

  @override
  String get historyDatePresetYesterday => 'Ontem';

  @override
  String historyDatePresetLastDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Últimos $days dias',
      many: 'Últimos $days dias',
      one: 'Último $days dia',
    );
    return '$_temp0';
  }

  @override
  String get historyDatePresetAllTime => 'Todo o período';

  @override
  String get appRuntimeStartFailed =>
      'O CopyPaste não conseguiu iniciar o serviço em segundo plano.';

  @override
  String get appRuntimeWaiting =>
      'O CopyPaste está aguardando acesso ao histórico protegido.';

  @override
  String get appHistoryUnavailableTitle => 'O histórico não está disponível';

  @override
  String get appDevicesUnavailableTitle =>
      'Os dispositivos não estão disponíveis';

  @override
  String get appSettingsUnavailableTitle =>
      'As configurações não estão disponíveis';

  @override
  String get appQuit => 'Encerrar o CopyPaste';

  @override
  String get appWindowSetupTitle =>
      'A configuração da janela precisa de atenção';

  @override
  String get appOpenHistory => 'Abrir Histórico';

  @override
  String get appDestinationHistory => 'Histórico';

  @override
  String get appDestinationDevices => 'Dispositivos';

  @override
  String get appDestinationSettings => 'Configurações';

  @override
  String get appActiveFilter => 'Filtro ativo';

  @override
  String get appActionFailed => 'Falha na ação';

  @override
  String get sharedAndroidVersionRequired =>
      'É necessário o Android 11 ou mais recente';

  @override
  String get sharedUseAdbTab => 'Use a aba ADB neste dispositivo.';

  @override
  String get sharedOneTimeAccessApplied => 'Acesso único aplicado';

  @override
  String get sharedInstallShizuku => 'Instalar o Shizuku';

  @override
  String get sharedPairAndStartShizuku => 'Parear e iniciar o Shizuku';

  @override
  String get sharedAllowCopyPaste => 'Permitir o CopyPaste';

  @override
  String get sharedShizukuNoLongerNeeded => 'O Shizuku não é mais necessário.';

  @override
  String get sharedGetShizukuDescription => 'O Shizuku aplica o acesso único.';

  @override
  String get sharedShizukuWirelessDebugging =>
      'Use a Depuração por Wi-Fi no Shizuku e depois volte.';

  @override
  String get sharedApproveInShizuku => 'Aprove o CopyPaste uma vez no Shizuku.';

  @override
  String get sharedGetShizuku => 'Obter o Shizuku';

  @override
  String get sharedOpenShizuku => 'Abrir o Shizuku';

  @override
  String get sharedRunOnComputer => 'Execute no seu computador';

  @override
  String get sharedCopyAllCommands => 'Copiar todos os comandos';

  @override
  String get sharedEnableUsbDebugging =>
      'Ative a Depuração USB e conecte este celular.';

  @override
  String get sharedAllow => 'Permitir';

  @override
  String get sharedApply => 'Aplicar';

  @override
  String get sharedSetupCommandsCopyFailed =>
      'Não foi possível copiar os comandos de configuração.';

  @override
  String get sharedShizukuOpenFailed => 'Não foi possível abrir o Shizuku.';

  @override
  String sharedSizeBytes(String size) {
    return '$size B';
  }

  @override
  String get onboardingTitle => 'Configurar o CopyPaste';

  @override
  String get onboardingOptionalSetupTitle =>
      'A configuração opcional precisa de atenção';

  @override
  String get onboardingOpenSystemSettings => 'Abrir configurações do sistema';

  @override
  String get onboardingSetupErrorTitle => 'A configuração precisa de atenção';

  @override
  String onboardingStateReadFailed(String platform) {
    return 'O CopyPaste não pôde ler o estado da configuração do $platform.';
  }

  @override
  String get onboardingSaveProgressFailed =>
      'O CopyPaste não pôde salvar o progresso da configuração.';

  @override
  String get onboardingStartAtLogin => 'Abrir ao iniciar sessão';

  @override
  String get onboardingStartAtLoginSemantics =>
      'Abrir o CopyPaste ao iniciar sessão';

  @override
  String get onboardingQuickPasteShortcutDescription => 'De qualquer app';

  @override
  String get onboardingTrustLine =>
      'Salvo com criptografia. Segredos ocultos. Exclua apps em Privacidade.';

  @override
  String get onboardingStartAtLoginDescription =>
      'Captura o que você copia assim que você entra.';

  @override
  String get onboardingStartAtLoginEnableFailed =>
      'Não foi possível ativar a abertura ao iniciar sessão. Você pode continuar sem ela.';

  @override
  String get onboardingStartAtLoginUpdateFailed =>
      'Não foi possível atualizar a abertura ao iniciar sessão. Você pode continuar sem ela.';

  @override
  String get onboardingMacosTitle => 'Configure seu Mac';

  @override
  String get onboardingAccessibility => 'Acessibilidade';

  @override
  String get onboardingAutoPasteEnabled => 'Colagem automática ativada';

  @override
  String get onboardingAutoPasteOptional =>
      'Opcional. Cola no app que você estava usando.';

  @override
  String get sharedPasteAccessTitle => 'Colar de outros apps';

  @override
  String get sharedPasteAccessAllowed =>
      'Permitido: o CopyPaste guarda cada cópia';

  @override
  String get sharedPasteAccessNotAsked =>
      'Se o macOS perguntar, escolha Permitir';

  @override
  String get sharedPasteAccessAsk =>
      'O macOS pergunta a cada cópia. Defina o CopyPaste como Permitir';

  @override
  String get sharedPasteAccessDenied =>
      'As cópias não são guardadas. Defina o CopyPaste como Permitir';

  @override
  String get sharedPasteAccessOpenFailed =>
      'Não foi possível abrir os ajustes de Privacidade e Segurança.';

  @override
  String get onboardingMacosStartAtLoginUnavailable =>
      'Disponível no app CopyPaste instalado.';

  @override
  String get onboardingLoginItemApprovalTitle =>
      'É necessário aprovar o Item de Início';

  @override
  String get onboardingLoginItemApprovalMessage =>
      'Permita o CopyPaste em Ajustes do Sistema e depois volte.';

  @override
  String get onboardingMacosStateReadFailed =>
      'O CopyPaste não pôde ler o estado da configuração do macOS.';

  @override
  String get onboardingMacosAccessibilityRequestFailed =>
      'Não foi possível solicitar a permissão de Acessibilidade.';

  @override
  String get onboardingMacosStateRefreshFailed =>
      'O CopyPaste não pôde atualizar o estado da configuração do macOS.';

  @override
  String get onboardingMacosAccessibilityRefreshFailed =>
      'Não foi possível atualizar o status da Acessibilidade.';

  @override
  String get onboardingMacosLoginItemsOpenFailed =>
      'Não foi possível abrir os ajustes de Itens de Início.';

  @override
  String get onboardingMacosStartAtLoginApproval =>
      'A abertura ao iniciar sessão precisa de aprovação em Ajustes do Sistema.';

  @override
  String get onboardingMacosStartAtLoginDisableFailed =>
      'Não foi possível desativar a abertura ao iniciar sessão.';

  @override
  String get onboardingWindowsTitle => 'Configure seu PC';

  @override
  String get onboardingWindowsStartAtLoginUnavailable =>
      'Indisponível nesta instalação. Você pode continuar sem isso.';

  @override
  String get onboardingTaskManagerDisabledTitle =>
      'Desativado no Gerenciador de Tarefas';

  @override
  String get onboardingTaskManagerDisabledMessage =>
      'Ative o CopyPaste nos aplicativos de inicialização do Windows e depois volte.';

  @override
  String get onboardingWindowsTaskManagerDisabled =>
      'A abertura ao iniciar sessão está desativada no Gerenciador de Tarefas. Você pode ativá-la depois nas Configurações do Windows.';

  @override
  String get onboardingWindowsStartAtLoginUnavailableNotice =>
      'A abertura ao iniciar sessão não está disponível. Você pode continuar sem ela.';

  @override
  String get onboardingWindowsStateReadFailed =>
      'O CopyPaste não pôde ler o estado da configuração do Windows.';

  @override
  String get onboardingWindowsStartupSettingsFailed =>
      'Não foi possível abrir as configurações de inicialização do Windows.';

  @override
  String get onboardingWindowsStartAtLoginChangeLater =>
      'Não foi possível atualizar a abertura ao iniciar sessão. Você pode alterá-la depois em Configurações.';

  @override
  String get onboardingLinuxChecking =>
      'Verificando sua sessão da área de trabalho Linux.';

  @override
  String get onboardingLinuxTitle => 'Configure sua área de trabalho Linux';

  @override
  String get onboardingLinuxSubtitle =>
      'O CopyPaste precisa de uma integração verificada com a área de trabalho para identificar a origem do conteúdo copiado e para o Quick Paste.';

  @override
  String get onboardingLinuxSession => 'Sessão da área de trabalho';

  @override
  String get onboardingLinuxX11Detected => 'Sessão X11 detectada.';

  @override
  String get onboardingLinuxWaylandDetected => 'Sessão Wayland detectada.';

  @override
  String get onboardingLinuxSessionUnsupported =>
      'Nenhuma sessão de área de trabalho X11 ou Wayland compatível foi detectada.';

  @override
  String get onboardingLinuxCapture => 'Captura da área de transferência';

  @override
  String get onboardingLinuxCaptureReady => 'Pronta.';

  @override
  String get onboardingLinuxCompanion => 'Complemento para GNOME ou KDE';

  @override
  String get onboardingLinuxCompanionReady => 'Pronto.';

  @override
  String get onboardingLinuxCompanionCapturePaused =>
      'A captura da área de transferência está pausada por causa dos apps ignorados. Ative o complemento assinado para retomá-la.';

  @override
  String get onboardingLinuxCompanionInstall =>
      'Incluído no CopyPaste. Abra a configuração para ativá-lo e depois volte aqui.';

  @override
  String get onboardingLinuxCompanionNextLogin =>
      'Ativado. Saia e entre novamente e depois abra o CopyPaste.';

  @override
  String get onboardingLinuxOpenSetup => 'Abrir configuração';

  @override
  String get onboardingLinuxKeyboardControl => 'Controle do teclado';

  @override
  String get onboardingLinuxKeyboardAllowed => 'Permitido para o Quick Paste.';

  @override
  String get onboardingLinuxKeyboardUnsupported =>
      'Indisponível nesta sessão da área de trabalho.';

  @override
  String get onboardingLinuxAllowKeyboard => 'Permitir controle do teclado';

  @override
  String get onboardingLinuxQuickPasteReady => 'Pronto.';

  @override
  String get onboardingLinuxQuickPastePending =>
      'Pronto quando a integração necessária com a área de trabalho estiver ativa.';

  @override
  String get onboardingLinuxLinks => 'Links do CopyPaste';

  @override
  String get onboardingLinuxLinksRegistered => 'Abrem neste app.';

  @override
  String get onboardingLinuxLinksUnregistered =>
      'Registre os links do CopyPaste para convites de pareamento.';

  @override
  String get onboardingLinuxRegisterLinks => 'Registrar links';

  @override
  String get onboardingLinuxScreenshotBlocking =>
      'Bloqueio de capturas de tela';

  @override
  String get onboardingLinuxScreenshotBlockingUnavailable =>
      'Indisponível no Linux. Os dados armazenados continuam criptografados.';

  @override
  String get onboardingLinuxCheckAgain => 'Verificar novamente';

  @override
  String get onboardingLinuxStatusReadFailed =>
      'O CopyPaste não pôde ler o status da integração com o Linux.';

  @override
  String get onboardingLinuxSetupOpenFailed =>
      'Não foi possível configurar a integração com a área de trabalho.';

  @override
  String get onboardingLinuxKeyboardDenied =>
      'A permissão de controle do teclado não foi concedida.';

  @override
  String get onboardingLinuxStartAtLoginFailed =>
      'Não foi possível atualizar a abertura ao iniciar sessão.';

  @override
  String get onboardingLinuxLinksFailed =>
      'Não foi possível registrar os links do CopyPaste.';

  @override
  String get onboardingLinuxStatusRefreshFailed =>
      'Não foi possível atualizar o status da integração com o Linux.';

  @override
  String get onboardingLinuxX11ClipboardUnavailable =>
      'O acesso à área de transferência não está disponível nesta sessão X11.';

  @override
  String get onboardingLinuxSessionRequired =>
      'O CopyPaste requer uma sessão de área de trabalho X11 ou Wayland.';

  @override
  String get onboardingAndroidFullCapture => 'Captura completa';

  @override
  String get onboardingAndroidBackgroundCapture => 'Captura em segundo plano';

  @override
  String get onboardingAndroidFullCaptureDescription =>
      'Configure uma vez e depois verifique com uma cópia real.';

  @override
  String get onboardingAndroidLimitedCapture => 'Captura limitada';

  @override
  String get onboardingAndroidLimitedCaptureDescription =>
      'Compartilhe com o CopyPaste ou volte a ele após copiar.';

  @override
  String get onboardingAndroidNotification => 'Notificação de captura';

  @override
  String get onboardingAndroidNotificationDescription =>
      'Necessária enquanto a captura estiver em execução';

  @override
  String get onboardingAndroidBackgroundActivity =>
      'Atividade em segundo plano';

  @override
  String get onboardingAndroidBackgroundActivityDescription =>
      'Recomendado para reduzir perdas de captura';

  @override
  String get onboardingAndroidOpen => 'Abrir';

  @override
  String get onboardingAndroidApplyAccess => 'Aplicar acesso de captura';

  @override
  String get onboardingAndroidApplyAccessDescription =>
      'Uma única vez. Depois, o Shizuku não é mais necessário.';

  @override
  String get onboardingAndroidFullCaptureLater =>
      'Você pode configurar a Captura completa depois.';

  @override
  String get onboardingAndroidCaptureWorking =>
      'A captura em segundo plano está funcionando';

  @override
  String get onboardingAndroidVerifyCopy => 'Verifique com uma cópia real';

  @override
  String get onboardingAndroidCopyReached =>
      'Um novo clipe chegou ao seu Histórico local.';

  @override
  String get onboardingAndroidCopyInstruction =>
      'Copie algo em outro app e depois volte aqui.';

  @override
  String get onboardingAndroidStartCapture => 'Iniciar captura';

  @override
  String get onboardingAndroidStateReadFailed =>
      'O CopyPaste não pôde ler o estado da configuração do Android.';

  @override
  String get onboardingAndroidStateRefreshFailed =>
      'Não foi possível atualizar o estado da captura do Android.';

  @override
  String get onboardingAndroidMonitoringUnavailable =>
      'O monitoramento da configuração do Android não está disponível.';

  @override
  String get onboardingAndroidIntakeFailed =>
      'Não foi possível ativar a captura da área de transferência.';

  @override
  String get onboardingAndroidStopCaptureFailed =>
      'Não foi possível parar a captura em segundo plano.';

  @override
  String get onboardingAndroidBatterySettingsFailed =>
      'Não foi possível abrir as configurações de bateria.';

  @override
  String get onboardingAndroidGrantsFailed =>
      'O CopyPaste está permitido no Shizuku, mas não foi possível aplicar o acesso de captura.';

  @override
  String get onboardingAndroidAllowInShizuku =>
      'Permita o CopyPaste no Shizuku para aplicar o acesso de captura.';

  @override
  String get onboardingAndroidGrantAccessFirst =>
      'Conceda primeiro o acesso à área de transferência em segundo plano.';

  @override
  String get onboardingAndroidAllowNotificationsFirst =>
      'Permita as notificações antes de iniciar a captura em segundo plano.';

  @override
  String get onboardingAndroidStartCaptureFailed =>
      'Não foi possível iniciar a captura em segundo plano.';

  @override
  String get onboardingAndroidSetupOpenFailed =>
      'Não foi possível abrir a configuração de captura do Android.';

  @override
  String get onboardingAndroidChoiceSaveFailed =>
      'Não foi possível salvar a escolha de configuração do Android.';

  @override
  String get modulesMarketplaceTab => 'Loja';

  @override
  String get modulesInstalledTab => 'Instalados';

  @override
  String get modulesRefresh => 'Atualizar';

  @override
  String get modulesInstallFromFile => 'Instalar de arquivo';

  @override
  String get modulesPackageFileType => 'Módulo do CopyPaste';

  @override
  String get modulesSearchPlaceholder => 'Buscar módulos';

  @override
  String get modulesOperationFailed => 'Falha na operação do módulo';

  @override
  String get modulesUnavailableTitle => 'Os módulos não estão disponíveis';

  @override
  String get modulesNoneInstalled => 'Nenhum módulo instalado';

  @override
  String get modulesNoMatches => 'Nenhum módulo correspondente';

  @override
  String get modulesChooseFromMarketplace => 'Escolha um módulo na loja.';

  @override
  String get modulesTryDifferentSearch => 'Tente outra busca.';

  @override
  String get modulesMarketplaceUnavailableTitle => 'A loja não está disponível';

  @override
  String get modulesNoneAvailable => 'Nenhum módulo disponível';

  @override
  String get modulesNoneAvailableMessage =>
      'Os módulos aparecerão aqui quando forem publicados.';

  @override
  String modulesEnableModule(String module) {
    return 'Ativar $module';
  }

  @override
  String get modulesInstall => 'Instalar';

  @override
  String modulesUpdateTo(String version) {
    return 'Atualizar para $version';
  }

  @override
  String get modulesRemoveModule => 'Remover módulo';

  @override
  String get modulesModuleSettings => 'Configurações do módulo';

  @override
  String modulesSettingsTitle(String module) {
    return 'Configurações de $module';
  }

  @override
  String get modulesDownloadingModel => 'Baixando o modelo de idioma…';

  @override
  String get modulesRun => 'Executar';

  @override
  String modulesRemoveTitle(String module) {
    return 'Remover $module?';
  }

  @override
  String get modulesRemoveMessage =>
      'O módulo e suas configurações locais serão removidos.';

  @override
  String get modulesRemove => 'Remover';

  @override
  String get modulesRemoveFailed => 'Não foi possível remover o módulo.';

  @override
  String get modulesCloseSettings => 'Fechar configurações do módulo';

  @override
  String get modulesRemoved => 'Módulo removido';

  @override
  String get modulesNoSettingsTitle => 'Nenhuma configuração adicional';

  @override
  String get modulesSetUpSmsAccess => 'Configurar acesso a SMS';

  @override
  String get modulesRestartApp => 'Reiniciar o CopyPaste';

  @override
  String get modulesSmsAccessTitle => 'Acesso a SMS';

  @override
  String get modulesCloseSmsAccess => 'Fechar acesso a SMS';

  @override
  String get modulesSmsReady =>
      'O acesso está pronto. Ative o módulo Códigos SMS para começar a copiar novos códigos.';

  @override
  String get modulesSmsAllowAccess =>
      'Permita o acesso para copiar códigos de novas mensagens SMS.';

  @override
  String get modulesSmsNotification => 'Notificação de SMS';

  @override
  String get modulesSmsNotificationDescription =>
      'Necessária enquanto o módulo Códigos SMS estiver em execução';

  @override
  String get modulesSmsConsent => 'Um toque por código';

  @override
  String get modulesSmsConsentDescription =>
      'Toque em Código SMS nas Configurações rápidas e em Permitir';

  @override
  String get modulesSmsConsentListening =>
      'Aguardando o próximo código por 5 minutos';

  @override
  String get modulesSmsConsentUnavailable =>
      'Requer o Google Play Services. Use o CopyPaste SMS.';

  @override
  String get modulesSmsWaitForCode => 'Aguardar um código';

  @override
  String get modulesSmsConsentFailed =>
      'Não foi possível começar a aguardar um código.';

  @override
  String get modulesSmsAutomaticOptional =>
      'Opcional: copiar cada código sem tocar';

  @override
  String get modulesSmsApp => 'CopyPaste SMS';

  @override
  String get modulesSmsAppDescription => 'App separado, o único que lê SMS';

  @override
  String get modulesSmsApplyAccess => 'Aplicar acesso a SMS';

  @override
  String get modulesSmsApplyAccessDescription => 'Necessário só uma vez.';

  @override
  String get modulesSmsSetupFailed => 'Falha na configuração de SMS';

  @override
  String get modulesFileSelectionFailed => 'Falha na seleção do arquivo';

  @override
  String get modulesChooseFile => 'Escolher arquivo';

  @override
  String modulesModelReady(String model) {
    return 'O modelo $model está pronto';
  }

  @override
  String modulesModelDownload(String model, String size) {
    return 'Modelo $model · download de $size MiB';
  }

  @override
  String get modulesPlatformsUnknown => 'Plataformas: desconhecidas';

  @override
  String modulesPlatforms(String platforms) {
    return 'Plataformas: $platforms';
  }

  @override
  String get modulesCatalogSignatureInvalid =>
      'A assinatura do catálogo de módulos é inválida.';

  @override
  String get modulesCatalogOutdated =>
      'O catálogo de módulos está desatualizado.';

  @override
  String get modulesMarketplaceConnectFailed =>
      'Não foi possível conectar à loja de módulos.';

  @override
  String get modulesMarketplaceTimeout => 'A loja de módulos não respondeu.';

  @override
  String get modulesIncompatible =>
      'Este módulo não é compatível com este dispositivo.';

  @override
  String get modulesPackageSizeInvalid =>
      'O tamanho do pacote do módulo é inválido.';

  @override
  String get modulesDownloadInterrupted =>
      'O download do módulo foi interrompido.';

  @override
  String get modulesDownloadTimeout => 'O download do módulo não respondeu.';

  @override
  String get modulesPackageUrlUntrusted =>
      'O URL do pacote do módulo não é confiável.';

  @override
  String get modulesDownloadLeftGithub =>
      'O download do módulo saiu do GitHub.';

  @override
  String get modulesDownloadTooManyRedirects =>
      'O download do módulo usou redirecionamentos demais.';

  @override
  String get modulesDownloadTooLarge => 'O download do módulo é grande demais.';

  @override
  String get modulesPackageIntegrityFailed =>
      'O pacote do módulo não passou na verificação de integridade.';

  @override
  String get modulesDownloadUnavailable =>
      'O download deste módulo não está disponível no momento.';

  @override
  String get modulesMarketplaceUnavailableRetry =>
      'A loja de módulos não está disponível. Tente novamente.';

  @override
  String get modulesCatalogInvalid => 'O catálogo de módulos é inválido.';

  @override
  String get modulesThisSystem => 'este sistema';

  @override
  String modulesSystemRequirement(String system, String version) {
    return '$system $version ou mais recente';
  }

  @override
  String get modulesNotAvailableForDevice =>
      'Indisponível para este dispositivo.';

  @override
  String get modulesAppVersionUnverified =>
      'Não foi possível verificar a versão instalada do CopyPaste.';

  @override
  String modulesAppVersionUnsupported(String version) {
    return 'Este módulo não é compatível com o CopyPaste $version.';
  }

  @override
  String modulesRequires(String requirement) {
    return 'Requer $requirement.';
  }

  @override
  String get modulesSmsSetupRequired =>
      'Configure o acesso a SMS antes de ativar este módulo.';

  @override
  String get modulesSmsMonitoringStillEnabled =>
      'Não foi possível iniciar o monitoramento de SMS. O módulo continua ativado; desative-o novamente para tentar outra vez.';

  @override
  String get modulesSmsMonitoringDisabled =>
      'Não foi possível iniciar o monitoramento de SMS. O módulo foi desativado.';

  @override
  String get modulesSmsMonitoringUnconfirmed =>
      'Não foi possível iniciar o monitoramento de SMS. Não foi possível confirmar se o módulo está ativado.';

  @override
  String get modulesSmsMonitoringFailed =>
      'Não foi possível iniciar o monitoramento de SMS.';

  @override
  String get modulesSmsAndroidOnly =>
      'O acesso a SMS está disponível apenas no Android.';

  @override
  String get modulesSmsMonitoringNeedsSetup =>
      'O monitoramento de SMS precisa ser configurado.';

  @override
  String get modulesSmsMonitoringUnavailable =>
      'Não foi possível verificar o monitoramento de SMS.';

  @override
  String get modulesOperationIncomplete =>
      'Não foi possível concluir a operação do módulo.';

  @override
  String get modulesUnsupportedEvent => 'O módulo usa um evento incompatível.';

  @override
  String get modulesUnsupportedResult =>
      'O módulo retornou um resultado incompatível.';

  @override
  String get modulesUnsupportedField => 'O módulo usa um campo incompatível.';

  @override
  String get modulesResponseInvalid => 'A resposta do módulo é inválida.';

  @override
  String get modulesFileSelectionUnavailable => 'Indisponível aqui.';

  @override
  String modulesFileNotAccepted(String field) {
    return '$field não é um arquivo aceito.';
  }

  @override
  String get modulesSmsVerifyFailed =>
      'Não foi possível verificar o acesso a SMS.';

  @override
  String get modulesSmsAllowNotifications =>
      'Permita as notificações para manter o módulo Códigos SMS ativo em segundo plano.';

  @override
  String get modulesSmsNotGranted => 'O acesso a SMS não foi concedido.';

  @override
  String get modulesSmsConfigureFailed =>
      'Não foi possível configurar o acesso a SMS.';

  @override
  String get onboardingLinuxContinueBasic => 'Continuar com a captura básica';

  @override
  String get onboardingLinuxCompanionOptional =>
      'Opcional. Necessário para o Quick Paste e para os apps ignorados.';

  @override
  String get onboardingLinuxKeyboardOptional =>
      'Opcional. Necessário para que o Quick Paste volte ao app anterior.';

  @override
  String get onboardingLinuxWaylandClipboardUnavailable =>
      'O acesso à área de transferência não está disponível nesta sessão Wayland. Ative o complemento assinado para GNOME ou KDE e verifique novamente.';

  @override
  String get sharedLinuxCaptureWaylandUnreachable =>
      'Não é possível acessar a tela Wayland. Reinicie o CopyPaste.';

  @override
  String get sharedLinuxCaptureXwaylandOnly =>
      'Só o XWayland está acessível. Abra o CopyPaste pela área de trabalho.';

  @override
  String get sharedLinuxCaptureDataControlMissing =>
      'Este compositor bloqueia o acesso à área de transferência. Use uma sessão X11.';

  @override
  String get sharedLinuxCaptureCompanionRequired =>
      'A captura precisa do complemento da área de trabalho. Abra a configuração e, se a captura não começar, saia e entre novamente.';

  @override
  String get sharedLinuxCaptureCompanionOutdated =>
      'O complemento da área de trabalho está desatualizado. Abra a configuração para atualizá-lo e depois saia e entre novamente.';

  @override
  String get sharedLinuxCaptureNoSeat =>
      'O compositor não informa nenhum posto de entrada. Saia e entre novamente.';

  @override
  String get sharedLinuxCaptureSandboxed =>
      'A sandbox oculta a área de transferência. Instale o pacote deb ou o AppImage.';

  @override
  String get sharedLinuxCaptureX11Unreachable =>
      'Não é possível abrir a tela X11. Reinicie o CopyPaste.';

  @override
  String get sharedLinuxCaptureXfixesMissing =>
      'O servidor X não tem XFixes 2. Atualize-o ou use o Wayland.';

  @override
  String get sharedLinuxCaptureReconnecting =>
      'A conexão com a área de transferência caiu. Reconectando…';

  @override
  String get sharedLinuxCaptureBasic =>
      'A captura básica está ativa. As cópias são salvas sem o app de origem.';

  @override
  String get sharedLinuxCaptureExclusionsUnsupported =>
      'A captura da área de transferência está pausada por causa dos apps ignorados, pois esta área de trabalho não informa os apps de origem. Remova os apps ignorados para retomá-la.';

  @override
  String get sharedLinuxCaptureGnomeUnsupported =>
      'O CopyPaste ainda não é compatível com esta versão do GNOME, por isso a captura da área de transferência e o Quick Paste não funcionam aqui. Verifique se há uma atualização do CopyPaste.';

  @override
  String get sharedLinuxCaptureUnavailable =>
      'A captura da área de transferência não está disponível. Verifique novamente.';

  @override
  String get historyMoreActions => 'Mais ações';

  @override
  String get historyTagsAction => 'Etiquetas…';

  @override
  String deviceAuthReasonUnlockSecrets(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'desbloquear clipes secretos',
      'other': 'Desbloquear clipes secretos',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonCopySecret(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'copiar um clipe secreto',
      'other': 'Copiar um clipe secreto',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonUnlockApp(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'desbloquear o CopyPaste',
      'other': 'Desbloquear o CopyPaste',
    });
    return '$_temp0';
  }

  @override
  String get appLockTitle => 'O CopyPaste está bloqueado';

  @override
  String get appLockMessage => 'Desbloqueie para ver seu histórico.';

  @override
  String get appLockUnlock => 'Desbloquear';

  @override
  String get commonOn => 'Ativado';

  @override
  String get commonOff => 'Desativado';

  @override
  String get settingsQuickPasteStartFailed =>
      'Não foi possível iniciar o Quick Paste, então o atalho dele não funciona.';

  @override
  String settingsQuickPasteShortcutInUse(String shortcut) {
    return '$shortcut já é usado por outro app. Escolha outro atalho.';
  }

  @override
  String get devicesEmptyTitle => 'Nenhum outro dispositivo pareado ainda';

  @override
  String get devicesEmptyMessage =>
      'Pareie um dispositivo na mesma rede para sincronizar o histórico.';

  @override
  String get pairingStateNotCompleted => 'Pareamento não concluído';

  @override
  String get pairingStepInvite => 'Convite';

  @override
  String get pairingStepScan => 'Leitura';

  @override
  String get pairingStepCode => 'Código';

  @override
  String get pairingStepRequest => 'Solicitação';

  @override
  String get pairingStepConnect => 'Conexão';

  @override
  String get pairingStepConfirm => 'Confirmação';

  @override
  String get pairingStepPaired => 'Pareado';

  @override
  String get pairingOtherDevice => 'Outro dispositivo';

  @override
  String get pairingDecisionNotConfirmed => 'Ainda não confirmado';

  @override
  String get pairingDecisionSending => 'Enviando sua decisão…';

  @override
  String get pairingDecisionConfirmed => 'Confirmado';

  @override
  String get pairingDecisionRejected => 'Recusado';

  @override
  String get pairingDecisionWaiting => 'Aguardando confirmação';

  @override
  String get pairingDecisionUnknown => 'Resposta desconhecida';

  @override
  String get pairingCodeNotAccepted =>
      'Código não aceito. Ele pode ter expirado; verifique o outro dispositivo.';

  @override
  String get pairingDecisionAfterLocalConfirm => 'Exibido após sua confirmação';

  @override
  String syncHeaderDeviceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos',
      many: '$count dispositivos',
      one: '$count dispositivo',
    );
    return '$_temp0';
  }

  @override
  String historyClipLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas',
      many: '$count linhas',
      one: '$count linha',
    );
    return '$_temp0';
  }

  @override
  String get appNavigationLabel => 'Navegação principal';

  @override
  String sharedStepCounter(int step, int count) {
    return 'Etapa $step de $count';
  }

  @override
  String sharedStepSemantics(int step, int count, String name) {
    return 'Etapa $step de $count: $name';
  }

  @override
  String get modulesPhaseDownload => 'Download';

  @override
  String get modulesPhaseInstall => 'Instalação';

  @override
  String modulesInstallingModule(String module) {
    return 'Instalando $module';
  }

  @override
  String modulesUpdatingModule(String module) {
    return 'Atualizando $module';
  }

  @override
  String get commonDismiss => 'Dispensar';

  @override
  String get settingsRetentionConfirmTitle =>
      'Remover o histórico mais antigo?';

  @override
  String settingsRetentionConfirmMessage(String limit) {
    return 'Novo limite: $limit. Clipes não fixados mais antigos são excluídos permanentemente.';
  }

  @override
  String get settingsStorageQuotaConfirmTitle =>
      'Reduzir a cota de armazenamento?';

  @override
  String settingsStorageQuotaConfirmMessage(String size) {
    return 'Nova cota: $size. Os clipes não fixados mais antigos além dela são excluídos permanentemente.';
  }

  @override
  String get settingsHistoryLimitConfirmTitle => 'Reduzir o limite de clipes?';

  @override
  String settingsHistoryLimitConfirmMessage(String limit) {
    return 'Novo limite: $limit. Os clipes não fixados mais antigos além dele são excluídos permanentemente.';
  }

  @override
  String get settingsLimitConfirmAction => 'Aplicar limite';

  @override
  String get settingsHideEverywhereTitle =>
      'Ocultar o CopyPaste completamente?';

  @override
  String get settingsHideEverywhereMessage =>
      'Com os dois desativados, não há ícone. Inicie o CopyPaste novamente para abri-lo.';

  @override
  String settingsHideEverywhereShortcutMessage(String shortcut) {
    return 'Com os dois desativados, não há ícone. Para abrir, pressione $shortcut ou inicie o CopyPaste novamente.';
  }

  @override
  String get settingsHideEverywhereAction => 'Ocultar';

  @override
  String get settingsExportDoneTitle => 'Histórico de texto exportado';

  @override
  String get settingsBackupDoneTitle => 'Backup criado';

  @override
  String get settingsRestoreDoneTitle => 'Histórico restaurado';

  @override
  String get historyImportDoneTitle => 'Histórico importado';

  @override
  String get historyImportCancelledTitle => 'Importação interrompida';

  @override
  String get historyImportCancelledMessage =>
      'Os clipes já adicionados ficam no histórico.';

  @override
  String settingsExportedTextClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes de texto',
      many: '$count clipes de texto',
      one: '$count clipe de texto',
    );
    return '$_temp0';
  }

  @override
  String settingsExportUnreadableClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count não puderam ser lidos',
      many: '$count não puderam ser lidos',
      one: '$count não pôde ser lido',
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
      other: '$countString clipes importados',
      many: '$countString clipes importados',
      one: '$countString clipe importado',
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
      other: '$countString duplicados ignorados',
      many: '$countString duplicados ignorados',
      one: '$countString duplicado ignorado',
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
      other: '$countString ignorados',
      many: '$countString ignorados',
      one: '$countString ignorado',
    );
    return '$_temp0';
  }

  @override
  String settingsOutcomeDetail(String outcome, String detail) {
    return '$outcome · $detail';
  }

  @override
  String sharedSizeKibibytes(String size) {
    return '$size KiB';
  }

  @override
  String sharedSizeMebibytes(String size) {
    return '$size MiB';
  }

  @override
  String sharedSizeGibibytes(String size) {
    return '$size GiB';
  }

  @override
  String storageUsageOfQuota(String used, String quota) {
    return '$used usados de $quota';
  }

  @override
  String storageUsageNoQuota(String used) {
    return '$used usados';
  }

  @override
  String get storageUsageOverQuota => 'Cota excedida';

  @override
  String storageUsageOldestClip(String date) {
    return 'Clipe mais antigo: $date';
  }

  @override
  String storageUsageDetail(String usage, String detail) {
    return '$usage · $detail';
  }

  @override
  String settingsStorageQuotaConfirmRemovesMessage(String size, String used) {
    return 'Nova cota: $size. Há $used em uso, então os clipes não fixados mais antigos são excluídos permanentemente.';
  }

  @override
  String historySectionClipCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes',
      many: '$count clipes',
      one: '$count clipe',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenApp => 'Abrir o CopyPaste';

  @override
  String get trayOpenQuickPaste => 'Abrir o Quick Paste';

  @override
  String trayOpenQuickPasteWithShortcut(String shortcut) {
    return 'Abrir o Quick Paste ($shortcut)';
  }

  @override
  String get trayRecent => 'Recentes';

  @override
  String get trayRecentLoading => 'Carregando…';

  @override
  String get trayRecentFailed => 'Não foi possível carregar os clipes';

  @override
  String get trayRecentEmpty => 'Ainda não há clipes';

  @override
  String trayRecentHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes recentes ocultos',
      one: '1 clipe recente oculto',
    );
    return '$_temp0';
  }

  @override
  String get trayRecentSecret => 'Secreto';

  @override
  String get trayCopyLatestFromOtherDevice =>
      'Copiar o mais recente de outro dispositivo';

  @override
  String get trayCaptureNow => 'Capturar agora';

  @override
  String trayPausedUntil(String time) {
    return 'Pausado até $time';
  }

  @override
  String get trayPauseFor => 'Pausar por…';

  @override
  String get trayPauseFor15Minutes => '15 minutos';

  @override
  String get trayPauseForOneHour => '1 hora';

  @override
  String get trayPauseUntilResumed => 'Até eu retomar';

  @override
  String trayPasteQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paste Queue: $count clipes',
      one: 'Paste Queue: 1 clipe',
    );
    return '$_temp0';
  }

  @override
  String trayPasteQueueCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Coletando: $count clipes',
      one: 'Coletando: 1 clipe',
    );
    return '$_temp0';
  }

  @override
  String trayRecentlySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ignorados recentemente ($count)',
      many: 'Ignorados recentemente ($count)',
      one: 'Ignorado recentemente ($count)',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenContentRules => 'Abrir regras de conteúdo';

  @override
  String get trayRecentSettingsTitle => 'Barra de menus e bandeja';

  @override
  String get trayRecentSettingsDescription =>
      'O que o menu da barra de menus ou da bandeja mostra em Recentes.';

  @override
  String get trayRecentCountTitle => 'Clipes recentes';

  @override
  String get trayRecentCountDescription =>
      'Quantos dos clipes mais novos o menu mostra.';

  @override
  String get trayRecentPreviewTitle => 'Prévia dos clipes recentes';

  @override
  String get trayRecentPreviewDescription =>
      'Quanto texto dos clipes o menu mostra.';

  @override
  String get trayRecentPreviewFull => 'Prévia completa';

  @override
  String get trayRecentPreviewTitles => 'Somente tipo e origem';

  @override
  String get trayRecentPreviewHidden => 'Oculto';

  @override
  String get trayRecentSettingsKeywords =>
      'bandeja barra de menus recentes prévia privacidade quantidade';

  @override
  String get transformsPaletteTitle => 'Transformar texto';

  @override
  String get transformsFilterPlaceholder => 'Filtrar transformações';

  @override
  String get transformsNoMatches => 'Nenhuma transformação corresponde';

  @override
  String get transformsGroupResults => 'Resultados';

  @override
  String get transformsGroupSuggested => 'Sugeridas';

  @override
  String get transformsGroupRecent => 'Recentes';

  @override
  String get transformsGroupFavorites => 'Favoritas';

  @override
  String get transformsGroupPipelines => 'Pipelines';

  @override
  String get transformsCategoryStructure => 'JSON, YAML, CSV e XML';

  @override
  String get transformsCategoryEncode => 'Codificar e decodificar';

  @override
  String get transformsCategoryCase => 'Maiúsculas e minúsculas';

  @override
  String get transformsCategoryHash => 'Hashes';

  @override
  String get transformsCategoryLines => 'Linhas e espaços';

  @override
  String get transformsCategoryClean => 'Limpar';

  @override
  String get transformsCategoryUrl => 'Links';

  @override
  String get transformsCategoryMarkup => 'Texto formatado e Markdown';

  @override
  String get transformsCategoryDev => 'Desenvolvedor';

  @override
  String get transformsCategoryOther => 'Outras';

  @override
  String transformsStepLabel(int step, String name) {
    return '$step · $name';
  }

  @override
  String transformsThenLabel(String name) {
    return 'Depois: $name';
  }

  @override
  String get transformsStepEnabled => 'Executar esta etapa';

  @override
  String get transformsMoveEarlier => 'Mover para cima';

  @override
  String get transformsMoveLater => 'Mover para baixo';

  @override
  String get transformsRemoveStep => 'Remover etapa';

  @override
  String get transformsSavePipeline => 'Salvar como pipeline';

  @override
  String get transformsSavePipelineTitle => 'Salvar pipeline';

  @override
  String get transformsSavePipelineFailed =>
      'Não foi possível salvar o pipeline.';

  @override
  String get transformsPipelineNameLabel => 'Nome';

  @override
  String get transformsPipelineDescriptionLabel => 'Descrição (opcional)';

  @override
  String get transformsPipelineStepsLabel => 'Etapas';

  @override
  String get transformsPipelineNoSteps => 'Adicione pelo menos uma etapa.';

  @override
  String get transformsPipelineNameRequired => 'Digite um nome.';

  @override
  String get transformsPipelineNameTooLong => 'Use no máximo 80 caracteres.';

  @override
  String get transformsPipelineNameTaken => 'Outro pipeline já tem este nome.';

  @override
  String get transformsPipelineSavedTitle => 'Pipeline salvo';

  @override
  String transformsPipelineSavedMessage(String name) {
    return '$name agora está em Pipelines.';
  }

  @override
  String transformsPipelineSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etapas',
      many: '$count etapas',
      one: '$count etapa',
    );
    return '$_temp0';
  }

  @override
  String transformsPipelineCopyName(String name, int index) {
    return '$name ($index)';
  }

  @override
  String get transformsRemovedPipeline => 'Pipeline excluído';

  @override
  String get transformsNeedsNewerVersion =>
      'Requer uma versão mais recente do CopyPaste';

  @override
  String get transformsLoadFailed =>
      'Não foi possível carregar as transformações.';

  @override
  String get transformsNotTextTitle => 'As transformações funcionam com texto';

  @override
  String get transformsNotTextMessage =>
      'Este clipe é uma imagem, um arquivo ou uma cor. Escolha um clipe de texto ou copie um texto.';

  @override
  String get transformsPlainTextHint =>
      'O resultado é texto simples, sem formatação.';

  @override
  String get transformsNothingTitle => 'Nada para transformar';

  @override
  String get transformsNothingMessage =>
      'Copie um texto ou escolha um clipe do histórico.';

  @override
  String get transformsPickTransform => 'Escolha uma transformação';

  @override
  String get transformsPickTransformHint =>
      'Tab adiciona como etapa. Enter aplica o resultado.';

  @override
  String get transformsPreviewing => 'Atualizando prévia…';

  @override
  String transformsCounts(int lines, int words, int chars) {
    return 'Linhas: $lines · Palavras: $words · Caracteres: $chars';
  }

  @override
  String get transformsNoChanges => 'Sem alterações';

  @override
  String transformsTruncated(String size) {
    return 'Mostrando os primeiros 64 KiB de $size';
  }

  @override
  String get transformsRandom => 'Aleatório';

  @override
  String get transformsNotRun => 'Não executada';

  @override
  String get transformsSensitiveHidden =>
      'O resultado é confidencial e está oculto.';

  @override
  String get transformsReveal => 'Mostrar';

  @override
  String get transformsPaneOutput => 'Saída';

  @override
  String get transformsPaneInput => 'Entrada';

  @override
  String get transformsPaneChanges => 'Alterações';

  @override
  String get transformsCannotTransform =>
      'Não é possível transformar este texto';

  @override
  String transformsStepFailed(int step, String name, String message) {
    return 'Etapa $step · $name: $message';
  }

  @override
  String get transformsUseHexOutput => 'Mostrar em hexadecimal';

  @override
  String get transformsActionPaste => 'Colar';

  @override
  String get transformsActionSave => 'Salvar como novo clipe';

  @override
  String get transformsCopiedMessage => 'O resultado também está no histórico.';

  @override
  String get transformsSavedTitle => 'Salvo';

  @override
  String get transformsSavedMessage =>
      'O resultado é um novo clipe no histórico.';

  @override
  String get transformsPasteFailedTitle => 'Não foi possível colar';

  @override
  String get transformsPasteFailedMessage =>
      'O resultado está na área de transferência. Cole manualmente.';

  @override
  String transformsErrorAt(String message, int line, int column) {
    return '$message na linha $line, coluna $column';
  }

  @override
  String get transformsErrorBinary =>
      'Os dados decodificados são binários, não texto';

  @override
  String get transformsErrorTooLarge => 'Grande demais para transformar';

  @override
  String get transformsErrorInvalidParam =>
      'Uma configuração desta etapa não é válida';

  @override
  String get transformsErrorCancelled => 'Cancelado';

  @override
  String get transformsErrorTooExpensive => 'Padrão custoso demais';

  @override
  String get transformsErrorPattern => 'O padrão não é válido';

  @override
  String get transformsErrorTimestampUnit =>
      'Escolha se o número está em segundos ou milissegundos';

  @override
  String get transformsErrorTimeLimit => 'Demorou demais';

  @override
  String get transformsErrorExternalEntity =>
      'Entidades externas não são permitidas';

  @override
  String get transformsErrorJwtEncrypted =>
      'Tokens criptografados não podem ser decodificados';

  @override
  String get transformsErrorJson => 'JSON inválido';

  @override
  String get transformsErrorYaml => 'YAML inválido';

  @override
  String get transformsErrorXml => 'XML inválido';

  @override
  String get transformsErrorCsv => 'CSV inválido';

  @override
  String get transformsErrorBase64 => 'Base64 inválido';

  @override
  String get transformsErrorHex => 'Hexadecimal inválido';

  @override
  String get transformsErrorEscape => 'Sequência de escape inválida';

  @override
  String get transformsErrorUrl => 'Codificação percentual malformada';

  @override
  String get transformsErrorJwt => 'Não é um JWT válido';

  @override
  String get transformsErrorDate =>
      'Data ou carimbo de data/hora não reconhecido';

  @override
  String get transformsErrorGeneric =>
      'Esta etapa não consegue transformar sua entrada';

  @override
  String get transformsWarningSignedLink => 'Link assinado mantido inalterado';

  @override
  String get transformsWarningExpired => 'Expirado';

  @override
  String get transformsWarningNotYetValid => 'Ainda não é válido';

  @override
  String get transformsWarningSignatureNotVerified =>
      'Assinatura não verificada';

  @override
  String get transformsWarningDuplicateKeys => 'Chaves duplicadas';

  @override
  String get transformsWarningLenientJson => 'JSON fora do padrão aceito';

  @override
  String get transformsWarningDoubleEncoded =>
      'O JSON estava codificado duas vezes';

  @override
  String get transformsWarningEscapes =>
      'Sequências de escape desconhecidas mantidas como escritas';

  @override
  String get transformsWarningLocalZone => 'Fuso horário local presumido';

  @override
  String get transformsWarningNoMatches => 'Nenhuma correspondência';

  @override
  String get transformsWarningGeneric => 'Verifique o resultado';

  @override
  String get transformsRestoreTitle =>
      'Restaurar a área de transferência após colar';

  @override
  String get transformsRestoreDescription =>
      'Restaura a área de transferência anterior após colar.';

  @override
  String get transformsDefaultTitle => 'Transformação padrão ao colar';

  @override
  String get transformsDefaultDescription =>
      'Aplicada ao texto colado pelo Quick Paste.';

  @override
  String get transformsNoDefault => 'Nenhuma';

  @override
  String get transformsAppDefaultsTitle => 'Padrões por app';

  @override
  String get transformsAppDefaultsDescription =>
      'Usa outro padrão em apps específicos.';

  @override
  String transformsOtherPlatform(String platform) {
    return 'somente em $platform';
  }

  @override
  String get transformsAddApp => 'Adicionar app';

  @override
  String get transformsRemove => 'Remover';

  @override
  String get transformsFavoritesTitle => 'Favoritas';

  @override
  String get transformsFavoritesDescription =>
      'Aparecem entre as primeiras ao transformar texto.';

  @override
  String transformsFavoriteShortcut(String shortcut) {
    return '$shortcut em Transformar texto';
  }

  @override
  String get transformsAddFavorite => 'Adicionar favorita';

  @override
  String get transformsPipelinesTitle => 'Pipelines';

  @override
  String get transformsPipelinesDescription =>
      'Cadeias de transformações salvas.';

  @override
  String get transformsNewPipeline => 'Novo pipeline';

  @override
  String get transformsEditPipeline => 'Editar pipeline';

  @override
  String get transformsDuplicatePipeline => 'Duplicar';

  @override
  String get transformsDeletePipeline => 'Excluir';

  @override
  String transformsDeletePipelineTitle(String name) {
    return 'Excluir $name?';
  }

  @override
  String get transformsDeletePipelineMessage =>
      'Favoritas e padrões de colagem que a usam são removidos.';

  @override
  String get transformsDeletePipelineFailed =>
      'Não foi possível excluir o pipeline.';

  @override
  String get transformsAddStep => 'Adicionar etapa';

  @override
  String get transformsHiddenTitle => 'Transformações ocultas';

  @override
  String get transformsHiddenDescription => 'Não são listadas nem sugeridas.';

  @override
  String get transformsHideTransform => 'Ocultar uma transformação';

  @override
  String get transformsShow => 'Mostrar';

  @override
  String get transformsSuggestionsTitle => 'Sugestões';

  @override
  String get transformsSuggestionsDescription =>
      'Sugere transformações adequadas ao texto.';

  @override
  String get transformsDetectorJson => 'JSON';

  @override
  String get transformsDetectorJwt => 'JSON Web Tokens';

  @override
  String get transformsDetectorBase64 => 'Base64';

  @override
  String get transformsDetectorTrackingUrl =>
      'Links com parâmetros de rastreamento';

  @override
  String get transformsDetectorTimestamp => 'Carimbos de data/hora';

  @override
  String get transformsDetectorHtml => 'HTML';

  @override
  String get transformsDetectorMarkdown => 'Markdown';

  @override
  String get transformsTrackingTitle => 'Parâmetros de rastreamento';

  @override
  String get transformsTrackingDescription =>
      'Parâmetros de link para também remover ou sempre manter.';

  @override
  String get transformsTrackingRemoveLabel => 'Remover também';

  @override
  String get transformsTrackingAllowLabel => 'Sempre manter';

  @override
  String get transformsTrackingPlaceholder => 'nome ou nome@domínio e Enter';

  @override
  String get quickAccessUnavailableTitle =>
      'Status do acesso rápido indisponível';

  @override
  String get quickAccessActionFailedTitle => 'Não foi possível concluir';

  @override
  String get quickAccessActionFailedMessage =>
      'O Android não abriu a tela solicitada ou não salvou a alteração. Tente novamente.';

  @override
  String get quickAccessKeyboardTitle => 'Teclado de clipes';

  @override
  String get quickAccessKeyboardDescription =>
      'Ative Clipes do CopyPaste nas configurações de teclado.';

  @override
  String get quickAccessKeyboardOn => 'Ativado';

  @override
  String get quickAccessKeyboardOff => 'Desativado';

  @override
  String get quickAccessOpenKeyboardSettings =>
      'Abrir configurações do teclado';

  @override
  String get quickAccessKeyboardSearchDescription =>
      'Ative o teclado Clipes do CopyPaste.';

  @override
  String get quickAccessKeyboardKeywords =>
      'teclado método de entrada ime painel ativar';

  @override
  String get quickAccessSwitchKeyboardTitle => 'Mudar para o teclado de clipes';

  @override
  String get quickAccessSwitchKeyboardAction => 'Escolher teclado';

  @override
  String get quickAccessKeyboardCurrent => 'Teclado atual';

  @override
  String get quickAccessCaptureTierTitle => 'Modo de captura';

  @override
  String get quickAccessCaptureTierSearchDescription =>
      'Veja como os clipes de outros apps são salvos.';

  @override
  String get quickAccessCaptureTierKeywords =>
      'captura nível completo painel manual shizuku coletar';

  @override
  String get quickAccessTierFull =>
      'Completo: cada clipe é salvo em segundo plano';

  @override
  String get quickAccessTierAccessibility =>
      'Acessibilidade: salva as cópias detectadas com seu app';

  @override
  String get quickAccessTierPanelCollecting =>
      'Teclado de clipes: salva cada clipe enquanto está selecionado';

  @override
  String get quickAccessTierPanelCatchUp =>
      'Teclado de clipes: salva a área de transferência ao abrir';

  @override
  String get quickAccessTierManual =>
      'Manual: salve pelo app, um bloco, o widget ou Compartilhar';

  @override
  String get quickAccessTierPaused => 'Captura pausada';

  @override
  String get quickAccessAutoReturnTitle =>
      'Voltar ao teclado anterior após inserir';

  @override
  String get quickAccessAutoReturnDescription => 'Volta após inserir um clipe.';

  @override
  String get quickAccessAutoReturnKeywords =>
      'voltar teclado anterior automático inserir';

  @override
  String get quickAccessFocusSearchTitle =>
      'Focar na pesquisa ao abrir o teclado de clipes';

  @override
  String get quickAccessTilesTitle => 'Blocos de configurações rápidas';

  @override
  String get quickAccessTilesSearchDescription =>
      'Adicione os blocos Salvar área de transferência e Captura da área de transferência.';

  @override
  String get quickAccessTilesKeywords =>
      'configurações rápidas bloco painel salvar pausar';

  @override
  String get quickAccessTileInstructions =>
      'Deslize para baixo duas vezes, toque em Editar e adicione um bloco do CopyPaste.';

  @override
  String get quickAccessSaveTileTitle => 'Bloco Salvar área de transferência';

  @override
  String get quickAccessSaveTileDescription =>
      'Salva o conteúdo da área de transferência pelas configurações rápidas.';

  @override
  String get quickAccessCaptureTileTitle =>
      'Bloco Captura da área de transferência';

  @override
  String get quickAccessCaptureTileDescription =>
      'Pausa e retoma a captura pelas configurações rápidas.';

  @override
  String get quickAccessAddTile => 'Adicionar bloco';

  @override
  String get quickAccessTileAdded => 'Adicionado às configurações rápidas';

  @override
  String get quickAccessWidgetTitle => 'Widget Clipes recentes';

  @override
  String get quickAccessWidgetDescription =>
      'Clipes recentes na tela inicial, copiados com um toque.';

  @override
  String get quickAccessWidgetInstructions =>
      'Mantenha a tela inicial pressionada, toque em Widgets e adicione Clipes recentes.';

  @override
  String quickAccessWidgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count widgets adicionados',
      one: '1 widget adicionado',
      zero: 'Não adicionado',
    );
    return '$_temp0';
  }

  @override
  String get quickAccessAddWidget => 'Adicionar widget';

  @override
  String get quickAccessWidgetKeywords =>
      'tela inicial widget launcher recentes';

  @override
  String get quickAccessShareTargetTitle => 'Paste Queue no menu Compartilhar';

  @override
  String get quickAccessShareTargetDescription =>
      'Mostra “Adicionar à fila de colagem” ao compartilhar texto ou imagens.';

  @override
  String get quickAccessShareTargetKeywords =>
      'compartilhar menu enviar fila colagem paste queue adicionar';

  @override
  String get snippetsClipTooLarge =>
      'Mais de 256 KB, então este clipe abre somente para leitura.';

  @override
  String get snippetsConcealedConfirmAction => 'Continuar';

  @override
  String get snippetsConcealedConfirmMessage =>
      'Este dispositivo não pode verificar você. Continue só se ele for seu.';

  @override
  String get snippetsConcealedConfirmTitle => 'Confirme que é você';

  @override
  String get snippetsDiscard => 'Descartar';

  @override
  String get snippetsEditClip => 'Editar clipe';

  @override
  String get snippetsFormattingNotice =>
      'A formatação será removida ao salvar.';

  @override
  String get snippetsNewText => 'Novo texto';

  @override
  String get snippetsReplaceOriginal => 'Substituir o original';

  @override
  String get snippetsReplaceOriginalHint =>
      'Exclui o clipe original após salvar.';

  @override
  String get snippetsSaveFailed => 'Não foi possível salvar';

  @override
  String get snippetsUnsavedMessage => 'Salvar as alterações antes de fechar?';

  @override
  String get snippetsUnsavedTitle => 'Alterações não salvas';

  @override
  String get quickPasteTabQueue => 'Fila';

  @override
  String get quickPasteMaskedMode =>
      'Campo de senha: pré-visualizações ocultas';

  @override
  String quickPasteMaskedItem(String kind) {
    return 'Oculto: $kind';
  }

  @override
  String get quickPasteUnlockSecrets => 'Desbloquear clipes secretos';

  @override
  String quickPasteSelectedClip(
    int position,
    int count,
    String kind,
    String preview,
  ) {
    return '$position de $count, $kind, $preview';
  }

  @override
  String quickPasteSelectedClipFromApp(
    int position,
    int count,
    String kind,
    String app,
    String preview,
  ) {
    return '$position de $count, $kind de $app, $preview';
  }

  @override
  String quickPasteResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados',
      one: '1 resultado',
      zero: 'Nenhum resultado',
    );
    return '$_temp0';
  }

  @override
  String quickPasteResultCountMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mais de $count resultados',
      one: 'Mais de 1 resultado',
    );
    return '$_temp0';
  }

  @override
  String get quickPasteAutoPasteNeedsAccessibility =>
      'Acessibilidade desativada: Enter apenas copia';

  @override
  String get quickPasteAutoPasteNeedsKeyboard =>
      'Controle do teclado desativado: Enter apenas copia';

  @override
  String get quickPasteEnableAutoPaste => 'Ativar colagem automática';

  @override
  String quickPastePastingWith(String name) {
    return 'Colando com: $name';
  }

  @override
  String quickPastePasteOriginalHint(String shortcut) {
    return '$shortcut cola o original';
  }

  @override
  String get quickPasteDefaultSkipped => 'Transformação padrão ignorada';

  @override
  String get quickPasteDefaultSkippedMessage =>
      'O original foi usado em vez disso.';

  @override
  String get rulesLoadFailed =>
      'Não foi possível carregar as regras de conteúdo.';

  @override
  String get rulesNewRule => 'Nova regra';

  @override
  String get rulesEditRule => 'Editar regra';

  @override
  String get rulesUntitled => 'Regra sem nome';

  @override
  String get rulesBuiltinCredentials => 'Credenciais detectadas';

  @override
  String get rulesBuiltinPaymentCards => 'Números de cartão';

  @override
  String get rulesBuiltinCredentialsExpiry => 'Excluir credenciais detectadas';

  @override
  String get rulesPrivacyDefaultsTitle => 'Padrões de privacidade';

  @override
  String get rulesPrivacyDefaultsDescription =>
      'As configurações de privacidade valem antes de qualquer regra.';

  @override
  String get rulesPrivacyDefaultsKeywords =>
      'privacidade oculto temporário apps excluídos integradas credenciais senhas cartões';

  @override
  String get rulesOpenPrivacy => 'Abrir Privacidade';

  @override
  String get rulesMyRulesTitle => 'Minhas regras';

  @override
  String get rulesMyRulesDescription => 'Executadas em ordem nos novos clipes.';

  @override
  String get rulesMyRulesKeywords =>
      'regras automação etiqueta ignorar secreto expirar excluir padrão regex';

  @override
  String get rulesEmptyTitle => 'Nenhuma regra ainda';

  @override
  String get rulesDeletedTitle => 'Excluídas recentemente';

  @override
  String get rulesDeletedDescription => 'Restaure em até 30 dias.';

  @override
  String rulesDeletedAt(String time) {
    return 'Excluída: $time';
  }

  @override
  String get rulesRestore => 'Restaurar';

  @override
  String get rulesDeletedToast => 'Regra excluída';

  @override
  String get rulesDeletedToastMessage => 'Você pode restaurá-la por 30 dias.';

  @override
  String get rulesUndo => 'Desfazer';

  @override
  String rulesConflictMessage(String rule, String device) {
    return 'Uma edição simultânea de “$rule” em $device foi substituída por uma mais recente.';
  }

  @override
  String get rulesAnotherDevice => 'outro dispositivo';

  @override
  String get rulesRestoreConflict => 'Usar essa versão';

  @override
  String get rulesSkipLogTitle => 'Ignorados recentemente';

  @override
  String get rulesSkipLogDescription =>
      'Clipes que suas regras não salvaram neste dispositivo.';

  @override
  String get rulesSkipLogKeywords => 'ignorados não salvos registro';

  @override
  String get rulesSkipLogShow => 'Mostrar';

  @override
  String get rulesSkipLogEmpty => 'Nenhum clipe foi ignorado.';

  @override
  String get rulesUnknownApp => 'App desconhecido';

  @override
  String get rulesMatchesEverything => 'Qualquer clipe';

  @override
  String rulesSummary(String conditions, String actions) {
    return '$conditions → $actions';
  }

  @override
  String rulesSummaryStop(String summary) {
    return '$summary e parar';
  }

  @override
  String rulesConditionJoin(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': ' ou ',
      'other': ' e ',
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
    return '$action: $value';
  }

  @override
  String rulesRunsOn(String devices) {
    return 'Executa em $devices';
  }

  @override
  String rulesNewFromDevice(String device) {
    return 'Nova de $device';
  }

  @override
  String get rulesNeedsUpdateBadge => 'Requer atualização';

  @override
  String get rulesUpdateRequired =>
      'Atualize o CopyPaste para executar esta regra.';

  @override
  String get rulesErrorBadge => 'Erro';

  @override
  String rulesErrorHint(String problem) {
    return '$problem Até a correção, as correspondências são salvas como secretas.';
  }

  @override
  String get rulesReorder => 'Arraste para reordenar';

  @override
  String get rulesMoreActions => 'Mais ações';

  @override
  String get rulesEdit => 'Editar';

  @override
  String rulesMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'Mover para cima',
      'down': 'Mover para baixo',
      'top': 'Mover para o topo',
      'other': 'Mover para o fim',
    });
    return '$_temp0';
  }

  @override
  String get rulesApplyToItems => 'Aplicar a clipes existentes…';

  @override
  String get rulesResetBuiltin => 'Redefinir para o padrão';

  @override
  String get rulesNameLabel => 'Nome';

  @override
  String get rulesNamePlaceholder => 'Por exemplo, Links de trabalho';

  @override
  String get rulesWhenTitle => 'Quando';

  @override
  String rulesMatchMode(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': 'Qualquer condição corresponde',
      'other': 'Todas as condições correspondem',
    });
    return '$_temp0';
  }

  @override
  String get rulesNoConditions =>
      'Sem condições: esta regra se aplica a todos os clipes.';

  @override
  String get rulesAddCondition => 'Adicionar condição';

  @override
  String get rulesRemoveCondition => 'Remover condição';

  @override
  String rulesConditionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'content_text': 'Texto',
      'content_type': 'Tipo de conteúdo',
      'detected_kind': 'Tipo detectado',
      'source_app': 'App de origem',
      'size': 'Tamanho',
      'privacy_marker': 'Marcador de privacidade',
      'capture_origin': 'Origem',
      'other': 'Condição desconhecida',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'contém',
      'equals': 'é',
      'starts_with': 'começa com',
      'ends_with': 'termina com',
      'matches_regex': 'corresponde ao padrão',
      'other': 'corresponde',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'não contém',
      'equals': 'não é',
      'starts_with': 'não começa com',
      'ends_with': 'não termina com',
      'matches_regex': 'não corresponde ao padrão',
      'other': 'não corresponde',
    });
    return '$_temp0';
  }

  @override
  String rulesListOperator(String negate) {
    String _temp0 = intl.Intl.selectLogic(negate, {
      'true': 'não é',
      'other': 'é',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'é menor que',
      'other': 'é maior que',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'não é menor que',
      'other': 'não é maior que',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'lines': 'linhas',
      'bytes': 'bytes',
      'other': 'caracteres',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeValue(int count, String unit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linhas',
      many: '$count linhas',
      one: '$count linha',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bytes',
      many: '$count bytes',
      one: '$count byte',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caracteres',
      many: '$count caracteres',
      one: '$count caractere',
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
      'plain_text': 'Texto simples',
      'rich_text': 'Texto formatado',
      'image': 'Imagem',
      'files': 'Arquivos',
      'color': 'Cor',
      'link': 'Link',
      'other': 'Outro',
    });
    return '$_temp0';
  }

  @override
  String rulesDetectedKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'credential': 'Senha ou segredo',
      'url': 'Endereço da web',
      'email': 'Endereço de e-mail',
      'phone': 'Número de telefone',
      'code': 'Código',
      'color': 'Valor de cor',
      'json': 'JSON',
      'file_path': 'Caminho de arquivo',
      'number': 'Número',
      'one_time_code': 'Código de uso único',
      'payment_card': 'Número de cartão',
      'other': 'Outro',
    });
    return '$_temp0';
  }

  @override
  String rulesPrivacyMarker(String marker) {
    String _temp0 = intl.Intl.selectLogic(marker, {
      'concealed': 'Oculto',
      'transient': 'Temporário',
      'auto_generated': 'Gerado automaticamente',
      'excluded_from_history': 'Excluído do histórico',
      'other': 'Outro',
    });
    return '$_temp0';
  }

  @override
  String rulesCaptureOrigin(String origin) {
    String _temp0 = intl.Intl.selectLogic(origin, {
      'local_copy': 'Copiado neste dispositivo',
      'received': 'Recebido de outro dispositivo',
      'created_in_app': 'Criado no CopyPaste',
      'other': 'Outro',
    });
    return '$_temp0';
  }

  @override
  String get rulesValuePlaceholder => 'Texto a procurar';

  @override
  String get rulesPatternPlaceholder => 'Padrão, por exemplo ^ticket-[0-9]+';

  @override
  String get rulesPatternHint =>
      'Lookahead, lookbehind e referências retroativas não são compatíveis.';

  @override
  String get rulesCaseSensitive => 'Diferenciar maiúsculas';

  @override
  String get rulesUnknownConditionNotice =>
      'Esta condição vem de uma versão mais recente do CopyPaste.';

  @override
  String get rulesSourceAppNotice =>
      'No Android, só correspondem capturas do teclado ou da Acessibilidade.';

  @override
  String get rulesPrivacyMarkerNotice =>
      'Nem todo sistema informa todos os marcadores.';

  @override
  String get rulesThenTitle => 'Então';

  @override
  String get rulesNoActions => 'Adicione pelo menos uma ação.';

  @override
  String get rulesAddAction => 'Adicionar ação';

  @override
  String get rulesRemoveAction => 'Remover ação';

  @override
  String rulesActionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'dont_save': 'Não salvar',
      'mark_secret': 'Marcar como secreto',
      'hide_from_integrations': 'Ocultar das integrações',
      'delete_after': 'Excluir após',
      'add_tags': 'Adicionar etiquetas',
      'transform': 'Transformar',
      'other': 'Ação desconhecida',
    });
    return '$_temp0';
  }

  @override
  String rulesActionBlock(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'dont_save_alone':
          '“Não salvar” não pode ser combinado com outras ações.',
      'present': 'Esta regra já tem esta ação.',
      'other': 'Uma regra pode ter até 8 ações.',
    });
    return '$_temp0';
  }

  @override
  String get rulesUnknownActionNotice =>
      'Esta ação vem de uma versão mais recente do CopyPaste.';

  @override
  String get rulesDontSaveWarning =>
      'Clipes correspondentes nunca são salvos, indexados nem sincronizados.';

  @override
  String rulesMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String rulesHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String rulesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String get rulesClearClipboardAtExpiry =>
      'Limpar também a área de transferência se ainda tiver este clipe.';

  @override
  String get rulesNoTags => 'Crie etiquetas no Histórico para usá-las aqui.';

  @override
  String get rulesNoTransforms => 'Nenhuma transformação disponível.';

  @override
  String get rulesReplaceClipboard =>
      'Também substituir a área de transferência pelo resultado';

  @override
  String get rulesOptionsTitle => 'Opções';

  @override
  String get rulesEnabledSwitch => 'Ativada';

  @override
  String get rulesStopProcessing =>
      'Não processar as regras seguintes quando esta corresponder';

  @override
  String get rulesRunsOnLabel => 'Executa em';

  @override
  String get rulesAllDevices => 'Todos os dispositivos';

  @override
  String get rulesChosenDevices => 'Dispositivos escolhidos';

  @override
  String get rulesTestTitle => 'Testar';

  @override
  String get rulesSamplePlaceholder => 'Cole ou digite um texto de exemplo';

  @override
  String get rulesTestFullSet => 'Testar junto com todas as regras';

  @override
  String get rulesRunTest => 'Executar teste';

  @override
  String get rulesTestFailed => 'Não foi possível executar o teste.';

  @override
  String get rulesPreviewHistory => 'Pré-visualizar no histórico';

  @override
  String get rulesSaveFailed => 'Não foi possível salvar a regra.';

  @override
  String get rulesReadOnlyNotice =>
      'Criada por um CopyPaste mais recente. Atualize para editar ou executar.';

  @override
  String rulesProblem(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'invalid_definition': 'Não foi possível ler a regra.',
      'unsupported_schema':
          'Esta regra requer uma versão mais recente do CopyPaste.',
      'unknown_condition_type':
          'Esta condição requer uma versão mais recente do CopyPaste.',
      'unknown_action_type':
          'Esta ação requer uma versão mais recente do CopyPaste.',
      'too_many_conditions': 'Uma regra pode ter até 20 condições.',
      'too_many_actions': 'Uma regra pode ter até 8 ações.',
      'too_many_rules': 'Somente as primeiras 200 regras são executadas.',
      'no_actions': 'Adicione pelo menos uma ação.',
      'conflicting_actions':
          '“Não salvar” não pode ser combinado com outras ações.',
      'duplicate_action': 'Cada ação só pode ser usada uma vez.',
      'empty_value': 'Digite um valor.',
      'empty_list': 'Escolha pelo menos um valor.',
      'too_many_values': 'Escolha até 64 valores.',
      'invalid_value': 'Este valor não é válido.',
      'pattern_too_long': 'Os padrões podem ter até 2.000 caracteres.',
      'unsupported_look_around':
          'Lookahead e lookbehind não são compatíveis. Use duas condições com “Todas as condições correspondem”.',
      'unsupported_backreference':
          'Referências retroativas não são compatíveis.',
      'pattern_too_large':
          'Este padrão é complexo demais. Simplifique as repetições.',
      'invalid_pattern': 'Este padrão não é válido.',
      'invalid_duration': 'Escolha uma duração de 1 minuto a 90 dias.',
      'invalid_tags': 'Escolha pelo menos uma etiqueta.',
      'invalid_transform': 'Escolha uma transformação.',
      'other': 'Esta regra tem um problema.',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceLine(String label, String result) {
    return '$label: $result';
  }

  @override
  String rulesTraceResult(String result) {
    String _temp0 = intl.Intl.selectLogic(result, {
      'matched': 'corresponde',
      'not_matched': 'não corresponde',
      'unknown': 'desconhecido',
      'skipped': 'não executada',
      'other': 'erro',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceCondition(int number) {
    return 'Condição $number';
  }

  @override
  String get rulesTraceNoRules => 'Nenhuma regra foi avaliada.';

  @override
  String get rulesTraceStopped => 'As regras seguintes não foram executadas.';

  @override
  String get rulesTraceUnknownReason =>
      'Desconhecido para este clipe, então não corresponde.';

  @override
  String get rulesTraceRuleError =>
      'Esta regra não pôde ser executada, então as correspondências são salvas como secretas.';

  @override
  String get rulesTraceOutcomeTitle => 'Resultado';

  @override
  String get rulesTraceNoEffect => 'Nenhuma regra altera este clipe.';

  @override
  String get rulesTraceSkipped => 'Não é salvo';

  @override
  String get rulesTraceSecret => 'Salvo como secreto';

  @override
  String get rulesTraceHidden => 'Oculto das integrações';

  @override
  String rulesTraceExpires(String duration) {
    return 'Excluído após $duration';
  }

  @override
  String rulesTraceTags(String tags) {
    return 'Etiquetado: $tags';
  }

  @override
  String rulesTraceTransforms(String names) {
    return 'Transformado com $names';
  }

  @override
  String get rulesTraceOutput => 'Texto transformado';

  @override
  String get rulesTraceMatches => 'Texto correspondente';

  @override
  String get rulesPreviewTitle => 'Aplicar a clipes existentes';

  @override
  String rulesPreviewRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Verificando os últimos $count clipes…',
      many: 'Verificando os últimos $count clipes…',
      one: 'Verificando o último clipe…',
    );
    return '$_temp0';
  }

  @override
  String get rulesPreviewNone =>
      'Nenhum clipe recente corresponde a esta regra.';

  @override
  String rulesPreviewMatched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes correspondem',
      one: '1 clipe corresponde',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seriam excluídos',
      one: '1 seria excluído',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewSecret(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seriam marcados como secretos',
      one: '1 seria marcado como secreto',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seriam ocultados das integrações',
      one: '1 seria ocultado das integrações',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewExpiring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receberiam um horário de exclusão',
      one: '1 receberia um horário de exclusão',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seriam etiquetados',
      one: '1 seria etiquetado',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTruncated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Somente os últimos $count clipes foram verificados.',
      many: 'Somente os últimos $count clipes foram verificados.',
      one: 'Somente o último clipe foi verificado.',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewMore(int count) {
    return 'e mais $count';
  }

  @override
  String get rulesPreviewNote => 'Nada muda até você aplicar.';

  @override
  String get rulesSecretItem => 'Clipe secreto';

  @override
  String get rulesPreviewCancelled =>
      'A pré-visualização foi interrompida. Nada mudou.';

  @override
  String get rulesPreviewFailed =>
      'Não foi possível executar a pré-visualização.';

  @override
  String rulesApplyDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir $count clipes?',
      one: 'Excluir 1 clipe?',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyDeleteMessage =>
      'Os clipes correspondentes são excluídos em todos os seus dispositivos. Não é possível desfazer.';

  @override
  String get rulesApplyDeleteConfirm => 'Excluir e aplicar';

  @override
  String rulesApplyProgress(int done, int total) {
    return 'Aplicando: $done de $total';
  }

  @override
  String rulesApplyChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes alterados',
      one: '1 clipe alterado',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes excluídos',
      one: '1 clipe excluído',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Não foi possível alterar $count clipes',
      one: 'Não foi possível alterar 1 clipe',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyCancelled =>
      'Interrompido. As alterações feitas até agora permanecem.';

  @override
  String get historyActionEdit => 'Editar';

  @override
  String get historyActionAddToQueue => 'Adicionar à Paste Queue';

  @override
  String get historyActionSendTo => 'Enviar para…';

  @override
  String get historySendDialogTitle => 'Enviar para o dispositivo';

  @override
  String get historySendDescription =>
      'Envia agora, mesmo com a sincronização automática pausada.';

  @override
  String get historySendNoDevices =>
      'Nenhum dispositivo pareado sincronizou ainda.';

  @override
  String get historySendAction => 'Enviar';

  @override
  String get historySentTitle => 'Enviado';

  @override
  String get historySendFailedTitle => 'Não enviado';

  @override
  String historySendBlocked(String device) {
    return 'As configurações de sincronização de $device não permitem este clipe.';
  }

  @override
  String historySendFailed(String device) {
    return '$device não conseguiu receber o clipe. Verifique se ele está online e tente novamente.';
  }

  @override
  String get historySendUnavailable => 'O envio não está disponível agora.';

  @override
  String get historyActionTransform => 'Transformar…';

  @override
  String get historyActionExplain => 'Por que isto está aqui?';

  @override
  String get historyActionKeep => 'Manter';

  @override
  String get historyActionHideFromIntegrations => 'Ocultar das integrações';

  @override
  String get historyActionShowToIntegrations => 'Mostrar às integrações';

  @override
  String get historyNewClip => 'Novo clipe';

  @override
  String get historySavedTitle => 'Salvo';

  @override
  String get historyEditSaved =>
      'O texto editado é um novo clipe no topo do histórico.';

  @override
  String historyQueueAddedInOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clipes entraram na fila.',
      one: '1 clipe entrou na fila.',
    );
    return '$_temp0';
  }

  @override
  String get historyQueueAddFailed =>
      'Não foi possível adicionar à Paste Queue. Verifique se ela está ativada.';

  @override
  String get historyKeepFailed => 'Não foi possível manter este clipe.';

  @override
  String get historyIntegrationsFailed =>
      'Não foi possível alterar o que as integrações veem.';

  @override
  String get historyExplainFailed => 'Não foi possível carregar a explicação.';

  @override
  String get historyDeletesSoon => 'Será excluído em menos de um minuto';

  @override
  String historyDeletesInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Será excluído em $count min',
      one: 'Será excluído em 1 min',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Será excluído em $count h',
      one: 'Será excluído em 1 h',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Será excluído em $count dias',
      one: 'Será excluído em 1 dia',
    );
    return '$_temp0';
  }

  @override
  String get historyProvenanceManual => 'Manual';

  @override
  String get historyProvenanceEdited => 'Editado';

  @override
  String get historyProvenanceTransformed => 'Transformado';

  @override
  String get historyProvenanceModule => 'Módulo';

  @override
  String historyRuleTag(String name) {
    return '$name (auto)';
  }

  @override
  String get historyMetadataExpiry => 'Exclusão';

  @override
  String get historyMetadataRuleTags => 'Etiquetas automáticas';

  @override
  String modulesEnableTitle(String module) {
    return 'Ativar $module?';
  }

  @override
  String get modulesEnableAccess => 'Ele poderá:';

  @override
  String modulesCapability(String capability) {
    String _temp0 = intl.Intl.selectLogic(capability, {
      'history_read': 'Ler seu histórico da área de transferência',
      'clipboard_write': 'Copiar para sua área de transferência',
      'library_write': 'Salvar trechos e fixar clipes',
      'snippets': 'Ler seus trechos',
      'synced_records': 'Sincronizar os dados dele entre seus dispositivos',
      'local_state': 'Guardar os dados dele neste dispositivo',
      'prompts': 'Pedir que você confirme ações',
      'endpoints': 'Aceitar conexões de apps locais',
      'clipboard_read': 'Ler o texto da sua área de transferência',
      'other': 'Usar um serviço do CopyPaste',
    });
    return '$_temp0';
  }

  @override
  String modulesPromptFrom(String module) {
    return 'De $module';
  }

  @override
  String get modulesUnknownModule => 'Módulo desconhecido';

  @override
  String get modulesPromptAnswerFailed => 'Sua resposta não foi enviada.';

  @override
  String get modulesPromptNotificationBody =>
      'Abra o CopyPaste para responder.';

  @override
  String get clientApprovalTitle => 'Permitir este pedido de outro app?';

  @override
  String clientApprovalImportFile(String file) {
    return 'Importar $file para o histórico.';
  }

  @override
  String get clientApprovalDeleteAll => 'Excluir todos os clipes não fixados.';

  @override
  String clientApprovalBackup(String file) {
    return 'Salvar um backup do histórico como $file.';
  }

  @override
  String clientApprovalRestore(String file) {
    return 'Substituir o histórico pelo backup $file.';
  }

  @override
  String clientApprovalSendClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enviar $count clipes para seus dispositivos pareados.',
      one: 'Enviar 1 clipe para seus dispositivos pareados.',
    );
    return '$_temp0';
  }

  @override
  String clientApprovalRestoreAdd(String file) {
    return 'Adicionar ao histórico os clipes do backup $file.';
  }

  @override
  String clientApprovalImportHistory(String app) {
    return 'Importar o histórico da área de transferência do $app.';
  }

  @override
  String get clientApprovalHint =>
      'Permita só se você iniciou isso, por exemplo em um terminal.';

  @override
  String get clientApprovalAllow => 'Permitir';

  @override
  String get clientApprovalDeny => 'Não permitir';

  @override
  String get modulesUnknownDevice => 'Dispositivo desconhecido';

  @override
  String get modulesChooseDevices => 'Escolher dispositivos';

  @override
  String get modulesAddApp => 'Adicionar app';

  @override
  String modulesRemoveApp(String app) {
    return 'Remover $app';
  }

  @override
  String get modulesNoApps => 'Nenhum app escolhido';

  @override
  String get settingsSectionDiagnostics => 'Diagnóstico';

  @override
  String get settingsSectionDiagnosticsSummary =>
      'Logs para solução de problemas. O conteúdo da área de transferência nunca é registrado.';

  @override
  String get diagnosticsSearchPlaceholder => 'Pesquisar nos logs';

  @override
  String get diagnosticsAllLevels => 'Todos os níveis';

  @override
  String get diagnosticsAllProcesses => 'Todos os processos';

  @override
  String get diagnosticsLevelError => 'Erro';

  @override
  String get diagnosticsLevelWarning => 'Aviso';

  @override
  String get diagnosticsLevelInfo => 'Info';

  @override
  String get diagnosticsLevelDebug => 'Depuração';

  @override
  String get diagnosticsLevelTrace => 'Rastreamento';

  @override
  String get diagnosticsProcessApp => 'App';

  @override
  String get diagnosticsProcessDaemon => 'Serviço em segundo plano';

  @override
  String get diagnosticsRefresh => 'Atualizar';

  @override
  String get diagnosticsExport => 'Exportar';

  @override
  String get diagnosticsExportFileType => 'Arquivo de texto';

  @override
  String get diagnosticsExported => 'Diagnóstico exportado';

  @override
  String get diagnosticsExportFailed => 'Falha na exportação';

  @override
  String get diagnosticsExportFailedMessage =>
      'Não foi possível salvar o arquivo de log.';

  @override
  String get diagnosticsLoadFailed => 'Não foi possível carregar os logs';

  @override
  String get diagnosticsEmpty => 'Nenhuma entrada de log';

  @override
  String get diagnosticsLogLevelTitle => 'Nível de registro';

  @override
  String get diagnosticsLogLevelDescription =>
      'Quantos detalhes são registrados neste dispositivo.';

  @override
  String get diagnosticsRecentProblemsTitle => 'Problemas recentes';

  @override
  String get diagnosticsRecentProblemsDescription =>
      'Falhas desde que o CopyPaste abriu, recentes primeiro.';

  @override
  String get diagnosticsRecentProblemsEmpty =>
      'Nenhum problema desde que o CopyPaste abriu';

  @override
  String get diagnosticsTooLargeTitle => 'Cópias grandes demais para salvar';

  @override
  String get diagnosticsTooLargeDescription =>
      'Recusadas pelo limite de tamanho desde a última inicialização.';

  @override
  String get onboardingAndroidCaptureMethod => 'Método de deteção';

  @override
  String get onboardingAndroidLogTrigger => 'Registo do sistema (recomendado)';

  @override
  String get onboardingAndroidLogTriggerDescription =>
      'Instantâneo, sem gasto extra de bateria. Requer acesso via Shizuku ou ADB uma vez.';

  @override
  String get onboardingAndroidPolling => 'Sondagem';

  @override
  String get onboardingAndroidPollingDescription =>
      'Verifica a cada segundo enquanto o ecrã está ligado. Requer apenas acesso de sobreposição; gasta mais bateria.';

  @override
  String get onboardingAndroidOverlay => 'Mostrar sobre outras apps';

  @override
  String get onboardingAndroidOverlayDescription =>
      'Permite que uma janela invisível de 1 píxel leia a área de transferência.';

  @override
  String get onboardingAndroidLogAccess => 'Acesso aos registros';

  @override
  String get onboardingAndroidLogAccessAsking =>
      'Quando o Android pedir, permita o acesso único';

  @override
  String get onboardingAndroidLogAccessDenied =>
      'Recusado. A verificação por sobreposição captura no lugar.';

  @override
  String get onboardingAndroidRestrictedSettings => 'Chave desativada?';

  @override
  String get onboardingAndroidRestrictedSettingsDescription =>
      'Informações do app → ⋮ → Permitir configurações restritas';

  @override
  String get onboardingAndroidAppInfo => 'Informações';

  @override
  String get onboardingAndroidAppInfoFailed =>
      'Não foi possível abrir as informações do app.';

  @override
  String get onboardingAndroidScreenshotAccessFailed =>
      'Não foi possível pedir acesso às fotos.';

  @override
  String get onboardingAndroidOverlaySettingsFailed =>
      'Não foi possível abrir as definições de sobreposição.';

  @override
  String get onboardingAndroidAccessibility =>
      'Acessibilidade (CopyPaste Access)';

  @override
  String get onboardingAndroidAccessibilityDescription =>
      'Sem ADB nem sondagem. Salva as cópias detectadas com seu app.';

  @override
  String get onboardingAndroidAccessApp => 'CopyPaste Access';

  @override
  String get onboardingAndroidAccessAppDescription =>
      'App separado, o único que usa a Acessibilidade';

  @override
  String get onboardingAndroidAccessRestricted =>
      'Permitir configurações restritas';

  @override
  String get onboardingAndroidAccessRestrictedDescription =>
      'Se bloqueado: Informações do app → ⋮ → Permitir configurações restritas';

  @override
  String get onboardingAndroidAccessService => 'Ativar o CopyPaste Access';

  @override
  String get onboardingAndroidAccessServiceDescription =>
      'Fica nas configurações de Acessibilidade.';

  @override
  String get onboardingAndroidAccessTurnOn => 'Ativar';

  @override
  String get onboardingAndroidAccessLimits =>
      'Vê o app em primeiro plano e toques em Copiar; pode perder cópias.';

  @override
  String get onboardingAndroidAccessDisclosureTitle =>
      'O que o CopyPaste Access lê';

  @override
  String get onboardingAndroidAccessDisclosureApp =>
      'Qual app está em primeiro plano.';

  @override
  String get onboardingAndroidAccessDisclosureLabels =>
      'O rótulo do botão tocado, para reconhecer Copiar.';

  @override
  String get onboardingAndroidAccessDisclosureNotices =>
      'Avisos de “copiado” do Android e dos apps.';

  @override
  String get onboardingAndroidAccessDisclosureNothingElse =>
      'Nada mais da tela, e não guarda nada.';

  @override
  String get onboardingAndroidAccessDisclosureDevice =>
      'Os clipes ficam neste dispositivo, exceto pela sua própria sincronização.';

  @override
  String get onboardingAndroidAccessDownloadFailed =>
      'Não foi possível abrir o download do CopyPaste Access.';

  @override
  String get onboardingAndroidAccessSettingsFailed =>
      'Não foi possível abrir as configurações.';

  @override
  String get settingsBackgroundSyncTitle => 'Sincronização em segundo plano';

  @override
  String get settingsBackgroundSyncDescription =>
      'Continuar a sincronizar com a app fechada. Mostra uma notificação.';

  @override
  String get settingsBackgroundSyncKeywords =>
      'segundo plano persistente serviço notificação bateria keep alive persistent service notification battery';

  @override
  String get settingsBackgroundSyncStoppedTitle =>
      'A sincronização em segundo plano não está a ser executada';

  @override
  String get settingsBackgroundSyncStoppedMessage =>
      'Permita notificações para que o Android mantenha a sincronização.';

  @override
  String get settingsBackgroundSyncResume => 'Retomar sincronização';

  @override
  String get quickAccessSendShortcutTitle =>
      'Atalho «Enviar área de transferência»';

  @override
  String get quickAccessSendShortcutDescription =>
      'Guarda a área de transferência atual e envia-a para os seus dispositivos.';

  @override
  String get quickAccessTransformShortcutTitle =>
      'Atalho «Transformar área de transferência»';

  @override
  String get quickAccessTransformShortcutDescription =>
      'Abre as transformações da área de transferência atual.';

  @override
  String get quickAccessAddToHomeScreen => 'Adicionar ao ecrã principal';

  @override
  String get quickAccessShortcutKeywords =>
      'atalho ecrã principal launcher ícone shortcut home screen launcher icon';

  @override
  String fileSetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: '$count arquivo',
    );
    return '$_temp0';
  }

  @override
  String get fileSetShowFolder => 'Mostrar pasta';

  @override
  String get transfersResume => 'Retomar';

  @override
  String get settingsStartInBackgroundTitle => 'Iniciar em segundo plano';

  @override
  String get settingsStartInBackgroundDescription =>
      'Mantém a janela fechada ao iniciar a sessão.';

  @override
  String get settingsWindowGlassTitle => 'Efeito de vidro';

  @override
  String get settingsWindowGlassDescription =>
      'Desfoca a área de trabalho atrás da janela quando o sistema permite.';

  @override
  String get settingsRestoreClipboardTitle =>
      'Restaurar a área de transferência ao iniciar';

  @override
  String get settingsRestoreClipboardDescription =>
      'Coloca o clipe mais recente numa área de transferência vazia, exceto se for secreto.';

  @override
  String get settingsStorageUsageTitle => 'Uso do armazenamento';

  @override
  String get settingsStorageUsageDescription =>
      'Espaço que o CopyPaste usa neste dispositivo.';

  @override
  String get settingsStorageUsageUnavailable =>
      'Não foi possível ler o uso do armazenamento.';

  @override
  String get settingsStorageHistory => 'Histórico';

  @override
  String get settingsStorageFiles => 'Ficheiros';

  @override
  String get settingsStorageCaches => 'Caches';

  @override
  String get settingsStorageUpgradeBackups => 'Cópias de atualização';

  @override
  String get settingsStorageOther => 'Registos, módulos e definições';

  @override
  String get settingsStorageTotal => 'Total';

  @override
  String get settingsClearCacheTitle => 'Limpar cache';

  @override
  String get settingsClearCacheDescription =>
      'Remove pré-visualizações e ficheiros temporários. O histórico mantém-se.';

  @override
  String get settingsClearCacheAction => 'Limpar';

  @override
  String get settingsClearCacheDoneTitle => 'Cache limpa';

  @override
  String get settingsClearCacheDoneMessage =>
      'As pré-visualizações são recriadas quando necessário.';

  @override
  String get settingsClearCacheFailed => 'Não foi possível limpar a cache.';

  @override
  String get settingsDataFolderTitle => 'Pasta de dados';

  @override
  String get settingsDataFolderDescription =>
      'Mostra onde ficam o histórico, as cópias e os módulos.';

  @override
  String get settingsLogsFolderTitle => 'Pasta de registos';

  @override
  String get settingsOpenFolderAction => 'Abrir';

  @override
  String get settingsOpenFolderFailed => 'Não foi possível abrir a pasta.';

  @override
  String get settingsConfirmDeleteTitle => 'Confirmar antes de eliminar';

  @override
  String get settingsConfirmDeleteDescription =>
      'Perguntar antes de eliminar um clipe. Eliminar vários pergunta sempre.';

  @override
  String get settingsUpgradeBackupsTitle => 'Cópias de atualização';

  @override
  String get settingsUpgradeBackupsDescription =>
      'Cópias criptografadas feitas antes de atualizar os dados. As 5 mais recentes são mantidas.';

  @override
  String get settingsUpgradeBackupsEmpty =>
      'Ainda não há cópias de atualização.';

  @override
  String settingsUpgradeBackupEntry(String date, String size) {
    return '$date · $size';
  }

  @override
  String get settingsUpgradeBackupRestoreAction => 'Restaurar';

  @override
  String get settingsUpgradeBackupRestoreTitle => 'Restaurar esta cópia?';

  @override
  String settingsUpgradeBackupRestoreMessage(String date) {
    return 'O histórico é substituído pela cópia de $date. Os clipes adicionados depois são removidos.';
  }

  @override
  String get settingsDownloadUpdatesTitle =>
      'Transferir atualizações em segundo plano';

  @override
  String get settingsDownloadUpdatesDescription =>
      'Baixa e verifica as atualizações com antecedência para instalar na hora.';

  @override
  String get settingsWhatsNewTitle => 'Novidades';

  @override
  String get settingsWhatsNewDescription => 'Notas desta versão';

  @override
  String get settingsDocumentationTitle => 'Documentação';

  @override
  String get settingsDocumentationDescription =>
      'Guias e respostas a perguntas frequentes';

  @override
  String get settingsReportProblemTitle => 'Relatar um problema';

  @override
  String get settingsReportProblemDescription =>
      'Abre uma issue do GitHub preenchida; você escolhe o que adicionar';

  @override
  String get settingsOpenPageAction => 'Abrir';

  @override
  String get settingsReportProblemAction => 'Relatar';

  @override
  String get settingsHelpKeywords =>
      'ajuda comentários erro alterações help feedback bug issue changelog github';

  @override
  String get settingsPageOpenFailed =>
      'Não foi possível abrir a página no navegador.';

  @override
  String settingsUpdateDownloadedReady(String available) {
    return 'O CopyPaste $available foi transferido e está pronto a instalar.';
  }

  @override
  String get devicesSpaceTitle => 'Seu espaço';

  @override
  String get devicesLocalNetworkTitle => 'Dispositivos por perto';

  @override
  String get devicesLocalNetworkDescription =>
      'Necessário para parear e sincronizar neste Wi-Fi';

  @override
  String devicesSpaceSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos',
      one: 'Apenas este dispositivo',
    );
    return '$_temp0';
  }

  @override
  String get devicesSpaceKeyPending =>
      'Dispositivos offline recebem a nova chave quando ficarem online.';

  @override
  String get devicesSpaceWaitingForKey => 'Precisa da nova chave';

  @override
  String get devicesNewBadge => 'Novo';

  @override
  String devicesAddedBy(String name) {
    return 'Adicionado por $name';
  }

  @override
  String get devicesJoinedWithAccount => 'Entrou pela conta na nuvem';

  @override
  String get devicesSpaceRemovedTitle => 'Fora de um espaço';

  @override
  String get devicesSpaceRemovedMessage =>
      'Este dispositivo foi removido ou saiu. O histórico dele fica aqui.';

  @override
  String get devicesSpaceJoin => 'Entrar em um espaço';

  @override
  String get devicesRemoveFromSpace => 'Remover do espaço';

  @override
  String devicesRemoveDialogTitle(String device) {
    return 'Remover $device?';
  }

  @override
  String get devicesRemoveDialogMessage =>
      'Ele será removido de todos os seus dispositivos e não poderá ler nada sincronizado a partir de agora.';

  @override
  String get devicesRemoveKeepPrompt =>
      'Estes dispositivos também serão removidos. Marque os que ficam.';

  @override
  String get devicesRemoveNewPassphrase =>
      'Nova frase de sincronização, como quatro palavras aleatórias';

  @override
  String get devicesRemoveNewPassphraseHint =>
      'O dispositivo removido conhece sua frase e sessão.';

  @override
  String get devicesRemoveSignOutOthers =>
      'Desconectar outros dispositivos da conta na nuvem';

  @override
  String get devicesPassphraseTooShort => 'Use pelo menos 12 caracteres.';

  @override
  String get devicesLeaveSpace => 'Sair do espaço';

  @override
  String get devicesLeaveDialogTitle => 'Sair deste espaço?';

  @override
  String get devicesLeaveDialogMessage =>
      'Seus outros dispositivos vão remover este. O histórico dele fica aqui.';

  @override
  String get devicesLeave => 'Sair';

  @override
  String get onboardingSpaceTitle => 'Seus dispositivos';

  @override
  String get onboardingSpaceSubtitle =>
      'Sincronize a área de transferência entre seus próprios dispositivos. Tudo continua criptografado.';

  @override
  String get onboardingDevicesFirstTitle => 'Este é meu primeiro dispositivo';

  @override
  String get onboardingDevicesFirstDescription =>
      'Pareie os outros depois em Dispositivos.';

  @override
  String get onboardingDevicesPairTitle => 'Parear com outro dispositivo';

  @override
  String get onboardingDevicesPairDescription =>
      'O CopyPaste já está instalado nele.';

  @override
  String get onboardingSpaceLater => 'Mais tarde';

  @override
  String get onboardingBadgeSetup => 'Configuração';

  @override
  String get onboardingBadgeDevices => 'Dispositivos';

  @override
  String get onboardingPairSkip => 'Mais tarde';

  @override
  String get onboardingPairInterruptedTitle => 'O pareamento não foi concluído';

  @override
  String get onboardingPairInterruptedMessage =>
      'Tente novamente ou continue e pareie depois em Dispositivos.';

  @override
  String get settingsSectionShortcuts => 'Atalhos';

  @override
  String get settingsSectionShortcutsSummary =>
      'Atalhos de teclado globais. Desative os que não usa.';

  @override
  String get shortcutsTitle => 'Atalhos de teclado';

  @override
  String get shortcutsSettingDescription =>
      'Todos os atalhos do app em uma lista';

  @override
  String get shortcutsShowAction => 'Mostrar';

  @override
  String get shortcutsRefresh => 'Atualizar';

  @override
  String get shortcutsCloseOverlay => 'Fechar painel ou página';

  @override
  String get shortcutsFullScreen => 'Tela cheia';

  @override
  String get shortcutsCloseWindow => 'Fechar janela';

  @override
  String get shortcutsMoveSelection => 'Clipe anterior ou seguinte';

  @override
  String get shortcutsFirstLast => 'Primeiro ou último clipe';

  @override
  String get shortcutsPage => 'Página anterior ou seguinte';

  @override
  String get shortcutsSelectAll => 'Selecionar tudo';

  @override
  String get shortcutsInvertPaste => 'Copiar em vez de colar, ou o contrário';

  @override
  String get shortcutsPickClip => 'Colar o clipe 1 a 9';

  @override
  String get shortcutsNextTab => 'Guia seguinte ou anterior';

  @override
  String get settingsShortcutEnabledLabel => 'Desativar este atalho';

  @override
  String get settingsWelcomeTourTitle => 'Tour de boas-vindas';

  @override
  String get settingsWelcomeTourDescription => 'Refaça a configuração inicial.';

  @override
  String get settingsWelcomeTourAction => 'Mostrar de novo';

  @override
  String get modulesDetails => 'Detalhes';

  @override
  String get modulesDetailsInstructions => 'Como usar';

  @override
  String get modulesDetailsFeatures => 'O que adiciona';

  @override
  String get modulesDetailsSearch =>
      'Encontra clipes pelo significado com um modelo local.';

  @override
  String get modulesDetailsPermissions => 'Permissões';

  @override
  String get modulesDetailsPermissionsPending =>
      'Listadas após instalar. Você as confirma ao ativar o módulo.';

  @override
  String get modulesDetailsNoPermissions => 'Não precisa de permissões.';

  @override
  String get modulesDetailsInformation => 'Informações';

  @override
  String get modulesDetailsVersion => 'Versão';

  @override
  String get modulesDetailsSize => 'Tamanho';

  @override
  String get modulesDetailsRequirements => 'Requisitos';

  @override
  String get modulesDetailsStatus => 'Estado';

  @override
  String get errorUnexpected => 'Algo deu errado. Tente novamente.';

  @override
  String get errorRuntimeUnavailable =>
      'O CopyPaste não está em execução em segundo plano. Reinicie o app.';

  @override
  String get errorRuntimeStartFailed =>
      'O CopyPaste não conseguiu iniciar o serviço em segundo plano. Reinicie o app.';

  @override
  String get errorRuntimeStarting =>
      'O CopyPaste ainda está iniciando. Tente novamente em instantes.';

  @override
  String get errorRuntimeTimeout =>
      'O CopyPaste não respondeu a tempo. Tente novamente.';

  @override
  String get errorRuntimeMismatch =>
      'O CopyPaste foi atualizado. Reinicie o app para concluir.';

  @override
  String get errorPeerUnreachable =>
      'Não foi possível alcançar o outro dispositivo. Verifique se ele está online.';

  @override
  String get errorPeerVersion =>
      'O outro dispositivo usa uma versão incompatível do CopyPaste. Atualize os dois dispositivos.';

  @override
  String get errorRateLimited =>
      'Muitas tentativas. Aguarde um momento e tente novamente.';

  @override
  String get errorPairingLimit =>
      'É possível parear até 16 dispositivos. Remova um primeiro.';

  @override
  String devicesSyncFailedWith(String devices) {
    return 'Não foi possível sincronizar com $devices.';
  }

  @override
  String get transfersUnavailableTitle =>
      'Não foi possível carregar as transferências';

  @override
  String get historyTagsLoadFailedTitle => 'Não foi possível carregar as tags';

  @override
  String get settingsEraseAllDataTitle => 'Apagar todos os dados';

  @override
  String get settingsEraseAllDataDescription =>
      'Remove o histórico, as configurações e a chave de criptografia e fecha o CopyPaste.';

  @override
  String get settingsEraseAllDataAction => 'Apagar tudo';

  @override
  String get settingsEraseAllDataConfirmTitle =>
      'Apagar todos os dados do CopyPaste?';

  @override
  String get settingsEraseAllDataConfirmMessage =>
      'O histórico, os arquivos, as configurações e a chave de criptografia deste dispositivo serão apagados e o CopyPaste será fechado. Dispositivos pareados e cópias na nuvem são mantidos. Isso não pode ser desfeito.';

  @override
  String get settingsEraseAllDataFailed =>
      'Não foi possível apagar alguns dados do CopyPaste.';
}
