import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// One Ollama model. A boxed grid of bordered cards made five models look like
// five competing objects, so the row is now a list item: hairline separators,
// and the preferred model marked by an accent stripe you can actually see
// instead of an 18%-opacity tint.
Rectangle {
    id: row

    property string name: ""
    property string paramSize: ""
    property string quant: ""
    property double sizeBytes: 0
    property bool   loaded: false
    property bool   preferred: false
    property bool   busy: false
    // Two-step delete: the trash click only arms this; the row then swaps to
    // an inline "¿Eliminar?" prompt. Inline instead of a dialog because a modal
    // inside a plasmoid popup closes the popup on focus change.
    property bool   confirming: false

    property color colText: "#E8DFCB"
    property color colDim:  "#9A917D"
    property color colSand: "#C1AB85"
    property color colLine: "#3A362E"
    property color colHover: "#282622"
    property color colAccent: "#6FA6A0"
    property color colDanger: "#C94E44"

    signal loadRequested(string name)
    signal unloadRequested(string name)
    signal preferRequested(string name)
    signal deleteRequested(string name)

    readonly property int fsMicro: Math.round(Kirigami.Units.gridUnit * 0.5)
    readonly property int fsSmall: Math.round(Kirigami.Units.gridUnit * 0.58)
    readonly property int fsBase:  Math.round(Kirigami.Units.gridUnit * 0.66)

    Layout.fillWidth: true
    implicitHeight: Math.round(Kirigami.Units.gridUnit * 2.4)
    color: confirming ? Qt.rgba(colDanger.r, colDanger.g, colDanger.b, 0.10)
         : preferred ? Qt.rgba(colSand.r, colSand.g, colSand.b, 0.08) : "transparent"

    onBusyChanged: if (busy) confirming = false

    // An armed prompt left alone disarms itself, so a stray click minutes
    // later can't delete anything.
    Timer {
        running: row.confirming
        interval: 6000
        onTriggered: row.confirming = false
    }

    function sizeGb() {
        if (!sizeBytes) return ""
        return (sizeBytes / 1e9).toFixed(1) + " GB"
    }

    // Preferred stripe
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 2
        color: row.confirming ? row.colDanger
             : row.preferred ? row.colSand : "transparent"
    }

    // Separator
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: row.colLine
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing * 2
        anchors.rightMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing * 2
        visible: !row.confirming

        Text {
            text: row.preferred ? "★" : "☆"
            font.pixelSize: row.fsBase
            color: row.preferred ? row.colSand : row.colDim
            MouseArea {
                anchors.fill: parent
                anchors.margins: -Kirigami.Units.smallSpacing
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                onClicked: row.preferRequested(row.name)
                QQC2.ToolTip.text: "Marcar como preferido"
                QQC2.ToolTip.visible: containsMouse
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: row.name
                font.family: "monospace"
                font.pixelSize: row.fsSmall
                font.bold: true
                color: row.colText
                elide: Text.ElideRight
            }
            Text {
                text: [row.paramSize, row.quant, row.sizeGb()]
                      .filter(function (x) { return x }).join(" · ")
                font.family: "monospace"
                font.pixelSize: row.fsMicro
                color: row.colDim
            }
        }

        // Resident badge — outlined, so it reads as a state and not as a button.
        Rectangle {
            visible: row.loaded
            implicitWidth: residentTxt.implicitWidth + Kirigami.Units.smallSpacing * 2.5
            implicitHeight: Math.round(Kirigami.Units.gridUnit * 0.85)
            color: "transparent"
            border.color: row.colAccent
            border.width: 1
            Text {
                id: residentTxt
                anchors.centerIn: parent
                text: "EN RAM"
                font.family: "monospace"
                font.pixelSize: row.fsMicro
                font.bold: true
                font.letterSpacing: 1
                color: row.colAccent
            }
        }

        Rectangle {
            implicitWidth: Math.round(Kirigami.Units.gridUnit * 3.9)
            implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.25)
            color: actArea.containsMouse && !row.busy ? row.colHover : "transparent"
            border.color: row.loaded || actArea.containsMouse ? row.colSand : row.colLine
            border.width: 1
            opacity: row.busy ? 0.5 : 1

            Text {
                anchors.centerIn: parent
                text: row.busy ? "···" : (row.loaded ? "LIBERAR" : "CARGAR")
                font.family: "monospace"
                font.pixelSize: row.fsMicro
                font.bold: true
                font.letterSpacing: 1
                color: row.loaded ? row.colSand : row.colDim
            }

            MouseArea {
                id: actArea
                anchors.fill: parent
                enabled: !row.busy
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: row.loaded ? row.unloadRequested(row.name)
                                      : row.loadRequested(row.name)
            }
        }

        // Delete — muted until hovered so it doesn't compete with CARGAR.
        Rectangle {
            implicitWidth: Math.round(Kirigami.Units.gridUnit * 1.25)
            implicitHeight: implicitWidth
            color: delArea.containsMouse && !row.busy ? row.colHover : "transparent"
            border.color: delArea.containsMouse ? row.colDanger : row.colLine
            border.width: 1
            opacity: row.busy ? 0.5 : 1

            Kirigami.Icon {
                anchors.centerIn: parent
                width: Math.round(Kirigami.Units.gridUnit * 0.7)
                height: width
                source: "edit-delete-symbolic"
                isMask: true
                color: delArea.containsMouse ? row.colDanger : row.colDim
            }

            MouseArea {
                id: delArea
                anchors.fill: parent
                enabled: !row.busy
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: row.confirming = true
                QQC2.ToolTip.text: "Eliminar modelo del disco"
                QQC2.ToolTip.visible: containsMouse
            }
        }
    }

    // Confirmation prompt, shown in place of the normal row.
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing * 2
        anchors.rightMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing * 2
        visible: row.confirming

        Text {
            Layout.fillWidth: true
            text: "¿Eliminar " + row.name + "?"
                  + (row.sizeGb() ? " · libera " + row.sizeGb() : "")
            font.family: "monospace"
            font.pixelSize: row.fsSmall
            font.bold: true
            color: row.colText
            elide: Text.ElideMiddle
        }

        Repeater {
            model: [
                { label: "CANCELAR", danger: false },
                { label: "ELIMINAR", danger: true }
            ]
            delegate: Rectangle {
                required property var modelData
                implicitWidth: Math.round(Kirigami.Units.gridUnit * 3.9)
                implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.25)
                color: modelData.danger
                       ? (btnArea.containsMouse ? row.colDanger
                          : Qt.rgba(row.colDanger.r, row.colDanger.g, row.colDanger.b, 0.15))
                       : (btnArea.containsMouse ? row.colHover : "transparent")
                border.color: modelData.danger ? row.colDanger : row.colLine
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: modelData.label
                    font.family: "monospace"
                    font.pixelSize: row.fsMicro
                    font.bold: true
                    font.letterSpacing: 1
                    color: modelData.danger
                           ? (btnArea.containsMouse ? "#FFFFFF" : row.colDanger)
                           : row.colDim
                }

                MouseArea {
                    id: btnArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        row.confirming = false
                        if (modelData.danger) row.deleteRequested(row.name)
                    }
                }
            }
        }
    }
}
