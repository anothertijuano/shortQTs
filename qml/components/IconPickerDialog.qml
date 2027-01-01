import QtQuick 2.0
import Sailfish.Silica 1.0

// Pick a launcher icon from the platform theme icons. Accepting sets
// `result` to the chosen icon name.
Dialog {
    id: dialog

    property string result: ""

    DialogHeader {
        id: header
        //: Accept
        //% "Accept"
        acceptText: qsTrId("shortqts-accept")
        //: Cancel
        //% "Cancel"
        cancelText: qsTrId("shortqts-cancel")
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

            Image {
                anchors.centerIn: parent
                source: "image://theme/" + modelData
                width: Theme.iconSizeMedium
                height: Theme.iconSizeMedium
            }

            onClicked: {
                result = modelData
                dialog.accept()
            }
        }

        VerticalScrollDecorator { }
    }
}
