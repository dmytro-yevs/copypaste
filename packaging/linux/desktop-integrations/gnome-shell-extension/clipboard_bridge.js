import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GioUnix from 'gi://GioUnix';
import Meta from 'gi://Meta';

const DAEMON_BUS_NAME = 'app.copypaste.Daemon';
const GUI_BUS_NAME = 'app.copypaste.CopyPaste';
const PATH = '/app/copypaste/Clipboard';
const INTERFACE = 'app.copypaste.Clipboard';
// One written value. A read has only the limit of the daemon, because its bytes
// never stay in the Shell.
const MAX_WRITE_BYTES = 4 * 1024 * 1024;
const MAX_WRITE_TOTAL_BYTES = 32 * 1024 * 1024;
const MAX_MIMES = 64;
const MAX_MIME_BYTES = 255;
// Also `version` in metadata.json, which tells the app that the Shell still
// runs an older extension than the installed one.
const PROTOCOL_VERSION = 3;
// The daemon asks for less.
const MAX_READ_TIMEOUT_MS = 10000;
const COPY_CHUNK_BYTES = 256 * 1024;
const DAEMON_NAME = 'copypaste-daemon';
// A copy of a Wayland app, which Mutter reads from a pipe. The type is private.
const WAYLAND_SOURCE = 'MetaSelectionSourceWayland';
const XML = `<node><interface name="${INTERFACE}">
<method name="Version"><arg name="version" type="u" direction="out"/></method>
<method name="Snapshot"><arg name="sequence" type="t" direction="out"/><arg name="mimes" type="as" direction="out"/><arg name="identity" type="(suus)" direction="out"/></method>
<method name="Read"><arg name="sequence" type="t" direction="in"/><arg name="mime" type="s" direction="in"/><arg name="timeoutMs" type="u" direction="in"/><arg name="output" type="h" direction="in"/><arg name="pipe" type="ah" direction="out"/><arg name="size" type="t" direction="out"/></method>
<method name="Write"><arg name="payloads" type="a{say}" direction="in"/><arg name="sequence" type="t" direction="out"/></method>
<signal name="OwnerChanged"><arg name="sequence" type="t"/><arg name="mimes" type="as"/><arg name="identity" type="(suus)"/></signal>
</interface></node>`;

export class ClipboardBridge {
    // daemonPath is null when the extension is a user's own copy.
    constructor(connection, sourceFactory, daemonPath = null) {
        this._connection = connection;
        this._daemonPath = daemonPath;
        this._knownDaemon = null;
        this._selection = global.display.get_selection();
        this._sequence = 0;
        this._reads = new Set();
        this._source = null;
        this._owner = null;
        this._sourceFactory = sourceFactory;
        this._destroyed = false;
        this._vacated = false;
        this._restored = false;
        this._announcing = false;
        this._replied = new WeakSet();
        this._impl = Gio.DBusExportedObject.wrapJSObject(XML, {
            VersionAsync: (_params, invocation) => this._versionAsync(invocation),
            SnapshotAsync: (params, invocation) => this._snapshotAsync(params, invocation),
            ReadAsync: (params, invocation, files) => this._readAsync(params, invocation, files),
            WriteAsync: (params, invocation) => this._writeAsync(params, invocation),
        });
        this._impl.export(connection, PATH);
        this._identifiesWriters = this._writerIdentityAvailable();
        this._identity = null;
        this._identity = this._writerIdentity(this._currentOwner());
        this._ownerChangedId = this._selection.connect('owner-changed', (_selection, selectionType, source) => {
            if (selectionType !== Meta.SelectionType.SELECTION_CLIPBOARD)
                return;
            this._sequence += 1;
            this._identity = this._writerIdentity(source);
            // When a writer exits, Mutter offers its last text or image again
            // from memory while the empty selection is still being announced.
            this._restored = this._vacated && source instanceof Meta.SelectionSourceMemory;
            this._vacated = !source;
            this._owner = source;
            this._cancelReads();
            this._announceOwner();
        });
    }

    destroy() {
        this._destroyed = true;
        this._cancelReads();
        if (this._ownerChangedId)
            this._selection.disconnect(this._ownerChangedId);
        this._ownerChangedId = 0;
        this._impl.unexport();
    }

    async _versionAsync(invocation) {
        if (!await this._authorized(invocation, true))
            return;
        if (!this._nativeAvailable())
            return this._error(invocation, 'Unavailable');
        this._reply(invocation, new GLib.Variant('(u)', [PROTOCOL_VERSION]));
    }

    async _snapshotAsync(_params, invocation) {
        if (!await this._authorized(invocation))
            return;
        const mimes = this._inventory();
        if (!mimes)
            return this._error(invocation, 'Unavailable');
        this._reply(invocation, new GLib.Variant('(tas(suus))', [BigInt(this._sequence), mimes, this._identityTuple()]));
    }

    async _readAsync(params, invocation, files) {
        // Taken over at once: descriptors left in the message stay open until
        // the next garbage collection.
        const outputs = (files?.steal_fds() ?? []).map(fd => GioUnix.OutputStream.new(fd, true));
        try {
            await this._read(params, invocation, outputs);
        } finally {
            for (const output of outputs)
                output.close(null);
        }
    }

    async _read(params, invocation, outputs) {
        if (!await this._authorized(invocation))
            return;
        if (this._destroyed)
            return this._error(invocation, 'Unavailable');
        const [sequence, mime, timeoutMs, index] = params;
        if (Number(sequence) !== this._sequence)
            return this._error(invocation, 'StaleSelection');
        const mimes = this._inventory();
        if (!mimes)
            return this._error(invocation, 'Unavailable');
        if (!this._validMime(mime) || !mimes.includes(mime))
            return this._error(invocation, 'UnsupportedMime');
        const output = outputs[index];
        const owner = this._owner;
        if (!output || !owner)
            return this._error(invocation, 'Unavailable');
        const cancellable = new Gio.Cancellable();
        let abort;
        const aborted = new Promise((_resolve, reject) => {
            abort = () => {
                cancellable.cancel();
                reject(new Error('aborted'));
            };
        });
        this._reads.add(abort);
        let timeoutId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, Math.min(timeoutMs, MAX_READ_TIMEOUT_MS), () => {
            timeoutId = 0;
            abort();
            return GLib.SOURCE_REMOVE;
        });
        try {
            // While an X11 app does not answer, its stream ignores the
            // cancellation, so an aborted read ends without the transfer.
            const size = await Promise.race([this._transfer(owner, mime, output, cancellable, invocation), aborted]);
            if (this._destroyed || Number(sequence) !== this._sequence)
                return this._error(invocation, 'StaleSelection');
            this._reply(invocation, new GLib.Variant('(aht)', [[], size]));
        } catch (error) {
            // The daemon sealed its file at the size it accepts.
            const full = error.matches?.(Gio.IOErrorEnum, Gio.IOErrorEnum.PERMISSION_DENIED);
            this._error(invocation, full ? 'TooLarge' : 'Unavailable');
        } finally {
            this._reads.delete(abort);
            if (timeoutId)
                GLib.Source.remove(timeoutId);
        }
    }

    // Returns the size of the value written to output, or 0 after it answered
    // with the pipe of a Wayland app.
    async _transfer(owner, mime, output, cancellable, invocation) {
        const stream = await this._finish(owner, 'read_async', 'read_finish', mime, cancellable);
        if (owner.constructor.$gtype?.name === WAYLAND_SOURCE && !cancellable.is_cancelled()) {
            await this._passPipe(stream, invocation);
            return 0;
        }
        try {
            return await this._copy(stream, output, cancellable);
        } finally {
            stream.close(null);
        }
    }

    // Not splice_async: from GLib 2.90 it starts a read inside the callback of
    // the one before, and Mutter's X11 stream then drops the new one.
    async _copy(stream, output, cancellable) {
        let size = 0;
        while (!cancellable.is_cancelled()) {
            const bytes = await this._finish(stream, 'read_bytes_async', 'read_bytes_finish',
                COPY_CHUNK_BYTES, GLib.PRIORITY_DEFAULT, cancellable);
            const length = bytes.get_size();
            if (!length)
                break;
            // A write into the memory file of the daemon does not block.
            output.write_all(bytes.toArray(), cancellable);
            size += length;
        }
        return size;
    }

    // Gives the daemon the pipe the app writes into, so a large value takes no
    // time of the Shell's main loop.
    async _passPipe(stream, invocation) {
        const files = new Gio.UnixFDList();
        try {
            files.append(stream.get_fd());
            stream.close(null);
            this._replied.add(invocation);
            invocation.return_value_with_unix_fd_list(new GLib.Variant('(aht)', [[0], 0]), files);
            await this._finish(this._connection, 'flush', 'flush_finish', null);
        } finally {
            // The app must see the pipe close when the daemon closes its end.
            for (const fd of files.steal_fds())
                GioUnix.InputStream.new(fd, true).close(null);
        }
    }

    _finish(object, start, finish, ...args) {
        return new Promise((resolve, reject) => object[start](...args, (_object, result) => {
            try { resolve(object[finish](result)); } catch (error) { reject(error); }
        }));
    }

    async _writeAsync(params, invocation) {
        if (!await this._authorized(invocation))
            return;
        if (this._destroyed)
            return this._error(invocation, 'Unavailable');
        const [values] = params;
        const payloads = new Map(Object.entries(values));
        let total = 0;
        if (payloads.size < 1 || payloads.size > MAX_MIMES)
            return this._error(invocation, 'TooLarge');
        for (const [mime, bytes] of payloads) {
            if (!this._validMime(mime))
                return this._error(invocation, 'UnsupportedMime');
            if (bytes.length > MAX_WRITE_BYTES)
                return this._error(invocation, 'TooLarge');
            total += bytes.length;
        }
        if (total > MAX_WRITE_TOTAL_BYTES)
            return this._error(invocation, 'TooLarge');
        try {
            this._source = this._sourceFactory.clipboard_source_new(new GLib.Variant('a{say}', values));
        } catch (_error) {
            return this._error(invocation, 'Unavailable');
        }
        this._selection.set_owner(Meta.SelectionType.SELECTION_CLIPBOARD, this._source);
        this._reply(invocation, new GLib.Variant('(t)', [BigInt(this._sequence)]));
    }

    async _authorized(invocation, allowGui = false) {
        if (this._destroyed) {
            this._error(invocation, 'Unavailable');
            return false;
        }
        try {
            const sender = invocation.get_sender();
            const uid = await this._busCall('GetConnectionUnixUser', sender, '(u)');
            if (uid !== new Gio.Credentials().get_unix_user())
                throw new Error('unauthorized');
            if (allowGui && await this._owns(sender, GUI_BUS_NAME))
                return true;
            if (!await this._owns(sender, DAEMON_BUS_NAME) || !await this._isPackagedDaemon(sender))
                throw new Error('unauthorized');
            return true;
        } catch (_error) {
            this._error(invocation, 'AccessDenied');
            return false;
        }
    }

    async _owns(sender, name) {
        return await this._busCall('GetNameOwner', name, '(s)').catch(() => null) === sender;
    }

    // The bus never reuses a unique name, so one look at its process is enough.
    // See packaging/linux/clipboard-capture.md for what this does not stop.
    async _isPackagedDaemon(sender) {
        if (this._knownDaemon === sender)
            return true;
        const pid = await this._busCall('GetConnectionUnixProcessID', sender, '(u)');
        // An upgrade replaces the file of a daemon that is still running.
        const path = GLib.file_read_link(`/proc/${pid}/exe`).replace(/ \(deleted\)$/, '');
        const packaged = this._daemonPath
            ? path === this._daemonPath
            : path.endsWith(`/${DAEMON_NAME}`);
        if (packaged)
            this._knownDaemon = sender;
        return packaged;
    }

    _busCall(method, name, replyType) {
        return new Promise((resolve, reject) => this._connection.call(
            'org.freedesktop.DBus', '/org/freedesktop/DBus', 'org.freedesktop.DBus', method,
            new GLib.Variant('(s)', [name]), new GLib.VariantType(replyType), Gio.DBusCallFlags.NONE, 3000, null,
            (connection, result) => {
                try { resolve(connection.call_finish(result).deep_unpack()[0]); } catch (error) { reject(error); }
            }
        ));
    }

    _inventory() {
        const values = this._selection.get_mimetypes(Meta.SelectionType.SELECTION_CLIPBOARD) ?? [];
        if (values.length > MAX_MIMES || values.some(mime => !this._validMime(mime)))
            return null;
        return [...values];
    }

    _writerIdentity(source) {
        if (!source || !this._identifiesWriters || !this._sourceFactory?.clipboard_source_writer_identity)
            return null;
        try {
            const value = this._sourceFactory.clipboard_source_writer_identity(source);
            if (!value)
                return null;
            const [status, pid, uid, appId] = value.deep_unpack();
            if (typeof status !== 'string' || !status || !Number.isInteger(uid) ||
                !Number.isInteger(pid) || typeof appId !== 'string')
                return null;
            return [status, pid, uid, appId];
        } catch (_error) {
            return null;
        }
    }

    _currentOwner() {
        if (!this._sourceFactory?.clipboard_selection_owner)
            return null;
        try {
            return this._sourceFactory.clipboard_selection_owner(this._selection);
        } catch (_error) {
            return null;
        }
    }

    _nativeAvailable() {
        if (this._destroyed || !this._sourceFactory?.clipboard_source_is_available)
            return false;
        try {
            return this._sourceFactory.clipboard_source_is_available(this._selection) === true;
        } catch (_error) {
            return false;
        }
    }

    _writerIdentityAvailable() {
        try {
            return this._sourceFactory?.clipboard_source_identifies_writers?.() === true;
        } catch (_error) {
            return false;
        }
    }

    // A stock Mutter never names a writer, which the daemon must tell apart
    // from one unknown writer.
    _identityTuple() {
        if (!this._identifiesWriters)
            return ['unsupported', 0, 0, ''];
        return this._identity ?? ['no-client', 0, 0, ''];
    }

    _validMime(mime) {
        return typeof mime === 'string' && mime.length > 0 && new TextEncoder().encode(mime).length <= MAX_MIME_BYTES;
    }

    // One signal after all owner changes of the current dispatch, so a vacated
    // selection and Mutter's copy of it arrive as one change.
    async _announceOwner() {
        if (this._announcing)
            return;
        this._announcing = true;
        await null;
        this._announcing = false;
        this._vacated = false;
        this._emitOwnerChanged();
    }

    _emitOwnerChanged() {
        if (this._destroyed)
            return;
        const mimes = this._inventory();
        const identity = this._restored ? ['restored', 0, 0, ''] : this._identityTuple();
        if (mimes)
            this._impl.emit_signal('OwnerChanged', new GLib.Variant('(tas(suus))', [BigInt(this._sequence), mimes, identity]));
    }

    _cancelReads() {
        for (const abort of this._reads)
            abort();
        this._reads.clear();
    }

    _error(invocation, code) {
        if (this._replied.has(invocation))
            return;
        this._replied.add(invocation);
        invocation.return_dbus_error(`${INTERFACE}.Error.${code}`, code);
    }

    _reply(invocation, value) {
        if (this._replied.has(invocation))
            return;
        this._replied.add(invocation);
        invocation.return_value(value);
    }
}
