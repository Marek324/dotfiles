import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Spotify dropdown: album art, track, a seekable progress bar, shuffle /
// previous / play / next / repeat, and a button to open or focus Spotify.
// Talks to Spotify over MPRIS directly. Toggle: Super+Alt+S
// (omarchy-shell shell toggle marek.spotify). Keys while open: Space/Enter
// play-pause, h/l or Left/Right previous/next, Tab/Shift+Tab neighbouring
// bar panel, Esc close.
Panel {
  id: root
  moduleName: "marek.spotify"
  ipcTarget: "marek.spotify"

  readonly property var player: {
    var all = Mpris.players ? Mpris.players.values : []
    for (var i = 0; i < all.length; i++) {
      var p = all[i]
      if (String(p.dbusName).toLowerCase().indexOf("spotify") !== -1
          || String(p.identity).toLowerCase() === "spotify") return p
    }
    return null
  }
  readonly property bool running: player !== null
  readonly property bool playing: running && player.isPlaying
  readonly property color fg: root.bar ? root.bar.foreground : Commons.Color.foreground
  readonly property color barFg: root.bar ? root.bar.barForeground : Commons.Color.foreground
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family

  function clock(seconds) {
    var s = Math.max(0, Math.floor(Number(seconds) || 0))
    var m = Math.floor(s / 60)
    return m + ":" + String(s % 60).padStart(2, "0")
  }
  function openSpotify() {
    Quickshell.execDetached(["omarchy-launch-or-focus", "spotify"])
    root.close()
  }
  function cycleLoop() {
    if (!running || !player.loopSupported) return
    player.loopState = player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
      : player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track
      : MprisLoopState.None
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // MPRIS doesn't push position updates; poll them while the panel is visible.
  Timer {
    interval: 1000
    repeat: true
    running: root.opened
    onTriggered: if (root.player) root.player.positionChanged()
  }
  onOpenedChanged: if (opened && player) player.positionChanged()

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰓇"
    opacity: root.running ? 1 : 0.45
    tooltipText: root.running && root.player.trackTitle
      ? root.player.trackTitle + (root.player.trackArtist ? " — " + root.player.trackArtist : "") : ""
    onPressed: function(b) {
      if (b === Qt.MiddleButton && root.running) root.player.togglePlaying()
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      anchors.fill: parent
      implicitHeight: column.implicitHeight
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onActivateRequested: if (root.running) root.player.togglePlaying()
      onMoveRequested: function(dx, dy) {
        if (!root.running) return
        if (dx < 0 && root.player.canGoPrevious) root.player.previous()
        else if (dx > 0 && root.player.canGoNext) root.player.next()
      }
      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(12)

        // ---------- Not running ----------
        Column {
          visible: !root.running
          width: parent.width
          spacing: Style.space(10)

          Label { text: "Spotify isn't running"; font.pixelSize: Style.font.subtitle; font.bold: true }
          Button {
            text: "Open Spotify"
            iconText: "󰓇"
            foreground: root.fg
            fontFamily: root.fontFamily
            bordered: true
            onClicked: root.openSpotify()
          }
        }

        // ---------- Now playing ----------
        Row {
          visible: root.running
          width: parent.width
          spacing: Style.space(12)

          BorderSurface {
            id: art
            width: Style.space(84)
            height: Style.space(84)
            radius: Style.spacing.labelGap
            color: Style.normalFillFor(root.fg, Commons.Color.accent)
            borderSpec: Border.controlSpec("normal", root.fg, Commons.Color.accent)

            SizedImage {
              anchors.fill: parent
              anchors.margins: Style.space(2)
              crop: true
              url: root.running && root.player.trackArtUrl ? root.player.trackArtUrl : ""
              visible: url != ""
            }
            Text {
              anchors.centerIn: parent
              visible: !root.running || !root.player.trackArtUrl
              text: "󰓇"
              color: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.displayLarge
            }
          }

          Column {
            width: parent.width - art.width - parent.spacing
            anchors.verticalCenter: art.verticalCenter
            spacing: Style.space(4)

            Label {
              text: root.running ? (root.player.trackTitle || "Nothing playing") : ""
              font.pixelSize: Style.font.subtitle
              font.bold: true
              width: parent.width
              elide: Text.ElideRight
            }
            Label {
              text: root.running ? (root.player.trackArtist || "") : ""
              visible: text !== ""
              opacity: 0.8
              width: parent.width
              elide: Text.ElideRight
            }
            Label {
              text: root.running ? (root.player.trackAlbum || "") : ""
              visible: text !== ""
              opacity: 0.55
              font.pixelSize: Style.font.caption
              width: parent.width
              elide: Text.ElideRight
            }
          }
        }

        // ---------- Seek bar ----------
        Column {
          visible: root.running && root.player.lengthSupported && root.player.length > 0
          width: parent.width
          spacing: Style.space(4)

          Item {
            width: parent.width
            implicitHeight: Style.space(14)

            Rectangle {
              id: track
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width
              height: Style.space(5)
              radius: height / 2
              color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12)
            }
            Rectangle {
              anchors.left: track.left
              anchors.verticalCenter: track.verticalCenter
              height: track.height
              radius: track.radius
              color: root.fg
              width: root.running && root.player.length > 0
                ? track.width * Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0
            }
            MouseArea {
              anchors.fill: parent
              enabled: root.running && root.player.canSeek
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: function(mouse) {
                root.player.position = root.player.length * Math.max(0, Math.min(1, mouse.x / width))
              }
            }
          }

          Item {
            width: parent.width
            implicitHeight: posText.implicitHeight
            Label { id: posText; text: root.running ? root.clock(root.player.position) : ""; opacity: 0.6; font.pixelSize: Style.font.caption }
            Label {
              anchors.right: parent.right
              text: root.running ? root.clock(root.player.length) : ""
              opacity: 0.6
              font.pixelSize: Style.font.caption
            }
          }
        }

        // ---------- Controls ----------
        Row {
          visible: root.running
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: Style.space(6)
          LayoutMirroring.enabled: false
          LayoutMirroring.childrenInherit: true

          Button {
            iconText: "󰒝"
            tooltipText: "Shuffle"
            foreground: root.fg
            visible: root.running && root.player.shuffleSupported
            active: root.running && root.player.shuffle
            onClicked: root.player.shuffle = !root.player.shuffle
          }
          Button {
            iconText: "󰒮"
            foreground: root.fg
            enabled: root.running && root.player.canGoPrevious
            opacity: enabled ? 1 : 0.4
            onClicked: root.player.previous()
          }
          Button {
            iconText: root.playing ? "󰏤" : "󰐊"
            iconSize: Style.font.iconLarge
            foreground: root.fg
            bordered: true
            enabled: root.running && root.player.canTogglePlaying
            onClicked: root.player.togglePlaying()
          }
          Button {
            iconText: "󰒭"
            foreground: root.fg
            enabled: root.running && root.player.canGoNext
            opacity: enabled ? 1 : 0.4
            onClicked: root.player.next()
          }
          Button {
            iconText: root.running && root.player.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
            tooltipText: "Repeat"
            foreground: root.fg
            visible: root.running && root.player.loopSupported
            active: root.running && root.player.loopState !== MprisLoopState.None
            onClicked: root.cycleLoop()
          }
          Button {
            iconText: "󰏌"
            tooltipText: "Open Spotify"
            foreground: root.fg
            onClicked: root.openSpotify()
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
}
