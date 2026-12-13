import QtQuick
import QtQuick.Layouts
import "../../"
import "../"

Rectangle {
    id: root
    Layout.fillWidth: true

    readonly property bool isSettingsBlob: true

    property real cornerRadius: ThemeBackend.borderRadius
    property color baseColor: Qt.alpha(ThemeBackend.surface0, 0.4)

    default property alias content: blobCol.data

    // settings-overhaul: look.settings_rows=grouped (default) paints one panel per section with thin dividers
    // between rows; cards leaves the blob bare and each row inside is its own card.
    readonly property bool grouped: SerpLook.groupedRows
    radius: grouped ? Math.min(ThemeBackend.borderRadius + Scaler.s(4), Scaler.s(18)) : root.cornerRadius
    color: grouped ? Qt.alpha(ThemeBackend.surface0, 0.5) : "transparent"
    border.width: grouped ? 1 : 0
    border.color: Qt.alpha(ThemeBackend.text, 0.07)
    clip: true

    implicitHeight: blobCol.implicitHeight
    Layout.preferredHeight: implicitHeight

    GlassFill {
        id: blobGlass
        anchors.fill: parent
        radius: root.cornerRadius
        allowed: root.grouped
        tintColor: ThemeBackend.surface0
        tintAmount: 0.26
    }

    ColumnLayout {
        id: blobCol
        readonly property bool isBlobColumn: true
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: root.grouped ? 0 : Scaler.s(6)
    }
}
