import assert from 'node:assert/strict';
import fs from 'node:fs';

const root = new URL('.', import.meta.url);

function loadGnome({focusWindow = null, clipboardFactoryModule = {default: {}}, shellVersion = '46.9'} = {}) {
    const source = fs.readFileSync(new URL('gnome-shell-extension/extension.js', root), 'utf8')
        .replace(/^import .*;\r?\n/gm, '')
        .replace(
            "const {default: factory} = await import('gi://CopyPasteClipboard?version=1.0');",
            'const {default: factory} = await importClipboardFactory();'
        )
        .replaceAll(/await import\('gi:\/\/GIRepository\?version=([\d.]+)'\)/g, "importRepository('$1')")
        .replace('export default class ', 'class ');
    const callbacks = {};
    const calls = [];
    const timers = [];
    const bus = {
        call(...args) {
            calls.push({method: args[3], parameters: args[4], timeout: args[7], cancellable: args[8], callback: args[9]});
        },
        call_finish(result) {
            if (result.error)
                throw result.error;
            return result.value;
        },
        signal_subscribe() {
            return 3;
        },
        signal_unsubscribe() {},
    };
    class Variant {
        constructor(_type, value) {
            this.value = value;
        }

        deep_unpack() {
            return this.value;
        }
    }
    const Gio = {
        BusType: {SESSION: 1},
        BusNameOwnerFlags: {NONE: 0},
        BusNameWatcherFlags: {NONE: 0},
        DBusSignalFlags: {NONE: 0},
        DBusCallFlags: {NONE: 0, NO_REPLY_EXPECTED: 1},
        Cancellable: class {
            cancel() {
                this.cancelled = true;
            }
        },
        VariantType: class {
            constructor(type) {
                this.type = type;
            }
        },
        bus_get_sync: () => bus,
        bus_own_name_on_connection: (_bus, _name, _flags, appeared, vanished) => {
            callbacks.ownAppeared = appeared;
            callbacks.ownVanished = vanished;
            return 1;
        },
        bus_watch_name_on_connection: (_bus, _name, _flags, appeared, vanished) => {
            callbacks.hostAppeared = appeared;
            callbacks.hostVanished = vanished;
            return 2;
        },
        bus_unown_name() {},
        bus_unwatch_name() {},
    };
    const GLib = {
        Variant,
        VariantType: class {
            constructor(type) {
                this.type = type;
            }
        },
        PRIORITY_DEFAULT: 0,
        PRIORITY_DEFAULT_IDLE: 0,
        SOURCE_REMOVE: false,
        uuid_string_random: () => '00000000-0000-4000-8000-000000000000',
        get_monotonic_time: () => 0,
        idle_add: (_priority, callback) => timers.push(callback),
        timeout_add_seconds: (_priority, seconds, callback) => {
            timers.push(callback);
            return timers.length;
        },
        Source: {remove() {}},
    };
    // Version 2.0 keeps the search paths on the class, 3.0 on an instance.
    const searchPaths = [];
    const repository = version => ({
        prepend_search_path: path => searchPaths.push(`${version} ${path}`),
        prepend_library_path: path => searchPaths.push(`${version} ${path}`),
    });
    const importRepository = version => ({default: {
        Repository: version === '2.0' ? repository(version) : {dup_default: () => repository(version)},
    }});
    const Extension = class {
        path = '/usr/share/gnome-shell/extensions/companion';
    };
    const shell = {display: {focus_window: focusWindow, connect: () => 4, disconnect() {}}, get_current_time: () => 1};
    let clipboardFactory;
    let daemonPath;
    const ClipboardBridge = class {
        constructor(_bus, factory, path) {
            clipboardFactory = factory;
            daemonPath = path;
        }
        destroy() {}
    };
    const ShortcutBridge = class { destroy() {} };
    const ExtensionClass = new Function('Gio', 'importRepository', 'PACKAGE_VERSION', 'GLib', 'Extension', 'ClipboardBridge', 'ShortcutBridge', 'importClipboardFactory', 'global', `${source}; return CopyPasteQuickPasteExtension;`)(
        Gio,
        importRepository,
        shellVersion,
        GLib,
        Extension,
        ClipboardBridge,
        ShortcutBridge,
        async () => clipboardFactoryModule,
        shell
    );
    return {bus, callbacks, calls, timers, shell, searchPaths, get clipboardFactory() { return clipboardFactory; }, get daemonPath() { return daemonPath; }, extension: new ExtensionClass()};
}

function completeGnome(bus, call, value) {
    call.callback(bus, {value: {deep_unpack: () => value}});
}

{
    const runtime = loadGnome();
    runtime.extension.enable();
    runtime.extension._qualification = {transactionId: 'close-main', pid: 100, watchIds: new Map()};
    let appId = '';
    const signals = new Map();
    const window = {
        get_pid: () => 100,
        get_gtk_application_id: () => appId,
        connect(name, callback) { const id = signals.size + 1; signals.set(id, {name, callback}); return id; },
        disconnect(id) { signals.delete(id); },
    };
    runtime.extension._watchQuickPasteWindow(window);
    assert.equal(runtime.calls.some(call => call.method === 'QualificationObserved'), false, 'an unmapped identity cannot qualify the reopened host');
    const report = [...signals.values()].find(signal => signal.name === 'notify::gtk-application-id').callback;
    appId = 'com.copypaste.CopyPaste';
    report();
    assert.deepEqual(runtime.calls.at(-1).parameters.deep_unpack(), ['close-main', 100, 'com.copypaste.CopyPaste', 'main', true]);
    assert.equal(signals.size, 0, 'a confirmed remap must release its window watches');
    report();
    assert.equal(runtime.calls.filter(call => call.method === 'QualificationObserved').length, 1, 'a stale identity callback cannot repeat the remap observation');
    runtime.extension.disable();
}

function failGnome(bus, call, message) {
    call.callback(bus, {error: new Error(message)});
}

function loadShortcutBridge() {
    const source = fs.readFileSync(new URL('gnome-shell-extension/shortcut_bridge.js', root), 'utf8')
        .replace(/^import .*;\r?\n/gm, '')
        .replace('export class ', 'class ');
    const state = {active: new Map(), allowed: [], calls: [], owner: ':1.host', pendingDbus: [], signals: [], uid: 1000, ungrabs: 0, unexports: 0, watches: 0};
    const bus = {
        call(...args) {
            const method = args[3];
            state.calls.push(method);
            const reply = method === 'GetNameOwner' ? [state.owner] : [state.uid];
            const respond = () => args[9](bus, {value: {deep_unpack: () => reply}});
            if (state.deferNextDbus) {
                state.deferNextDbus = false;
                state.pendingDbus.push(respond);
            } else {
                respond();
            }
        },
        call_finish(result) {
            return result.value;
        },
    };
    class Variant {
        constructor(_type, value) { this.value = value; }
        deep_unpack() { return this.value; }
    }
    const display = {
        connect(signal, callback) {
            assert.equal(signal, 'accelerator-activated');
            state.activated = callback;
            return 31;
        },
        disconnect(id) { state.disconnected = id; },
        grab_accelerator(accelerator) {
            if (state.active.has(accelerator))
                return 0;
            const action = state.active.size + 1;
            state.active.set(accelerator, action);
            return action;
        },
        ungrab_accelerator(action) {
            for (const [accelerator, candidate] of state.active) {
                if (candidate === action)
                    state.active.delete(accelerator);
            }
            state.ungrabs += 1;
        },
    };
    const Gio = {
        BusNameWatcherFlags: {NONE: 0},
        DBusCallFlags: {NONE: 0},
        Credentials: class { get_unix_user() { return 1000; } },
        VariantType: class { constructor(type) { this.type = type; } },
        DBusExportedObject: {
            wrapJSObject(_xml, handlers) {
                state.handlers = handlers;
                return {
                    export(_connection, path) { state.path = path; },
                    unexport() { state.unexports += 1; },
                    emit_signal(name, value) { state.signals.push({name, value: value.deep_unpack()}); },
                };
            },
        },
        bus_watch_name_on_connection(_bus, _name, _flags, appeared, vanished) {
            state.hostAppeared = appeared;
            state.hostVanished = vanished;
            return 32;
        },
        bus_unwatch_name(id) { state.unwatched = id; },
    };
    const GLib = {Variant, VariantType: class { constructor(type) { this.type = type; } }};
    const Meta = {
        KeyBindingFlags: {NONE: 0},
        external_binding_name_for_action: action => `external-${action}`,
    };
    const Shell = {ActionMode: {NONE: 0, NORMAL: 1, OVERVIEW: 2}};
    const Main = {wm: {allowKeybinding(name, modes) {
        state.allowed.push({name, modes});
        if (state.throwAllowKeybinding)
            throw new Error('Shell rejected keybinding mode');
    }}};
    const ShortcutBridge = new Function('Gio', 'GLib', 'Meta', 'Shell', 'Main', 'global', `${source}; return ShortcutBridge;`)(
        Gio, GLib, Meta, Shell, Main, {display}
    );
    return {bus, state, bridge: new ShortcutBridge(bus)};
}

function loadClipboardBridge({nativeAvailable = true, exposeAvailability = true, identifiesWriters = false, daemonPath = null} = {}) {
    const source = fs.readFileSync(new URL('gnome-shell-extension/clipboard_bridge.js', root), 'utf8')
        .replace(/^import .*;\r?\n/gm, '')
        .replace('export class ', 'class ');
    const state = {
        calls: [],
        daemonOwner: ':1.daemon',
        guiOwner: ':1.gui',
        daemonExecutable: '/usr/lib/copypaste/copypaste-daemon',
        inventoryCalls: 0,
        signals: [],
        timers: [],
        closed: [],
        written: [],
        write() {},
    };
    class Variant {
        constructor(_type, value) { this.value = value; }
        deep_unpack() { return this.value; }
    }
    const selection = {
        connect(_name, callback) {
            state.changeOwner = source => callback(selection, 1, source);
            return 1;
        },
        disconnect() {},
        get_mimetypes(selectionType) {
            assert.equal(selectionType, 1, 'clipboard inventory uses the Mutter clipboard selection enum');
            state.inventoryCalls += 1;
            return ['text/plain'];
        },
    };
    const connection = {
        call(...args) {
            const method = args[3];
            const [name] = args[4].deep_unpack();
            state.calls.push({method, name});
            let reply;
            if (method === 'GetNameOwner') {
                reply = [name === 'app.copypaste.Daemon' ? state.daemonOwner :
                    name === 'app.copypaste.CopyPaste' ? state.guiOwner : ''];
            } else if (method === 'GetConnectionUnixUser') {
                reply = [1000];
            } else if (method === 'GetConnectionUnixProcessID') {
                reply = [42];
            } else {
                throw new Error(`unexpected D-Bus call: ${method}`);
            }
            args[9](connection, {value: new Variant('', reply)});
        },
        call_finish(result) { return result.value; },
        flush: (_cancellable, callback) => callback(connection, {}),
        flush_finish() {},
    };
    const Gio = {
        DBusCallFlags: {NONE: 0},
        Credentials: class { get_unix_user() { return 1000; } },
        VariantType: class { constructor(type) { this.type = type; } },
        DBusExportedObject: {
            wrapJSObject(_xml, handlers) {
                state.handlers = handlers;
                return {
                    export() {},
                    unexport() {},
                    emit_signal(name, value) {
                        const [, mimes, identity] = value.deep_unpack();
                        state.signals.push({name, mimes, identity});
                    },
                };
            },
        },
        Cancellable: class {
            cancel() { this.cancelled = true; }
            is_cancelled() { return this.cancelled === true; }
        },
    };
    Gio.IOErrorEnum = {PERMISSION_DENIED: 14};
    Gio.UnixFDList = class {
        fds = [];
        append(fd) { return this.fds.push(fd + 100) - 1; }
        steal_fds() { return this.fds.splice(0); }
    };
    const stream = {new: fd => ({
        fd,
        close: () => state.closed.push(fd),
        write_all(text) {
            state.write();
            state.written.push(text);
        },
    })};
    const GioUnix = {InputStream: stream, OutputStream: stream};
    const GLib = {
        Variant,
        VariantType: class { constructor(type) { this.type = type; } },
        PRIORITY_DEFAULT: 0,
        SOURCE_REMOVE: false,
        timeout_add: (_priority, delay, callback) => state.timers.push({delay, callback}),
        Source: {remove() {}},
        file_read_link(path) {
            assert.equal(path, '/proc/42/exe');
            return state.daemonExecutable;
        },
    };
    const Meta = {
        SelectionType: {SELECTION_CLIPBOARD: 1},
        SelectionSourceMemory: class {},
    };
    state.memorySource = new Meta.SelectionSourceMemory();
    const factory = {
        clipboard_source_identifies_writers: () => identifiesWriters,
        clipboard_source_writer_identity: () => new Variant('', ['verified', 42, 1000, 'org.example.Writer']),
    };
    if (exposeAvailability)
        factory.clipboard_source_is_available = receivedSelection => receivedSelection === selection && nativeAvailable;
    const ClipboardBridge = new Function('Gio', 'GLib', 'GioUnix', 'Meta', 'global', `${source}; return ClipboardBridge;`)(
        Gio, GLib, GioUnix, Meta, {display: {get_selection: () => selection}}
    );
    return {bridge: new ClipboardBridge(connection, factory, daemonPath), state};
}

async function invokeClipboard(runtime, method = 'VersionAsync', params = [], sender = ':1.daemon') {
    let reply;
    const invocation = {
        get_sender: () => sender,
        return_value: value => { reply = {value: value.deep_unpack()}; },
        return_dbus_error: (_name, code) => { reply = {error: code}; },
    };
    await runtime.state.handlers[method](params, invocation);
    return reply;
}

async function invokeShortcut(runtime, method, params, sender = ':1.host') {
    let reply;
    const invocation = {
        get_sender: () => sender,
        return_value: value => { reply = {value: value.deep_unpack()}; },
        return_dbus_error: (_name, code) => { reply = {error: code}; },
    };
    await runtime.state.handlers[method](params, invocation);
    return reply;
}

for (const [shellVersion, girVersion, path, daemonPath] of [
    ['48.8', '2.0', '/usr/share/gnome-shell/extensions/companion', '/usr/lib/copypaste/copypaste-daemon'],
    ['49.0', '3.0', '/home/user/.local/share/gnome-shell/extensions/companion', null],
]) {
    const factory = {clipboard_source_is_available() { return true; }};
    const runtime = loadGnome({clipboardFactoryModule: {default: factory}, shellVersion});
    runtime.extension.path = path;
    runtime.extension._enabled = true;
    runtime.extension._bus = runtime.bus;
    await runtime.extension._loadClipboardBridge();
    assert.equal(runtime.clipboardFactory, factory, 'GNOME bridge unwraps the dynamic GI module default export');
    assert.deepEqual(runtime.searchPaths, [`${girVersion} ${path}/native/typelib`, `${girVersion} ${path}/native/lib`], 'the native shim is found through the GIRepository this Shell uses');
    assert.equal(runtime.daemonPath, daemonPath, 'only a system extension knows where its daemon is installed');
}

{
    const runtime = loadGnome();
    runtime.extension.enable();
    runtime.extension._ownCompanionName();
    runtime.callbacks.ownAppeared();
    assert.equal(runtime.calls.length, 0, 'an absent host must not receive an await call');
    runtime.callbacks.hostAppeared();
    assert.equal(runtime.calls.at(-1).method, 'AwaitQuickPaste');
    assert.equal(runtime.calls.at(-1).timeout, 605000);
}

{
    const runtime = loadGnome();
    runtime.extension.enable();
    runtime.extension._ownCompanionName();
    runtime.callbacks.ownAppeared();
    runtime.callbacks.hostAppeared();
    const firstAwait = runtime.calls.at(-1);
    failGnome(runtime.extension._bus, firstAwait, 'G_DBUS_ERROR_NO_REPLY');
    assert.equal(runtime.timers.length, 1, 'an await timeout must schedule a bounded retry');
    runtime.timers.shift()();
    assert.equal(runtime.calls.at(-1).method, 'AwaitQuickPaste');
}

{
    const runtime = loadGnome();
    runtime.extension.enable();
    runtime.extension._ownCompanionName();
    runtime.callbacks.ownAppeared();
    runtime.callbacks.hostAppeared();
    const staleAwait = runtime.calls.at(-1);
    runtime.callbacks.hostVanished();
    assert.equal(staleAwait.cancellable.cancelled, true, 'host loss must cancel its pending await');
    runtime.callbacks.hostAppeared();
    const restartedAwait = runtime.calls.at(-1);
    assert.notEqual(restartedAwait, staleAwait, 'host restart must create a fresh await');
    runtime.extension.disable();
    completeGnome(runtime.extension._bus ?? {}, restartedAwait, [true]);
    assert.equal(runtime.calls.filter(call => call.method === 'BeginQuickPaste').length, 0, 'a late callback after disable must do nothing');
}

{
    const source = {activate() {}};
    const runtime = loadGnome({focusWindow: source});
    source.activate = () => { runtime.shell.display.focus_window = {}; };
    runtime.extension.enable();
    runtime.extension._ownCompanionName();
    runtime.callbacks.ownAppeared();
    runtime.callbacks.hostAppeared();
    completeGnome(runtime.extension._bus, runtime.calls.at(-1), [true]);
    completeGnome(runtime.extension._bus, runtime.calls.at(-1), [true]);
    runtime.timers.shift()();
    assert.equal(runtime.calls.some(call => call.method === 'PasteIntoRestoredWindow'), false, 'refused focus must never paste');
    assert.equal(runtime.calls.some(call => call.method === 'CancelQuickPaste'), true, 'refused focus must cancel');
}

{
    let restored = false;
    const source = {activate() { restored = true; }};
    const runtime = loadGnome({focusWindow: source});
    runtime.extension.enable();
    runtime.extension._ownCompanionName();
    runtime.callbacks.ownAppeared();
    runtime.callbacks.hostAppeared();
    completeGnome(runtime.extension._bus, runtime.calls.at(-1), [true]);
    runtime.shell.display.focus_window = {
        get_gtk_application_id: () => 'com.copypaste.CopyPaste',
        get_role: () => null,
        get_title: () => 'CopyPaste Quick Paste',
    };
    completeGnome(runtime.extension._bus, runtime.calls.at(-1), [false]);
    completeGnome(runtime.extension._bus, runtime.calls.at(-1), [false]);
    assert.equal(restored, true, 'a copy-only GNOME cancellation restores the captured focus');
    assert.equal(runtime.calls.some(call => call.method === 'PasteIntoRestoredWindow'), false, 'a copy-only GNOME cancellation never pastes');
}

{
    const editor = {get_transient_for: () => null};
    const runtime = loadGnome({focusWindow: editor});
    const {display} = runtime.shell;
    const handlers = {};
    display.connect = (name, callback) => { handlers[name] = callback; };
    const focus = window => { display.focus_window = window; handlers['notify::focus-window'](); };
    const count = method => runtime.calls.filter(call => call.method === method).length;
    runtime.extension.enable();
    runtime.extension._ownCompanionName();
    runtime.callbacks.ownAppeared();
    runtime.callbacks.hostAppeared();
    completeGnome(runtime.extension._bus, runtime.calls.at(-1), [true]);
    const quickPaste = {
        get_gtk_application_id: () => 'com.copypaste.CopyPaste',
        get_title: () => 'CopyPaste Quick Paste',
        get_transient_for: () => null,
    };
    focus(quickPaste);
    focus({get_transient_for: () => quickPaste});
    assert.equal(count('CancelQuickPaste'), 0, 'a dialog of Quick Paste keeps it open');
    const clicked = {get_transient_for: () => null};
    focus(clicked);
    assert.equal(count('CancelQuickPaste'), 1, 'Quick Paste closes when another window takes focus');
    completeGnome(runtime.extension._bus, runtime.calls.at(-1), [true]);
    assert.equal(count('BeginQuickPaste'), 2, 'the shortcut opens Quick Paste again');
    assert.equal(runtime.extension._activeTransaction.window, clicked, 'the paste goes to the window in use now');

    // Quick Paste opened without focus because the user clicked meanwhile.
    display.focus_window = editor;
    let shown;
    quickPaste.connect = (name, callback) => { if (name === 'shown') shown = callback; };
    quickPaste.disconnect = () => {};
    handlers['window-created'](display, quickPaste);
    quickPaste.activate = () => { display.focus_window = quickPaste; };
    shown();
    assert.equal(display.focus_window, quickPaste, 'Quick Paste that Mutter opened without focus gets it');
    assert.equal(runtime.extension._activeTransaction.window, editor, 'the paste goes to the window clicked meanwhile');

    let raised = false;
    runtime.shell.get_window_actors = () => [{meta_window: {
        get_gtk_application_id: () => 'com.copypaste.CopyPaste',
        get_title: () => 'CopyPaste',
        activate: () => { raised = true; },
    }}];
    completeGnome(runtime.extension._bus, runtime.calls.filter(call => call.method === 'BeginQuickPaste').at(-1), [false]);
    const request = runtime.calls.at(-1);
    assert.equal(request.method, 'MainWindowRequested', 'the companion asks why Quick Paste ended');
    focus(editor);
    completeGnome(runtime.extension._bus, request, [true]);
    assert.equal(raised, true, 'the main window opened from Quick Paste comes to the front');
    assert.equal(runtime.extension._activeTransaction, null, 'opening the main window rearms the shortcut');
}

{
    const runtime = loadGnome();
    const roleAbsentWaylandWindow = {
        get_gtk_application_id: () => 'com.copypaste.CopyPaste',
        get_role: () => null,
        get_title: () => 'CopyPaste Quick Paste',
    };
    assert.equal(runtime.extension._isQuickPasteWindow(roleAbsentWaylandWindow), true, 'Wayland title fallback must identify the native transient');
    assert.equal(runtime.extension._isQuickPasteWindow({...roleAbsentWaylandWindow, get_gtk_application_id: () => 'other.app'}), false, 'title alone must not identify a foreign window');
    assert.equal(runtime.extension._isQuickPasteWindow({...roleAbsentWaylandWindow, get_title: () => 'Other'}), false, 'app ID alone must not identify the main window');
}

{
    const runtime = loadShortcutBridge();
    const version = await invokeShortcut(runtime, 'VersionAsync', []);
    assert.deepEqual(version.value, [1], 'the public shortcut bridge reports its wire version');
    assert.deepEqual(runtime.state.calls, [], 'Version does not require host ownership');
    const unauthorized = await invokeShortcut(runtime, 'RegisterShortcutAsync', ['quick-paste', '<Super>V'], ':1.other');
    assert.equal(unauthorized.error, 'AccessDenied', 'only the current host name owner may register shortcuts');
    assert.equal(runtime.state.active.size, 0, 'rejected callers cannot reserve accelerators');
    const registered = await invokeShortcut(runtime, 'RegisterShortcutAsync', ['quick-paste', '<Super>V']);
    assert.deepEqual(registered.value, [true, '<Super>V'], 'a successful Mutter grab reports the exact accepted accelerator');
    assert.deepEqual(runtime.state.allowed, [{name: 'external-1', modes: 3}], 'registered shortcuts are enabled only in unlocked Shell modes');
    const collision = await invokeShortcut(runtime, 'RegisterShortcutAsync', ['other', '<Super>V']);
    assert.deepEqual(collision.value, [false, ''], 'a reserved accelerator collision must not claim registration');
    runtime.state.activated(null, 1);
    assert.deepEqual(runtime.state.signals, [{name: 'Activated', value: ['quick-paste']}], 'accelerator activation only emits the host-facing signal');
    runtime.state.hostVanished();
    assert.equal(runtime.state.active.size, 0, 'host name loss clears every Mutter grab');
    assert.equal(runtime.state.ungrabs, 1, 'host name loss ungrabs the active shortcut exactly once');
    const second = await invokeShortcut(runtime, 'RegisterShortcutAsync', ['quick-paste', '<Super>C']);
    assert.deepEqual(second.value, [true, '<Super>C']);
    runtime.bridge.destroy();
    assert.equal(runtime.state.active.size, 0, 'destroy clears shortcut grabs');
    assert.equal(runtime.state.unwatched, 32, 'destroy removes the host owner watcher');
    assert.equal(runtime.state.unexports, 1, 'destroy unexports the D-Bus object');
    runtime.state.activated(null, 1);
    assert.equal(runtime.state.signals.length, 1, 'destroyed bridges never emit late activations');
}

{
    const runtime = loadClipboardBridge({nativeAvailable: false});
    const reply = await invokeClipboard(runtime);
    assert.equal(reply.error, 'Unavailable', 'Version rejects a native shim that cannot serve the clipboard');
    assert.equal(runtime.state.inventoryCalls, 0, 'Version checks native availability without reading the clipboard snapshot');
}

{
    const runtime = loadClipboardBridge({exposeAvailability: false});
    const reply = await invokeClipboard(runtime);
    assert.equal(reply.error, 'Unavailable', 'Version rejects a shim that does not export native availability');
}

{
    const runtime = loadClipboardBridge();
    assert.deepEqual((await invokeClipboard(runtime)).value, [3], 'the daemon owner may complete the native handshake');
    assert.deepEqual((await invokeClipboard(runtime, 'VersionAsync', [], ':1.gui')).value, [3], 'the GUI owner may complete the native handshake');
    assert.equal((await invokeClipboard(runtime, 'VersionAsync', [], ':1.other')).error, 'AccessDenied', 'foreign session peers cannot probe the clipboard bridge');
    assert.equal((await invokeClipboard(runtime, 'SnapshotAsync', [], ':1.gui')).error, 'AccessDenied', 'the GUI owner cannot access clipboard payload metadata');
    assert.deepEqual((await invokeClipboard(runtime, 'SnapshotAsync')).value[1], ['text/plain'], 'the authenticated daemon can inspect the real clipboard selection');
}

{
    const settle = () => new Promise(resolve => setImmediate(resolve));
    const runtime = loadClipboardBridge();
    const {state} = runtime;
    assert.deepEqual((await invokeClipboard(runtime, 'SnapshotAsync')).value[2], ['unsupported', 0, 0, ''], 'a stock Mutter serves the clipboard without naming a writer');
    state.changeOwner({});
    await settle();
    assert.deepEqual(state.signals.pop().identity, ['unsupported', 0, 0, ''], 'a stock Mutter never reports a verified writer');

    state.changeOwner(null);
    state.changeOwner(state.memorySource);
    await settle();
    assert.equal(state.signals.length, 1, 'a vacated selection and its restored copy are one change');
    assert.deepEqual(state.signals.pop().identity, ['restored', 0, 0, ''], 'the daemon learns that Mutter restored the previous value');
    state.changeOwner(state.memorySource);
    await settle();
    assert.deepEqual(state.signals.pop().identity, ['unsupported', 0, 0, ''], 'a Shell copy from memory is a new value');

    const sequence = (await invokeClipboard(runtime, 'SnapshotAsync')).value[0];
    const source = (name, fields) => ({
        constructor: {$gtype: {name}},
        read_async(_mime, cancellable, callback) { state.cancellable = cancellable; callback(this, {}); },
        ...fields,
    });
    const read = async (selected, during = () => {}) => {
        const replies = [];
        state.changeOwner(selected);
        state.sequence = (state.sequence ?? Number(sequence)) + 1;
        const done = state.handlers.ReadAsync([state.sequence, 'text/plain', 700, 0], {
            get_sender: () => ':1.daemon',
            return_value: value => replies.push(value.deep_unpack()),
            return_value_with_unix_fd_list: (value, files) => replies.push([value.deep_unpack(), [...files.fds]]),
            return_dbus_error: (_name, code) => replies.push(code),
        }, {steal_fds: () => [7]});
        await settle();
        during();
        await done;
        return replies;
    };
    const stream = (...chunks) => ({
        read_bytes_async(...args) {
            // Mutter drops a read that starts inside the callback of the last.
            assert.ok(!state.reading, 'a read starts only after the last callback returned');
            state.reading = true;
            if (chunks.length)
                args.at(-1)(this, {});
            state.reading = false;
        },
        read_bytes_finish: () => (text => ({get_size: () => text.length, toArray: () => text}))(chunks.shift()),
        close: () => state.closed.push('stream'),
    });
    const x11 = (...chunks) => source('MetaSelectionSourceX11', {read_finish: () => stream(...chunks)});
    assert.deepEqual(await read(x11('abc', 'de', '')), [[[], 5]], 'the value of an X11 app goes into the file of the daemon');
    assert.deepEqual(state.written, ['abc', 'de'], 'every piece is written in order');
    state.write = () => { throw {matches: (_domain, code) => code === 14}; };
    assert.deepEqual(await read(x11('abc')), ['TooLarge'], 'a value past the end of a sealed file is too large');
    assert.deepEqual(state.closed.splice(0), ['stream', 7, 'stream', 7], 'every descriptor is closed with its read');

    // Neither transfer ever settles, as with an X11 app that stops answering.
    const silent = source('MetaSelectionSourceX11', {read_async(_mime, cancellable) { state.cancellable = cancellable; }});
    state.write = () => {};
    for (const stalled of [silent, x11('abc')]) {
        assert.deepEqual(await read(stalled, () => {
            assert.equal(state.timers.at(-1).delay, 700, 'the daemon decides how long one read may take');
            state.timers.at(-1).callback();
            assert.equal(state.cancellable.cancelled, true, 'a stalled transfer is cancelled');
        }), ['Unavailable'], 'a stalled writer fails one read');
        assert.deepEqual(state.closed.splice(0), [7], 'a stalled read does not keep the file of the daemon');
    }

    const wayland = source('MetaSelectionSourceWayland', {
        read_finish: () => ({get_fd: () => 9, close: () => state.closed.push(9)}),
    });
    assert.deepEqual(await read(wayland), [[[[0], 0], [109]]], 'the daemon reads the pipe of a Wayland app itself');
    assert.deepEqual(state.closed, [9, 109, 7], 'the Shell keeps no end of the pipe open');
}

{
    const daemonPath = '/usr/lib/copypaste/copypaste-daemon';
    const allowed = async (daemonExecutable, path) => {
        const runtime = loadClipboardBridge({daemonPath: path});
        runtime.state.daemonExecutable = daemonExecutable;
        return (await invokeClipboard(runtime, 'SnapshotAsync')).error === undefined;
    };
    assert.equal(await allowed(daemonPath, daemonPath), true, 'the installed daemon is served');
    assert.equal(await allowed(`${daemonPath} (deleted)`, daemonPath), true, 'a daemon that runs across an upgrade is served');
    assert.equal(await allowed('/home/user/copypaste-daemon', daemonPath), false, 'another program with the daemon bus name is refused');
    assert.equal(await allowed('/tmp/.mount_CopyPaste/usr/lib/copypaste/copypaste-daemon', null), true, 'an AppImage daemon is served by the extension it installed');
    assert.equal(await allowed('/usr/bin/python3', null), false, 'a program that is not the daemon is refused');
}

{
    const runtime = loadClipboardBridge({identifiesWriters: true});
    assert.deepEqual((await invokeClipboard(runtime, 'SnapshotAsync')).value[2], ['no-client', 0, 0, ''], 'the patched Mutter keeps reporting an unknown writer as unknown');
    runtime.state.changeOwner({});
    await new Promise(resolve => setImmediate(resolve));
    assert.equal(runtime.state.signals.pop().identity[0], 'verified', 'the patched Mutter keeps naming writers');
}

{
    const runtime = loadShortcutBridge();
    runtime.state.deferNextDbus = true;
    const pending = invokeShortcut(runtime, 'RegisterShortcutAsync', ['quick-paste', '<Super>V']);
    runtime.state.hostVanished();
    runtime.state.pendingDbus.shift()();
    const result = await pending;
    assert.equal(result.error, 'Unavailable', 'an in-flight registration cannot re-grab after host owner loss');
    assert.equal(runtime.state.active.size, 0, 'owner loss keeps accelerators released after delayed authorization');
}

{
    const runtime = loadShortcutBridge();
    runtime.state.deferNextDbus = true;
    const pending = invokeShortcut(runtime, 'RegisterShortcutAsync', ['quick-paste', '<Super>V']);
    runtime.bridge.destroy();
    runtime.state.pendingDbus.shift()();
    const result = await pending;
    assert.equal(result.error, 'Unavailable', 'destroyed bridges reject authorization that completes late');
    assert.equal(runtime.state.active.size, 0, 'destroyed bridges never restore delayed grabs');
}

{
    const runtime = loadShortcutBridge();
    runtime.state.throwAllowKeybinding = true;
    const result = await invokeShortcut(runtime, 'RegisterShortcutAsync', ['quick-paste', '<Super>V']);
    assert.deepEqual(result.value, [false, ''], 'a failed Shell permission step does not report a registered shortcut');
    assert.equal(runtime.state.active.size, 0, 'a failed Shell permission step releases the accelerator');
    assert.equal(runtime.state.ungrabs, 1, 'accelerator release runs even when allowKeybinding throws');
}

{
    const runtime = loadShortcutBridge();
    await invokeShortcut(runtime, 'RegisterShortcutAsync', ['quick-paste', '<Super>V']);
    runtime.state.throwAllowKeybinding = true;
    const removed = await invokeShortcut(runtime, 'UnregisterShortcutAsync', ['quick-paste']);
    assert.deepEqual(removed.value, [true], 'unregistration still succeeds when disabling Shell handling throws');
    assert.equal(runtime.state.active.size, 0, 'unregistration always releases the accelerator after allowKeybinding throws');
    assert.equal(runtime.state.ungrabs, 1, 'unregistration attempts Mutter ungrab independently of Shell mode cleanup');
}

function loadKde({activateWindow, windows = [{desktopFileName: 'com.copypaste.CopyPaste', pid: 100, deleted: false}]} = {}) {
    const source = fs.readFileSync(new URL('kde-kwin-script/contents/code/main.js', root), 'utf8');
    const calls = [];
    const signals = {};
    const timers = [];
    const QTimer = class {
        constructor() { this.timeout = {connect: callback => { this._callback = callback; }}; timers.push(this); }
        start() { this.started = true; }
        stop() { this.stopped = true; }
    };
    let focusedWindow = null;
    const workspace = {
        setFocusedWindow(window) { focusedWindow = window; },
        get activeWindow() { return focusedWindow; },
        set activeWindow(window) { activateWindow?.(window, workspace, signals); },
        windowList: () => windows,
        windowAdded: {connect: callback => { signals.added = callback; }},
        windowActivated: {connect: callback => { signals.activated = callback; }},
        windowRemoved: {connect: callback => { signals.removed = callback; }},
    };
    const callDBus = (_service, _path, _interface, method, ...args) => {
        const callback = args.pop();
        calls.push({method, args, callback});
    };
    new Function('callDBus', 'workspace', 'QTimer', source)(callDBus, workspace, QTimer);
    return {calls, signals, workspace, timers};
}

{
    const runtime = loadKde();
    const failedAwait = runtime.calls.find(call => call.method === 'AwaitQuickPaste');
    assert.equal(failedAwait.method, 'AwaitQuickPaste');
    runtime.signals.added({desktopFileName: 'com.copypaste.CopyPaste', pid: 200, deleted: false});
    assert.notEqual(runtime.calls.at(-1), failedAwait, 'a host window arrival must replace an await whose D-Bus error has no callback');
}

{
    const runtime = loadKde({windows: []});
    assert.equal(runtime.calls.some(call => call.method === 'AwaitQuickPaste'), false, 'KWin must wait for a host window before calling an absent host');
    const host = {desktopFileName: 'com.copypaste.CopyPaste', pid: 100, deleted: false};
    runtime.signals.added(host);
    const awaitCall = runtime.calls.find(call => call.method === 'AwaitQuickPaste');
    runtime.signals.activated(host);
    runtime.signals.added(host);
    assert.equal(runtime.calls.filter(call => call.method === 'AwaitQuickPaste').length, 1, 'window events from the same host must preserve its live await');
    runtime.workspace.setFocusedWindow({deleted: false});
    awaitCall.callback(true);
    assert.equal(runtime.calls.at(-1).method, 'BeginQuickPaste', 'the original portal activation must begin Quick Paste after host window events');
}

{
    const runtime = loadKde();
    const oldAwait = runtime.calls.find(call => call.method === 'AwaitQuickPaste');
    runtime.signals.added({desktopFileName: 'com.copypaste.CopyPaste', pid: 200, deleted: false});
    const newAwait = runtime.calls.filter(call => call.method === 'AwaitQuickPaste').at(-1);
    runtime.workspace.setFocusedWindow({deleted: false});
    oldAwait.callback(true);
    assert.equal(runtime.calls.some(call => call.method === 'BeginQuickPaste'), false, 'an old host cannot trigger a transaction after restart');
    newAwait.callback(true);
    assert.equal(runtime.calls.at(-1).method, 'BeginQuickPaste', 'a restarted host must accept its own activation');
}

{
    const source = {deleted: false};
    const runtime = loadKde({activateWindow: (_window, workspace) => { workspace.setFocusedWindow({deleted: false}); }});
    runtime.workspace.setFocusedWindow(source);
    runtime.calls.filter(call => call.method === 'AwaitQuickPaste').at(-1).callback(true);
    runtime.calls.at(-1).callback(true);
    assert.equal(runtime.calls.some(call => call.method === 'PasteIntoRestoredWindow'), false, 'KWin must not paste without restored focus');
    runtime.signals.removed(source);
    assert.equal(runtime.calls.some(call => call.method === 'CancelQuickPaste'), true, 'a destroyed restore target must cancel');
}

{
    const runtime = loadKde({windows: []});
    assert.equal(runtime.calls.length, 0, 'qualification must wait for a real host');
    runtime.signals.added({desktopFileName: 'com.copypaste.CopyPaste', pid: 100, deleted: false});
    const oldCapability = runtime.calls.find(call => call.method === 'QualificationEnabled');
    oldCapability.callback(true);
    const timer = runtime.timers.find(candidate => candidate.interval === 250);
    assert.equal(timer.started, true, 'qualification starts after the host confirms its capability');
    runtime.signals.added({desktopFileName: 'com.copypaste.CopyPaste', pid: 200, deleted: false});
    assert.equal(timer.stopped, true, 'host restart stops the old qualification observer');
    oldCapability.callback(true);
    assert.equal(runtime.timers.length, 1, 'an old host cannot enable qualification for a new process');
    runtime.calls.filter(call => call.method === 'QualificationEnabled').at(-1).callback(true);
    assert.equal(runtime.timers.length, 2, 'the new host must confirm its own qualification capability');
}

{
    const source = {deleted: false};
    const runtime = loadKde({activateWindow: () => {}});
    runtime.workspace.setFocusedWindow(source);
    runtime.calls.filter(call => call.method === 'AwaitQuickPaste').at(-1).callback(true);
    runtime.calls.at(-1).callback(true);
    runtime.workspace.setFocusedWindow(source);
    runtime.signals.activated(source);
    assert.equal(runtime.calls.some(call => call.method === 'PasteIntoRestoredWindow'), true, 'KWin must paste only after the restore activation event');
}

{
    const source = {deleted: false};
    const runtime = loadKde({activateWindow: () => {}});
    runtime.workspace.setFocusedWindow(source);
    runtime.calls.filter(call => call.method === 'AwaitQuickPaste').at(-1).callback(true);
    const deadline = runtime.timers.find(timer => timer.singleShot === true);
    assert.ok(deadline, 'a Begin transaction must have one deadline');
    deadline._callback();
    assert.equal(runtime.calls.some(call => call.method === 'CancelQuickPaste'), true, 'a missing Begin/Paste reply must cancel');
    assert.equal(runtime.calls.at(-1).method, 'AwaitQuickPaste', 'deadline recovery must rearm Await');
}

{
    const source = {deleted: false};
    let restored = false;
    const runtime = loadKde({activateWindow: window => { if (window === source) restored = true; }});
    runtime.workspace.setFocusedWindow(source);
    runtime.calls.filter(call => call.method === 'AwaitQuickPaste').at(-1).callback(true);
    const quickPasteWindow = {desktopFileName: 'com.copypaste.CopyPaste', caption: 'CopyPaste Quick Paste', deleted: false};
    runtime.signals.added(quickPasteWindow);
    runtime.workspace.setFocusedWindow(quickPasteWindow);
    runtime.calls.at(-1).callback(false);
    runtime.calls.at(-1).callback(false);
    assert.equal(restored, true, 'a copy-only cancellation restores the captured focus');
    assert.equal(runtime.calls.some(call => call.method === 'PasteIntoRestoredWindow'), false, 'a copy-only cancellation never pastes');
}

{
    const source = {deleted: false};
    let target = null;
    const runtime = loadKde({activateWindow: window => { target = window; }});
    const cancelled = () => runtime.calls.some(call => call.method === 'CancelQuickPaste');
    const activate = window => { runtime.workspace.setFocusedWindow(window); runtime.signals.activated(window); };
    activate(source);
    const awaits = () => runtime.calls.filter(call => call.method === 'AwaitQuickPaste');
    awaits()[0].callback(false);
    assert.equal(awaits().length, 2, 'KWin waits again when the host ends a wait before its D-Bus timeout');
    awaits()[1].callback(true);
    const quickPaste = {desktopFileName: 'com.copypaste.CopyPaste', caption: 'CopyPaste Quick Paste', deleted: false};
    runtime.signals.added(quickPaste);
    activate(quickPaste);
    activate({deleted: false, transientFor: quickPaste});
    assert.equal(cancelled(), false, 'a dialog of Quick Paste keeps it open');
    activate({deleted: false});
    assert.equal(cancelled(), true, 'Quick Paste closes when another window takes focus');
    awaits().at(-1).callback(true);
    const clicked = {deleted: false};
    activate(clicked);
    runtime.signals.added(quickPaste);
    activate(quickPaste);
    runtime.calls.at(-1).callback(true);
    assert.equal(target, clicked, 'the paste goes to the window clicked while Quick Paste was opening');
    activate(clicked);
    runtime.calls.at(-1).callback(true);

    awaits().at(-1).callback(true);
    runtime.signals.added(quickPaste);
    activate(quickPaste);
    runtime.calls.at(-1).callback(false);
    const request = runtime.calls.at(-1);
    assert.equal(request.method, 'MainWindowRequested', 'the companion asks why Quick Paste ended');
    activate(clicked);
    request.callback(true);
    assert.equal(target.pid, 100, 'the main window opened from Quick Paste comes to the front');
}
