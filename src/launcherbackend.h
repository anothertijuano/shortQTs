#ifndef LAUNCHERBACKEND_H
#define LAUNCHERBACKEND_H

#include <QObject>
#include <QByteArray>
#include <QProcess>
#include <QString>
#include <QStringList>
#include <QVariant>
#include <QVariantList>
#include <QVariantMap>

class QProcess;

// The single C++ backend for ShortQTs.
//
// Responsibilities:
//   - persist launcher definitions as one JSON array (atomic write)
//   - run a launcher's script and stream its output
//   - run `<script> --help` and turn the flags into input-field suggestions
//   - generate / remove the per-launcher .desktop entries
//   - scan ~/.local/bin for scripts
//
// The UI (QML/Silica) is a thin layer over this object, exposed as the
// context property "backend".
class LauncherBackend : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QVariantList launchers READ launchers NOTIFY launchersChanged)
    Q_PROPERTY(QStringList iconChoices READ iconChoices CONSTANT)
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(QString pendingRunId READ pendingRunId WRITE setPendingRunId NOTIFY pendingRunIdChanged)
    Q_PROPERTY(QString pendingShareValue READ pendingShareValue WRITE setPendingShareValue NOTIFY pendingShareValueChanged)

public:
    explicit LauncherBackend(QObject *parent = nullptr);

    QVariantList launchers() const { return m_launchers; }
    QStringList iconChoices() const;
    bool running() const { return m_running; }

    QString pendingRunId() const { return m_pendingRunId; }
    void setPendingRunId(const QString &id);
    QString pendingShareValue() const { return m_pendingShareValue; }
    void setPendingShareValue(const QString &value);

    Q_INVOKABLE void refresh();
    Q_INVOKABLE QVariantMap launcherById(const QString &id) const;
    Q_INVOKABLE QVariantMap launcherByScript(const QString &path) const;
    Q_INVOKABLE QVariantMap newLauncher() const;
    Q_INVOKABLE QVariantMap newParam(const QString &mode = QStringLiteral("flag"),
                                     const QString &control = QStringLiteral("text")) const;
    Q_INVOKABLE bool saveLauncher(const QVariantMap &launcher);
    Q_INVOKABLE bool deleteLauncher(const QString &id);
    Q_INVOKABLE void regenerateDesktops();

    Q_INVOKABLE QString previewCommand(const QVariantMap &launcher, const QVariantMap &values) const;
    Q_INVOKABLE void run(const QVariantMap &launcher, const QVariantMap &values);
    Q_INVOKABLE void cancel();

    Q_INVOKABLE QVariantList scanBin(const QString &dir) const;
    Q_INVOKABLE void parseHelp(const QString &script);
    Q_INVOKABLE QStringList mimeChoices() const;
    Q_INVOKABLE QStringList colorChoices() const;
    Q_INVOKABLE QString generateIcon(const QString &glyphPath, const QString &colorHex);

    Q_INVOKABLE QString dataDir() const;
    Q_INVOKABLE QString applicationsDir() const;
    Q_INVOKABLE QString desktopFileFor(const QString &id) const;

signals:
    void launchersChanged();
    void runningChanged();
    void outputLine(const QString &line);
    void finished(int exitCode);
    void failedToStart(const QString &message);
    void helpParsed(const QString &script, const QVariantList &params);
    void notify(const QString &message);
    void pendingRunIdChanged();
    void pendingShareValueChanged();

private slots:
    void onRunFinished(int exitCode, QProcess::ExitStatus status);
    void onRunReadyRead();
    void onHelpFinished(int exitCode, QProcess::ExitStatus status);

private:
    QStringList buildArgs(const QVariantMap &launcher, const QVariantMap &values, bool shellQuote) const;
    static QString shellQuote(const QString &s);
    static QString expandTilde(QString path);
    bool isBridged(const QString &path) const;

    bool load();
    bool save();
    bool writeDesktop(const QVariantMap &launcher);
    bool removeDesktop(const QVariantMap &launcher);

    QString dataDirInternal() const;

    QVariantList m_launchers;
    QProcess *m_runProcess;
    QProcess *m_helpProcess;
    QByteArray m_runBuffer;
    QString m_helpScript;
    bool m_running;
    QString m_pendingRunId;
    QString m_pendingShareValue;
};

#endif // LAUNCHERBACKEND_H
