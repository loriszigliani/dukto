/* DUKTO - A simple, fast and multi-platform file transfer tool for LAN users
 * Copyright (C) 2011 Emanuele Colombo
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA 02111-1307, USA.
 */

#ifdef UPDATER
#include "updateinstaller.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QProcess>
#include <QTemporaryFile>

// The macOS helper: wait for the app to exit, unpack, check the new bundle
// (same bundle id, valid signature), swap it in with a rollback, restart.
static const char *MAC_HELPER = R"SH(#!/bin/bash
PID="$1"; ZIP="$2"; TARGET="$3"; WORK="$4"
for i in $(seq 1 300); do kill -0 "$PID" 2>/dev/null || break; sleep 0.2; done
fail() { rm -rf "$WORK"; open "$TARGET"; rm -f "$0"; exit 1; }
mkdir -p "$WORK/new" && ditto -x -k "$ZIP" "$WORK/new" || fail
NEW=$(find "$WORK/new" -maxdepth 1 -name "*.app" | head -1)
[ -n "$NEW" ] || fail
[ "$(defaults read "$NEW/Contents/Info" CFBundleIdentifier 2>/dev/null)" = "it.inshow.dukto" ] || fail
xattr -cr "$NEW"
codesign --verify --deep --strict "$NEW" 2>/dev/null || fail
rm -rf "$TARGET.old"
if mv "$TARGET" "$TARGET.old"; then
  if ditto "$NEW" "$TARGET"; then rm -rf "$TARGET.old"; else rm -rf "$TARGET"; mv "$TARGET.old" "$TARGET"; fi
fi
rm -rf "$WORK"
open "$TARGET"
rm -f "$0"
)SH";

// The Windows helper (PowerShell): same steps; the zip holds a "LanBucket" folder.
static const char *WIN_HELPER = R"PS(param([int]$ProcId, [string]$Zip, [string]$Target, [string]$Work)
try { Wait-Process -Id $ProcId -Timeout 60 -ErrorAction SilentlyContinue } catch {}
Start-Sleep -Milliseconds 500
try {
  $new = Join-Path $Work 'new'
  Expand-Archive -LiteralPath $Zip -DestinationPath $new -Force
  $src = Join-Path $new 'LanBucket'
  if (-not (Test-Path (Join-Path $src 'LanBucket.exe'))) { throw 'bad package' }
  Copy-Item -Path (Join-Path $src '*') -Destination $Target -Recurse -Force
} catch {}
Start-Process -FilePath (Join-Path $Target 'LanBucket.exe')
Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction SilentlyContinue
)PS";

UpdateInstaller::UpdateInstaller(QObject *parent) :
    QObject(parent), mNam(new QNetworkAccessManager(this))
{
}

// macOS: the .app bundle; Windows: the folder with the exe
QString UpdateInstaller::targetPath()
{
#if defined(Q_OS_MACOS)
    return QDir(QCoreApplication::applicationDirPath() + "/../..").canonicalPath();
#else
    return QDir(QCoreApplication::applicationDirPath()).canonicalPath();
#endif
}

QString UpdateInstaller::cannotInstallReason()
{
#if defined(Q_OS_MACOS) || defined(Q_OS_WIN)
    const QString target = targetPath();
#if defined(Q_OS_MACOS)
    if (!target.endsWith(".app"))
        return "Questa copia non è un'app installata.";
    if (target.contains("/AppTranslocation/"))
        return "Sposta LanBucket nella cartella Applicazioni, poi riaprila.";
    const QString folder = QFileInfo(target).absolutePath();
#else
    const QString folder = target;
#endif
    QTemporaryFile probe(folder + "/.lanbucket-update-XXXXXX");
    if (!probe.open())
        return "Non posso scrivere in " + QDir::toNativeSeparators(folder) + ".";
    return QString();
#else
    return "Aggiornamento automatico non disponibile su questo sistema.";
#endif
}

void UpdateInstaller::start(const QString &assetUrl)
{
    const QString reason = cannotInstallReason();
    if (!reason.isEmpty()) { emit failed(reason); return; }
    if (assetUrl.isEmpty()) { emit failed("Questa versione non ha un pacchetto per il tuo sistema."); return; }

    mWorkDir = QDir::temp().filePath(QString("LanBucketUpdate-%1").arg(QCoreApplication::applicationPid()));
    QDir(mWorkDir).removeRecursively();
    if (!QDir().mkpath(mWorkDir)) { emit failed("Non posso creare la cartella temporanea."); return; }
    mFile.setFileName(mWorkDir + "/package.zip");
    if (!mFile.open(QIODevice::WriteOnly)) { emit failed("Non posso salvare il pacchetto."); return; }

    QNetworkRequest request{QUrl(assetUrl)};
    request.setRawHeader("User-Agent", "LanBucket");
    // GitHub sends release files from another host: follow https redirects
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    mReply = mNam->get(request);
    connect(mReply, &QNetworkReply::readyRead, this, &UpdateInstaller::dataReady);
    connect(mReply, &QNetworkReply::downloadProgress, this, [this](qint64 got, qint64 total) {
        if (total > 0) emit progress(double(got) / double(total));
    });
    connect(mReply, &QNetworkReply::finished, this, &UpdateInstaller::finished);
    emit progress(0);
}

void UpdateInstaller::dataReady()
{
    if (mReply) mFile.write(mReply->readAll());
}

void UpdateInstaller::finished()
{
    if (!mReply) return;
    mFile.write(mReply->readAll());
    mFile.close();
    const bool ok = mReply->error() == QNetworkReply::NoError
                    && mReply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() == 200
                    && mFile.size() > 1024 * 1024;
    const QString err = mReply->errorString();
    mReply->deleteLater();
    if (!ok) {
        QDir(mWorkDir).removeRecursively();
        emit failed("Download non riuscito (" + err + ").");
        return;
    }
    if (!launchHelper()) {
        QDir(mWorkDir).removeRecursively();
        emit failed("Non riesco ad avviare l'installazione.");
        return;
    }
    emit readyToRestart();
}

bool UpdateInstaller::launchHelper()
{
    const QString pid = QString::number(QCoreApplication::applicationPid());
    const QString zip = mFile.fileName();
    const QString target = targetPath();
#if defined(Q_OS_MACOS)
    QFile script(mWorkDir + "/update.sh");
    if (!script.open(QIODevice::WriteOnly)) return false;
    script.write(MAC_HELPER);
    script.close();
    // the helper deletes WORK at the end, so it runs from a copy outside it
    const QString runner = QDir::temp().filePath("LanBucketUpdate-" + pid + ".sh");
    QFile::remove(runner);
    if (!QFile::copy(script.fileName(), runner)) return false;
    return QProcess::startDetached("/bin/bash", {runner, pid, zip, target, mWorkDir});
#elif defined(Q_OS_WIN)
    const QString runner = QDir::temp().filePath("LanBucketUpdate-" + pid + ".ps1");
    QFile script(runner);
    if (!script.open(QIODevice::WriteOnly)) return false;
    script.write(WIN_HELPER);
    script.close();
    return QProcess::startDetached("powershell.exe",
        {"-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File", runner,
         "-ProcId", pid, "-Zip", QDir::toNativeSeparators(zip),
         "-Target", QDir::toNativeSeparators(target), "-Work", QDir::toNativeSeparators(mWorkDir)});
#else
    Q_UNUSED(pid) Q_UNUSED(zip) Q_UNUSED(target)
    return false;
#endif
}
#endif
