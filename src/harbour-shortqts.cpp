#include <QGuiApplication>
#include <QUrl>
#include <QtQuick>
#include <sailfishapp.h>

#include "launcherbackend.h"

int main(int argc, char *argv[])
{
    QGuiApplication *app = SailfishApp::application(argc, argv);

    QCoreApplication::setOrganizationName(QStringLiteral("harbour"));
    QCoreApplication::setApplicationName(QStringLiteral("shortqts"));

    LauncherBackend *backend = new LauncherBackend(app);

    // A generated launcher .desktop runs "harbour-shortqts --run <id> [%U]".
    // Parse that request and any trailing shared file/URL here, before the
    // view exists, so the UI can start directly on the Run page.
    QString runId;
    QString shareValue;
    const QStringList args = app->arguments();
    for (int i = 1; i < args.size(); ++i) {
        const QString &a = args.at(i);
        if (a == QLatin1String("--run") && i + 1 < args.size()) {
            runId = args.at(++i);
        } else if (!a.startsWith(QLatin1Char('-'))) {
            if (a.startsWith(QLatin1String("file://")))
                shareValue = QUrl(a).toLocalFile();
            else
                shareValue = a;
        }
    }
    backend->setPendingRunId(runId);
    backend->setPendingShareValue(shareValue);

    QQuickView *view = SailfishApp::createView();
    view->rootContext()->setContextProperty(QStringLiteral("backend"), backend);
    view->setSource(SailfishApp::pathTo(QStringLiteral("qml/harbour-shortqts.qml")));
    view->show();

    return app->exec();
}
