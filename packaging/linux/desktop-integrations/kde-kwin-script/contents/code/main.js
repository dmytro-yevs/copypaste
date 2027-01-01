const HOST_BUS_NAME = 'app.copypaste.CopyPaste';
const HOST_OBJECT_PATH = '/app/copypaste/WaylandIntegration';
const HOST_INTERFACE = 'app.copypaste.WaylandIntegration';
const HOST_DESKTOP_FILE_NAME = 'com.copypaste.CopyPaste';
const QUICK_PASTE_CAPTION = 'CopyPaste Quick Paste';

let activeTransaction = null;
let awaitingShortcut = false;
let awaitGeneration = 0;
let awaitHostPid = null;
let restorePending = null;
let deadlineTimer = null;
let qualificationTimer = null;
let qualificationClose = null;
// Until then, a main window that was hidden in the tray may appear. One that
// shows a large clip needs seconds for its first frame.
let mainWindowDeadline = 0;

function newTransactionId() {
    return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, character => {
        const random = Math.floor(Math.random() * 16);
        const value = character === 'x' ? random : (random & 0x3) | 0x8;
        return value.toString(16);
    });
}

function callHost(method, transactionId, callback) {
    callDBus(
        HOST_BUS_NAME,
        HOST_OBJECT_PATH,
        HOST_INTERFACE,
        method,
        transactionId,
        callback
    );
}

function isHostWindow(window) {
    return window && !window.deleted && window.desktopFileName === HOST_DESKTOP_FILE_NAME;
}

function isQuickPasteWindow(window) {
    return isHostWindow(window) && window.caption === QUICK_PASTE_CAPTION;
}

function isMainWindow(window) {
    return isHostWindow(window) && !isQuickPasteWindow(window);
}

function qualificationHostWindow(pid) {
    return workspace.windowList().find(window => isHostWindow(window) && window.pid === pid);
}

function reportQualification(transaction, pid, mapped) {
    callDBus(HOST_BUS_NAME, HOST_OBJECT_PATH, HOST_INTERFACE,
        'QualificationObserved', transaction, pid, HOST_DESKTOP_FILE_NAME,
        'main', mapped, () => {});
}

function awaitQualification() {
    callDBus(HOST_BUS_NAME, HOST_OBJECT_PATH, HOST_INTERFACE,
        'AwaitQualification', (transaction, action, pid) => {
            if (!transaction || !action || !pid || qualificationClose?.transaction === transaction)
                return;
            const window = qualificationHostWindow(pid);
            if (!window)
                return;
            if (action === 'close-main') {
                qualificationClose = {transaction, pid, window};
                window.closeWindow();
            } else if (action === 'quick-paste' && workspace.activeWindow === window) {
                beginQuickPaste();
            }
        });
}

function armQualification() {
    const hostPid = awaitHostPid;
    callDBus(HOST_BUS_NAME, HOST_OBJECT_PATH, HOST_INTERFACE,
        'QualificationEnabled', enabled => {
            if (!enabled || hostPid !== awaitHostPid || qualificationTimer)
                return;
            qualificationTimer = new QTimer();
            qualificationTimer.interval = 250;
            qualificationTimer.timeout.connect(awaitQualification);
            qualificationTimer.start();
        });
}

function recoverAwaitForHostWindow(window) {
    if (!isHostWindow(window) || activeTransaction)
        return;
    if (awaitHostPid !== window.pid) {
        awaitHostPid = window.pid;
        awaitGeneration += 1;
        awaitingShortcut = false;
        if (qualificationTimer)
            qualificationTimer.stop();
        qualificationTimer = null;
        qualificationClose = null;
        armQualification();
    }
    awaitQuickPaste();
}

function cancelTransaction(pending) {
    if (activeTransaction !== pending)
        return;
    restoreFocusWithoutPaste(pending);
    finishTransaction(pending);
    callHost('CancelQuickPaste', pending.id, () => {});
    awaitQuickPaste();
}

function restoreFocusWithoutPaste(pending) {
    if (!pending.window || pending.window.deleted || !pending.presentationWindow || pending.presentationWindow.deleted)
        return;
    if (workspace.activeWindow === pending.presentationWindow)
        workspace.activeWindow = pending.window;
}

// Quick Paste closes when it loses focus, as on macOS and Windows. Left open
// behind another window, it would keep the shortcut from opening it.
function cancelWhenLeft(pending, window) {
    if (pending.ended)
        return;
    if (!pending.presentationWindow) {
        // A click while Quick Paste is opening chooses another paste target.
        if (window && !isHostWindow(window))
            pending.window = window;
        return;
    }
    // A dialog of Quick Paste, such as the file chooser, keeps it open.
    while (window && window !== pending.presentationWindow)
        window = window.transientFor;
    if (!window)
        cancelTransaction(pending);
}

function finishTransaction(pending) {
    if (activeTransaction !== pending)
        return false;
    activeTransaction = null;
    if (restorePending === pending)
        restorePending = null;
    if (deadlineTimer)
        deadlineTimer.stop();
    deadlineTimer = null;
    return true;
}

function armDeadline(pending) {
    deadlineTimer = new QTimer();
    deadlineTimer.interval = 120000;
    deadlineTimer.singleShot = true;
    deadlineTimer.timeout.connect(() => cancelTransaction(pending));
    deadlineTimer.start();
}

function pasteIntoRestoredWindow(pending) {
    if (restorePending !== pending)
        return;
    if (activeTransaction !== pending || !pending.window || pending.window.deleted || workspace.activeWindow !== pending.window) {
        cancelTransaction(pending);
        return;
    }
    restorePending = null;
    callHost('PasteIntoRestoredWindow', pending.id, () => {
        if (activeTransaction === pending) {
            finishTransaction(pending);
            awaitQuickPaste();
        }
    });
}

function restoreThenPaste(pending) {
    try {
        if (!pending.window || pending.window.deleted) {
            cancelTransaction(pending);
            return;
        }
        restorePending = pending;
        workspace.activeWindow = pending.window;
        if (workspace.activeWindow === pending.window)
            pasteIntoRestoredWindow(pending);
    } catch (_error) {
        cancelTransaction(pending);
    }
}

function beginQuickPaste() {
    if (activeTransaction)
        return;
    const focusedWindow = workspace.activeWindow;
    if (!focusedWindow || focusedWindow.deleted) {
        awaitQuickPaste();
        return;
    }
    const pending = {
        id: newTransactionId(),
        window: focusedWindow,
        presentationWindow: null,
    };
    activeTransaction = pending;
    armDeadline(pending);
    callHost('BeginQuickPaste', pending.id, accepted => {
        if (activeTransaction !== pending)
            return;
        if (!accepted) {
            endWithoutPaste(pending);
            return;
        }
        restoreThenPaste(pending);
    });
}

// When the user opened the main window from Quick Paste, that comes to the
// front instead of the previous window.
function endWithoutPaste(pending) {
    // Its window closes meanwhile, which must not look like leaving it.
    pending.ended = true;
    callHost('MainWindowRequested', pending.id, requested => {
        if (activeTransaction !== pending)
            return;
        if (!requested) {
            cancelTransaction(pending);
            return;
        }
        finishTransaction(pending);
        const window = workspace.windowList().find(isMainWindow);
        mainWindowDeadline = window ? 0 : Date.now() + 15000;
        if (window)
            workspace.activeWindow = window;
        awaitQuickPaste();
    });
}

function awaitQuickPaste() {
    if (awaitingShortcut || activeTransaction)
        return;
    const generation = ++awaitGeneration;
    awaitingShortcut = true;
    callDBus(
        HOST_BUS_NAME,
        HOST_OBJECT_PATH,
        HOST_INTERFACE,
        'AwaitQuickPaste',
        triggered => {
            if (generation !== awaitGeneration)
                return;
            awaitingShortcut = false;
            if (triggered)
                beginQuickPaste();
            else
                awaitQuickPaste();
        }
    );
}

workspace.windowAdded.connect(window => {
    if (qualificationClose && isHostWindow(window) && window.pid === qualificationClose.pid) {
        reportQualification(qualificationClose.transaction, qualificationClose.pid, true);
        qualificationClose = null;
    }
    if (activeTransaction && isQuickPasteWindow(window)) {
        activeTransaction.presentationWindow = window;
        workspace.activeWindow = window;
    } else if (isMainWindow(window) && Date.now() < mainWindowDeadline) {
        mainWindowDeadline = 0;
        workspace.activeWindow = window;
    }
    recoverAwaitForHostWindow(window);
});
workspace.windowActivated.connect(window => {
    if (restorePending && window === restorePending.window)
        pasteIntoRestoredWindow(restorePending);
    else if (activeTransaction && !restorePending)
        cancelWhenLeft(activeTransaction, window);
    else
        recoverAwaitForHostWindow(window);
});
workspace.windowRemoved.connect(window => {
    if (qualificationClose?.window === window) {
        reportQualification(qualificationClose.transaction, qualificationClose.pid, false);
    }
    if (activeTransaction?.window === window)
        cancelTransaction(activeTransaction);
});

workspace.windowList().forEach(recoverAwaitForHostWindow);
