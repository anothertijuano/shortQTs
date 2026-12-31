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
        // Jump straight to the Run page.
        var runId = backend.pendingRunId
        if (runId !== "") {
            var launcher = backend.launcherById(runId)
            if (launcher && launcher.id) {
                pageStack.push(Qt.resolvedUrl("pages/RunPage.qml"), {
                    launcher: launcher,
                    initialShareValue: backend.pendingShareValue
                })
            }
        }
    }
}
