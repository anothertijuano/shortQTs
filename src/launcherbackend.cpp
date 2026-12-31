#include "launcherbackend.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSaveFile>
#include <QSet>
#include <QStandardPaths>
#include <QUuid>

#include <QDebug>
#include <QImage>
#include <QPainter>
#include <QPainterPath>
#include <QSvgRenderer>
#include <cmath>

namespace {

// Humanize a flag like "--output-dir" into "Output dir".
QString flagToLabel(const QString &flag)
{
    QString s = flag;
    while (s.startsWith(QStringLiteral("-")))
        s.remove(0, 1);
    s.replace(QLatin1Char('-'), QLatin1Char(' '));
    s.replace(QLatin1Char('_'), QLatin1Char(' '));
    if (s.size() == 1)
        return s; // single-letter short flag: keep it
    return s.left(1).toUpper() + s.mid(1);
}

// Does the flag in this help line take a value? Heuristics: a "=" suffix,
// an <angle> / [square] / (paren) placeholder, or a bare UPPERCASE token.
bool flagTakesValue(const QString &line, const QString &flag)
{
    const int idx = line.indexOf(flag);
    if (idx < 0)
        return false;
    const QString rest = line.mid(idx + flag.length());
    if (rest.startsWith(QStringLiteral("=")))
        return true;
    static const QRegularExpression placeholder(QStringLiteral("[<\\[(][^>\\])]*[>\\])]"));
    if (placeholder.match(rest).hasMatch())
        return true;
    static const QRegularExpression upper(QStringLiteral("\\b[A-Z][A-Z0-9_]{1,}\\b"));
    if (upper.match(rest).hasMatch())
        return true;
    return false;
}

// Choose a sensible control type from a flag's name.
QString controlForFlag(const QString &flag)
{
    const QString f = flag.toLower();
    if (f.contains(QLatin1String("dir")) || f.contains(QLatin1String("out"))
            || f.contains(QLatin1String("path")) || f.contains(QLatin1String("folder")))
        return QStringLiteral("folder");
    if (f.contains(QLatin1String("file")) || f.contains(QLatin1String("input")))
        return QStringLiteral("file");
    return QStringLiteral("text");
}

// ELF magic: run binaries directly; run everything else (scripts) via sh so a
// broken shebang (e.g. a typo in "#!...env bash") doesn't prevent startup.
bool isElfBinary(const QString &path)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly))
        return false;
    const QByteArray magic = f.read(4);
    return magic.size() == 4
        && static_cast<unsigned char>(magic.at(0)) == 0x7f
        && magic.at(1) == 'E'
        && magic.at(2) == 'L'
        && magic.at(3) == 'F';
}

// Classify an executable for the scan page.
QString detectFileType(const QString &path)
{
    if (isElfBinary(path))
        return QStringLiteral("ELF binary");
    QFile f(path);
    if (f.open(QIODevice::ReadOnly)) {
        const QString first = QString::fromUtf8(f.readLine()).trimmed();
        if (first.startsWith(QLatin1String("#!"))) {
            if (first.contains(QLatin1String("bash")))
                return QStringLiteral("bash script");
            if (first.contains(QLatin1String("python")))
                return QStringLiteral("python3");
            if (first.contains(QLatin1String("sh")))
                return QStringLiteral("shell script");
            return QStringLiteral("script");
        }
    }
    return QStringLiteral("script");
}

// Human-readable size (B / KB / MB / GB).
QString humanSize(qint64 bytes)
{
    if (bytes < 1024)
        return QString::number(bytes) + QStringLiteral(" B");
    if (bytes < 1024 * 1024)
        return QString::number(bytes / 1024.0, 'f', 1) + QStringLiteral(" KB");
    if (bytes < 1024LL * 1024 * 1024)
        return QString::number(bytes / (1024.0 * 1024.0), 'f', 1) + QStringLiteral(" MB");
    return QString::number(bytes / (1024.0 * 1024.0 * 1024.0), 'f', 1) + QStringLiteral(" GB");
}

} // namespace

LauncherBackend::LauncherBackend(QObject *parent)
    : QObject(parent)
    , m_runProcess(new QProcess(this))
    , m_helpProcess(new QProcess(this))
    , m_running(false)
{
    m_runProcess->setProcessChannelMode(QProcess::SeparateChannels);
    m_helpProcess->setProcessChannelMode(QProcess::SeparateChannels);

    connect(m_runProcess, &QProcess::readyReadStandardOutput, this, &LauncherBackend::onRunReadyRead);
    connect(m_runProcess, &QProcess::readyReadStandardError, this, &LauncherBackend::onRunReadyRead);
    connect(m_runProcess, static_cast<void (QProcess::*)(int, QProcess::ExitStatus)>(&QProcess::finished),
            this, &LauncherBackend::onRunFinished);
    connect(m_runProcess, &QProcess::errorOccurred, this, [this](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart) {
            m_running = false;
            emit runningChanged();
            emit failedToStart(QStringLiteral("Could not start the script: ") + m_runProcess->errorString());
        }
    });

    connect(m_helpProcess, static_cast<void (QProcess::*)(int, QProcess::ExitStatus)>(&QProcess::finished),
            this, &LauncherBackend::onHelpFinished);

    load();
}

QStringList LauncherBackend::iconChoices() const
{
    return QStringList()
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/menu_book.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/graphic_eq.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/terminal.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/search.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/share.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/folder_open.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/add.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/play_arrow.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/content_paste.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/link.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/download.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/upload.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/sync.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/settings.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/delete.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/edit.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/note.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/description.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/image.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/audio_file.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/video_file.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/picture_as_pdf.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/save.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/home.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/photo_size_select_small.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/auto_fix_high.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/refresh.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/open_in_new.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/archive.svg")
        << QStringLiteral("/usr/share/harbour-shortqts/icons/glyphs/bookmark.svg");
}


void LauncherBackend::setPendingRunId(const QString &id)
{
    if (m_pendingRunId == id)
        return;
    m_pendingRunId = id;
    emit pendingRunIdChanged();
}

void LauncherBackend::setPendingShareValue(const QString &value)
{
    if (m_pendingShareValue == value)
        return;
    m_pendingShareValue = value;
    emit pendingShareValueChanged();
}

void LauncherBackend::refresh()
{
    load();
    emit launchersChanged();
}

QVariantMap LauncherBackend::launcherById(const QString &id) const
{
    for (const QVariant &v : m_launchers) {
        const QVariantMap m = v.toMap();
        if (m.value(QStringLiteral("id")).toString() == id)
            return m;
    }
    return QVariantMap();
}

QVariantMap LauncherBackend::launcherByScript(const QString &path) const
{
    const QString norm = expandTilde(path);
    for (const QVariant &v : m_launchers) {
        const QVariantMap m = v.toMap();
        if (expandTilde(m.value(QStringLiteral("script")).toString()) == norm)
            return m;
    }
    return QVariantMap();
}

QVariantMap LauncherBackend::newLauncher() const
{
    QVariantMap l;
    l[QStringLiteral("id")] = QUuid::createUuid().toString().remove(QLatin1Char('{')).remove(QLatin1Char('}')).left(8);
    l[QStringLiteral("name")] = QString();
    l[QStringLiteral("script")] = QString();
    l[QStringLiteral("icon")] = QStringLiteral("icon-m-document");
    l[QStringLiteral("share")] = false;
    l[QStringLiteral("mimeTypes")] = QStringLiteral("text/plain");
    l[QStringLiteral("feedback")] = QStringLiteral("terminal");
    l[QStringLiteral("params")] = QVariantList(); // blank: no fields until parsed/added
    return l;
}

QVariantMap LauncherBackend::newParam(const QString &mode, const QString &control) const
{
    QVariantMap p;
    p[QStringLiteral("id")] = QStringLiteral("p") + QUuid::createUuid().toString().remove(QLatin1Char('{')).remove(QLatin1Char('}')).left(6);
    p[QStringLiteral("label")] = QString();
    p[QStringLiteral("flag")] = QString();
    p[QStringLiteral("mode")] = mode;
    p[QStringLiteral("control")] = control;
    p[QStringLiteral("choices")] = QString();
    p[QStringLiteral("defaultValue")] = QString();
    p[QStringLiteral("hint")] = QString();
    p[QStringLiteral("required")] = false;
    p[QStringLiteral("quote")] = true;
    p[QStringLiteral("bindShare")] = false;
    return p;
}

bool LauncherBackend::saveLauncher(const QVariantMap &launcher)
{
    const QString id = launcher.value(QStringLiteral("id")).toString();
    int idx = -1;
    for (int i = 0; i < m_launchers.size(); ++i) {
        if (m_launchers.at(i).toMap().value(QStringLiteral("id")).toString() == id) {
            idx = i;
            break;
        }
    }
    if (idx >= 0)
        m_launchers[idx] = launcher;
    else
        m_launchers.append(launcher);

    if (!save())
        return false;
    writeDesktop(launcher);
    emit launchersChanged();
    return true;
}

bool LauncherBackend::deleteLauncher(const QString &id)
{
    QVariantMap target;
    int idx = -1;
    for (int i = 0; i < m_launchers.size(); ++i) {
        if (m_launchers.at(i).toMap().value(QStringLiteral("id")).toString() == id) {
            idx = i;
            target = m_launchers.at(i).toMap();
            break;
        }
    }
    if (idx < 0)
        return false;
    m_launchers.removeAt(idx);
    if (!save())
        return false;
    removeDesktop(target);
    emit launchersChanged();
    return true;
}

void LauncherBackend::regenerateDesktops()
{
    for (const QVariant &v : m_launchers)
        writeDesktop(v.toMap());
}

QString LauncherBackend::previewCommand(const QVariantMap &launcher, const QVariantMap &values) const
{
    QString script = launcher.value(QStringLiteral("script")).toString();
    const QStringList args = buildArgs(launcher, values, true);
    QStringList parts;
    if (script.contains(QLatin1Char(' ')))
        script = shellQuote(script);
    parts << script << args;
    return parts.join(QStringLiteral(" "));
}

void LauncherBackend::run(const QVariantMap &launcher, const QVariantMap &values)
{
    if (m_runProcess->state() == QProcess::Running) {
        m_runProcess->kill();
        m_runProcess->waitForFinished(500);
    }
    m_runBuffer.clear();

    const QString program = expandTilde(launcher.value(QStringLiteral("script")).toString());
    const QStringList args = buildArgs(launcher, values, false);

    m_running = true;
    emit runningChanged();

    if (isElfBinary(program)) {
        m_runProcess->start(program, args);
    } else {
        QStringList shArgs;
        shArgs << program << args;
        m_runProcess->start(QStringLiteral("sh"), shArgs);
    }
}

void LauncherBackend::cancel()
{
    if (m_runProcess->state() == QProcess::Running) {
        m_runProcess->kill();
        m_runProcess->waitForFinished(500);
    }
}

QVariantList LauncherBackend::scanBin(const QString &dir) const
{
    QVariantList out;
    const QDir d(expandTilde(dir));
    if (!d.exists())
        return out;
    const QFileInfoList entries = d.entryInfoList(QDir::Files | QDir::Executable, QDir::Name);
    for (const QFileInfo &entry : entries) {
        QVariantMap m;
        m[QStringLiteral("name")] = entry.fileName();
        m[QStringLiteral("path")] = entry.absoluteFilePath();
        m[QStringLiteral("type")] = detectFileType(entry.absoluteFilePath());
        m[QStringLiteral("size")] = humanSize(entry.size());
        m[QStringLiteral("bridged")] = isBridged(entry.absoluteFilePath());
        out << m;
    }
    return out;
}

bool LauncherBackend::isBridged(const QString &path) const
{
    for (const QVariant &v : m_launchers) {
        if (expandTilde(v.toMap().value(QStringLiteral("script")).toString()) == path)
            return true;
    }
    return false;
}

void LauncherBackend::parseHelp(const QString &script)
{
    if (m_helpProcess->state() == QProcess::Running)
        m_helpProcess->kill();
    m_helpScript = script;
    m_helpProcess->start(expandTilde(script), QStringList() << QStringLiteral("--help"));
}

QStringList LauncherBackend::mimeChoices() const
{
    QStringList out;
    QFile f(QStringLiteral("/usr/share/mime/types"));
    if (f.open(QIODevice::ReadOnly)) {
        while (!f.atEnd()) {
            const QString line = QString::fromUtf8(f.readLine()).trimmed();
            if (!line.isEmpty() && !out.contains(line))
                out << line;
        }
    }
    // Common URL schemes, which live outside the MIME type list.
    const QStringList schemes = QStringList()
        << QStringLiteral("x-scheme-handler/http")
        << QStringLiteral("x-scheme-handler/https")
        << QStringLiteral("x-scheme-handler/mailto")
        << QStringLiteral("x-scheme-handler/tel")
        << QStringLiteral("x-scheme-handler/sms")
        << QStringLiteral("x-scheme-handler/ftp")
        << QStringLiteral("x-scheme-handler/rtsp")
        << QStringLiteral("x-scheme-handler/geo");
    for (const QString &s : schemes)
        if (!out.contains(s))
            out << s;
    out.sort();
    return out;
}
QStringList LauncherBackend::colorChoices() const
{
    return QStringList()
        << QStringLiteral("#006973")
        << QStringLiteral("#0b57d0")
        << QStringLiteral("#2e7d32")
        << QStringLiteral("#c62828")
        << QStringLiteral("#e65100")
        << QStringLiteral("#6a1b9a")
        << QStringLiteral("#ad1457")
        << QStringLiteral("#283593")
        << QStringLiteral("#00695c")
        << QStringLiteral("#4e342e")
        << QStringLiteral("#455a64")
        << QStringLiteral("#1b5e20")
        << QStringLiteral("#880e4f")
        << QStringLiteral("#0d47a1")
        << QStringLiteral("#bf360c")
        << QStringLiteral("#37474f");
}

QString LauncherBackend::generateIcon(const QString &glyphPath, const QString &colorHex)
{
    const int size = 86;
    QImage img(size, size, QImage::Format_ARGB32_Premultiplied);
    img.fill(Qt::transparent);
    QPainter p(&img);
    p.setRenderHint(QPainter::Antialiasing, true);

    // Sailfish squircle (superellipse) background.
    const double a = size / 2.0 - 1.5;
    const double n = 2.7;
    const double pi = 3.14159265358979323846;
    QPolygonF poly;
    const int steps = 256;
    for (int i = 0; i < steps; ++i) {
        const double t = 2.0 * pi * i / steps;
        const double ct = cos(t);
        const double st = sin(t);
        const double x = pow(fabs(ct), 2.0 / n) * (ct < 0 ? -1.0 : 1.0) * a;
        const double y = pow(fabs(st), 2.0 / n) * (st < 0 ? -1.0 : 1.0) * a;
        poly << QPointF(size / 2.0 + x, size / 2.0 + y);
    }
    QPainterPath path;
    path.addPolygon(poly);
    path.closeSubpath();
    p.fillPath(path, QColor(colorHex));

    // White glyph (Google's SVG) on top.
    const int glyphSize = 52;
    QSvgRenderer renderer(glyphPath);
    if (renderer.isValid()) {
        QImage glyph(glyphSize, glyphSize, QImage::Format_ARGB32_Premultiplied);
        glyph.fill(Qt::transparent);
        QPainter gp(&glyph);
        gp.setRenderHint(QPainter::Antialiasing, true);
        renderer.render(&gp);
        gp.end();
        p.drawImage((size - glyphSize) / 2, (size - glyphSize) / 2, glyph);
    }
    p.end();

    const QString outDir = dataDirInternal() + QStringLiteral("/icons");
    QDir().mkpath(outDir);
    const QString out = outDir + QStringLiteral("/")
        + QFileInfo(glyphPath).baseName() + QStringLiteral("-")
        + QString(colorHex).remove(QLatin1Char('#')).left(6)
        + QStringLiteral(".png");
    img.save(out);
    return out;
}


QString LauncherBackend::dataDir() const
{
    return dataDirInternal();
}

QString LauncherBackend::applicationsDir() const
{
    return QStandardPaths::writableLocation(QStandardPaths::ApplicationsLocation);
}

QString LauncherBackend::desktopFileFor(const QString &id) const
{
    return applicationsDir() + QStringLiteral("/harbour-shortqts-") + id + QStringLiteral(".desktop");
}

void LauncherBackend::onRunFinished(int exitCode, QProcess::ExitStatus)
{
    if (!m_runBuffer.isEmpty()) {
        emit outputLine(QString::fromUtf8(m_runBuffer).remove(QLatin1Char('\r')));
        m_runBuffer.clear();
    }
    m_running = false;
    emit runningChanged();
    emit finished(exitCode);
}

void LauncherBackend::onRunReadyRead()
{
    m_runBuffer += m_runProcess->readAllStandardOutput();
    m_runBuffer += m_runProcess->readAllStandardError();
    int idx;
    while ((idx = m_runBuffer.indexOf('\n')) >= 0) {
        const QByteArray line = m_runBuffer.left(idx);
        m_runBuffer.remove(0, idx + 1);
        emit outputLine(QString::fromUtf8(line).remove(QLatin1Char('\r')));
    }
}

void LauncherBackend::onHelpFinished(int, QProcess::ExitStatus)
{
    const QString script = m_helpScript;
    const QByteArray raw = m_helpProcess->readAllStandardOutput() + m_helpProcess->readAllStandardError();
    const QString text = QString::fromUtf8(raw);

    QVariantList params;

    QVariantMap pos = newParam(QStringLiteral("positional"), QStringLiteral("file"));
    pos[QStringLiteral("label")] = QStringLiteral("File or URL");
    pos[QStringLiteral("flag")] = QStringLiteral("$1");
    pos[QStringLiteral("bindShare")] = true;
    params << pos;

    static const QRegularExpression flagRe(QStringLiteral("(--[a-zA-Z][a-zA-Z0-9_-]*|-[a-zA-Z][a-zA-Z0-9_-]*)"));

    QSet<QString> seen;
    const QStringList lines = text.split(QLatin1Char('\n'));
    for (const QString &line : lines) {
        auto it = flagRe.globalMatch(line);
        while (it.hasNext()) {
            const QString flag = it.next().captured(1);
            if (flag == QLatin1String("--help") || flag == QLatin1String("-h"))
                continue;
            if (seen.contains(flag))
                continue;
            seen.insert(flag);

            QVariantMap p;
            if (flagTakesValue(line, flag)) {
                p = newParam(QStringLiteral("flag"), controlForFlag(flag));
                p[QStringLiteral("flag")] = flag;
                p[QStringLiteral("label")] = flagToLabel(flag);
                p[QStringLiteral("hint")] = QString();
            } else {
                p = newParam(QStringLiteral("switch"), QStringLiteral("switch"));
                p[QStringLiteral("flag")] = flag;
                p[QStringLiteral("label")] = flagToLabel(flag);
                p[QStringLiteral("hint")] = QString();
            }
            params << p;
        }
    }

    emit helpParsed(script, params);
}

QStringList LauncherBackend::buildArgs(const QVariantMap &launcher, const QVariantMap &values, bool shellQuote) const
{
    QStringList args;
    const QVariantList params = launcher.value(QStringLiteral("params")).toList();
    for (const QVariant &pv : params) {
        const QVariantMap p = pv.toMap();
        const QString mode = p.value(QStringLiteral("mode")).toString();
        const QString flag = p.value(QStringLiteral("flag")).toString();
        const QVariant val = values.value(p.value(QStringLiteral("id")).toString());
        const bool quote = p.value(QStringLiteral("quote"), true).toBool();

        if (mode == QLatin1String("switch")) {
            if (val.toBool())
                args << flag;
        } else if (mode == QLatin1String("flag")) {
            const QString s = val.toString().trimmed();
            if (!s.isEmpty()) {
                args << flag;
                args << ((shellQuote && quote) ? LauncherBackend::shellQuote(s) : s);
            }
        } else { // positional
            const QString s = val.toString().trimmed();
            if (!s.isEmpty())
                args << ((shellQuote && quote) ? LauncherBackend::shellQuote(s) : s);
        }
    }
    return args;
}

QString LauncherBackend::shellQuote(const QString &s)
{
    QString r = s;
    r.replace(QLatin1String("\\"), QLatin1String("\\\\"));
    r.replace(QLatin1String("\""), QLatin1String("\\\""));
    r.replace(QLatin1String("$"), QLatin1String("\\$"));
    r.replace(QLatin1String("`"), QLatin1String("\\`"));
    return QStringLiteral("\"") + r + QStringLiteral("\"");
}

QString LauncherBackend::expandTilde(QString path)
{
    if (path.startsWith(QStringLiteral("~/")) || path == QStringLiteral("~"))
        path.replace(0, 1, QDir::homePath());
    return path;
}

QString LauncherBackend::dataDirInternal() const
{
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
}

bool LauncherBackend::load()
{
    m_launchers.clear();
    QFile f(dataDirInternal() + QStringLiteral("/launchers.json"));
    if (!f.exists())
        return true;
    if (!f.open(QIODevice::ReadOnly))
        return false;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    if (!doc.isArray())
        return false;
    m_launchers = doc.array().toVariantList();
    return true;
}

bool LauncherBackend::save()
{
    QDir().mkpath(dataDirInternal());
    const QJsonArray arr = QJsonArray::fromVariantList(m_launchers);
    QSaveFile f(dataDirInternal() + QStringLiteral("/launchers.json"));
    if (!f.open(QIODevice::WriteOnly))
        return false;
    f.write(QJsonDocument(arr).toJson(QJsonDocument::Indented));
    return f.commit();
}

bool LauncherBackend::writeDesktop(const QVariantMap &launcher)
{
    const QString name = launcher.value(QStringLiteral("name")).toString().trimmed();
    if (name.isEmpty())
        return false;
    const QString id = launcher.value(QStringLiteral("id")).toString();
    QString icon = launcher.value(QStringLiteral("icon")).toString();
    if (icon.isEmpty())
        icon = QStringLiteral("icon-m-document");
    const QString color = launcher.value(QStringLiteral("iconColor")).toString();
    if (!color.isEmpty() && icon.contains(QStringLiteral("/icons/glyphs/")))
        icon = generateIcon(icon, color);
    const bool share = launcher.value(QStringLiteral("share")).toBool();

    QDir().mkpath(applicationsDir());

    QStringList lines;
    lines << QStringLiteral("[Desktop Entry]");
    lines << QStringLiteral("Type=Application");
    lines << QStringLiteral("Name=") + name;
    lines << QStringLiteral("Comment=ShortQTs launcher");
    lines << QStringLiteral("Icon=") + icon;
    lines << QStringLiteral("X-Nemo-Application-Type=silica-qt5");
    lines << QStringLiteral("Exec=harbour-shortqts --run ") + id + (share ? QStringLiteral(" %U") : QString());
    lines << QStringLiteral("X-Nemo-Single-Instance=no");
    if (share) {
        QStringList mimes;
        const QString mimeStr = launcher.value(QStringLiteral("mimeTypes")).toString();
        const QStringList parts = mimeStr.split(
            QRegularExpression(QStringLiteral("[,;\\s]+")), QString::SkipEmptyParts);
        for (const QString &s : parts) {
            const QString t = s.trimmed();
            if (!t.isEmpty())
                mimes << t;
        }
        if (!mimes.isEmpty())
            lines << QStringLiteral("MimeType=") + mimes.join(QLatin1Char(';')) + QLatin1Char(';');
    }
    lines << QString();
    lines << QStringLiteral("[X-Sailjail]");
    lines << QStringLiteral("Sandboxing=Disabled");
    lines << QString();

    QSaveFile f(desktopFileFor(id));
    if (!f.open(QIODevice::WriteOnly))
        return false;
    f.write(lines.join(QStringLiteral("\n")).toUtf8());
    return f.commit();
}

bool LauncherBackend::removeDesktop(const QVariantMap &launcher)
{
    return QFile::remove(desktopFileFor(launcher.value(QStringLiteral("id")).toString()));
}
