import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import {PACKAGE_VERSION} from 'resource:///org/gnome/shell/misc/config.js';

import {ClipboardBridge} from './clipboard_bridge.js';
import {ShortcutBridge} from './shortcut_bridge.js';

const COMPANION_BUS_NAME = 'app.copypaste.GnomeIntegration';
const HOST_BUS_NAME = 'app.copypaste.CopyPaste';
const HOST_OBJECT_PATH = '/app/copypaste/WaylandIntegration';
const HOST_INTERFACE = 'app.copypaste.WaylandIntegration';
const QUICK_PASTE_APPLICATION_ID = 'com.copypaste.CopyPaste';
const QUICK_PASTE_ROLE = 'copypaste-quick-paste';
const QUICK_PASTE_TITLE = 'CopyPaste Quick Paste';
const AWAIT_TIMEOUT_MS = 605000;
const BEGIN_TIMEOUT_MS = 125000;
const PASTE_TIMEOUT_MS = 3000;
// A main window that shows a large clip needs seconds for its first frame.
const MAIN_WINDOW_TIMEOUT_US = 15000000;
const SYSTEM_EXTENSIONS = '/usr/share/gnome-shell/extensions/';
const PACKAGED_DAEMON = '/usr/lib/copypaste/copypaste-daemon';

export default class CopyPasteQuickPasteExtension extends Extension {
    enable() {
        this._bus = Gio.bus_get_sync(Gio.BusType.SESSION, null);
        this._enabled = true;
        this._generation = 1;
        this._ownsBusName = false;
        this._hostAvailable = false;
        this._awaitingShortcut = false;
        this._awaitSourceId = 0;
        this._awaitRetrySeconds = 1;
        this._activeTransaction = null;
        this._qualification = null;
        this._mainWindowDeadline = 0;
        this._calls = new Set();
        this._windowCreatedId = global.display.connect('window-created', (_display, window) => {
            this._watchQuickPasteWindow(window);
            const shownId = window.connect('shown', () => {
                window.disconnect(shownId);
                this._focusShownWindow(window);
            });
        });
        this._focusWindowId = global.display.connect('notify::focus-window', () => {
            const pending = this._activeTransaction;
            if (!pending)
                return;
            this._trackQuickPasteWindow(pending, global.display.focus_window);
            this._cancelWhenLeft(pending);
        });
        this._loadClipboardBridge();
        this._hostWatchId = Gio.bus_watch_name_on_connection(
            this._bus,
            HOST_BUS_NAME,
            Gio.BusNameWatcherFlags.NONE,
            () => this._hostAppeared(),
            () => this._hostVanished()
        );
        this._cancelSignalId = this._bus.signal_subscribe(
            HOST_BUS_NAME,
            HOST_INTERFACE,
            'TransactionCancelled',
            HOST_OBJECT_PATH,
            null,
            Gio.DBusSignalFlags.NONE,
            (_connection, _sender, _path, _interface, _signal, parameters) => {
                const [transactionId] = parameters.deep_unpack();
                if (this._activeTransaction?.id === transactionId) {
                    this._cancelTransaction(this._activeTransaction);
                }
            }
        );
        this._qualificationSignalId = this._bus.signal_subscribe(
            HOST_BUS_NAME,
            HOST_INTERFACE,
            'QualificationRequested',
            HOST_OBJECT_PATH,
            null,
            Gio.DBusSignalFlags.NONE,
            (_connection, _sender, _path, _interface, _signal, parameters) => {
                const [transactionId, pid, action] = parameters.deep_unpack();
                this._runQualification(transactionId, pid, action);
            }
        );
    }

    disable() {
        this._enabled = false;
        this._generation += 1;
        this._ownsBusName = false;
        this._hostAvailable = false;
        this._cancelActiveTransaction(false);
        this._clearWindowWatches(this._qualification);
        this._qualification = null;
        this._clearRetry();
        this._cancelCalls();
        this._clipboardBridge?.destroy();
        this._clipboardBridge = null;
        this._shortcutBridge?.destroy();
        this._shortcutBridge = null;
        if (this._cancelSignalId)
            this._bus.signal_unsubscribe(this._cancelSignalId);
        if (this._qualificationSignalId)
            this._bus.signal_unsubscribe(this._qualificationSignalId);
        if (this._windowCreatedId)
            global.display.disconnect(this._windowCreatedId);
        if (this._focusWindowId)
            global.display.disconnect(this._focusWindowId);
        if (this._hostWatchId)
            Gio.bus_unwatch_name(this._hostWatchId);
        if (this._busOwnerId)
            Gio.bus_unown_name(this._busOwnerId);
        this._cancelSignalId = 0;
        this._qualificationSignalId = 0;
        this._windowCreatedId = 0;
        this._focusWindowId = 0;
        this._hostWatchId = 0;
        this._busOwnerId = 0;
        this._awaitingShortcut = false;
        this._activeTransaction = null;
        this._bus = null;
    }

    _hostAppeared() {
        if (!this._enabled)
            return;
        this._hostAvailable = true;
        this._awaitRetrySeconds = 1;
        this._armAwait();
    }

    async _loadClipboardBridge() {
        try {
            const repository = await this._typelibRepository();
            repository.prepend_search_path(`${this.path}/native/typelib`);
            repository.prepend_library_path(`${this.path}/native/lib`);
            const {default: factory} = await import('gi://CopyPasteClipboard?version=1.0');
            if (this._enabled) {
                // A user's own copy serves an AppImage or a development build,
                // whose daemon has no fixed path.
                const daemonPath = this.path.startsWith(SYSTEM_EXTENSIONS) ? PACKAGED_DAEMON : null;
                this._clipboardBridge = new ClipboardBridge(this._bus, factory, daemonPath);
                this._shortcutBridge = new ShortcutBridge(this._bus);
                this._ownCompanionName();
            }
        } catch (error) {
            // Clipboard capture stays unavailable until the packaged native shim loads.
            console.error('CopyPaste could not load its clipboard library', error);
        }
    }

    // GNOME 49 moved to GIRepository 3.0, where the search paths belong to an
    // instance. Loading the other version would add a second repository.
    async _typelibRepository() {
        if (Number.parseInt(PACKAGE_VERSION) < 49) {
            const {default: GIRepository} = await import('gi://GIRepository?version=2.0');
            return GIRepository.Repository;
        }
        const {default: GIRepository} = await import('gi://GIRepository?version=3.0');
        return GIRepository.Repository.dup_default();
    }

    _ownCompanionName() {
        if (!this._enabled || this._busOwnerId)
            return;
        this._busOwnerId = Gio.bus_own_name_on_connection(
            this._bus,
            COMPANION_BUS_NAME,
            Gio.BusNameOwnerFlags.NONE,
            () => {
                this._ownsBusName = true;
                this._armAwait();
            },
            () => this._stopForLostCompanionName()
        );
    }

    _hostVanished() {
        if (!this._enabled)
            return;
        this._generation += 1;
        this._hostAvailable = false;
        this._awaitingShortcut = false;
        this._clearWindowWatches(this._activeTransaction);
        this._clearWindowWatches(this._qualification);
        this._qualification = null;
        this._activeTransaction = null;
        this._clearRetry();
        this._cancelCalls();
    }

    _stopForLostCompanionName() {
        if (!this._enabled)
            return;
        this._generation += 1;
        this._ownsBusName = false;
        this._awaitingShortcut = false;
        this._clearWindowWatches(this._activeTransaction);
        this._clearWindowWatches(this._qualification);
        this._qualification = null;
        this._activeTransaction = null;
        this._clearRetry();
        this._cancelCalls();
    }

    _beginQuickPaste() {
        if (!this._canCallHost() || this._activeTransaction) {
            this._armAwait();
            return;
        }
        const focusedWindow = global.display.focus_window;
        if (!focusedWindow) {
            this._armAwait();
            return;
        }
        const pending = {
            id: GLib.uuid_string_random(),
            window: focusedWindow,
            generation: this._generation,
            watchIds: new Map(),
        };
        this._activeTransaction = pending;
        this._callHost('BeginQuickPaste', pending.id, '(b)', BEGIN_TIMEOUT_MS, pending.generation, result => {
            if (!this._isActive(pending))
                return;
            this._capturePresentationWindow(pending);
            if (!result) {
                this._endWithoutPaste(pending);
                return;
            }
            this._restoreThenPaste(pending);
        }, () => this._cancelTransaction(pending));
    }

    _runQualification(transactionId, pid, action) {
        if (!this._canCallHost() || typeof transactionId !== 'string' ||
            !Number.isInteger(pid) || pid <= 0)
            return;
        const window = global.get_window_actors()
            .map(actor => actor.meta_window)
            .find(candidate => candidate && candidate.get_pid?.() === pid &&
                candidate.get_gtk_application_id?.() === QUICK_PASTE_APPLICATION_ID);
        if (!window)
            return;
        if (action === 'close-main') {
            this._clearWindowWatches(this._qualification);
            this._qualification = {transactionId, pid, watchIds: new Map()};
            const unmanaging = window.connect('unmanaging', () => {
                this._reportQualification(transactionId, pid, false);
            });
            try {
                window.delete(global.get_current_time());
            } catch (_error) {
                window.disconnect(unmanaging);
            }
            return;
        }
        if (action === 'quick-paste' && global.display.focus_window === window)
            this._beginQuickPaste();
    }

    _reportQualification(transactionId, pid, mapped) {
        this._bus.call(
            HOST_BUS_NAME,
            HOST_OBJECT_PATH,
            HOST_INTERFACE,
            'QualificationObserved',
            new GLib.Variant('(sissb)', [transactionId, pid, QUICK_PASTE_APPLICATION_ID, 'main', mapped]),
            null,
            Gio.DBusCallFlags.NONE,
            2000,
            null,
            (connection, result) => {
                try { connection.call_finish(result); } catch (_error) {}
            }
        );
    }

    _restoreThenPaste(pending) {
        pending.presentationWindow = null;
        try {
            pending.window.activate(global.get_current_time());
        } catch (_error) {
            this._cancelTransaction(pending);
            return;
        }
        GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
            if (!this._isActive(pending))
                return GLib.SOURCE_REMOVE;
            if (global.display.focus_window !== pending.window) {
                this._cancelTransaction(pending);
                return GLib.SOURCE_REMOVE;
            }
            this._callHost('PasteIntoRestoredWindow', pending.id, '(b)', PASTE_TIMEOUT_MS, pending.generation, () => {
                this._finishTransaction(pending);
            }, () => this._cancelTransaction(pending));
            return GLib.SOURCE_REMOVE;
        });
    }

    _cancelActiveTransaction(rearm = true) {
        if (this._activeTransaction)
            this._cancelTransaction(this._activeTransaction, rearm);
    }

    _cancelTransaction(pending, rearm = true) {
        if (this._activeTransaction === pending) {
            this._activeTransaction = null;
            this._clearWindowWatches(pending);
        }
        this._restoreCopyOnlyFocus(pending);
        if (this._bus && this._hostAvailable) {
            this._bus.call(
                HOST_BUS_NAME,
                HOST_OBJECT_PATH,
                HOST_INTERFACE,
                'CancelQuickPaste',
                new GLib.Variant('(s)', [pending.id]),
                null,
                Gio.DBusCallFlags.NONE,
                -1,
                null,
                (connection, result) => {
                    try { connection.call_finish(result); } catch (_error) {}
                }
            );
        }
        if (rearm)
            this._armAwait();
    }

    _finishTransaction(pending) {
        if (this._activeTransaction !== pending)
            return;
        this._activeTransaction = null;
        this._clearWindowWatches(pending);
        this._armAwait();
    }

    // When the user opened the main window from Quick Paste, that comes to the
    // front instead of the previous window.
    _endWithoutPaste(pending) {
        // Its window closes meanwhile, which must not look like leaving it.
        pending.ended = true;
        const cancel = () => {
            if (this._isActive(pending))
                this._cancelTransaction(pending);
        };
        this._callHost('MainWindowRequested', pending.id, '(b)', PASTE_TIMEOUT_MS, pending.generation, requested => {
            if (requested && this._isActive(pending))
                this._showMainWindow(pending);
            else
                cancel();
        }, cancel);
    }

    // A window hidden in the tray appears after the deadline is set.
    _showMainWindow(pending) {
        this._finishTransaction(pending);
        this._mainWindowDeadline = GLib.get_monotonic_time() + MAIN_WINDOW_TIMEOUT_US;
        global.get_window_actors()
            .map(actor => actor.meta_window)
            .find(window => this._isMainWindow(window))
            ?.activate(global.get_current_time());
    }

    // Mutter withholds the focus from a window that opens after a click. It
    // reports that as window-demands-attention only when the windows overlap.
    _focusShownWindow(window) {
        if (this._isMainWindow(window) && GLib.get_monotonic_time() < this._mainWindowDeadline) {
            this._mainWindowDeadline = 0;
            window.activate(global.get_current_time());
        } else {
            this._trackQuickPasteWindow(this._activeTransaction, window);
        }
    }

    _capturePresentationWindow(pending) {
        this._trackQuickPasteWindow(pending, global.display.focus_window);
    }

    _watchQuickPasteWindow(window) {
        const qualification = this._qualification;
        if (qualification && window?.get_pid?.() === qualification.pid &&
            !qualification.watchIds.has(window)) {
            const report = () => {
                if (this._qualification !== qualification ||
                    window.get_gtk_application_id?.() !== QUICK_PASTE_APPLICATION_ID)
                    return;
                this._reportQualification(qualification.transactionId, qualification.pid, true);
                this._clearWindowWatches(qualification);
                this._qualification = null;
            };
            const removed = () => {
                for (const id of qualification.watchIds.get(window) ?? [])
                    window.disconnect(id);
                qualification.watchIds.delete(window);
            };
            qualification.watchIds.set(window, [
                window.connect('notify::gtk-application-id', report),
                window.connect('notify::title', report),
                window.connect('unmanaging', removed),
            ]);
            report();
        }
        const pending = this._activeTransaction;
        if (!pending || !window || pending.watchIds.has(window))
            return;
        const refresh = () => this._trackQuickPasteWindow(pending, window);
        pending.watchIds.set(window, [
            window.connect('notify::gtk-application-id', refresh),
            window.connect('notify::title', refresh),
        ]);
        refresh();
    }

    _trackQuickPasteWindow(pending, window) {
        if (!pending || !this._isActive(pending) || !this._isQuickPasteWindow(window))
            return;
        if (global.display.focus_window !== window) {
            // A click while Quick Paste was opening chose another paste target.
            if (!pending.presentationWindow && global.display.focus_window)
                pending.window = global.display.focus_window;
            try { window.activate(global.get_current_time()); } catch (_error) {}
        }
        if (global.display.focus_window === window)
            pending.presentationWindow = window;
    }

    // Quick Paste closes when it loses focus, as on macOS and Windows. Left
    // open behind another window, it would keep the shortcut from opening it.
    _cancelWhenLeft(pending) {
        if (!pending.presentationWindow || pending.ended)
            return;
        // A dialog of Quick Paste, such as the file chooser, keeps it open.
        let window = global.display.focus_window;
        while (window && window !== pending.presentationWindow)
            window = window.get_transient_for();
        if (!window)
            this._cancelTransaction(pending);
    }

    _clearWindowWatches(pending) {
        if (!pending?.watchIds)
            return;
        for (const [window, ids] of pending.watchIds) {
            for (const id of ids)
                window.disconnect(id);
        }
        pending.watchIds.clear();
    }

    _isQuickPasteWindow(window) {
        return window &&
            window.get_gtk_application_id?.() === QUICK_PASTE_APPLICATION_ID &&
            (window.get_role?.() === QUICK_PASTE_ROLE ||
                window.get_title?.() === QUICK_PASTE_TITLE);
    }

    _isMainWindow(window) {
        return window?.get_gtk_application_id?.() === QUICK_PASTE_APPLICATION_ID &&
            !this._isQuickPasteWindow(window);
    }

    _restoreCopyOnlyFocus(pending) {
        if (!pending.presentationWindow || global.display.focus_window !== pending.presentationWindow)
            return;
        try {
            pending.window.activate(global.get_current_time());
        } catch (_error) {}
    }

    _armAwait(delaySeconds = 0) {
        if (!this._canCallHost() || this._awaitingShortcut || this._activeTransaction || this._awaitSourceId)
            return;
        if (delaySeconds === 0) {
            this._awaitQuickPaste();
            return;
        }
        const generation = this._generation;
        this._awaitSourceId = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, delaySeconds, () => {
            this._awaitSourceId = 0;
            if (this._isCurrent(generation))
                this._armAwait();
            return GLib.SOURCE_REMOVE;
        });
    }

    _awaitQuickPaste() {
        if (!this._canCallHost() || this._awaitingShortcut || this._activeTransaction)
            return;
        const generation = this._generation;
        this._awaitingShortcut = true;
        this._call(
            'AwaitQuickPaste',
            new GLib.Variant('()', []),
            '(b)',
            AWAIT_TIMEOUT_MS,
            generation,
            result => {
                this._awaitingShortcut = false;
                this._awaitRetrySeconds = 1;
                const [triggered] = result.deep_unpack();
                if (triggered)
                    this._beginQuickPaste();
                else
                    this._armAwait(1);
            },
            () => {
                this._awaitingShortcut = false;
                if (this._canCallHost())
                    this._scheduleAwaitRetry();
            }
        );
    }

    _callHost(method, transactionId, replyType, timeout, generation, onSuccess, onFailure) {
        this._call(
            method,
            new GLib.Variant('(s)', [transactionId]),
            replyType,
            timeout,
            generation,
            result => onSuccess(result.deep_unpack()[0]),
            onFailure
        );
    }

    _scheduleAwaitRetry() {
        const delaySeconds = this._awaitRetrySeconds;
        this._awaitRetrySeconds = Math.min(delaySeconds * 2, 60);
        this._armAwait(delaySeconds);
    }

    _call(method, parameters, replyType, timeout, generation, onSuccess, onFailure) {
        const cancellable = new Gio.Cancellable();
        this._calls.add(cancellable);
        this._bus.call(
            HOST_BUS_NAME,
            HOST_OBJECT_PATH,
            HOST_INTERFACE,
            method,
            parameters,
            new GLib.VariantType(replyType),
            Gio.DBusCallFlags.NONE,
            timeout,
            cancellable,
            (connection, result) => {
                this._calls.delete(cancellable);
                if (!this._isCurrent(generation))
                    return;
                try {
                    onSuccess(connection.call_finish(result));
                } catch (_error) {
                    onFailure();
                }
            }
        );
    }

    _canCallHost() {
        return this._enabled && this._ownsBusName && this._hostAvailable && this._bus;
    }

    _isCurrent(generation) {
        return this._enabled && this._generation === generation && this._bus;
    }

    _isActive(pending) {
        return this._isCurrent(pending.generation) && this._activeTransaction === pending;
    }

    _clearRetry() {
        if (this._awaitSourceId)
            GLib.Source.remove(this._awaitSourceId);
        this._awaitSourceId = 0;
    }

    _cancelCalls() {
        for (const cancellable of this._calls)
            cancellable.cancel();
        this._calls.clear();
    }
}
