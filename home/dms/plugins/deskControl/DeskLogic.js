.pragma library

// Shared by the daemon, the bar pill and the island face. `state` is the
// global var the daemon publishes: { online, status, fetchedAt }.

var DEFAULT_DESK = "Mausi2Tisch";
var DEFAULT_BASE_URL = "http://desk.home";

// Profile ids the desk's web client keeps assigned (see assets/desk/index.html)
var SITTING = 1;
var STANDING = 2;

function round(v) {
    return Math.round(Number(v));
}

function profile(s, id) {
    return (s.profiles || []).find(p => p.id === id) || null;
}

// Same rule as the web client: the desk's threshold, older firmware has none
function isStanding(s, mm) {
    if (typeof s.standThreshold === "number")
        return mm >= s.standThreshold;
    const sit = profile(s, SITTING), stand = profile(s, STANDING);
    return !!(sit && stand) && mm >= (sit.mm + stand.mm) / 2;
}

function isMoving(s) {
    return !!(s.moving || s.manual || s.pending);
}

// Auto switch is counting down; older firmware reports no auto.state
function autoState(s) {
    const a = s.auto || {};
    if (!s.working || !a.enabled)
        return "off";
    return a.state || "waiting";
}

// Seconds until the next auto switch, extrapolated from the last poll; -1 = none
function secondsToSwitch(state, now) {
    const s = state && state.status;
    if (!s || autoState(s) !== "waiting")
        return -1;
    const n = (s.auto || {}).nextSwitchIn;
    if (typeof n !== "number" || n < 0)
        return -1;
    return Math.max(0, n - Math.floor((now - state.fetchedAt) / 1000));
}

function fmtCountdown(sec) {
    const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), s = sec % 60;
    const pad = v => (v < 10 ? "0" : "") + v;
    return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s);
}

function nextIsUp(s) {
    const t = (s.auto || {}).nextTarget;
    return t != null && isStanding(s, t);
}

// What the bar pill shows; `ticking` asks for a once-a-second refresh
function pill(state, now) {
    const s = state && state.status;
    if (!state || !state.online || !s)
        return { visible: false, icon: "", text: "", ticking: false };

    const mm = round(s.mm) + " mm";
    if (isMoving(s)) {
        if (s.manual || s.pending)
            return { visible: true, icon: "swap_vert", text: mm, ticking: false };
        return { visible: true, icon: s.target > s.mm ? "arrow_upward" : "arrow_downward", text: mm, ticking: false };
    }

    const st = autoState(s);
    const arrow = nextIsUp(s) ? "keyboard_double_arrow_up" : "keyboard_double_arrow_down";
    if (st === "due")
        return { visible: true, icon: arrow, text: "now", ticking: false };
    const n = secondsToSwitch(state, now);
    if (n >= 0)
        return { visible: true, icon: arrow, text: "in " + fmtCountdown(n), ticking: true };

    return { visible: true, icon: isStanding(s, s.mm) ? "vertical_align_top" : "vertical_align_bottom", text: mm, ticking: false };
}

// One line under the desk name in the island
function statusLine(s) {
    if (s.pending)
        return s.pending.in === -1 ? "Paused, release the button" : "Moving to " + round(s.pending.target) + " mm in " + s.pending.in + " s";
    if (s.manual)
        return "Moving by desk button";
    if (s.moving)
        return "Moving " + (s.target > s.mm ? "up" : "down") + " to " + round(s.target) + " mm";
    const pose = isStanding(s, s.mm) ? "Standing" : "Sitting";
    return s.working ? pose + (s.dayEnd ? ", working until " + s.dayEnd : ", working") : pose;
}

// Desk replies are short plain-text bodies, see the firmware's sendText calls
function errorText(code, body) {
    if (code === 0)
        return "Desk not reachable";
    if (code === 423)
        return "Desk is locked";
    const b = (body || "").trim();
    if (b && b.length < 120)
        return b.charAt(0).toUpperCase() + b.slice(1);
    return "Request failed (" + code + ")";
}
