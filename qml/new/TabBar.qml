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

// In Show header: brand logo + flat tabs with accent underline
Item {
    id: tabBar
    height: 104
    state: "buddies"

    signal clicked(string tab)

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
        anchors.topMargin: 12
        height: 40
        fillMode: Image.PreserveAspectFit
        sourceSize.height: 160
        smooth: true
        source: tabBar.darkBg ? "InShowLogoWhite.svg" : "InShowLogo.svg"
    }

    SText {
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: brandLogo.verticalCenter
        text: "dukto"
        font.family: duktofont.name
        font.pixelSize: 15
        font.letterSpacing: 1
        color: theme.dimmedTextColor
    }

    Row {
        id: tabsRow
        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.bottom: divider.top
        spacing: 26

        Repeater {
            model: [
                { key: "buddies", label: "Dispositivi" },
                { key: "recent", label: "Recenti" },
                { key: "about", label: "Info" }
            ]
            delegate: Item {
                width: tabLabel.implicitWidth
                height: 38
                readonly property bool active: tabBar.state === modelData.key

                SText {
                    id: tabLabel
                    anchors.top: parent.top
                    text: modelData.label
                    font.family: duktofont.name
                    font.pixelSize: 19
                    color: parent.active ? theme.textColor
                                         : (tabMouse.containsMouse ? theme.themeColor : theme.inactiveTextColor)
                    Behavior on color { ColorAnimation { duration: 200 } }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    height: 3
                    radius: 1.5
                    width: parent.active ? parent.width : 0
                    color: theme.themeColor
                    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                }

                MouseArea {
                    id: tabMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: containsMouse ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: tabBar.select(modelData.key)
                }
            }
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
