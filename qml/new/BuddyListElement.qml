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

// Device card: avatar (photo or device icon + OS badge), name, "HOSTNAME · IP".
// Real devices are drop targets: dropping files on the card sends them there.
Item {
    id: card
    width: parent == null ? 0 : parent.width
    // rowStyle: compact row of the devices column (me and IP entries live in its footer)
    property bool rowStyle: false
    readonly property bool hiddenRow: rowStyle && (isMe || isIpEntry)
    visible: !hiddenRow
    // card grows when the subtitle wraps (e.g. own card with several IPs)
    height: hiddenRow ? 0 : (rowStyle ? 60 : Math.max(76, buddyUsernameText.height + 4 + buddySystemText.height + 28))
    readonly property color purple: theme.themeColor
    readonly property bool selected: rowStyle && destinationBuddy.ip === buddyIp
        && (["send", "showtext", "message"].indexOf(guiBehind.overlayState) >= 0
            || (guiBehind.overlayState === "progress" && guiBehind.currentTransferSending))

    property string buddyIp
    property alias buddyGeneric: genericHolder.genericSource
    property alias buddyAvatar: buddyAvatarImage.source
    property string buddyOsLogo
    property alias buddyUsername: buddyUsernameText.text
    property string buddySystem
    property string buddyPlatform
    property bool buddyShowBack: false

    readonly property bool isMe: buddyIp === ""
    readonly property bool isIpEntry: buddyIp === "IP" || (isStatic && buddyPlatform === "IP")
    // "-": read-only copy shown at the top of the send page
    readonly property bool isStatic: buddyIp === "-"
    readonly property bool dropTarget: !isMe && !isIpEntry && !isStatic
    property bool dropHover: false

    readonly property string platformLower: buddyPlatform.toLowerCase()
    readonly property string deviceIcon: isIpEntry ? "world"
        : ((platformLower === "android" || platformLower === "ios" || platformLower === "symbian"
            || platformLower === "blackberry" || platformLower === "windowsphone") ? "device-mobile" : "device-desktop")
    readonly property string osIcon: platformLower === "windows" ? "brand-windows"
        : (platformLower === "macintosh" || platformLower === "ios") ? "brand-apple"
        : platformLower === "android" ? "brand-android"
        : platformLower === "linux" ? "brand-ubuntu" : ""

    readonly property color cardColor: rowStyle
        ? (dropHover ? Qt.rgba(purple.r, purple.g, purple.b, 0.14)
           : selected ? Qt.rgba(purple.r, purple.g, purple.b, 0.08)
           : (cardMouse.containsMouse ? theme.darkerBgColor : "transparent"))
        : dropHover ? theme.lighterBgColor
        : (cardMouse.containsMouse && !isMe && !isStatic ? theme.lighterBgColor : (isMe ? "transparent" : theme.bgColor))

    Rectangle {
        id: bg
        anchors.fill: parent
        anchors.rightMargin: card.rowStyle ? 12 : 16
        anchors.leftMargin: card.rowStyle ? -8 : 0
        radius: card.rowStyle ? 8 : 14
        color: card.cardColor
        border.width: card.rowStyle ? (card.dropHover ? 1.5 : 0) : (card.dropHover ? 2 : 1)
        border.color: card.dropHover ? theme.themeColor
                     : (card.isMe ? "transparent" : theme.borderColor)
        Behavior on color { ColorAnimation { duration: 150 } }

        // Avatar
        Item {
            id: avatar
            anchors.left: parent.left
            anchors.leftMargin: card.rowStyle ? 8 : 14
            anchors.verticalCenter: parent.verticalCenter
            width: card.rowStyle ? 36 : 48
            height: width

            Rectangle {
                id: genericHolder
                property string genericSource
                anchors.fill: parent
                radius: card.rowStyle ? 10 : 12
                color: card.isIpEntry || card.dropHover ? theme.themeColor : theme.darkerBgColor
                visible: buddyAvatarImage.status !== Image.Ready || card.isIpEntry
                Icon {
                    anchors.centerIn: parent
                    name: card.dropHover ? "upload" : card.deviceIcon
                    size: card.rowStyle ? 20 : 24
                    color: card.isIpEntry || card.dropHover ? "#ffffff" : theme.textColor
                }
            }

            Image {
                id: buddyAvatarImage
                anchors.fill: parent
                smooth: true
                cache: false
                fillMode: Image.PreserveAspectCrop
                visible: status === Image.Ready && !card.isIpEntry
            }
            // rounds the photo corners by painting the card color over them
            Rectangle {
                visible: buddyAvatarImage.visible
                anchors.centerIn: parent
                width: parent.width + 8
                height: parent.height + 8
                radius: card.rowStyle ? 13 : 16
                color: "transparent"
                border.width: 4
                border.color: card.isMe ? theme.bgColor : bg.color
            }

            // OS badge
            Rectangle {
                visible: card.osIcon !== "" && !card.dropHover
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: -5
                anchors.bottomMargin: -5
                width: card.rowStyle ? 17 : 20
                height: width
                radius: width / 2
                color: theme.lighterBgColor
                border.color: theme.borderColor
                Icon {
                    anchors.centerIn: parent
                    name: card.osIcon
                    size: card.rowStyle ? 11 : 13
                    color: theme.textColor
                }
            }
        }

        SText {
            id: buddyUsernameText
            anchors.left: avatar.right
            anchors.leftMargin: card.rowStyle ? 12 : 14
            anchors.right: card.isMe || card.isStatic ? parent.right : (card.rowStyle ? onlineDot.left : chevron.left)
            anchors.rightMargin: card.isMe || card.isStatic ? 14 : 8
            anchors.top: parent.top
            anchors.topMargin: Math.max(0, (parent.height - height - 4 - buddySystemText.height) / 2)
            font.pixelSize: card.rowStyle ? 15 : 17
            font.family: duktofont.name
            elide: Text.ElideRight
            color: card.selected ? theme.themeColor : theme.textColor
        }
        SText {
            id: buddySystemText
            visible: !card.dropHover
            // rows: IP first so it is never cut ("192.168.8.115 · WORKSTATION01")
            text: card.rowStyle ? card.buddySystem.split(" · ").reverse().join(" · ") : card.buddySystem
            anchors.left: buddyUsernameText.left
            anchors.right: buddyUsernameText.right
            anchors.top: buddyUsernameText.bottom
            anchors.topMargin: 4
            wrapMode: card.rowStyle ? Text.NoWrap : Text.WordWrap
            maximumLineCount: card.rowStyle ? 1 : 2
            elide: Text.ElideRight
            font.pixelSize: card.rowStyle ? 12 : 13
            color: theme.dimmedTextColor
        }
        SText {
            visible: card.dropHover
            anchors.left: buddyUsernameText.left
            anchors.top: buddyUsernameText.bottom
            anchors.topMargin: 4
            text: "Rilascia per inviare"
            font.pixelSize: 13
            color: theme.themeColor
        }

        // "in rete" dot
        Rectangle {
            id: onlineDot
            visible: card.rowStyle
            anchors.right: chevron.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: "#1d9e75"
        }

        Icon {
            id: chevron
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            name: card.isMe || card.isStatic ? "" : "chevron-right"
            size: 16
            color: theme.dimmedTextColor
        }
    }

    // row separator (devices column)
    Rectangle {
        visible: card.rowStyle && !card.selected && !card.dropHover
        anchors.left: parent.left
        anchors.leftMargin: 48
        anchors.right: bg.right
        anchors.bottom: parent.bottom
        height: 1
        color: theme.borderColor
    }

    DropArea {
        anchors.fill: bg
        enabled: !card.isStatic
        onEntered: function(drag) {
            if (guiBehind.canSendToDevice() && drag.hasUrls) {
                drag.accept(Qt.CopyAction);
                card.dropHover = card.dropTarget;
            } else {
                drag.accepted = false;
            }
        }
        onExited: card.dropHover = false
        onDropped: function(drop) {
            card.dropHover = false;
            if (!guiBehind.canSendToDevice() || !drop.hasUrls)
                return;
            drop.accept(Qt.CopyAction);
            if (card.dropTarget)
                guiBehind.sendFilesTo(card.buddyIp, drop.urls);
            else
                dropHint.show();   // own card / "Connessione IP": not a destination
        }
    }

    MouseArea {
        id: cardMouse
        anchors.fill: bg
        hoverEnabled: true
        enabled: !card.isStatic
        cursorShape: containsMouse ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (!card.isMe)
                guiBehind.showSendPage(buddyIp)
            else
                guiBehind.showProfilePage()
        }
    }

    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { NumberAnimation { duration: 250 } }
}
