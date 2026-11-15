import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Resource dropdown: memory, CPU, Intel + NVIDIA GPUs, root disk and the top 3
// memory users (grouped by process name). Data comes from the resources-stats
// helper (~/.local/bin), polled every 2 s only while the panel is open.
// Toggle: Super+Alt+R (omarchy-shell shell toggle marek.resources).
Panel {
  id: root
  moduleName: "marek.resources"
  ipcTarget: "marek.resources"

  property var stats: null
  property bool loadError: false

  readonly property color fg: root.bar ? root.bar.foreground : Commons.Color.foreground
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family

  function gib(bytes) {
    return Commons.I18n.formatNumber((Number(bytes) || 0) / 1073741824, 1) + " GiB"
  }
  function size(bytes) {
    var b = Number(bytes) || 0
    return b >= 1073741824 ? gib(b) : Commons.I18n.formatNumber(Math.round(b / 1048576)) + " MiB"
  }
  function pct(part, total) {
    return total > 0 ? Math.max(0, Math.min(1, part / total)) : 0
  }
  function refresh() {
    if (!statsProc.running) statsProc.running = true
  }

  onOpenedChanged: if (opened) refresh()

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: statsProc
    command: ["resources-stats"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          root.stats = JSON.parse(text)
          root.loadError = false
        } catch (e) {
          root.loadError = true
        }
      }
    }
    onExited: function(code) { if (code !== 0) root.loadError = true }
  }

  Timer { interval: 2000; running: root.opened; repeat: true; onTriggered: root.refresh() }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰍛"
    tooltipText: ""
    onPressed: function(b) { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(360))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      anchors.fill: parent
      implicitHeight: column.implicitHeight
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(12)

        Label {
          visible: !root.stats
          text: root.loadError ? "resources-stats failed" : "Loading…"
          opacity: 0.6
        }

        Meter {
          visible: !!root.stats
          title: "Memory"
          fraction: root.stats ? root.pct(root.stats.memory.used, root.stats.memory.total) : 0
          detail: root.stats ? root.gib(root.stats.memory.used) + " / " + root.gib(root.stats.memory.total) : ""
          extra: root.stats && root.stats.memory.swapUsed > 0
            ? "swap " + root.gib(root.stats.memory.swapUsed) + " / " + root.gib(root.stats.memory.swapTotal) : ""
        }

        Meter {
          visible: !!root.stats
          title: "CPU"
          fraction: root.stats ? root.stats.cpu.busy / 100 : 0
          detail: root.stats ? root.stats.cpu.busy + "%" : ""
          extra: root.stats ? root.stats.cpu.cores + " threads"
            + (root.stats.cpu.temp !== null ? " · " + root.stats.cpu.temp + " °C" : "") : ""
        }

        Repeater {
          model: root.stats ? root.stats.gpus : []

          Meter {
            required property var modelData
            title: modelData.name
            dimmed: modelData.asleep
            fraction: modelData.asleep ? 0 : (Number(modelData.busy) || 0) / 100
            detail: modelData.asleep ? "asleep" : (modelData.busy !== undefined ? modelData.busy + "%" : "—")
            extra: modelData.asleep ? "powered down, not polled"
              : modelData.kind === "nvidia"
                ? "VRAM " + root.size(modelData.vramUsed) + " / " + root.size(modelData.vramTotal)
                  + (modelData.temp !== undefined ? " · " + modelData.temp + " °C" : "")
                : modelData.freq + " / " + modelData.freqMax + " MHz"
          }
        }

        Meter {
          visible: !!root.stats
          title: "Disk " + (root.stats ? root.stats.disk.mount : "")
          fraction: root.stats ? root.pct(root.stats.disk.used, root.stats.disk.total) : 0
          detail: root.stats ? root.gib(root.stats.disk.used) + " / " + root.gib(root.stats.disk.total) : ""
          extra: root.stats ? root.gib(root.stats.disk.total - root.stats.disk.used) + " free" : ""
        }

        PanelSeparator { visible: !!root.stats; foreground: root.fg }

        PanelSectionHeader {
          visible: !!root.stats
          text: "Top memory"
          foreground: root.fg
          fontFamily: root.fontFamily
        }

        Repeater {
          model: root.stats ? root.stats.top : []

          Row {
            required property var modelData
            width: column.width
            spacing: Style.space(8)

            Label {
              id: procName
              text: modelData.name + (modelData.count > 1 ? "  ×" + modelData.count : "")
              width: parent.width - procSize.implicitWidth - parent.spacing
              elide: Text.ElideRight
            }
            Label {
              id: procSize
              text: root.size(modelData.rss)
              opacity: 0.8
            }
          }
        }
      }
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: root.fg
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
  }

  // One resource: title + value on top, a usage bar, and a secondary detail line.
  component Meter: Column {
    property string title: ""
    property string detail: ""
    property string extra: ""
    property real fraction: 0
    property bool dimmed: false

    width: parent ? parent.width : 0
    spacing: Style.space(4)
    opacity: dimmed ? 0.55 : 1

    Item {
      width: parent.width
      implicitHeight: titleText.implicitHeight

      Text {
        id: titleText
        textFormat: Text.PlainText
        text: title
        color: root.fg
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        font.bold: true
        anchors.left: parent.left
      }
      Text {
        textFormat: Text.PlainText
        text: detail
        color: root.fg
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        anchors.right: parent.right
      }
    }

    Item {
      width: parent.width
      implicitHeight: Style.space(6)

      Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12)
      }
      Rectangle {
        anchors.left: track.left
        height: track.height
        radius: track.radius
        width: fraction > 0 ? Math.max(track.height, track.width * fraction) : 0
        color: fraction >= 0.9 ? Commons.Color.urgent : root.fg
        Behavior on width { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }
      }
    }

    Text {
      visible: extra !== ""
      textFormat: Text.PlainText
      text: extra
      color: root.fg
      opacity: 0.6
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }
}
