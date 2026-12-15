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

#ifndef UPDATEINSTALLER_H
#define UPDATEINSTALLER_H

#ifdef UPDATER

#include <QObject>
#include <QFile>
#include <QPointer>

class QNetworkAccessManager;
class QNetworkReply;

// Downloads a release package and hands it to a small helper script that
// waits for this process to exit, swaps the app in place and starts it again.
class UpdateInstaller : public QObject
{
    Q_OBJECT
public:
    explicit UpdateInstaller(QObject *parent = nullptr);
    // Empty when this copy can update itself; otherwise the reason (Italian).
    static QString cannotInstallReason();
    void start(const QString &assetUrl);

Q_SIGNALS:
    void progress(double fraction);
    void failed(const QString &reason);
    void readyToRestart();   // helper launched: the app must quit now

private Q_SLOTS:
    void dataReady();
    void finished();

private:
    bool launchHelper();
    static QString targetPath();

    QNetworkAccessManager *mNam;
    QPointer<QNetworkReply> mReply;
    QFile mFile;
    QString mWorkDir;
};

#endif

#endif // UPDATEINSTALLER_H
