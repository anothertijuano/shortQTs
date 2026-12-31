import QtQuick 2.0
import Sailfish.Silica 1.0
import "pages"
import "cover"

ApplicationWindow {
    id: app

    initialPage: libraryPage

    cover: coverPage

    allowedOrientations: Orientation.All

    Component {
        id: libraryPage
        LibraryPage { }
    }

    CoverPage {
        id: coverPage
        app: app
    }

    Component.onCompleted: {
        // A generated launcher .desktop runs "harbour-shortqts --run <id>".
        // Delay so the page stack has committed the initial page first
        // (pushing during the cold-start transition is refused).
        if (backend.pendingRunId !== "")
            runTimer.start()
    }

    Timer {
        id: runTimer
        interval: 50
        repeat: false
        onTriggered: {
            var launcher = backend.launcherById(backend.pendingRunId)
            if (launcher && launcher.id) {
                pageStack.push(Qt.resolvedUrl("pages/RunPage.qml"), {
                    launcher: launcher,
                    initialShareValue: backend.pendingShareValue
                })
            }
        }
    }
}
