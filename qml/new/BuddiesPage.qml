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

// Devices column: drop hint, "In rete · N", one row per device,
// empty-state help, and a footer with you and "Invia a indirizzo IP".
Item {
    id: page
    clip: true

    readonly property int peers: guiBehind.peerCount
    readonly property color purple: theme.themeColor

    // Drop hint / zone
    Rectangle {
        id: dropZone
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16
        anchors.topMargin: 8
        height: 56
        radius: 10
        color: zoneDrop.containsDrag ? Qt.rgba(page.purple.r, page.purple.g, page.purple.b, 0.10) : "transparent"
        border.width: 1.5
        border.color: zoneDrop.containsDrag ? theme.themeColor : theme.borderColor
        Behavior on color { ColorAnimation { duration: 150 } }

        // dashed look: short gaps painted over the border
        Repeater {
            model: Math.floor(dropZone.width / 14)
            Rectangle { x: 8 + index * 14; y: 0; width: 5; height: 1.5; color: theme.bgColor; visible: !zoneDrop.containsDrag }
        }
        Repeater {
            model: Math.floor(dropZone.width / 14)
            Rectangle { x: 8 + index * 14; y: dropZone.height - 1.5; width: 5; height: 1.5; color: theme.bgColor; visible: !zoneDrop.containsDrag }
        }

        Row {
            anchors.centerIn: parent
            spacing: 8
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "upload"
                size: 18
                color: zoneDrop.containsDrag ? theme.themeColor : theme.dimmedTextColor
            }
            SText {
                anchors.verticalCenter: parent.verticalCenter
                text: zoneDrop.containsDrag ? "Rilascia sopra un dispositivo" : "Trascina un file su un dispositivo"
                font.pixelSize: 13
                color: zoneDrop.containsDrag ? theme.themeColor : theme.dimmedTextColor
            }
        }

        DropArea {
            id: zoneDrop
            anchors.fill: parent
            onEntered: function(drag) {
                if (guiBehind.canSendToDevice() && drag.hasUrls) drag.accept(Qt.CopyAction);
                else drag.accepted = false;
            }
            onDropped: function(drop) {
                if (!drop.hasUrls || !guiBehind.canSendToDevice()) return;
                drop.accept(Qt.CopyAction);
                if (guiBehind.canAcceptDrop())
                    guiBehind.sendDroppedUrls(drop.urls);
                else
                    dropHint.show();
            }
        }
    }

    SText {
        id: countLabel
        anchors.top: dropZone.bottom
        anchors.topMargin: 14
        anchors.left: parent.left
        anchors.leftMargin: 20
        text: "In rete · " + page.peers
        font.pixelSize: 12
        color: theme.dimmedTextColor
    }

    SText {
        id: refreshLabel
        anchors.right: parent.right
        anchors.left: parent.left
        anchors.top: countLabel.bottom
        color: theme.dimmedTextColor
        wrapMode: Text.WordWrap
        text: "Aggiorna dispositivi"
        horizontalAlignment: Text.AlignHCenter
        visible: buddiesList.draggingVertically && buddiesList.contentY < -(height + 20)
        Connections {
            function onVisibleChanged() {
                // ListView's onFlickStarted event is not reliable
                if (!buddiesList.draggingVertically && buddiesList.contentY < -(refreshLabel.height + 20)) {
                    guiBehind.refreshNeighbors();
                }
            }
        }
    }

    ListView {
        id: buddiesList
        anchors.top: countLabel.bottom
        anchors.topMargin: 4
        anchors.bottom: footer.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 20
        anchors.rightMargin: 4
        clip: true
        model: buddiesListData
        delegate: BuddyListElement {
            rowStyle: true
            buddyIp: ip
            buddyAvatar: avatar
            buddyGeneric: generic
            buddyUsername: username
            buddySystem: system
            buddyOsLogo: oslogo
            buddyShowBack: showback
            buddyPlatform: platform
        }
    }

    // Nobody on the network yet
    Column {
        visible: page.peers === 0
        anchors.top: countLabel.bottom
        anchors.topMargin: 24
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 10

        SText {
            width: parent.width
            text: "Nessun dispositivo in rete"
            font.pixelSize: 15
            font.family: duktofont.name
            color: theme.textColor
        }
        Repeater {
            model: [
                "Collegati alla stessa rete degli altri computer.",
                "Apri LanBucket (o Dukto) anche sull'altro computer.",
                "Se non compare, consenti LanBucket nel firewall (porta 4644)."
            ]
            Row {
                width: parent.width
                spacing: 8
                Icon {
                    name: "check"
                    size: 15
                    color: theme.dimmedTextColor
                }
                SText {
                    width: parent.width - 23
                    text: modelData
                    wrapMode: Text.WordWrap
                    font.pixelSize: 13
                    color: theme.dimmedTextColor
                }
            }
        }
    }

    // Footer: you + send to an address
    Item {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 104

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: theme.borderColor
        }

        Rectangle {
            id: ipButton
            anchors.top: parent.top
            anchors.topMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            height: 40
            radius: 8
            color: ipMouse.containsMouse ? theme.darkerBgColor : "transparent"
            Icon {
                id: ipIcon
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                name: "world"
                size: 20
                color: theme.textColor
            }
            SText {
                anchors.left: ipIcon.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "Invia a indirizzo IP"
                font.pixelSize: 14
                color: theme.textColor
            }
            Icon {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                name: "chevron-right"
                size: 16
                color: theme.dimmedTextColor
            }
            MouseArea {
                id: ipMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: guiBehind.showSendPage("IP")
            }
        }

        Rectangle {
            anchors.top: ipButton.bottom
            anchors.topMargin: 4
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            height: 44
            radius: 8
            color: meMouse.containsMouse ? theme.darkerBgColor : "transparent"

            Rectangle {
                id: meAvatar
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                radius: 8
                color: theme.darkerBgColor
                clip: true
                Icon {
                    anchors.centerIn: parent
                    visible: meImage.status !== Image.Ready
                    name: "user"
                    size: 16
                    color: theme.textColor
                }
                Image {
                    id: meImage
                    anchors.fill: parent
                    source: guiBehind.myAvatar
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }
            }
            SText {
                id: meName
                anchors.left: meAvatar.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.bottom: parent.verticalCenter
                text: "Tu · " + guiBehind.myName
                elide: Text.ElideRight
                font.pixelSize: 13
                color: theme.textColor
            }
            SText {
                anchors.left: meName.left
                anchors.right: meName.right
                anchors.top: parent.verticalCenter
                anchors.topMargin: 1
                text: guiBehind.myAddressLine
                elide: Text.ElideMiddle
                font.pixelSize: 12
                color: theme.dimmedTextColor
            }
            MouseArea {
                id: meMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: guiBehind.showProfilePage()
            }
        }
    }
}
