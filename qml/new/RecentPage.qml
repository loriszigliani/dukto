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

// Received items, newest first, grouped by day. Click opens; the folder
// button reveals the file in Finder / Explorer.
Item {
    id: recentPage
    clip: true

    signal showText();

    // Empty state
    Column {
        visible: recentList.count === 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 20
        anchors.topMargin: 28
        spacing: 10

        Rectangle {
            width: 48
            height: 48
            radius: 14
            color: theme.darkerBgColor
            Icon {
                anchors.centerIn: parent
                name: "inbox"
                size: 24
                color: theme.textColor
            }
        }
        SText {
            width: parent.width
            text: "Niente di ricevuto per ora"
            font.pixelSize: 17
            font.family: duktofont.name
            color: theme.textColor
        }
        SText {
            width: parent.width
            text: "File, cartelle e testi che ricevi compaiono qui."
            wrapMode: Text.WordWrap
            font.pixelSize: 13
            color: theme.dimmedTextColor
        }
    }

    ListView {
        id: recentList
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 12
        clip: true
        model: recentListData
        section.property: "day"
        // "yyyy-MM-dd" -> "Oggi" / "Ieri" / "12 dicembre 2026", checked when shown
        function dayLabel(iso) {
            const d = new Date(iso + "T00:00:00");
            const today = new Date(); today.setHours(0, 0, 0, 0);
            const diff = Math.round((today - d) / 86400000);
            if (diff === 0) return "Oggi";
            if (diff === 1) return "Ieri";
            const months = ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio",
                            "agosto", "settembre", "ottobre", "novembre", "dicembre"];
            return d.getDate() + " " + months[d.getMonth()] + " " + d.getFullYear();
        }
        section.delegate: Item {
            width: ListView.view.width
            height: 32
            SText {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 6
                text: recentList.dayLabel(section)
                font.pixelSize: 12
                color: theme.dimmedTextColor
            }
        }

        delegate: Item {
            id: row
            width: ListView.view.width
            height: 60
            readonly property bool isText: type === "text"
            readonly property string iconName: isText ? "message" : (type === "file" ? "file" : "folder")

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: -8
                radius: 8
                color: rowMouse.containsMouse ? theme.darkerBgColor : "transparent"
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (row.isText)
                        guiBehind.showTextSnippet(value, sender);
                    else
                        guiBehind.openFile(value);
                }
            }

            Rectangle {
                id: typeBadge
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 36
                radius: 10
                color: theme.darkerBgColor
                Icon {
                    anchors.centerIn: parent
                    name: row.iconName
                    size: 18
                    color: theme.textColor
                }
            }

            SText {
                id: nameText
                anchors.left: typeBadge.right
                anchors.leftMargin: 12
                anchors.right: revealButton.left
                anchors.rightMargin: 8
                anchors.bottom: parent.verticalCenter
                anchors.bottomMargin: 1
                text: row.isText ? "Testo" : name.replace(/ \([^()]*\)$/, "")
                elide: Text.ElideMiddle
                font.pixelSize: 14
                color: theme.textColor
            }
            SText {
                anchors.left: nameText.left
                anchors.right: nameText.right
                anchors.top: parent.verticalCenter
                anchors.topMargin: 2
                text: "da " + sender + " · " + time + (size !== "" && !row.isText ? " · " + size : "")
                elide: Text.ElideRight
                font.pixelSize: 12
                color: theme.dimmedTextColor
            }

            // reveal in folder (files and folders only)
            Rectangle {
                id: revealButton
                visible: !row.isText && guiBehind.isDesktopApp()
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? 32 : 0
                height: 32
                radius: 8
                color: revealMouse.containsMouse ? theme.lighterBgColor : "transparent"
                border.width: revealMouse.containsMouse ? 1 : 0
                border.color: theme.borderColor
                Icon {
                    anchors.centerIn: parent
                    name: "folder-search"
                    size: 18
                    color: theme.textColor
                }
                MouseArea {
                    id: revealMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: guiBehind.showInFolder(value)
                }
            }

            Rectangle {
                anchors.left: nameText.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: theme.borderColor
            }
        }
    }
}
