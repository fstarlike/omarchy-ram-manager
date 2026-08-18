import QtQuick
import Quickshell
import Quickshell.Io

Item {
  id: root

  visible: false
  width: 0
  height: 0

  // Injected by Omarchy's service host after object creation.
  property var shell: null
  property var manifest: null

  readonly property bool ready: manifest !== null
    && manifest.__sourceDir !== undefined
    && String(manifest.__sourceDir) !== ""
  readonly property string pluginDir: ready
    ? String(manifest.__sourceDir)
    : Quickshell.env("HOME") + "/.config/omarchy/plugins/imagineit.ram-manager"
  readonly property string runner: pluginDir + "/bin/ram-manager"

  property bool dataReady: false
  property string dataError: ""

  property real memUsedPct: 0
  property real memAvailablePct: 100
  property int memTotalKb: 0
  property int memAvailableKb: 0
  property int cacheKb: 0

  property int swapTotalKb: 0
  property int swapUsedKb: 0
  property real swapUsedPct: 0

  property real psiSome: 0
  property real psiFull: 0

  property bool zramEnabled: false
  property real zramRatio: 0
  property real zramMemBytes: 0

  property bool reclaimSupported: false
  property bool autoEnabled: true
  property string profile: "smart"
  property string lastAction: "No reclaim has been needed yet"
  property string actionFeedback: ""
  readonly property bool actionRunning: actionProc.running
  property var topProcesses: []

  property bool configRollbackAuto: true
  property string configRollbackProfile: "smart"
  property string configPendingKind: ""

  readonly property string pressureLevel: {
    if (!dataReady) return "loading"
    if (memAvailablePct <= 5 || psiFull >= 5) return "critical"
    if (memAvailablePct <= 12 && psiSome >= 3) return "pressure"
    if (memAvailablePct <= 20 || psiSome >= 1) return "watch"
    return "healthy"
  }

  readonly property string pressureLabel: {
    if (pressureLevel === "loading") return "LOADING"
    if (pressureLevel === "critical") return "CRITICAL PRESSURE"
    if (pressureLevel === "pressure") return "ACTIVE PRESSURE"
    if (pressureLevel === "watch") return "WATCHING"
    return "HEALTHY"
  }

  function parseState(raw) {
    var lines = String(raw || "").split("\n")
    var processes = []
    var sawMemTotal = false

    for (var i = 0; i < lines.length; i++) {
      var line = lines[i]
      if (!line) continue

      if (line.indexOf("TOP\t") === 0) {
        var parts = line.split("\t")
        if (parts.length >= 4) {
          processes.push({
            pid: parts[1],
            name: parts[2],
            rssKb: Number(parts[3] || 0)
          })
        }
        continue
      }

      var equals = line.indexOf("=")
      if (equals < 0) continue

      var key = line.slice(0, equals)
      var value = line.slice(equals + 1)

      switch (key) {
        case "mem_total_kb":
          memTotalKb = Number(value)
          sawMemTotal = memTotalKb > 0
          break
        case "mem_available_kb": memAvailableKb = Number(value); break
        case "mem_used_pct": memUsedPct = Number(value); break
        case "mem_available_pct": memAvailablePct = Number(value); break
        case "cache_kb": cacheKb = Number(value); break
        case "swap_total_kb": swapTotalKb = Number(value); break
        case "swap_used_kb": swapUsedKb = Number(value); break
        case "swap_used_pct": swapUsedPct = Number(value); break
        case "psi_some": psiSome = Number(value); break
        case "psi_full": psiFull = Number(value); break
        case "zram": zramEnabled = value === "1"; break
        case "zram_ratio": zramRatio = Number(value); break
        case "zram_mem_bytes": zramMemBytes = Number(value); break
        case "reclaim_supported": reclaimSupported = value === "1"; break
        case "auto": autoEnabled = value === "1"; break
        case "profile": profile = value; break
        case "last_action": lastAction = value; break
      }
    }

    topProcesses = processes
    dataReady = sawMemTotal
    dataError = sawMemTotal ? "" : "RAM helper returned no memory data"
  }

  function parseBrief(raw) {
    var lines = String(raw || "").split("\n")
    var sawMemTotal = false

    for (var i = 0; i < lines.length; i++) {
      var equals = lines[i].indexOf("=")
      if (equals < 0) continue

      var key = lines[i].slice(0, equals)
      var value = Number(lines[i].slice(equals + 1))

      if (key === "mem_total_kb") sawMemTotal = value > 0
      else if (key === "mem_used_pct") memUsedPct = value
      else if (key === "mem_available_pct") memAvailablePct = value
    }

    if (sawMemTotal) {
      dataReady = true
      dataError = ""
    }
  }

  function refresh() {
    if (!ready || statusProc.running) return
    statusProc.running = true
  }

  function setAuto(enabled) {
    if (!ready || configProc.running) return
    configRollbackAuto = autoEnabled
    configPendingKind = "auto"
    configProc.command = ["/usr/bin/bash", runner, "config", "set", "auto", enabled ? "on" : "off"]
    configProc.running = true
    autoEnabled = enabled
  }

  function setProfile(value) {
    if (!ready || configProc.running) return
    if (["gentle", "smart", "proactive"].indexOf(value) < 0) return
    configRollbackProfile = profile
    configPendingKind = "profile"
    configProc.command = ["/usr/bin/bash", runner, "config", "set", "profile", value]
    configProc.running = true
    profile = value
  }

  function reclaimNow() {
    if (!ready || actionProc.running) return
    actionFeedback = "Finding safely reclaimable memory…"
    actionProc.command = ["/usr/bin/bash", runner, "reclaim"]
    actionProc.running = true
  }

  onReadyChanged: {
    if (ready) refresh()
  }

  Timer {
    interval: 10000
    running: root.ready
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!briefProc.running) briefProc.running = true
  }

  Timer {
    interval: 30000
    running: root.ready && root.autoEnabled
    repeat: true
    onTriggered: if (!autoProc.running) autoProc.running = true
  }

  Process {
    id: briefProc
    command: ["/usr/bin/bash", root.runner, "brief"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.parseBrief(text)
    }
    onExited: function(exitCode) {
      if (exitCode !== 0 && !root.dataReady)
        root.dataError = "RAM helper failed to read memory status"
    }
  }

  Process {
    id: statusProc
    command: ["/usr/bin/bash", root.runner, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.parseState(text)
    }
    onExited: function(exitCode) {
      if (exitCode !== 0 && !root.dataReady)
        root.dataError = "RAM helper failed to start"
    }
  }

  Process {
    id: autoProc
    command: ["/usr/bin/bash", root.runner, "auto-step"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var output = String(text || "").trim()
        if (output.indexOf("reclaimed:") === 0)
          root.actionFeedback = "Auto reclaim requested " + output.split(":")[1] + " MiB"
        else if (output === "unsupported")
          root.reclaimSupported = false
        root.refresh()
      }
    }
  }

  Process {
    id: configProc
    stdout: StdioCollector { waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        if (root.configPendingKind === "auto")
          root.autoEnabled = root.configRollbackAuto
        else if (root.configPendingKind === "profile")
          root.profile = root.configRollbackProfile
        root.actionFeedback = "Could not save RAM Manager settings"
      }
      root.configPendingKind = ""
      root.refresh()
    }
  }

  Process {
    id: actionProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var output = String(text || "").trim()
        if (output.indexOf("ok:") === 0)
          root.actionFeedback = "Freed about " + output.split(":")[1] + " MiB safely"
        else if (output === "nothing")
          root.actionFeedback = "RAM is already clean — nothing safely reclaimable"
        else if (output === "unsupported")
          root.actionFeedback = "Safe reclaim unavailable — monitoring remains active"
        else
          root.actionFeedback = "The kernel did not reclaim additional cache"
      }
    }
    onExited: function(exitCode) {
      if (exitCode !== 0 && root.actionFeedback.indexOf("unavailable") < 0)
        root.actionFeedback = "Safe reclaim could not complete"
      root.refresh()
    }
  }

  IpcHandler {
    target: "imagineit.ram-manager.service"

    function state(): string {
      return JSON.stringify({
        dataReady: root.dataReady,
        usedPct: root.memUsedPct,
        availablePct: root.memAvailablePct,
        psiSome: root.psiSome,
        psiFull: root.psiFull,
        auto: root.autoEnabled,
        profile: root.profile,
        pressure: root.pressureLevel,
        reclaimSupported: root.reclaimSupported
      })
    }

    function refresh(): void { root.refresh() }
    function reclaim(): void { root.reclaimNow() }
  }
}
