import QtQuick 2.0
import Sailfish.Silica 1.0

// Pick a launcher glyph (Material icon) and its background colour separately.
// Accepting sets `result` (glyph path) and `color` (hex).
Dialog {
    id: dialog

    property string result: ""
    property string color: "#006973"
    property string initial: ""
    property string initialColor: "#006973"

    onOpened: {
        result = initial
        color = (initialColor !== "") ? initialColor : "#006973"
    }

    DialogHeader {
        id: header
        //: Accept
        //% "Accept"
        acceptText: qsTrId("shortqts-accept")
        //: Cancel
        //% "Cancel"
        cancelText: qsTrId("shortqts-cancel")
    }

    Column {
        anchors {
            top: header.bottom
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }

        Label {
            x: Theme.horizontalPageMargin
            width: parent.width - 2 * Theme.horizontalPageMargin
            //: Background colour label
            //% "Background color"
            text: qsTrId("shortqts-icon-color")
            color: Theme.secondaryHighlightColor
            font.pixelSize: Theme.fontSizeSmall
        }

        Flow {
            width: parent.width - 2 * Theme.horizontalPageMargin
            x: Theme.horizontalPageMargin
            spacing: Theme.paddingMedium

            Repeater {
                model: backend.colorChoices()
                delegate: Rectangle {
                    width: Theme.iconSizeMedium
                    height: Theme.iconSizeMedium
                    radius: width / 2
                    color: modelData
                    border.color: (color === modelData) ? Theme.highlightColor : "transparent"
                    border.width: (color === modelData) ? 3 : 1

                    MouseArea {
                        anchors.fill: parent
                        onClicked: color = modelData
                    }
                }
            }
        }

        SilicaGridView {
            id: grid
            width: parent.width
            height: parent.height - (Theme.iconSizeMedium + 2 * Theme.paddingMedium)
            cellWidth: width / 4
            cellHeight: cellWidth
            model: backend.iconChoices()

            delegate: BackgroundItem {
                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.centerIn: parent
                    width: Theme.iconSizeLarge
                    height: Theme.iconSizeLarge
                    color: dialog.color
                    radius: Theme.iconSizeLarge / 3

                    Image {
                        anchors.centerIn: parent
                        source: "file://" + modelData
                        width: Theme.iconSizeLarge
                        height: Theme.iconSizeLarge
                    }
                }

                onClicked: {
                    result = modelData
                    dialog.accept()
                }
            }

            VerticalScrollDecorator { }
        }
    }
}
