import QtQuick 2.0
import Sailfish.Silica 1.0

// A dialog that lets the user pick a launcher icon from the curated set of
// theme icons exposed by the backend. Tapping an icon selects it and closes.
Dialog {
    id: dialog

    property string result: ""

    DialogHeader {
        id: header
        //: Accept label
        //% "Accept"
        acceptText: qsTrId("shortqts-accept")
    }

    SilicaGridView {
        id: grid
        anchors {
            top: header.bottom
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        cellWidth: width / 4
        cellHeight: cellWidth
        model: backend.iconChoices

        delegate: BackgroundItem {
            width: grid.cellWidth
            height: grid.cellHeight

            property bool selected: result === modelData

            Image {
                anchors.centerIn: parent
                source: modelData.indexOf("/") >= 0 ? "file://" + modelData : "image://theme/" + modelData
                width: Theme.iconSizeMedium
                height: Theme.iconSizeMedium
            }

            Rectangle {
                anchors.fill: parent
                visible: selected
                color: Theme.rgba(Theme.highlightBackgroundColor, Theme.highlightBackgroundOpacity)
            }

            onClicked: {
                result = modelData
                dialog.accept()
            }
        }

        VerticalScrollDecorator { }
    }
}
