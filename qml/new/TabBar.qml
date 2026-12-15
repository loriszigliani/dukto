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

    property bool wide: false
    property int leftWidth: width
    readonly property int topHeight: 58   // logo + action buttons; the title row sits below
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
        anchors.leftMargin: 20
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
        anchors.rightMargin: 14
        anchors.verticalCenter: brandLogo.verticalCenter
        spacing: 2

        Repeater {
            model: [
                { key: "pin", icon: "pin", tip: "Sempre in primo piano" },
                { key: "received", icon: "inbox", tip: "Apri cartella ricevuti" },
                { key: "recent", icon: "history", tip: "Recenti" },
                { key: "settings", icon: "settings", tip: "Impostazioni" }
            ]
            delegate: Rectangle {
                width: 36
                height: 36
                radius: 10
                readonly property bool active: modelData.key === "pin" ? guiBehind.alwaysOnTop
                                                                     : tabBar.state === modelData.key
                color: active ? theme.lighterBgColor
                              : (iconMouse.containsMouse ? theme.darkerBgColor : "transparent")
                border.color: active ? theme.borderColor : "transparent"
                visible: (modelData.key !== "received" && modelData.key !== "pin") || guiBehind.isDesktopApp()

                Timer {
                    id: tipTimer
                    interval: 450
                    onTriggered: tip.visible = true
                }
                // Hover hint: icon-only buttons need a label
                Rectangle {
                    id: tip
                    visible: false
                    z: 50
                    anchors.top: parent.bottom
                    anchors.topMargin: 6
                    anchors.right: parent.right
                    width: tipText.implicitWidth + 16
                    height: 26
                    radius: 6
                    color: theme.textColor
                    SText {
                        id: tipText
                        anchors.centerIn: parent
                        text: modelData.key === "pin" && guiBehind.alwaysOnTop ? "Primo piano attivo" : modelData.tip
                        font.pixelSize: 12
                        color: theme.bgColor
                    }
                }
                Icon {
                    anchors.centerIn: parent
                    name: modelData.key === "pin" && parent.active ? "pinned" : modelData.icon
                    size: 21
                    color: parent.active ? theme.themeColor : theme.textColor
                }

                MouseArea {
                    id: iconMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onContainsMouseChanged: if (containsMouse) tipTimer.restart(); else { tipTimer.stop(); tip.visible = false; }
                    cursorShape: containsMouse ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (modelData.key === "pin")
                            guiBehind.alwaysOnTop = !guiBehind.alwaysOnTop;
                        else if (modelData.key === "received")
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

    // Title row. Narrow: one title (with back arrow off the main list).
    // Wide: "Dispositivi" over the left column, the right pane's title over the right.
    Item {
        id: titleRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: divider.top
        anchors.bottomMargin: 2
        height: 40

        readonly property string paneTitle: tabBar.state === "about" ? "Info" : "Recenti"

        BackButton {
            id: backArrow
            x: tabBar.wide ? tabBar.leftWidth + 14 : 8
            anchors.verticalCenter: parent.verticalCenter
            visible: tabBar.wide ? tabBar.state === "about" : tabBar.state !== "buddies"
            width: visible ? 36 : 0
            MouseArea {
                anchors.fill: parent
                onClicked: tabBar.select("buddies")
            }
        }
        SText {
            visible: tabBar.wide
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            text: "Dispositivi"
            font.family: duktofont.name
            font.pixelSize: 20
            color: theme.textColor
        }
        SText {
            x: tabBar.wide ? (backArrow.visible ? backArrow.x + backArrow.width + 10 : tabBar.leftWidth + 20)
                           : (backArrow.visible ? backArrow.x + backArrow.width + 8 : 20)
            anchors.verticalCenter: parent.verticalCenter
            text: tabBar.wide ? titleRow.paneTitle
                              : (tabBar.state === "recent" ? "Recenti" : (tabBar.state === "about" ? "Info" : "Dispositivi"))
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
