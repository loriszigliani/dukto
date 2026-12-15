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
#include "updateschecker.h"

#include <QNetworkRequest>
#include <QNetworkReply>
#include <QNetworkAccessManager>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QSysInfo>

#include "version.h"

// GitHub "owner/repo" whose latest release is checked
#define UPDATES_REPO "loriszigliani/dukto"

UpdatesChecker::UpdatesChecker(QObject *parent) : QObject(parent)
{
}

// Release package this build installs from
QString UpdatesChecker::assetName()
{
#if defined(Q_OS_MACOS)
    const QString arch = QSysInfo::currentCpuArchitecture() == "arm64" ? "arm64" : "x86_64";
    return "LanBucket-macos-" + arch + ".zip";
#elif defined(Q_OS_WIN)
    return "LanBucket-windows-x64.zip";
#else
    return QString();
#endif
}

// "6.3" / "v6.3.1" newer than this build?
bool UpdatesChecker::isNewer(const QString &version)
{
    QString v = version;
    if (v.startsWith('v') || v.startsWith('V')) v.remove(0, 1);
    const QStringList parts = v.split('.');
    QList<uint> ver;
    for (const QString &s : parts) {
        bool ok;
        const uint n = s.toUInt(&ok);
        if (!ok) break;
        ver.append(n);
    }
    if (ver.isEmpty()) return false;
    while (ver.size() < 3) ver.append(0);
    const uint cur[3] = { VERSION_MAJOR, VERSION_MINOR, VERSION_PATCH };
    for (int i = 0; i < 3; i++) {
        if (ver[i] != cur[i]) return ver[i] > cur[i];
    }
    return false;
}

void UpdatesChecker::check()
{
    // Send check request
    // LANBUCKET_UPDATES_API: test override (a local server serving a fake release)
    const QString api = qEnvironmentVariable("LANBUCKET_UPDATES_API",
        QStringLiteral("https://api.github.com/repos/" UPDATES_REPO "/releases/latest"));
    QNetworkRequest request{QUrl(api)};
    request.setRawHeader("Accept", "application/vnd.github+json");
    request.setRawHeader("User-Agent", "LanBucket");
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    QNetworkAccessManager *nam = new QNetworkAccessManager();
    connect(nam, &QNetworkAccessManager::finished, this, &UpdatesChecker::updatedDataReady);
    connect(this, &UpdatesChecker::checkEnd, nam, &QNetworkAccessManager::deleteLater);
    nam->get(request);
}

// Read release results
void UpdatesChecker::updatedDataReady(QNetworkReply *reply)
{
    bool success = false;
    if (reply->error() == QNetworkReply::NoError) {
        QJsonParseError error;
        const QJsonDocument doc = QJsonDocument::fromJson(reply->readAll(), &error);
        if (error.error == QJsonParseError::NoError && doc.isObject()) {
            const QJsonObject release = doc.object();
            QString tag = release.value("tag_name").toString();
            if (!tag.isEmpty()) {
                success = true;
                if (isNewer(tag)) {
                    if (tag.startsWith('v')) tag.remove(0, 1);
                    QString assetUrl;
                    const QString wanted = assetName();
                    const QJsonArray assets = release.value("assets").toArray();
                    for (const QJsonValue &a : assets) {
                        if (a.toObject().value("name").toString() == wanted) {
                            assetUrl = a.toObject().value("browser_download_url").toString();
                            break;
                        }
                    }
                    emit updatesAvailable(tag, assetUrl, release.value("html_url").toString());
                }
            }
        }
    }
    reply->deleteLater();
    emit checkEnd(success);
}
#endif
