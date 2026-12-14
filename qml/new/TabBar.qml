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

// In Show header: logo + action icons; section title below (with back arrow off the main list)
Item {
    id: tabBar
    height: 100
    state: "buddies"

    signal clicked(string tab)
    signal settingsClicked()

    readonly property bool darkBg: theme.bgColor === "#161616"

    function select(tab) {
        tabBar.state = tab;
        tabBar.clicked(tab);
    }

    Image {
        id: brandLogo
        anchors.left: parent.left
        anchors.leftMargin: 18
        anchors.top: parent.top
        anchors.topMargin: 14
        height: 34
        fillMode: Image.PreserveAspectFit
        sourceSize.height: 136
        smooth: true
        source: tabBar.darkBg ? "InShowLogoWhite.svg" : "InShowLogo.svg"
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: brandLogo.verticalCenter
        spacing: 2

        Repeater {
            model: [
                { key: "received", icon: "inbox", tip: "Ricevuti" },
                { key: "recent", icon: "history", tip: "Recenti" },
                { key: "settings", icon: "settings", tip: "Impostazioni" }
            ]
            delegate: Rectangle {
                width: 36
                height: 36
                radius: 10
                readonly property bool active: tabBar.state === modelData.key
                color: active ? theme.lighterBgColor
                              : (iconMouse.containsMouse ? theme.darkerBgColor : "transparent")
                border.color: active ? theme.borderColor : "transparent"
                visible: modelData.key !== "received" || guiBehind.isDesktopApp()

                Icon {
                    anchors.centerIn: parent
                    name: modelData.icon
                    size: 21
                    color: parent.active ? theme.themeColor : theme.textColor
                }

                MouseArea {
                    id: iconMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: containsMouse ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (modelData.key === "received")
                            guiBehind.openDestinationFolder();
                        else if (modelData.key === "settings")
                            tabBar.settingsClicked();
                        else
                            tabBar.select(tabBar.state === modelData.key ? "buddies" : modelData.key);
                    }
                }
            }
        }
    }

    Item {
        id: titleRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: divider.top
        anchors.leftMargin: 14
        height: 40

        Icon {
            id: backArrow
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            name: "arrow-left"
            size: 20
            width: tabBar.state === "buddies" ? 0 : 26
            visible: tabBar.state !== "buddies"
            color: backMouse.containsMouse ? theme.themeColor : theme.textColor
            MouseArea {
                id: backMouse
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tabBar.select("buddies")
            }
        }

        SText {
            anchors.left: backArrow.right
            anchors.leftMargin: tabBar.state === "buddies" ? 6 : 4
            anchors.verticalCenter: parent.verticalCenter
            text: tabBar.state === "recent" ? "Recenti" : (tabBar.state === "about" ? "Info" : "Dispositivi")
            font.family: duktofont.name
            font.pixelSize: 20
            color: theme.textColor
        }
    }

    Rectangle {
        id: divider
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: theme.borderColor
    }
}
