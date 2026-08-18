import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons

Panel {
  id: root

  moduleName: "imagineit.ram-manager"
  ipcTarget: "imagineit.ram-manager"
  manageIpc: false

  readonly property color popupText: Color.popups.text

  readonly property var memoryService: bar?.shell?.serviceFor(root.moduleName)

  readonly property bool dataReady: memoryService ? memoryService.dataReady : false
  readonly property string dataError: memoryService ? memoryService.dataError : ""

  readonly property real memUsedPct: memoryService ? memoryService.memUsedPct : 0
  readonly property real memAvailablePct: memoryService ? memoryService.memAvailablePct : 100
  readonly property int memAvailableKb: memoryService ? memoryService.memAvailableKb : 0
  readonly property int cacheKb: memoryService ? memoryService.cacheKb : 0

  readonly property int swapTotalKb: memoryService ? memoryService.swapTotalKb : 0
  readonly property int swapUsedKb: memoryService ? memoryService.swapUsedKb : 0
  readonly property real swapUsedPct: memoryService ? memoryService.swapUsedPct : 0

  readonly property real psiSome: memoryService ? memoryService.psiSome : 0
  readonly property real psiFull: memoryService ? memoryService.psiFull : 0

  readonly property bool zramEnabled: memoryService ? memoryService.zramEnabled : false
  readonly property real zramRatio: memoryService ? memoryService.zramRatio : 0
  readonly property real zramMemBytes: memoryService ? memoryService.zramMemBytes : 0

  readonly property bool reclaimSupported: memoryService ? memoryService.reclaimSupported : false
  readonly property bool autoEnabled: memoryService ? memoryService.autoEnabled : true
  readonly property string profile: memoryService ? memoryService.profile : "smart"
  readonly property string pressureLevel: memoryService ? memoryService.pressureLevel : "loading"
  readonly property string pressureLabel: memoryService ? memoryService.pressureLabel : "LOADING"
  readonly property string lastAction: memoryService ? memoryService.lastAction : ""
  readonly property string actionFeedback: memoryService ? memoryService.actionFeedback : ""
  readonly property var topProcesses: memoryService ? memoryService.topProcesses : []

  readonly property string autoLabel: autoEnabled ? "AUTO ON" : "MONITOR ONLY"

  function fmtKb(kb) {
    var value = Number(kb || 0)
    if (value >= 1048576) return (value / 1048576).toFixed(1) + " GiB"
    if (value >= 1024) return Math.round(value / 1024) + " MiB"
    return Math.round(value) + " KiB"
  }

  function fmtBytes(bytes) {
    var value = Number(bytes || 0)
    if (value >= 1073741824) return (value / 1073741824).toFixed(1) + " GiB"
    if (value >= 1048576) return Math.round(value / 1048576) + " MiB"
    if (value >= 1024) return Math.round(value / 1024) + " KiB"
    return Math.round(value) + " B"
  }

  function refresh() {
    if (memoryService) memoryService.refresh()
  }

  function reclaimNow() {
    if (memoryService) memoryService.reclaimNow()
  }

  function openWebsite() {
    if (websiteProc.running) return
    websiteProc.command = ["xdg-open", "https://imagineit.online/"]
    websiteProc.running = true
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onMemoryServiceChanged: if (memoryService) memoryService.refresh()

  Component.onCompleted: if (memoryService) memoryService.refresh()

  Process {
    id: websiteProc
    stderr: StdioCollector { waitForEnd: true }
  }

  IpcHandler {
    target: root.ipcTarget

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }

    function state(): string {
      if (!root.memoryService) return "{}"
      return JSON.stringify({
        dataReady: root.memoryService.dataReady,
        usedPct: root.memoryService.memUsedPct,
        availablePct: root.memoryService.memAvailablePct,
        psiSome: root.memoryService.psiSome,
        psiFull: root.memoryService.psiFull,
        auto: root.memoryService.autoEnabled,
        profile: root.memoryService.profile,
        pressure: root.memoryService.pressureLevel,
        reclaimSupported: root.memoryService.reclaimSupported
      })
    }

    function refresh(): void {
      if (root.memoryService) root.memoryService.refresh()
    }

    function reclaim(): void {
      if (root.memoryService) root.memoryService.reclaimNow()
    }
  }

  onOpenedChanged: {
    if (opened) refresh()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    labelVisible: false
    hasVisualContent: true
    horizontalMargin: 5
    tooltipText: root.dataReady
      ? ("RAM " + Math.round(root.memUsedPct) + "% · " + root.pressureLabel)
      : "RAM Manager · loading"
    fixedWidth: vertical ? -1 : barContent.implicitWidth + Style.spaceReal(10)
    fixedHeight: vertical ? Style.bar.iconSlot : -1
    onPressed: function(button) { root.toggle() }

    Row {
      id: barContent
      visible: !button.vertical
      anchors.centerIn: parent
      spacing: Style.spaceReal(3)

      Text {
        text: "󰍛"
        color: button.foreground
        font.family: button.fontFamily
        font.pixelSize: Style.bar.iconFont
        renderType: Text.NativeRendering
        anchors.verticalCenter: parent.verticalCenter
      }

      Text {
        text: root.dataReady ? (Math.round(root.memUsedPct) + "%") : "--%"
        color: button.foreground
        font.family: button.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.bold: true
        renderType: Text.NativeRendering
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Text {
      visible: button.vertical
      anchors.centerIn: parent
      text: "󰍛"
      color: button.foreground
      font.family: button.fontFamily
      font.pixelSize: Style.bar.iconFont
      renderType: Text.NativeRendering
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(410))
    contentHeight: panel.fittedContentHeight(
      panelColumn.implicitHeight + Style.space(12) + footerBlock.implicitHeight,
      Style.space(620)
    )

    Item {
      anchors.fill: parent

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      ScrollView {
        id: scrollArea
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: footerBlock.top
        anchors.bottomMargin: Style.space(12)
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: panelColumn.implicitHeight > height
          ? ScrollBar.AsNeeded
          : ScrollBar.AlwaysOff

        Binding {
          target: scrollArea.contentItem
          property: "interactive"
          value: panelColumn.implicitHeight > scrollArea.height
        }

        Column {
          id: panelColumn
          width: scrollArea.availableWidth
          spacing: Style.space(14)

          Item {
            width: parent.width
            implicitHeight: Math.max(heroIcon.implicitHeight, heroLabels.implicitHeight)

            Text {
              id: heroIcon
              text: "󰍛"
              color: root.bar.foreground
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.display
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
            }

            Column {
              id: heroLabels
              anchors.left: heroIcon.right
              anchors.leftMargin: Style.space(14)
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)

              Text {
                text: "RAM Manager"
                color: root.bar.foreground
                font.family: root.bar.fontFamily
                font.pixelSize: Style.font.title
                font.bold: true
                width: parent.width
                elide: Text.ElideRight
              }

              Text {
                text: root.pressureLabel + " · " + root.autoLabel
                color: root.pressureLevel === "healthy"
                  ? Qt.darker(root.bar.foreground, 1.4)
                  : Color.accent
                font.family: root.bar.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                font.letterSpacing: 1.0
                width: parent.width
                elide: Text.ElideRight
              }
            }
          }

          Text {
            visible: !root.dataReady && root.dataError !== ""
            width: parent.width
            text: root.dataError
            color: Color.urgent
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }

          Rectangle {
            id: cleanCard
            width: parent.width
            height: Style.space(68)
            radius: Style.cornerRadius
            color: cleanMouse.containsMouse
              ? Style.hoverFillFor(root.bar.foreground, Color.accent)
              : "transparent"
            border.width: 1
            border.color: root.reclaimSupported
              ? Color.accent
              : Qt.darker(root.bar.foreground, 1.6)
            opacity: root.reclaimSupported ? 1.0 : 0.55

            Row {
              anchors.left: parent.left
              anchors.leftMargin: Style.space(16)
              anchors.right: cleanArrow.left
              anchors.rightMargin: Style.space(12)
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(12)

              Text {
                text: root.memoryService && root.memoryService.actionRunning ? "󰑐" : "󰒓"
                color: Color.accent
                font.family: root.bar.fontFamily
                font.pixelSize: Style.font.display
                anchors.verticalCenter: parent.verticalCenter
              }

              Column {
                width: parent.width - Style.space(50)
                spacing: Style.space(2)

                Text {
                  width: parent.width
                  text: root.memoryService && root.memoryService.actionRunning
                    ? "CLEANING RAM…"
                    : "FREE UNUSED RAM"
                  color: root.bar.foreground
                  font.family: root.bar.fontFamily
                  font.pixelSize: Style.font.subtitle
                  font.bold: true
                  elide: Text.ElideRight
                }

                Text {
                  width: parent.width
                  text: root.memoryService && root.memoryService.actionRunning
                    ? "Reclaiming cold app cache without killing apps"
                    : "Free as much inactive app cache as safely possible"
                  color: Qt.darker(root.bar.foreground, 1.32)
                  font.family: root.bar.fontFamily
                  font.pixelSize: Style.font.caption
                  elide: Text.ElideRight
                }
              }
            }

            Text {
              id: cleanArrow
              text: "→"
              color: Color.accent
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.title
              font.bold: true
              anchors.right: parent.right
              anchors.rightMargin: Style.space(16)
              anchors.verticalCenter: parent.verticalCenter
            }

            MouseArea {
              id: cleanMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: root.reclaimSupported
                && !(root.memoryService && root.memoryService.actionRunning)
                ? Qt.PointingHandCursor
                : Qt.ArrowCursor
              enabled: root.reclaimSupported
                && !(root.memoryService && root.memoryService.actionRunning)
              onClicked: root.reclaimNow()
            }
          }

          Text {
            width: parent.width
            visible: root.actionFeedback !== ""
            wrapMode: Text.WordWrap
            text: root.actionFeedback
            color: Util.alpha(root.popupText, 0.62)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Text {
            width: parent.width
            visible: root.dataReady && root.lastAction !== ""
            wrapMode: Text.WordWrap
            text: root.lastAction
            color: Util.alpha(root.popupText, 0.45)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          PanelSeparator { foreground: root.popupText }

          Column {
            width: parent.width
            spacing: Style.space(8)

            Item {
              width: parent.width
              implicitHeight: Math.max(memoryHeader.implicitHeight, memoryValue.implicitHeight)

              PanelSectionHeader {
                id: memoryHeader
                text: "MEMORY HEADROOM"
                foreground: root.bar.foreground
                fontFamily: root.bar.fontFamily
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
              }

              Text {
                id: memoryValue
                text: root.dataReady
                  ? (root.memAvailablePct.toFixed(1) + "% available")
                  : "loading…"
                color: root.bar.foreground
                font.family: root.bar.fontFamily
                font.pixelSize: Style.font.body
                font.bold: true
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
              }
            }

            Rectangle {
              width: parent.width
              height: Style.space(8)
              radius: height / 2
              color: Style.hoverFillFor(root.bar.foreground, Color.accent)

              Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.memAvailablePct / 100))
                height: parent.height
                radius: height / 2
                color: root.pressureLevel === "healthy"
                  ? root.bar.foreground
                  : Color.accent
              }
            }

            Row {
              width: parent.width
              spacing: Style.space(12)

              MetricCell {
                width: (parent.width - parent.spacing * 2) / 3
                label: "AVAILABLE"
                value: root.dataReady ? root.fmtKb(root.memAvailableKb) : "—"
              }

              MetricCell {
                width: (parent.width - parent.spacing * 2) / 3
                label: "CACHE"
                value: root.dataReady ? root.fmtKb(root.cacheKb) : "—"
              }

              MetricCell {
                width: (parent.width - parent.spacing * 2) / 3
                label: "USED"
                value: root.dataReady ? (root.memUsedPct.toFixed(1) + "%") : "—"
              }
            }
          }

          PanelSeparator { foreground: root.bar.foreground }

          Column {
            width: parent.width
            spacing: Style.space(8)

            PanelSectionHeader {
              text: "REAL MEMORY PRESSURE"
              foreground: root.bar.foreground
              fontFamily: root.bar.fontFamily
            }

            Row {
              width: parent.width
              spacing: Style.space(12)

              MetricCell {
                width: (parent.width - parent.spacing) / 2
                label: "PSI SOME · 10s"
                value: root.psiSome.toFixed(2) + "%"
              }

              MetricCell {
                width: (parent.width - parent.spacing) / 2
                label: "PSI FULL · 10s"
                value: root.psiFull.toFixed(2) + "%"
              }
            }

            Text {
              width: parent.width
              wrapMode: Text.WordWrap
              text: "High RAM use alone is normal. Auto reclaim only runs when available memory is low and PSI reports real stalls."
              color: Qt.darker(root.bar.foreground, 1.35)
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.caption
              lineHeight: 1.25
            }
          }

          PanelSeparator { foreground: root.bar.foreground }

          Column {
            width: parent.width
            spacing: Style.space(9)

            Item {
              width: parent.width
              implicitHeight: Math.max(modeHeader.implicitHeight, autoButton.implicitHeight)

              PanelSectionHeader {
                id: modeHeader
                text: "AUTO MODE"
                foreground: root.bar.foreground
                fontFamily: root.bar.fontFamily
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
              }

              Button {
                id: autoButton
                text: root.autoEnabled ? "On" : "Off"
                foreground: root.bar.foreground
                fontFamily: root.bar.fontFamily
                fontSize: Style.font.caption
                bordered: true
                active: root.autoEnabled
                enabled: root.memoryService !== null
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                onClicked: if (root.memoryService)
                  root.memoryService.setAuto(!root.autoEnabled)
              }
            }

            Row {
              width: parent.width
              spacing: Style.space(8)

              ProfileButton {
                width: (parent.width - parent.spacing * 2) / 3
                profileName: "gentle"
                title: "Gentle"
              }

              ProfileButton {
                width: (parent.width - parent.spacing * 2) / 3
                profileName: "smart"
                title: "Smart"
              }

              ProfileButton {
                width: (parent.width - parent.spacing * 2) / 3
                profileName: "proactive"
                title: "Proactive"
              }
            }

            Text {
              width: parent.width
              wrapMode: Text.WordWrap
              text: root.profile === "gentle"
                ? "Gentle waits for stronger pressure before reclaiming."
                : root.profile === "proactive"
                  ? "Proactive protects more headroom and reacts earlier."
                  : "Smart is the default: pressure-gated, small automatic reclaim targets, 2-minute cooldown."
              color: Qt.darker(root.bar.foreground, 1.35)
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.caption
              lineHeight: 1.25
            }
          }

          PanelSeparator { foreground: root.bar.foreground }

          Column {
            width: parent.width
            spacing: Style.space(8)

            PanelSectionHeader {
              text: "SYSTEM SAFETY"
              foreground: root.bar.foreground
              fontFamily: root.bar.fontFamily
            }

            StatusRow {
              width: parent.width
              title: "ZRAM"
              detail: root.zramEnabled
                ? (root.zramRatio > 0
                    ? root.zramRatio.toFixed(1) + "× compression · "
                      + root.fmtBytes(root.zramMemBytes) + " physical"
                    : "active")
                : "not detected"
              ok: root.zramEnabled
            }

            StatusRow {
              width: parent.width
              title: "Safe reclaim"
              detail: root.reclaimSupported
                ? "app.slice · file cache only"
                : "monitoring-only fallback"
              ok: root.reclaimSupported
            }

            StatusRow {
              width: parent.width
              title: "Swap"
              detail: root.swapTotalKb > 0
                ? root.fmtKb(root.swapUsedKb) + " / " + root.fmtKb(root.swapTotalKb)
                  + " · " + root.swapUsedPct.toFixed(1) + "%"
                : "none"
              ok: true
            }
          }

          PanelSeparator { foreground: root.bar.foreground }

          Column {
            width: parent.width
            spacing: Style.space(8)

            PanelSectionHeader {
              text: "TOP RAM USERS"
              foreground: root.bar.foreground
              fontFamily: root.bar.fontFamily
            }

            Repeater {
              model: root.topProcesses

              ProcessRow {
                required property var modelData
                width: panelColumn.width
                processData: modelData
              }
            }
          }
        }
      }
    }

      Column {
        id: footerBlock
        width: parent.width
        anchors.bottom: parent.bottom
        spacing: Style.space(8)

        Rectangle {
          width: parent.width
          height: 1
          color: Util.alpha(Color.popups.text, 0.10)
        }

        Text {
          width: parent.width
          text: "IMAGINE IT"
          color: Util.alpha(Color.popups.text, 0.38)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          horizontalAlignment: Text.AlignHCenter
        }

        Text {
          id: websiteLink
          width: parent.width
          text: "imagineit.online"
          color: websiteHover.hovered ? Color.accent : Util.alpha(Color.popups.text, 0.62)
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.underline: websiteHover.hovered
          horizontalAlignment: Text.AlignHCenter

          Behavior on color { ColorAnimation { duration: 120 } }
          HoverHandler {
            id: websiteHover
            cursorShape: Qt.PointingHandCursor
          }
          TapHandler { onTapped: root.openWebsite() }
        }
      }
    }
  }

  component MetricCell: Column {
    property string label: ""
    property string value: ""
    spacing: Style.space(2)

    Text {
      width: parent.width
      text: parent.value
      color: root.bar.foreground
      font.family: root.bar.fontFamily
      font.pixelSize: Style.font.subtitle
      font.bold: true
      horizontalAlignment: Text.AlignLeft
      elide: Text.ElideRight
    }

    Text {
      width: parent.width
      text: parent.label
      color: Qt.darker(root.bar.foreground, 1.45)
      font.family: root.bar.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: true
      font.letterSpacing: 0.7
      elide: Text.ElideRight
    }
  }

  component ProfileButton: Button {
    required property string profileName
    required property string title

    text: title
    foreground: root.bar.foreground
    fontFamily: root.bar.fontFamily
    fontSize: Style.font.caption
    bordered: true
    active: root.profile === profileName
    enabled: root.memoryService !== null
    onClicked: if (root.memoryService)
      root.memoryService.setProfile(profileName)
  }

  component StatusRow: Item {
    required property string title
    required property string detail
    required property bool ok

    implicitHeight: Math.max(statusTitle.implicitHeight, statusDetail.implicitHeight)
      + Style.space(6)

    Text {
      id: statusTitle
      text: parent.title
      color: root.bar.foreground
      font.family: root.bar.fontFamily
      font.pixelSize: Style.font.body
      font.bold: true
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
    }

    Text {
      id: statusDetail
      text: (parent.ok ? "● " : "○ ") + parent.detail
      color: parent.ok
        ? root.bar.foreground
        : Qt.darker(root.bar.foreground, 1.45)
      font.family: root.bar.fontFamily
      font.pixelSize: Style.font.caption
      anchors.right: parent.right
      anchors.left: statusTitle.right
      anchors.leftMargin: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      horizontalAlignment: Text.AlignRight
      elide: Text.ElideRight
    }
  }

  component ProcessRow: Item {
    required property var processData

    implicitHeight: Math.max(procName.implicitHeight, procRam.implicitHeight)
      + Style.space(6)

    Text {
      id: procName
      text: processData.name + " · PID " + processData.pid
      color: root.bar.foreground
      font.family: root.bar.fontFamily
      font.pixelSize: Style.font.body
      anchors.left: parent.left
      anchors.right: procRam.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
    }

    Text {
      id: procRam
      text: root.fmtKb(processData.rssKb)
      color: Qt.darker(root.bar.foreground, 1.3)
      font.family: root.bar.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: true
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
    }
  }
}
