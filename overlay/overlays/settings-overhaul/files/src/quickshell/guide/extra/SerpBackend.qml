import QtQuick
import Quickshell
import Quickshell.Io

// settings-overhaul: talks to ~/.local/bin/serp-settings for the extra pages.
// `data` is the JSON from `serp-settings get`; changes are queued and run one at a time.
Item {
    id: be
    visible: false

    property var data: null
    property string lastError: ""
    property var _queue: []
    readonly property bool ready: data !== null
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/serp-settings"

    function refresh() {
        getProc.running = false;
        getProc.running = true;
    }

    function hv(key, fallback) {
        if (!be.data || !be.data.hypr || be.data.hypr[key] === undefined) return fallback;
        return be.data.hypr[key];
    }

    function run(args, refreshAfter) {
        let q = be._queue.slice();
        q.push({ args: args, refreshAfter: !!refreshAfter });
        be._queue = q;
        be._pump();
    }

    function set(key, value) {
        if (be.data && be.data.hypr) {
            let d = Object.assign({}, be.data);
            d.hypr = Object.assign({}, be.data.hypr);
            d.hypr[key] = value;
            be.data = d;
        }
        be.run(["set", key, String(value)], false);
    }

    // several keys in one step, e.g. a tiling mode = layout + side: { "general.layout": "master", ... }
    function setMany(obj) {
        let args = ["setmany"];
        let d = be.data ? Object.assign({}, be.data) : null;
        if (d && d.hypr) d.hypr = Object.assign({}, be.data.hypr);
        for (let k in obj) {
            args.push(k, String(obj[k]));
            if (d && d.hypr) d.hypr[k] = obj[k];
        }
        if (d) be.data = d;
        be.run(args, false);
    }

    function _pump() {
        if (runProc.running || be._queue.length === 0) return;
        let q = be._queue.slice();
        let job = q.shift();
        be._queue = q;
        runProc.refreshAfter = job.refreshAfter;
        runProc.command = [be.bin].concat(job.args);
        runProc.running = true;
    }

    Process {
        id: getProc
        command: [be.bin, "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { be.data = JSON.parse(this.text); } catch (e) { be.lastError = "serp-settings get: " + e; }
            }
        }
    }

    Process {
        id: runProc
        property bool refreshAfter: false
        stderr: StdioCollector {
            onStreamFinished: { if (this.text.trim() !== "") be.lastError = this.text.trim(); }
        }
        onExited: {
            if (runProc.refreshAfter) be.refresh();
            Qt.callLater(be._pump);
        }
    }

    Component.onCompleted: refresh()
}
