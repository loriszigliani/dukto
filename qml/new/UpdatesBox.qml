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

import QtQuick 2.14

// New-version card, bottom right: "Aggiorna" downloads and restarts,
// "Più tardi" hides it until the next check. Errors offer the release page.
Rectangle {
    id: box
    readonly property string st: guiBehind.updateState
    readonly property bool shown: guiBehind.showUpdateBanner && st !== ""
        && ["termspage", "initerr"].indexOf(guiBehind.overlayState) < 0

    width: Math.min(parent.width - 32, 340)
    height: content.height + 32
    radius: 12
    color: theme.lighterBgColor
    border.color: theme.borderColor
    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 180 } }

    // swallow clicks so they don't reach the page below
    MouseArea { anchors.fill: parent }

    Column {
        id: content
        x: 16
        y: 16
        width: parent.width - 32
        spacing: 10

        Row {
            spacing: 10
            Rectangle {
                width: 32
                height: 32
                radius: 9
                color: box.st === "error" ? "#d63939" : theme.themeColor
                Icon {
                    anchors.centerIn: parent
                    name: box.st === "error" ? "alert-circle" : "download"
                    size: 18
                    color: "#ffffff"
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: content.width - 42
                SText {
                    width: parent.width
                    text: box.st === "downloading" ? "Scarico LanBucket " + guiBehind.latestVersion + "…"
                        : box.st === "error" ? "Aggiornamento non riuscito"
                        : "LanBucket " + guiBehind.latestVersion + " disponibile"
                    font.pixelSize: 15
                    font.family: duktofont.name
                    elide: Text.ElideRight
                    color: theme.textColor
                }
                SText {
                    width: parent.width
                    text: box.st === "downloading" ? "L'app si riavvia da sola alla fine."
                        : box.st === "error" ? guiBehind.updateError
                        : "Si installa e si riavvia in pochi secondi."
                    wrapMode: Text.WordWrap
                    font.pixelSize: 12
                    color: theme.dimmedTextColor
                }
            }
        }

        // download progress
        Rectangle {
            visible: box.st === "downloading"
            width: parent.width
            height: 6
            radius: 3
            color: theme.darkerBgColor
            Rectangle {
                width: parent.width * Math.max(0.02, guiBehind.updateProgress)
                height: parent.height
                radius: 3
                color: theme.themeColor
                Behavior on width { NumberAnimation { duration: 180 } }
            }
        }

        Row {
            visible: box.st !== "downloading"
            spacing: 8
            anchors.right: parent.right
            ButtonDark {
                width: 110
                label: "Più tardi"
                onClicked: guiBehind.dismissUpdate()
            }
            ButtonDark {
                width: 150
                primary: true
                icon: box.st === "error" ? "external-link" : "download"
                label: box.st === "error" ? "Apri pagina" : "Aggiorna"
                onClicked: box.st === "error" ? guiBehind.openUpdatePage() : guiBehind.installUpdate()
            }
        }
    }
}
