import QtQuick
import QtQuick.Effects
import Quickshell

// Serpantinum's own logo, tinted (it ships black on transparent). Only drawn in the Serpantinum session.
Item {
    id: lg
    property color tint: "white"
    // only in the Serpantinum session; the other sessions keep their menu as it was
    visible: Quickshell.env("DESKTOP_SESSION") === "serpantinum"
    implicitWidth: 64
    implicitHeight: 64
    Image {
        id: img
        visible: false
        anchors.fill: parent
        sourceSize: Qt.size(Math.max(64, lg.width * 2), Math.max(64, lg.height * 2))
        source: "file://" + Quickshell.env("HOME") + "/.local/share/serpantinum/current/src/assets/logo.svg"
        smooth: true
        asynchronous: true
    }
    MultiEffect {
        anchors.fill: parent
        source: img
        visible: img.status === Image.Ready
        brightness: 1.0
        colorization: 1.0
        colorizationColor: lg.tint
    }
}
