import QtQuick
import "../data/Alarms.js" as Alarms

// Alarms, the timer and the stopwatch (R63). All rules live in Alarms.js;
// this keeps the state and rings through SoundManager. One timer waits for
// the next alarm only (at most an hour, then it plans again), so nothing
// polls; the timer has one timer to its end. Alarms ring on the lock
// screen too (the ring stops by itself after the set minutes, or with Stop
// or Snooze on the Island after unlocking). Faces that tick (the Island,
// the Calendar popup) run their own timer only while they are shown.
QtObject {
    id: root

    // The saved settings (alarmsJson, alarmSnoozeMinutes) and the sound service.
    property var preferences: null
    property var sounds: null
    property var clock: function () { return Date.now() }

    readonly property var alarms: Alarms.parse(root.preferences ? root.preferences.alarmsJson : "[]")
    readonly property var next: Alarms.soonest(root.alarms, root.plannedAt)
    property real plannedAt: root.clock()

    // ---------------------------------------------------------------- editing

    // Returns "" or the problem in words.
    // An edit first settles what was due under the old list, then checks only from now on: an alarm set at 07:05
    // for 07:00 means tomorrow, not "missed five minutes ago" (it used to ring at once and, if one-off, turn
    // itself off; R67).
    function save(alarm) {
        root.check()
        const r = Alarms.save(root.preferences.alarmsJson, alarm, root.clock())
        if (r.problem === "") {
            root.preferences.alarmsJson = r.text
            root.checkedTo = root.clock()
        }
        return r.problem
    }

    function remove(id) {
        root.preferences.alarmsJson = Alarms.remove(root.preferences.alarmsJson, id)
    }

    function setOn(id, on) {
        root.check()
        root.writeOn(id, on)
        root.checkedTo = root.clock()
    }

    function writeOn(id, on) {
        root.preferences.alarmsJson = Alarms.setOn(root.preferences.alarmsJson, id, on)
    }

    // ---------------------------------------------------------------- alarms

    // What rings now: { kind: "alarm" | "timer", id, label } or null.
    property var ringing: null
    // A snoozed alarm: { id, label, tone, at }.
    property var snoozed: null
    // Alarms are checked from here to now.
    property real checkedTo: root.clock()

    function plan() {
        const now = root.clock()
        root.plannedAt = now
        let wait = 3600000
        const soon = Alarms.soonest(root.alarms, now)
        if (soon) wait = Math.min(wait, soon.at - now)
        if (root.snoozed) wait = Math.min(wait, root.snoozed.at - now)
        root.alarmTimer.interval = Math.max(500, wait + 250)
        root.alarmTimer.restart()
    }

    function check() {
        const now = root.clock()
        const from = root.checkedTo
        root.checkedTo = now
        // Alarms are always looked at, so a snooze due at the same time does not swallow one (R67). The alarm
        // rings; a snooze due with it is dropped (its alarm rang already, and one ring is enough).
        const due = Alarms.due(root.alarms, from, now)
        if (due.length > 0) {
            const a = due[0]
            // A one-off alarm turns itself off once it rang.
            if (a.days.length === 0)
                root.writeOn(a.id, false)
            if (root.snoozed && root.snoozed.at <= now)
                root.snoozed = null
            root.startRing({ kind: "alarm", id: a.id, label: a.label, tone: a.tone })
        } else if (root.snoozed && root.snoozed.at <= now) {
            const s = root.snoozed
            root.snoozed = null
            root.startRing({ kind: "alarm", id: s.id, label: s.label, tone: s.tone })
        }
        root.plan()
    }

    function startRing(what) {
        root.ringing = { kind: what.kind, id: what.id, label: what.label || (what.kind === "timer" ? "Timer" : "Alarm") }
        if (root.sounds)
            root.sounds.ring(what.kind === "timer" ? "timer" : "alarm:" + what.id, what.kind, what.tone || "")
    }

    function stopSound() {
        if (root.sounds && root.ringing)
            root.sounds.stopRing(root.ringing.kind === "timer" ? "timer" : "alarm:" + root.ringing.id)
    }

    // Stop: the ring ends; a timer that rang is cleared.
    function dismiss() {
        if (!root.ringing)
            return
        root.stopSound()
        if (root.ringing.kind === "timer")
            root.timer = null
        root.ringing = null
    }

    // Snooze: the alarm rings again after the set minutes; a timer gets one more minute.
    function snooze() {
        const r = root.ringing
        if (!r)
            return
        root.stopSound()
        root.ringing = null
        if (r.kind === "timer") {
            root.timer = Alarms.timerStart(60000, root.clock(), root.timer ? root.timer.label : "")
            root.planTimer()
            return
        }
        const minutes = root.preferences ? Number(root.preferences.alarmSnoozeMinutes || 9) : 9
        const alarm = root.alarms.find(a => a.id === r.id)
        root.snoozed = { id: r.id, label: r.label, tone: alarm ? alarm.tone : "", at: root.clock() + minutes * 60000 }
        root.plan()
    }

    function cancelSnooze() {
        root.snoozed = null
        root.plan()
    }

    // A ring nobody answered (SoundManager stops it): the Island lets go too.
    readonly property var ringEnd: Connections {
        target: root.sounds
        function onRingTimedOut(key) {
            if (root.ringing && (key === "timer" || key === "alarm:" + root.ringing.id)) {
                if (root.ringing.kind === "timer")
                    root.timer = null
                root.ringing = null
            }
        }
    }

    readonly property var alarmTimer: Timer {
        onTriggered: root.check()
    }

    onAlarmsChanged: root.plan()
    // Back from sleep, timers fire late or not at all: a check catches up
    // (Alarms.due skips alarms more than ten minutes late).
    function wake() {
        root.check()
        root.catchUp()
    }

    // Qt's timers do not count time asleep, so a timer or snooze that ran out during sleep would end late by the
    // whole sleep. The Island's timer pill calls this on each tick it shows, and wake() on unlock (R67).
    function catchUp() {
        if (root.snoozed && root.snoozed.at <= root.clock())
            root.check()
        if (root.timer && root.timer.running && !(root.ringing && root.ringing.kind === "timer")
                && Alarms.timerRemaining(root.timer, root.clock()) <= 50)
            root.timerDone()
        else
            root.planTimer()
    }
    Component.onCompleted: root.plan()

    // ---------------------------------------------------------------- timer

    // Alarms.js timer object, or null.
    property var timer: null
    readonly property bool timerRunning: root.timer !== null && root.timer.running

    function startTimer(ms, label) {
        root.timer = Alarms.timerStart(ms, root.clock(), label)
        root.planTimer()
    }

    function pauseTimer() {
        root.timer = Alarms.timerPause(root.timer, root.clock())
        root.timerEnd.stop()
    }

    function resumeTimer() {
        root.timer = Alarms.timerResume(root.timer, root.clock())
        root.planTimer()
    }

    function addToTimer(ms) {
        root.timer = Alarms.timerAdd(root.timer, ms, root.clock())
        if (root.timer && root.timer.running)
            root.planTimer()
    }

    function cancelTimer() {
        if (root.ringing && root.ringing.kind === "timer")
            root.dismiss()
        root.timer = null
        root.timerEnd.stop()
    }

    function timerRemaining() { return Alarms.timerRemaining(root.timer, root.clock()) }

    function planTimer() {
        root.timerEnd.stop()
        if (!root.timer || !root.timer.running)
            return
        root.timerEnd.interval = Math.max(1, Alarms.timerRemaining(root.timer, root.clock()))
        root.timerEnd.start()
    }

    function timerDone() {
        root.timerEnd.stop()
        root.timer = Alarms.timerPause(root.timer, root.clock())
        root.startRing({ kind: "timer", id: "timer", label: root.timer.label || "Timer" })
    }

    readonly property var timerEnd: Timer {
        onTriggered: {
            if (!root.timer)
                return
            // A clock change or a late timer: wait for the rest.
            const left = Alarms.timerRemaining(root.timer, root.clock())
            if (left > 50) {
                root.timerEnd.interval = left
                root.timerEnd.start()
                return
            }
            root.timerDone()
        }
    }

    // ---------------------------------------------------------------- stopwatch

    property var stopwatch: null
    readonly property bool stopwatchRunning: root.stopwatch !== null && root.stopwatch.running

    function startStopwatch() { root.stopwatch = Alarms.stopwatchStart(root.stopwatch, root.clock()) }
    function pauseStopwatch() { root.stopwatch = Alarms.stopwatchPause(root.stopwatch, root.clock()) }
    function lap() { root.stopwatch = Alarms.stopwatchLap(root.stopwatch, root.clock()) }
    function resetStopwatch() { root.stopwatch = null }
    function stopwatchElapsed() { return Alarms.stopwatchElapsed(root.stopwatch, root.clock()) }
}
