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

#include "guibehind.h"

#include "settings.h"
#include "miniwebserver.h"
#include "duktowindow.h"
#include "platform.h"
#include "version.h"
#include "systemnotification.h"

#ifdef UPDATER
#include "updateschecker.h"
#include "updateinstaller.h"
#endif

#ifdef Q_OS_ANDROID
#include "androidutils.h"
#endif

#include <QQmlContext>
#include <QTimer>
#include <QDesktopServices>
#include <QDir>
#include <QFileDialog>
#include <QClipboard>
#include <QApplication>
#include <QRegularExpression>
#include <QTemporaryFile>
#include <QScreen>
#include <QMessageBox>
#include <QImage>
#include <QStandardPaths>
#include <QThread>
#include <QDate>

#if QT_VERSION >= QT_VERSION_CHECK(5, 10 ,0)
#include <QRandomGenerator>
#else
#include <QDateTime>
#endif
#include <QProcess>
#include <QFileInfo>

#define NETWORK_PORT 4644 // 6742

GuiBehind::GuiBehind() : QObject(nullptr)
{
    // Status variables
    mCurrentTransferProgress = 0;
    mTextSnippetSending = false;
    mShowUpdateBanner = false;

    // Clipboard object
    connect(QApplication::clipboard(), &QClipboard::dataChanged, this, &GuiBehind::clipboardChanged);
    clipboardChanged();

    // Add "Me" entry
    mBuddiesList.addMeElement();

    // Add "Ip" entry
    mBuddiesList.addIpElement();

    // Devices column header/footer follow the list
    connect(&mBuddiesList, &QAbstractItemModel::rowsInserted, this, &GuiBehind::buddiesChanged);
    connect(&mBuddiesList, &QAbstractItemModel::rowsRemoved, this, &GuiBehind::buddiesChanged);
    connect(&mBuddiesList, &QAbstractItemModel::dataChanged, this, &GuiBehind::buddiesChanged);
    connect(&mBuddiesList, &QAbstractItemModel::modelReset, this, &GuiBehind::buddiesChanged);

    // Mini web server
    mMiniWebServer = new MiniWebServer(NETWORK_PORT + 1);

    // Destination buddy
    mDestBuddy = new DestinationBuddy(this);

    // Set destination folder
    mDuktoProtocol.setDestDir(gSettings->destPath());

    // Set current theme color & mode
    // Brand color is fixed (In Show), ignore any color saved by older versions
    mTheme.setThemeColor(Theme::DEFAULT_THEME_COLOR);
    if (gSettings->autoMode()) {
        setThemeMode(Platform::isDarkTheme());
    } else {
        setThemeMode(gSettings->darkMode());
    }

    // Register protocol signals
    connect(&mDuktoProtocol, &DuktoProtocol::peerListAdded, this, &GuiBehind::peerListAdded);
    connect(&mDuktoProtocol, &DuktoProtocol::peerListRemoved, this, &GuiBehind::peerListRemoved);
    connect(&mDuktoProtocol, &DuktoProtocol::transferStatusUpdate, this, &GuiBehind::transferStatusUpdate);
    connect(&mDuktoProtocol, &DuktoProtocol::transferItemUpdate, this, &GuiBehind::transferItemUpdate);
    connect(&mDuktoProtocol, &DuktoProtocol::receiveStarted, this, &GuiBehind::receiveFileStart);
    connect(&mDuktoProtocol, &DuktoProtocol::receiveAborted, this, &GuiBehind::receiveFileCancelled);
    connect(&mDuktoProtocol, &DuktoProtocol::receiveCompleted, this, &GuiBehind::receiveComplete);
    connect(&mDuktoProtocol, &DuktoProtocol::receiveFileCompleted, this, &GuiBehind::receiveFileComplete);
    connect(&mDuktoProtocol, &DuktoProtocol::receiveDirCompleted, this, &GuiBehind::receiveDirComplete);
    connect(&mDuktoProtocol, &DuktoProtocol::receiveTextCompleted, this, &GuiBehind::receiveTextComplete);
    connect(&mDuktoProtocol, &DuktoProtocol::sendFileComplete, this, &GuiBehind::sendFileComplete);
    connect(&mDuktoProtocol, &DuktoProtocol::sendFileError, this, &GuiBehind::sendFileError);
    connect(&mDuktoProtocol, &DuktoProtocol::sendFileAborted, this, &GuiBehind::sendFileAborted);

    // Register other signals
    connect(this, &GuiBehind::remoteDestinationAddressChanged, this, &GuiBehind::remoteDestinationAddressHandler);
    connect(this, &GuiBehind::overlayStateChanged, this, &GuiBehind::overlayStateHandler);

    // Periodic "hello" timer
    mPeriodicHelloTimer = new QTimer(this);
    mPeriodicHelloTimer->setInterval(60000);
    connect(mPeriodicHelloTimer, &QTimer::timeout, this, &GuiBehind::discoveryNeighbors);

    // Profile random rotate timer
    mShowBackTimer = new QTimer(this);
    mShowBackTimer->setInterval(10000);
    connect(mShowBackTimer, &QTimer::timeout, this, &GuiBehind::showRandomBack);
#if QT_VERSION < QT_VERSION_CHECK(5, 10, 0)
    qsrand(QDateTime::currentDateTimeUtc().toTime_t());
#endif

    // Do nothing before accepting terms
    if (showTermsOnStart() == false) {
        initialize();
    }

    qRegisterMetaType<QMargins>("QMargins");
}

GuiBehind::~GuiBehind()
{
    if (mMiniWebServer) mMiniWebServer->deleteLater();
    if (mShowBackTimer) mShowBackTimer->deleteLater();
    if (mPeriodicHelloTimer) mPeriodicHelloTimer->deleteLater();
    if (mDestBuddy) mDestBuddy->deleteLater();
    if (mNotifier) mNotifier->deleteLater();
#ifdef Q_OS_ANDROID
    delete mWakeLock;
#endif
}

void GuiBehind::setViewer(DuktoWindow *view) {
    mView = view;

    // Init buddy list
    view->rootContext()->setContextProperty("buddiesListData", &mBuddiesList);
    view->rootContext()->setContextProperty("recentListData", &mRecentList);
    view->rootContext()->setContextProperty("ipAddressesData", &mIpAddresses);
    view->rootContext()->setContextProperty("guiBehind", this);
    view->rootContext()->setContextProperty("destinationBuddy", mDestBuddy);
    view->rootContext()->setContextProperty("theme", &mTheme);

    // Load GUI
    view->setSource(QUrl("qrc:/qml/dukto/Dukto.qml"));
#ifdef DESKTOP_APP
    view->restoreGeometry(gSettings->windowGeometry());
    // Landscape two-column layout: once, replace the old portrait size
    if (gSettings->layoutVersion() < 2) {
        view->resize(900, 600);
        if (QScreen *screen = view->screen()) {
            const QRect avail = screen->availableGeometry();
            view->move(avail.center() - QPoint(450, 300));
        }
        gSettings->saveWindowGeometry(view->saveGeometry());
        gSettings->saveLayoutVersion(2);
    }
    if (gSettings->alwaysOnTop())
        view->setWindowFlag(Qt::WindowStaysOnTopHint, true);
#else
    view->showMaximized();
#endif

    mNotifier = new SystemNotification(mView);
    connect(&mDuktoProtocol, &DuktoProtocol::receiveTextCompleted, mNotifier, &SystemNotification::notifyTextReceived);
    connect(&mDuktoProtocol, &DuktoProtocol::receiveFileCompleted, mNotifier, &SystemNotification::notifyFileReceived);
    connect(&mDuktoProtocol, &DuktoProtocol::receiveDirCompleted, mNotifier, &SystemNotification::notifyFolderReceived);

#ifdef Q_OS_ANDROID
    connect(qApp, &QGuiApplication::applicationStateChanged, this, &GuiBehind::appStateHandler);
#endif
}

// Add the new buddy to the buddy list
void GuiBehind::peerListAdded(const Peer &peer) {
    mBuddiesList.addBuddy(peer);
}

// Remove the buddy from the buddy list
void GuiBehind::peerListRemoved(const Peer &peer) {

    // Check if currently is shown the "send" page for that buddy
    if (((overlayState() == "send")
         || ((overlayState() == "showtext") && textSnippetSending()))
            && (mDestBuddy->ip() == peer.address.toString()))
        emit hideAllOverlays();

    // Check if currently is shown the "transfer complete" message box
    // for the removed user as destination
    if ((overlayState() == "message") && (messagePageBackState() == "send")
            && (mDestBuddy->ip() == peer.address.toString()))
        setMessagePageBackState("");

    // Remove from the list
    mBuddiesList.removeBuddy(peer.address.toString());
}

void GuiBehind::showRandomBack()
{
    // Network may have changed (Wi-Fi, DHCP): keep the IP on the "me" card current
    mBuddiesList.refreshMeSubtitle();

#if QT_VERSION >= QT_VERSION_CHECK(5, 10, 0)
    // Look for a random element
    int i = QRandomGenerator::global()->bounded(mBuddiesList.rowCount());

    // Show back
    mBuddiesList.showSingleBack(i);
#else
    // Look for a random element
    int i = (qrand() * 1.0 / RAND_MAX) * (mBuddiesList.rowCount() + 1);

    // Show back
    if (i < mBuddiesList.rowCount()) mBuddiesList.showSingleBack(i);
#endif
}

void GuiBehind::clipboardChanged()
{
    mClipboardTextAvailable = !(QApplication::clipboard()->text().isEmpty());
    emit clipboardTextAvailableChanged();
}

void GuiBehind::receiveFileStart(const QString &senderIp)
{
    // Look for the sender in the buddy list
    QString sender = mBuddiesList.buddyNameByIp(senderIp);
    if (sender.isEmpty())
        setCurrentTransferBuddy("remote sender");
    else
        setCurrentTransferBuddy(sender);

    // Update user interface
    setCurrentTransferSending(false);

    mNotifier->notifyTransferringStarted(true, sender, senderIp);

    emit transferStart();
}

void GuiBehind::transferStatusUpdate(qint64 total, qint64 partial)
{
    // Stats formatting
    if (total < 1024)
        setCurrentTransferStats(QString::number(partial) + " B di " + QString::number(total) + " B");
    else if (total < 1048576)
        setCurrentTransferStats(QString::number(partial * 1.0 / 1024, 'f', 1) + " KB di " + QString::number(total * 1.0 / 1024, 'f', 1) + " KB");
    else
        setCurrentTransferStats(QString::number(partial * 1.0 / 1048576, 'f', 1) + " MB di " + QString::number(total * 1.0 / 1048576, 'f', 1) + " MB");

    double percent = partial * 1.0 / total * 100;
    setCurrentTransferProgress(percent);

    mNotifier->notifyTransferringProgress(percent);
}

void GuiBehind::transferItemUpdate(qint64 total, qint64 current, const QString &name) {
    const static QString textTemplate = QStringLiteral("(%1 / %2)  %3");
    QString text = textTemplate.arg(current).arg(total).arg(name);
    setCurrentTransferItem(text);
    mNotifier->notifyTransferringItem(text);
}

void GuiBehind::receiveFileComplete(const QString &name, const QString &path, qint64 size) {
    // Add an entry to recent activities
    mRecentList.addRecent(name, path, "file", mCurrentTransferBuddy, size);
}

void GuiBehind::receiveDirComplete(const QString &name, const QString &path) {
    // Add an entry to recent activities
    mRecentList.addRecent(name, path, "dir", mCurrentTransferBuddy, -1);
}

void GuiBehind::receiveTextComplete(const QString &text) {
    // Add an entry to recent activities
    mRecentList.addRecent("Testo", text, "text", mCurrentTransferBuddy, text.size());
}

void GuiBehind::receiveComplete() {
    // Update GUI
    QApplication::alert(mView, 5000);
    mNotifier->notifyTransferringCompleted(true);
    emit receiveCompleted();
}

void GuiBehind::showTextSnippet(const QString &text, const QString &sender)
{
    setTextSnippet(text);
    setTextSnippetBuddy(sender);
    setTextSnippetSending(false);
    emit gotoTextSnippet();
}

void GuiBehind::openFile(const QString &path)
{
#ifdef Q_OS_ANDROID
    QJniObject uri = AndroidStorage::parseUri(path);
    AndroidStorage::grantUriPermission(uri);
    QDesktopServices::openUrl(QUrl(path));
    AndroidStorage::revokeUriPermission(uri);
#else
    QDesktopServices::openUrl(QUrl::fromLocalFile(path));
#endif
}

// Reveal a received file or folder in Finder / Explorer (selected),
// falling back to opening the containing folder.
void GuiBehind::showInFolder(const QString &path)
{
#if defined(Q_OS_MACOS)
    if (QProcess::startDetached("open", {"-R", path})) return;
#elif defined(Q_OS_WIN)
    if (QProcess::startDetached("explorer.exe", {"/select,", QDir::toNativeSeparators(path)})) return;
#endif
#ifndef Q_OS_ANDROID
    QDesktopServices::openUrl(QUrl::fromLocalFile(QFileInfo(path).absolutePath()));
#else
    openFile(path);
#endif
}

void GuiBehind::openDestinationFolder()
{
    QDesktopServices::openUrl(QUrl::fromLocalFile(gSettings->destPath()));
}

void GuiBehind::changeDestinationFolder()
{
    // Show system dialog for folder selection
    QString dirname;
    while (true) {
#ifdef Q_OS_ANDROID
        // Qt use QUrl::toString(QUrl::PrettyDecoded) to convert QUrl to QString in
        // QFileDialog::getExistingDirectory's internal implementation. Some characters
        // like spaces will be wrongly decoded
        QUrl url = QFileDialog::getExistingDirectoryUrl(mView, "Scegli la cartella di ricezione", QUrl(gSettings->destPath()), QFileDialog::ShowDirsOnly | QFileDialog::DontResolveSymlinks);
        if (url.isEmpty()) {
            return;
        }
        dirname = url.toString(QUrl::FullyEncoded);
        AndroidStorage::grantUriPermission(AndroidStorage::parseUri(dirname), true);
#else
        dirname = QFileDialog::getExistingDirectory(mView, "Scegli la cartella di ricezione", gSettings->destPath(), QFileDialog::ShowDirsOnly | QFileDialog::DontResolveSymlinks);
        if (dirname.isEmpty()) {
            return;
        }
#endif
        if (testFolder(dirname)) {
            break;
        }
        QMessageBox::critical(mView, "Errore", QStringLiteral("Non è possibile scrivere in questa cartella: scegline un'altra."));
    };

    // Set the new folder as destination
    mDuktoProtocol.setDestDir(dirname);

    // Save the new setting
    setDestPath(dirname);
}

void GuiBehind::refreshIpList()
{
    mIpAddresses.refreshIpList();
}

void GuiBehind::showSendPage(const QString &ip)
{
    // the devices column stays visible in the wide layout: never leave a
    // running transfer, the terms page or an init error from here
    if (isBusy()) return;

    // Check for a buddy with the provided IP address
    QStandardItem *buddy = mBuddiesList.buddyByIp(ip);
    if (buddy == nullptr) return;

    // Update exposed data for the selected user
    mDestBuddy->fillFromItem(buddy);

    // Preventive update of destination buddy
    if (mDestBuddy->ip() == "IP")
        setCurrentTransferBuddy(remoteDestinationAddress());
    else
        setCurrentTransferBuddy(mDestBuddy->username());

    // Preventive update of text send page
    setTextSnippetBuddy(mDestBuddy->username());
    setTextSnippetSending(true);
    setTextSnippet("");

    // Show send UI
    emit gotoSendPage();
}

void GuiBehind::sendDroppedFiles(QStringList *files)
{
    if(files->isEmpty()) return;

    // Check if there's no selected buddy
    // (but there must be only one buddy in the buddy list)
    if (overlayState().isEmpty())
    {
        if (mBuddiesList.rowCount() != 3) return;
        showSendPage(mBuddiesList.fistBuddyIp());
    }

    // Send files
    QStringList toSend = *files;
    startTransfer(toSend);
}


static QStringList localFilesFromUrls(const QVariantList &urls)
{
    QStringList files;
    for (const QVariant &v : urls) {
        const QString path = v.toUrl().toLocalFile();
        if (!path.isEmpty())
            files.append(path);
    }
    return files;
}

// Drop outside a device card: same rules as the old window-level drop
void GuiBehind::sendDroppedUrls(const QVariantList &urls)
{
    if (!canAcceptDrop()) return;
    QStringList files = localFilesFromUrls(urls);
    sendDroppedFiles(&files);
}

// Drop on a device card in the main list: send straight to that device
void GuiBehind::sendFilesTo(const QString &ip, const QVariantList &urls)
{
    if (!canSendToDevice()) return;   // busy: transfer, terms, init error, text being written
    if (ip.isEmpty() || ip == "IP" || mBuddiesList.buddyByIp(ip) == nullptr) return;
    QStringList files = localFilesFromUrls(urls);
    if (files.isEmpty()) return;
    showSendPage(ip);
    startTransfer(files);
}

void GuiBehind::sendSomeFiles()
{
    // Show file selection dialog
    QStringList files;
#ifdef Q_OS_ANDROID
    // Qt use QUrl::toString(QUrl::PrettyDecoded) to convert QUrl to QString in
    // QFileDialog::getOpenFileNames' internal implementation. Some characters
    // like spaces will be wrongly decoded
    const QList<QUrl> urls = QFileDialog::getOpenFileUrls(mView, "Scegli i file da inviare");
    if (urls.isEmpty()) {
        return;
    }
    for (const QUrl &url: urls) {
        files << url.toString(QUrl::FullyEncoded);
    }
#else
    files = QFileDialog::getOpenFileNames(mView, "Scegli i file da inviare");
    if (files.isEmpty()) {
        return;
    }
#endif
    // Send files
    startTransfer(files);
}

void GuiBehind::sendFolder()
{
    // Show folder selection dialog
    QString dirname;
#ifdef Q_OS_ANDROID
    // Qt use QUrl::toString(QUrl::PrettyDecoded) to convert QUrl to QString in
    // QFileDialog::getExistingDirectory's internal implementation. Some characters
    // like spaces will be wrongly decoded
    QUrl url = QFileDialog::getExistingDirectoryUrl(mView, "Scegli la cartella da inviare", QUrl(), QFileDialog::ShowDirsOnly | QFileDialog::DontResolveSymlinks);
    if (url.isEmpty()) {
        return;
    }
    dirname = url.toString(QUrl::FullyEncoded);
#else
    dirname = QFileDialog::getExistingDirectory(mView, "Scegli la cartella da inviare", QString(), QFileDialog::ShowDirsOnly | QFileDialog::DontResolveSymlinks);
    if (dirname.isEmpty()) {
        return;
    }
#endif

    // Send files
    QStringList toSend;
    toSend.append(dirname);
    startTransfer(toSend);
}

void GuiBehind::sendClipboardText()
{
    // Get text to send
    QString text = QApplication::clipboard()->text();
    if (text.isEmpty()) return;

    // Send text
    startTransfer(text);
}

void GuiBehind::sendText()
{
    // Get text to send
    QString text = textSnippet();
    if (text.isEmpty()) return;

    // Send text
    startTransfer(text);
}

void GuiBehind::sendScreen()
{
    // Minimize window
    mView->setWindowState(Qt::WindowMinimized);

#if QT_VERSION >= QT_VERSION_CHECK(5, 4, 0)
    QTimer::singleShot(500, this, &GuiBehind::sendScreenStage2);
#else
    QTimer::singleShot(500, this, SLOT(sendScreenStage2()));
#endif
}

void GuiBehind::sendScreenStage2() {

    // Screenshot
    QPixmap screen = qApp->primaryScreen()->grabWindow(0);

    // Restore window
    mView->setWindowState(Qt::WindowActive);

    QString error;
    if (screen.isNull()) {
        error = QStringLiteral("Failed to take screenshot");
    } else {
        // Salvataggio screenshot in file
        QTemporaryFile tempFile;
        tempFile.setAutoRemove(false);
        if (tempFile.open()) {
            mScreenTempPath = tempFile.fileName();
            tempFile.close();
            if (screen.save(mScreenTempPath, "JPG", 95)) {
                // Prepare file transfer
                QString ip;
                qint16 port;
                if (!prepareStartTransfer(&ip, &port)) return;

                // Start screen transfer
                mDuktoProtocol.sendScreen(ip, port, mScreenTempPath);
                return;
            } else {
                tempFile.remove();
                error = QStringLiteral("Failed to save screenshot to a temporary file");
            }
        } else {
            error = tempFile.errorString();
        }
    }
    setMessagePageTitle("Errore");
    setMessagePageText("Si è verificato un errore durante l'invio dello screenshot...\n\n" + error);
    setMessagePageBackState("send");
}

void GuiBehind::startTransfer(const QStringList &files)
{
    // Prepare file transfer
    QString ip;
    qint16 port;
    if (!prepareStartTransfer(&ip, &port)) return;

    // Start files transfer
    mDuktoProtocol.sendFile(ip, port, files);
}

void GuiBehind::startTransfer(const QString &text)
{
    // Prepare file transfer
    QString ip;
    qint16 port;
    if (!prepareStartTransfer(&ip, &port)) return;

    // Start files transfer
    mDuktoProtocol.sendText(ip, port, text);
}

bool GuiBehind::prepareStartTransfer(QString *ip, qint16 *port)
{
    // Check if it's a remote file transfer
    if (mDestBuddy->ip() == "IP") {

        // Remote transfer
        QString dest = remoteDestinationAddress();

        // Check if port is specified
        if (dest.contains(":")) {

            // Port is specified or destination is malformed...
            static const QRegularExpression rx("^(.*):([0-9]+)$");
            QRegularExpressionMatch match = rx.match(dest);
            if (match.hasMatch() == false) {

                // Malformed destination
                setMessagePageTitle("Invio");
                setMessagePageText("Controlla la destinazione: l'indirizzo non sembra valido.");
                setMessagePageBackState("send");
                emit gotoMessagePage();
                return false;
            }

            // Get IP (or hostname) and port
            *ip = match.captured(1);
            *port = match.captured(2).toInt();
        }
        else {

            // Port not specified, using default
            *ip = dest;
            *port = 0;
        }
        setCurrentTransferBuddy(*ip);
        mNotifier->notifyTransferringStarted(false, *ip, "");
    }
    else {

        // Local transfer
        *ip = mDestBuddy->ip();
        *port = mDestBuddy->port();
        setCurrentTransferBuddy(mDestBuddy->username());
        mNotifier->notifyTransferringStarted(false, mDestBuddy->username(), *ip);
    }

    // Update GUI for file transfer
    setCurrentTransferSending(true);
    setCurrentTransferStats("Connessione...");
    setCurrentTransferItem("");
    setCurrentTransferProgress(0);
    emit transferStart();
    return true;
}

void GuiBehind::sendFileComplete()
{
    // Show completed message
    setMessagePageTitle("Invio completato");
#ifdef DESKTOP_APP
    setMessagePageText("Vuoi inviare altro? Trascina qui file e cartelle, oppure scegli dalla pagina di invio.");
#else
    setMessagePageText("Il destinatario ha ricevuto tutto.");
#endif
    setMessagePageBackState("send");

    mNotifier->notifyTransferringCompleted(false);
    // Check for temporary file to delete
    if (!mScreenTempPath.isEmpty()) {

        QFile(mScreenTempPath).remove();
        mScreenTempPath.clear();
    }

    emit gotoMessagePage();
}

void GuiBehind::remoteDestinationAddressHandler()
{
    // Update GUI status
    setCurrentTransferBuddy(remoteDestinationAddress());
    setTextSnippetBuddy(remoteDestinationAddress());
}

void GuiBehind::overlayStateHandler() {
    static QString prevState, pprevState;
    QString curState = overlayState();
    if (prevState == "message" && pprevState == "progress") {
        mNotifier->hideNotification();
    }
#ifdef Q_OS_ANDROID
    if (prevState == "progress") {
        if (mWakeLock != nullptr) {
            delete mWakeLock;
            mWakeLock = nullptr;
        }
    }
#endif
    pprevState = prevState;
    prevState = curState;
}

// Returns true if the application is ready to accept
// drag and drop for files to send
// A device row accepts a drop unless something must not be interrupted.
// In the two-column layout the list stays visible next to other pages.
// Screens that must not be left by clicking the list or the top bar
bool GuiBehind::isBusy()
{
    const QString state = overlayState();
    return state == "progress" || state == "termspage" || state == "initerr";
}

bool GuiBehind::canSendToDevice()
{
    const QString state = overlayState();
    return state != "progress" && state != "termspage" && state != "initerr" && state != "showtext";
}

bool GuiBehind::canAcceptDrop()
{
    QString state = overlayState();
    if (state == "termspage" || state == "initerr") {
        return false;
    }
    // There must be the send page shown and,
    // if it's a remote destination, it must have an IP
    if (state == "send")
        return !((mDestBuddy->ip() == "IP") && (remoteDestinationAddress().isEmpty()));

    // Or there could be a "send complete" or "send error" message relative to a
    // determinate buddy
    else if ((state == "message") && (messagePageBackState() == "send"))
        return true;

    // Or there could be just one buddy in the list (main list only: not during
    // a transfer or while another page is open)
    else if (canSendToDevice() && mBuddiesList.rowCount() == 3)
        return true;

    return false;
}

// Handles send error
void GuiBehind::sendFileError(const QString &error)
{
    QString errorText;
    if (error.contains("refused", Qt::CaseInsensitive))
        errorText = "Il dispositivo non accetta la connessione: LanBucket (o Dukto) su quel computer potrebbe essere chiuso o bloccato.";
    else if (error.contains("timed out", Qt::CaseInsensitive) || error.contains("unreachable", Qt::CaseInsensitive))
        errorText = "Il dispositivo non risponde. Controlla che sia nella stessa rete e che il firewall consenta LanBucket (porta TCP 4644).";
    else if (error.contains("closed", Qt::CaseInsensitive))
        errorText = "Il destinatario ha interrotto il trasferimento.";
    else
        errorText = "Si è verificato un errore durante l'invio.\n\n" + error;
    setMessagePageTitle("Errore di invio");
    setMessagePageText(errorText);
    setMessagePageBackState("send");

    mNotifier->notifyTransferringError(false, error);

    // Check for temporary file to delete
    if (!mScreenTempPath.isEmpty()) {
        QFile file(mScreenTempPath);
        file.remove();
        mScreenTempPath.clear();
    }

    emit gotoMessagePage();
}

// Handles receive error
void GuiBehind::receiveFileCancelled(const QString &error)
{
    if (error.isEmpty() == false) {
        QString errorText = "Il trasferimento si è interrotto: i dati ricevuti potrebbero essere incompleti.\n\n" + error;
        setMessagePageTitle("Errore di ricezione");
        setMessagePageText(errorText);
        setMessagePageBackState("");
        emit gotoMessagePage();
    } else {
        // no reason, cancelled by user
        emit receiveCompleted();
    }
    mNotifier->notifyTransferringError(true, error);
}

// Event handler to catch the "application activate" event
bool GuiBehind::eventFilter(QObject *, QEvent *event)
{
    // On application activatio, I send a broadcast hello
    if (event->type() == QEvent::ApplicationActivate)
        discoveryNeighbors();

    return false;
}

// Changes the current theme color
void GuiBehind::changeThemeColor(const QString &color)
{
    mTheme.setThemeColor(color);
    gSettings->saveThemeColor(color);
}

// Called on application closing event
void GuiBehind::close()
{
    mDuktoProtocol.closeServers();
}

// Broadcast hello
void GuiBehind::discoveryNeighbors()
{
    mDuktoProtocol.greeting();
}

// Show updates message
void GuiBehind::showUpdatesMessage(const QString &version, const QString &assetUrl, const QString &pageUrl)
{
    mUpdateAssetUrl = assetUrl;
    mUpdatePageUrl = pageUrl;
    setLatestVersion(version);
    setUpdateState("available");
    setShowUpdateBanner(true);
}

void GuiBehind::setUpdateState(const QString &state, const QString &error)
{
    mUpdateState = state;
    mUpdateError = error;
    emit updateStateChanged();
}

// "Aggiorna": download the package, then a helper swaps the app and restarts it
void GuiBehind::installUpdate()
{
#ifdef UPDATER
    if (mUpdateState == "downloading") return;
    if (overlayState() == "progress") {
        setUpdateState("error", "Aspetta la fine del trasferimento in corso.");
        return;
    }
    UpdateInstaller *installer = new UpdateInstaller(this);
    connect(installer, &UpdateInstaller::progress, this, [this](double f) {
        mUpdateProgress = f;
        emit updateStateChanged();
    });
    connect(installer, &UpdateInstaller::failed, this, [this, installer](const QString &reason) {
        setUpdateState("error", reason);
        installer->deleteLater();
    });
    connect(installer, &UpdateInstaller::readyToRestart, this, [this]() {
        gSettings->saveWindowGeometry(mView->saveGeometry());
        mView->hide();   // close-to-tray would otherwise keep the app alive
        QTimer::singleShot(0, qApp, &QCoreApplication::quit);
    });
    mUpdateProgress = 0;
    setUpdateState("downloading");
    installer->start(mUpdateAssetUrl);
#endif
}

void GuiBehind::dismissUpdate()
{
    if (mUpdateState == "downloading") return;
    setShowUpdateBanner(false);
}

void GuiBehind::openUpdatePage()
{
    QDesktopServices::openUrl(QUrl(mUpdatePageUrl.isEmpty()
        ? QStringLiteral("https://github.com/loriszigliani/dukto/releases/latest") : mUpdatePageUrl));
}

// Abort current transfer while sending data
void GuiBehind::abortTransfer()
{
    mDuktoProtocol.abortCurrentTransfer();
}

// Protocol confirms that abort has been done
void GuiBehind::sendFileAborted()
{
    mNotifier->hideNotification();
    emit gotoSendPage();
}

// ------------------------------------------------------------
// Property setter and getter

QString GuiBehind::currentTransferBuddy()
{
    return mCurrentTransferBuddy;
}

void GuiBehind::setCurrentTransferBuddy(const QString &buddy)
{
    if (buddy == mCurrentTransferBuddy) return;
    mCurrentTransferBuddy = buddy;
    emit currentTransferBuddyChanged();
}

int GuiBehind::currentTransferProgress()
{
    return mCurrentTransferProgress;
}

void GuiBehind::setCurrentTransferProgress(int value)
{
    if (value == mCurrentTransferProgress) return;
    mCurrentTransferProgress = value;
    emit currentTransferProgressChanged();
}

QString GuiBehind::currentTransferStats()
{
    return mCurrentTransferStats;
}

void GuiBehind::setCurrentTransferStats(const QString &stats)
{
    if (stats == mCurrentTransferStats) return;
    mCurrentTransferStats = stats;
    emit currentTransferStatsChanged();
}

QString GuiBehind::currentTransferItem()
{
    return mCurrentTransferItem;
}

void GuiBehind::setCurrentTransferItem(const QString &item)
{
    if (item == mCurrentTransferItem) return;
    mCurrentTransferItem = item;
    emit currentTransferItemChanged();
}

QString GuiBehind::textSnippetBuddy()
{
    return mTextSnippetBuddy;
}

void GuiBehind::setTextSnippetBuddy(const QString &buddy)
{
    if (buddy == mTextSnippetBuddy) return;
    mTextSnippetBuddy = buddy;
    emit textSnippetBuddyChanged();
}

QString GuiBehind::textSnippet()
{
    return mTextSnippet;
}

void GuiBehind::setTextSnippet(const QString &text)
{
    if (text == mTextSnippet) return;
    mTextSnippet = text;
    emit textSnippetChanged();
}

bool GuiBehind::textSnippetSending()
{
    return mTextSnippetSending;
}

void GuiBehind::setTextSnippetSending(bool sending)
{
    if (sending == mTextSnippetSending) return;
    mTextSnippetSending = sending;
    emit textSnippetSendingChanged();
}

QString GuiBehind::destPath()
{
    return gSettings->destPath();
}

void GuiBehind::setDestPath(const QString &path)
{
    gSettings->saveDestPath(path);
    emit destPathChanged();
}

bool GuiBehind::currentTransferSending()
{
    return mCurrentTransferSending;
}

void GuiBehind::setCurrentTransferSending(bool sending)
{
    if (sending == mCurrentTransferSending) return;
    mCurrentTransferSending = sending;
    emit currentTransferSendingChanged();
}

bool GuiBehind::clipboardTextAvailable()
{
    return mClipboardTextAvailable;
}

QString GuiBehind::remoteDestinationAddress()
{
    return mRemoteDestinationAddress;
}

void GuiBehind::setRemoteDestinationAddress(const QString &address)
{
    if (address == mRemoteDestinationAddress) return;
    mRemoteDestinationAddress = address;
    emit remoteDestinationAddressChanged();
}

QString GuiBehind::overlayState()
{
    return mOverlayState;
}

void GuiBehind::setOverlayState(const QString &state)
{
    if (state == mOverlayState) return;
    mOverlayState = state;
    emit overlayStateChanged();
}

QString GuiBehind::messagePageText()
{
    return mMessagePageText;
}

void GuiBehind::setMessagePageText(const QString &message)
{
    if (message == mMessagePageText) return;
    mMessagePageText = message;
    emit messagePageTextChanged();
}

QString GuiBehind::messagePageTitle()
{
    return mMessagePageTitle;
}

void GuiBehind::setMessagePageTitle(const QString &title)
{
    if (title == mMessagePageTitle) return;
    mMessagePageTitle = title;
    emit messagePageTitleChanged();
}

QString GuiBehind::messagePageBackState()
{
    return mMessagePageBackState;
}

void GuiBehind::setMessagePageBackState(const QString &state)
{
    if (state == mMessagePageBackState) return;
    mMessagePageBackState = state;
    emit messagePageBackStateChanged();
}

bool GuiBehind::showTermsOnStart()
{
    return gSettings->showTermsOnStart();
}

void GuiBehind::setShowTermsOnStart(bool show)
{
    gSettings->saveShowTermsOnStart(show);
    emit showTermsOnStartChanged();
    if (show == false) {
        initialize();
    }
}

bool GuiBehind::showUpdateBanner()
{
    return mShowUpdateBanner;
}

void GuiBehind::setShowUpdateBanner(bool show)
{
    mShowUpdateBanner = show;
    emit showUpdateBannerChanged();
}

QString GuiBehind::latestVersion() {
    return mLatestVersion;
}

void GuiBehind::setLatestVersion(const QString &version) {
    mLatestVersion = version;
    emit latestVersionChanged();
}

void GuiBehind::setBuddyName(const QString &name)
{
    gSettings->saveBuddyName(QString(name).replace(' ', ""));
    mDuktoProtocol.updateBuddy();
    mBuddiesList.updateMeElement();
    emit buddyNameChanged();
}

QString GuiBehind::buddyName()
{
    return Platform::getUsername();
}

QString GuiBehind::buddyAvatar() {
    QString path = Platform::getAvatarPath();
    if (path.isEmpty()) {
        return mBuddiesList.getMeGenericAvatar();
    } else {
        static int seq = 0;
        QUrl url = QUrl::fromLocalFile(path);
        // force update with a different url each time
        url.setQuery("a=" + QString::number(seq++));
        return url.toString(QUrl::FullyEncoded);
    }
}

bool GuiBehind::canShowNotification(bool show) {
#ifdef Q_OS_ANDROID
    bool explicitly;
    if (show && AndroidNotification::hasPermission(&explicitly) == false) {
        if (AndroidNotification::grantPermission() == false) {
            if (explicitly) {
                AndroidAppSettings::openDetailsPage();
            }
            return false;
        }
    }
#else
    Q_UNUSED(show)
#endif
    return true;
}

void GuiBehind::setClipboardText(const QString &text) {
    QApplication::clipboard()->setText(text);
}

void GuiBehind::setShowNotification(bool show) {
    gSettings->saveNotificationEnabled(show);
    emit showNotificationChanged();
}

bool GuiBehind::showNotification() {
    bool v = gSettings->notificationEnabled();
#ifdef Q_OS_ANDROID
    if (v) {
        bool explicitly;
        v = AndroidNotification::hasPermission(&explicitly);
    }
#endif
    return v;
}

void GuiBehind::setCloseToTray(bool enabled) {
    gSettings->saveCloseToTrayEnabled(enabled);
    emit closeToTrayChanged();
}

bool GuiBehind::closeToTray() {
    return gSettings->closeToTrayEnabled();
}

void GuiBehind::setAlwaysOnTop(bool enabled) {
    if (enabled == gSettings->alwaysOnTop()) return;
    gSettings->saveAlwaysOnTop(enabled);
#ifdef DESKTOP_APP
    if (mView != nullptr) {
        // Changing window flags hides the window: restore it in place
        const QByteArray geometry = mView->saveGeometry();
        const bool wasVisible = mView->isVisible();
        mView->setWindowFlag(Qt::WindowStaysOnTopHint, enabled);
        mView->restoreGeometry(geometry);
        if (wasVisible) {
            mView->show();
            mView->raise();
            mView->activateWindow();
        }
    }
#endif
    emit alwaysOnTopChanged();
}

bool GuiBehind::alwaysOnTop() {
    return gSettings->alwaysOnTop();
}

// Peers in the list, without the "me" and "Connessione IP" entries
int GuiBehind::peerCount() {
    int n = mBuddiesList.rowCount();
    if (mBuddiesList.meItem() != nullptr) n--;
    if (mBuddiesList.buddyByIp("IP") != nullptr) n--;
    return qMax(0, n);
}

QString GuiBehind::myName() {
    QStandardItem *me = mBuddiesList.meItem();
    if (me == nullptr) return QString();
    QString name = me->data(BuddyListItemModel::Username).toString();
    name.remove(QStringLiteral(" (tu)"));
    return name;
}

QString GuiBehind::myAddressLine() {
    QStandardItem *me = mBuddiesList.meItem();
    return me == nullptr ? QString() : me->data(BuddyListItemModel::System).toString();
}

QString GuiBehind::myAvatar() {
    QStandardItem *me = mBuddiesList.meItem();
    return me == nullptr ? QString() : me->data(BuddyListItemModel::Avatar).toString();
}

void GuiBehind::setAutoMode(bool enabled) {
    bool darkMode;
    if (enabled) {
        darkMode = Platform::isDarkTheme();
    } else {
        darkMode = gSettings->darkMode();
    }
    setThemeMode(darkMode);
    gSettings->saveAutoMode(enabled);
    emit autoModeChanged();
}

bool GuiBehind::autoMode() {
    return gSettings->autoMode();
}

void GuiBehind::setDarkMode(bool darkMode) {
    if (gSettings->autoMode()) {
        return;
    }
    setThemeMode(darkMode);
    gSettings->saveDarkMode(darkMode);
    emit darkModeChanged();
}

bool GuiBehind::darkMode() {
    return gSettings->darkMode();
}

#ifdef UPDATER
void GuiBehind::setAutoCheck(bool enabled) {
    gSettings->saveAutoCheckUpdates(enabled);
    emit autoCheckChanged();
    if (enabled) {
        checkUpdates(true);
    }
}

bool GuiBehind::autoCheck() {
    return gSettings->autoCheckUpdates();
}
#endif

void GuiBehind::setInitError(const QString &error, const QString &action) {
    if (error != mInitError) {
        mInitError = error;
        emit initErrorChanged();
    }
    if (action != mInitErrorAction) {
        mInitErrorAction = action;
        emit initErrorActionChanged();
    }
}

QString GuiBehind::initError() {
    return mInitError;
}

QString GuiBehind::initErrorAction() {
    return mInitErrorAction;
}

void GuiBehind::updateScreenPadding() {
    QMargins m;
#ifdef Q_OS_ANDROID
    m = AndroidScreenArea::getMargins();
#else
    m = QMargins(0, 0, 0, 0);
#endif
    if (m != mScreenPadding) {
        mScreenPadding = m;
        emit screenPaddingChanged();
    }
}

QMargins GuiBehind::screenPadding() {
    return mScreenPadding;
}

bool GuiBehind::isDesktopApp() {
#ifdef DESKTOP_APP
    return true;
#else
    return false;
#endif
}

bool GuiBehind::hasUpdater() {
#ifdef UPDATER
    return true;
#else
    return false;
#endif
}

bool GuiBehind::testFolder(const QString &dir) {
#ifdef Q_OS_ANDROID
    if (AndroidStorage::hasUriPermission(dir) == false) {
        return false;
    }
    if (AndroidStorage::isDir(AndroidStorage::parseUri(dir)) == false) {
        return false;
    }
#else
    QDir d(dir);
    if (d.exists() == false && d.mkpath(dir) == false) {
        return false;
    }
    QTemporaryFile tempFile(d.filePath("XXXXXX"));
    if (tempFile.open() == false) {
        return false;
    }
    tempFile.close();
    tempFile.remove();
#endif
    return true;
}

void GuiBehind::initialize() {
    QString destDir = gSettings->destPath();
    if (destDir.isEmpty()) {
        setInitError(QStringLiteral("The directory for received files hasn't been specified."), QStringLiteral("Choose a directory"));
        return;
    }
    if (testFolder(destDir) == false) {
#ifdef Q_OS_ANDROID
        setInitError(QStringLiteral("The directory for received files is inaccessible."), QStringLiteral("Choose another directory"));
        return;
#else
        setInitError(QStringLiteral("The directory %1 is inaccessible.").arg(destDir), QStringLiteral("Choose another directory"));
        return;
#endif
    }
    QString error;
    if (mDuktoProtocol.setupUdpServer(NETWORK_PORT, error) == false) {
        mDuktoProtocol.closeServers();
        setInitError(error);
        return;
    }
    if (mDuktoProtocol.setupTcpServer(NETWORK_PORT, error) == false) {
        mDuktoProtocol.closeServers();
        setInitError(error);
        return;
    }
    setInitError(QString(""));
    // Say "hello"
    discoveryNeighbors();
    mPeriodicHelloTimer->start();
    mShowBackTimer->start();

#ifdef UPDATER
    if (gSettings->autoCheckUpdates()) {
        checkUpdates(false);
    }
#endif
}

void GuiBehind::reinitialize(const QString &action) {
    if (action == QStringLiteral("Choose a directory") || action == QStringLiteral("Choose another directory")) {
        changeDestinationFolder();
    }
    initialize();
}


void GuiBehind::refreshNeighbors() {
    mBuddiesList.clearBuddies();
    mBuddiesList.refreshMeSubtitle();
    discoveryNeighbors();
}

void GuiBehind::pasteDestinationIp() {
    QString text = QApplication::clipboard()->text();
    if (text.isEmpty() == false) {
        setRemoteDestinationAddress(text);
    }
}

void GuiBehind::showProfilePage() {
    if (isBusy()) return;
    emit gotoProfilePage();
}

void GuiBehind::selectAvatar() {
#ifdef Q_OS_ANDROID
    // Qt use QUrl::toString(QUrl::PrettyDecoded) to convert QUrl to QString in
    // QFileDialog::getOpenFileName's internal implementation. Some characters
    // like spaces will be wrongly decoded
    const QUrl url = QFileDialog::getOpenFileUrl(mView, QStringLiteral("Select an image"));
    if (url.isEmpty()) {
        return;
    }
    QString file = url.toString(QUrl::FullyEncoded);
#else
    QString file = QFileDialog::getOpenFileName(mView, QStringLiteral("Select an image"), QString(), QStringLiteral("Images (*.bmp *.jpg *.jpeg *.png);;All Files (*)"));
    if (file.isEmpty()) {
        return;
    }
#endif
    QImage image(file);
    if (image.isNull()) {
        return;
    }
    image = image.scaled(64, 64);
#if QT_VERSION >= QT_VERSION_CHECK(5, 4, 0)
    QDir dir(QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation));
#else
    QDir dir(QStandardPaths::writableLocation(QStandardPaths::DataLocation));
#endif
    dir.mkpath(dir.path());
    if (image.save(dir.filePath("avatar.png"), "png") == false) {
        return;
    }
    mBuddiesList.updateMeElement();
    mMiniWebServer->restart();
    mDuktoProtocol.updateBuddy();
    emit buddyAvatarChanged();
}

void GuiBehind::resetBuddy() {
#if QT_VERSION >= QT_VERSION_CHECK(5, 4, 0)
    QDir dir(QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation));
#else
    QDir dir(QStandardPaths::writableLocation(QStandardPaths::DataLocation));
#endif
    QFile::remove(dir.filePath("avatar.png"));
    mMiniWebServer->restart();
    gSettings->saveBuddyName("");
    mBuddiesList.updateMeElement();
    mDuktoProtocol.updateBuddy();
    emit buddyAvatarChanged();
    emit buddyNameChanged();
}

QString GuiBehind::terms() {
    QFile f(":/LICENSE.txt");
    if (f.open(QFile::ReadOnly | QFile::Text)) {
        return QString::fromUtf8(f.readAll());
    }
    return "";
}

QString GuiBehind::version() {
    return QLatin1String(VERSION_TEXT);
}

void GuiBehind::updateColorScheme(bool systemDarkMode) {
    if (gSettings->autoMode() == false) {
        return;
    }
    if (systemDarkMode != mTheme.darkMode()) {
        setThemeMode(systemDarkMode);
    }
}

void GuiBehind::setThemeMode(bool darkMode) {
    mTheme.setDarkMode(darkMode);
#ifdef Q_OS_WIN
    if (mView != nullptr) {
        QWindow *win = mView->windowHandle();
        if (win != nullptr) {
            Platform::setNonClientAreaMode(win, darkMode);
        }
    }
#elif defined(Q_OS_ANDROID)
    Platform::setNonClientAreaMode(nullptr, darkMode);
#endif
}

#ifdef UPDATER
void GuiBehind::checkUpdates(bool forceCheck) {
    if (forceCheck == false) {
        QDate date = gSettings->checkDate();
        if (date.isValid() && date.addDays(1) > QDate::currentDate()) {
            return;
        }
    }
    // Enqueue check for updates
    QThread *checkerThread = new QThread();
    UpdatesChecker *checker = new UpdatesChecker();
    checker->moveToThread(checkerThread);
    connect(checkerThread, &QThread::started, checker, &UpdatesChecker::check);
    connect(checker, &UpdatesChecker::checkEnd, checker, &UpdatesChecker::deleteLater);
    connect(checker, &UpdatesChecker::checkEnd, this, [](bool success){ if (success) { gSettings->saveCheckDate(); } });
    connect(checker, &UpdatesChecker::destroyed, checkerThread, &QThread::quit);
    connect(checkerThread, &QThread::finished, checkerThread, &QThread::deleteLater);
    connect(checker, &UpdatesChecker::updatesAvailable, this, &GuiBehind::showUpdatesMessage, Qt::QueuedConnection);
#if QT_VERSION >= QT_VERSION_CHECK(5, 4, 0)
    QTimer::singleShot(2000, [checkerThread](){
        checkerThread->start();
    });
#else
    QTimer::singleShot(2000, checkerThread, SLOT(start()));
#endif
}
#endif

void GuiBehind::appStateHandler(Qt::ApplicationState state) {
    bool blockActivity = (state == Qt::ApplicationSuspended || state == Qt::ApplicationHidden);
    mView->setContentUpdates(!blockActivity);
    mDuktoProtocol.blockInbound(blockActivity);
    mMiniWebServer->blockInbound(blockActivity);
    if (blockActivity) {
        mPeriodicHelloTimer->stop();
        mShowBackTimer->stop();
    } else {
        mPeriodicHelloTimer->start();
        mShowBackTimer->start();
    }
#ifdef Q_OS_ANDROID
    if (blockActivity) {
        if (overlayState() == "progress") {
            if (mWakeLock == nullptr) {
                mWakeLock = new AndroidWakeLock();
            }
            mWakeLock->acquire();
        }
    } else {
        if (mWakeLock != nullptr) {
            delete mWakeLock;
            mWakeLock = nullptr;
        }
    }
#endif
}

