import QtQuick 2.0
import Sailfish.Silica 1.0

CoverBackground {
    id: cover

    property ApplicationWindow app

    //: App title on the cover
    //% "ShortQTs"
    Label {
        x: Theme.horizontalPageMargin
        y: Theme.horizontalPageMargin
        font.pixelSize: Theme.fontSizeLarge
        color: Theme.highlightColor
        text: qsTrId("shortqts-title")
    }

    Label {
        x: Theme.horizontalPageMargin
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 2 * Theme.horizontalPageMargin
        wrapMode: Text.Wrap
        color: Theme.secondaryHighlightColor
        font.pixelSize: Theme.fontSizeMedium
        //: Cover subtitle showing how many launchers exist
        //% "%1 launcher(s)"
        text: qsTrId("shortqts-cover-count").arg(backend.launchers.length)
    }

    CoverActionList {
        //: Cover action to create a new launcher
        //% "New"
        CoverAction {
            iconSource: "image://theme/icon-cover-new"
            onTriggered: {
                pageStack.completeAnimation()
                pageStack.push(Qt.resolvedUrl("../pages/BuilderPage.qml"), { launcher: null })
                app.activate()
            }
        }

        //: Cover action to rescan ~/.local/bin
        //% "Scan"
        CoverAction {
            iconSource: "image://theme/icon-cover-search"
            onTriggered: {
                pageStack.completeAnimation()
                pageStack.push(Qt.resolvedUrl("../pages/ScanPage.qml"))
                app.activate()
            }
        }
    }
}
