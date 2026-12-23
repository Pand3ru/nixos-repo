import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services
import qs.Modules.Plugins
import "DeskLogic.js" as Logic

// Talks to the desk (via the Caddy proxy in system/desk.nix), publishes its
// status as the global var "state" for the bar pills, keeps the island
// activity and sends the one-minute warning before an auto switch.
PluginComponent {
    id: root

    readonly property string activityId: "desk"
    readonly property string deskHost: pluginData.desk || Logic.DEFAULT_DESK
    readonly property string baseUrl: (pluginData.baseUrl || Logic.DEFAULT_BASE_URL).replace(/\/+$/, "")

    property var status: null
    property bool online: false
    property real fetchedAt: 0
    property int fails: 0
    property bool polling: false
    property bool pollQueued: false
    property int generation: 0

    property string busyAction: ""
    // Island opened from the bar outside a work day; dropped once it closes
    property bool pinned: false
    property int openFaces: 0
    property bool warned: false
    property string publishedPayload: ""

    function request(method, path, done) {
        const xhr = new XMLHttpRequest();
        const guard = timeoutComponent.createObject(root);
        let finished = false;
        const finish = (code, body) => {
            if (finished)
                return;
            finished = true;
            guard.destroy();
            done(code, body);
        };
        guard.triggered.connect(() => {
            xhr.abort();
            finish(0, "");
        });
        xhr.onreadystatechange = () => {
            if (xhr.readyState === XMLHttpRequest.DONE)
                finish(xhr.status, xhr.responseText);
        };
        xhr.open(method, `${baseUrl}/api/${encodeURIComponent(deskHost)}${path}`);
        xhr.send();
        guard.start();
    }

    function poll() {
        if (polling) {
            pollQueued = true;
            return;
        }
        polling = true;
        pollTimer.stop();
        const gen = generation;
        request("GET", "/status", (code, body) => {
            if (gen !== generation)
                return;
            let s = null;
            if (code === 200) {
                try {
                    s = JSON.parse(body);
                } catch (e) {
                    s = null;
                }
            }
            if (s && typeof s === "object") {
                status = s;
                fetchedAt = Date.now();
                fails = 0;
                online = true;
            } else if (++fails >= 3) {
                online = false;
            }
            polling = false;
            update();
            if (pollQueued) {
                pollQueued = false;
                poll();
            } else {
                schedule();
            }
        });
    }

    function nextDelay() {
        if (!online || !status)
            return 30000;
        const st = Logic.autoState(status);
        if (Logic.isMoving(status) || st === "due" || st === "moving")
            return 1000;
        const n = Logic.secondsToSwitch(state(), Date.now());
        if (n >= 0 && n <= 75)
            return 1000;
        return openFaces > 0 ? 2000 : 5000;
    }

    function schedule() {
        pollTimer.interval = nextDelay();
        pollTimer.restart();
    }

    function state() {
        return {
            online: online,
            status: status,
            fetchedAt: fetchedAt
        };
    }

    function update() {
        PluginService.setGlobalVar(pluginId, "state", state());
        syncIsland();
        checkWarning();
    }

    function act(name) {
        if (!status || busyAction)
            return;
        const paths = {
            day: status.working ? "/day/end" : "/day/start",
            lock: status.locked ? "/unlock" : "/lock",
            sit: `/profile/go?id=${Logic.SITTING}`,
            stand: `/profile/go?id=${Logic.STANDING}`
        };
        // Ending the day would take the activity away while it is in use
        pinned = true;
        busyAction = name;
        request("POST", paths[name], (code, body) => {
            busyAction = "";
            if (code < 200 || code >= 300)
                ToastService.showError("Desk", Logic.errorText(code, body));
            poll();
        });
    }

    // Island

    function syncIsland() {
        if (!online || !status || !(status.working || pinned)) {
            if (publishedPayload) {
                IslandActivityService.remove(pluginId, activityId);
                publishedPayload = "";
            }
            return;
        }
        const payload = {
            title: deskHost,
            subtitle: Logic.isStanding(status, status.mm) ? "Standing" : "Sitting",
            icon: "desk",
            duration: 0,
            persistent: true,
            announce: false,
            compact: "icon",
            stableCompact: "icon",
            position: "right"
        };
        const key = JSON.stringify(payload);
        if (key !== publishedPayload && IslandActivityService.publish(pluginId, activityId, payload))
            publishedPayload = key;
    }

    function openIsland(screenName) {
        if (!online || !status)
            return;
        pinned = true;
        syncIsland();
        // Without a face showing up soon, don't leave the pinned icon behind
        unpinTimer.interval = 10000;
        unpinTimer.restart();
        const entry = IslandActivityService.entries.find(e => e.source === pluginId && e.id === activityId);
        if (!entry)
            return;
        const sessions = IslandActivityService.sessions.filter(s => s.accepts(entry) && (!screenName || s.screenName === screenName));
        if (!sessions.length) {
            IslandActivityService.open(pluginId, activityId);
            return;
        }
        for (const session of sessions)
            session.openRequested(entry);
    }

    function faceShown(delta) {
        openFaces = Math.max(0, openFaces + delta);
        if (openFaces > 0) {
            unpinTimer.stop();
            poll();
        } else {
            unpinTimer.interval = 1500;
            unpinTimer.restart();
        }
    }

    // Notification

    function checkWarning() {
        const n = online && status ? Logic.secondsToSwitch(state(), Date.now()) : -1;
        if (n < 0 || n > 90) {
            // A new interval started (or none runs): arm the next warning
            if (Logic.autoState(status || {}) !== "due")
                warned = false;
            return;
        }
        if (warned || n > 60)
            return;
        const target = (status.auto || {}).nextTarget;
        if (target == null)
            return;
        warned = true;
        const where = `${Logic.nextIsUp(status) ? "Standing" : "Sitting"} (${Logic.round(target)} mm)`;
        const locks = status.auto.lockAfter && !status.locked ? ", then locks" : "";
        Quickshell.execDetached(["notify-send", "--app-name=Desk", "--icon=go-" + (Logic.nextIsUp(status) ? "up" : "down"), "Desk moves in 1 minute", `${deskHost} switches to ${where}${locks}.`]);
    }

    onDeskHostChanged: restart()
    onBaseUrlChanged: restart()

    function restart() {
        if (!started)
            return;
        generation++;
        polling = false;
        pollQueued = false;
        status = null;
        online = false;
        fails = 0;
        update();
        poll();
    }

    Connections {
        target: PluginService
        function onGlobalVarChanged(changedPluginId, varName) {
            if (changedPluginId !== root.pluginId || varName !== "command")
                return;
            const command = PluginService.getGlobalVar(root.pluginId, "command", null);
            if (command?.name === "open")
                root.openIsland(command.screen || "");
        }
    }

    // dms ipc call desk open [screen], e.g. for a niri bind
    IpcHandler {
        target: "desk"

        function open(screen: string): string {
            root.openIsland(screen);
            return root.online ? "DESK_OPENED" : "DESK_OFFLINE";
        }

        function status(): string {
            return JSON.stringify(root.state());
        }
    }

    Timer {
        id: pollTimer
        onTriggered: root.poll()
    }

    Timer {
        id: unpinTimer
        onTriggered: {
            if (root.openFaces > 0 || !root.pinned)
                return;
            root.pinned = false;
            root.syncIsland();
        }
    }

    Component {
        id: timeoutComponent
        Timer {
            interval: 6000
        }
    }

    Component {
        id: expandedFace
        DeskIslandFace {
            daemon: root
        }
    }

    property bool started: false
    function start() {
        if (started || !pluginId)
            return;
        started = true;
        IslandActivityService.registerRenderer(pluginId, null, expandedFace);
        poll();
    }

    onPluginIdChanged: start()
    Component.onCompleted: start()

    Component.onDestruction: IslandActivityService.clearSource(pluginId)
}
