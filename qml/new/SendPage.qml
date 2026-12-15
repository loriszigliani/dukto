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

Flickable {
    property var lastItem: (guiBehind.isDesktopApp() ? labelDrop : buttonSendFolder)
    id: sendPage
    clip: true
    interactive: (lastItem.y + lastItem.height + 20) > height
    flickableDirection: Flickable.VerticalFlick
    contentHeight: (lastItem.y + lastItem.height + 20)
    boundsBehavior: Flickable.StopAtBounds

    signal back()
    signal showTextPage()

    function setDestinationFocus() {
        destinationText.focus = true;
    }

    Rectangle {
        color: theme.bgColor
        height: sendPage.height + sendPage.contentY
        width: sendPage.width

        MouseArea {
            anchors.fill: parent
        }

        BackButton {
            id: backIcon
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.topMargin: 14
            anchors.leftMargin: 12

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: containsMouse ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: sendPage.back();
            }
        }

        SText {
            id: boxTitle
            anchors.left: backIcon.right
            anchors.verticalCenter: backIcon.verticalCenter
            anchors.verticalCenterOffset: -1
            anchors.leftMargin: 12
            font.family: duktofont.name
            font.pixelSize: 28
            text: "Invia a"
            color: theme.textColor
        }

        BuddyListElement {
            id: localBuddy
            visible: destinationBuddy.ip !== "IP"
            anchors.top: backIcon.bottom
            anchors.topMargin: 25
            anchors.left: parent.left
            anchors.leftMargin: 30
            anchors.right: parent.right
            anchors.rightMargin: 30
            buddyGeneric: destinationBuddy.genericAvatar
            buddyAvatar: destinationBuddy.avatar
            buddyOsLogo:destinationBuddy.osLogo
            buddyUsername: destinationBuddy.username
            buddySystem: destinationBuddy.system
            buddyPlatform: destinationBuddy.platform
            buddyIp: "-"
        }

        BuddyListElement {
            id: remoteBuddy
            visible: destinationBuddy.ip === "IP"
            anchors.top: backIcon.bottom
            anchors.topMargin: 25
            anchors.left: parent.left
            anchors.leftMargin: 30
            anchors.right: parent.right
            anchors.rightMargin: 30
            buddyGeneric: "UnknownLogo.png"
            buddyAvatar: ""
            buddyOsLogo: ""
            buddyUsername: "Destinazione:"
            buddySystem: ""
            buddyPlatform: "IP"
            buddyIp: "-"
        }

        Rectangle {
            id: destRect
            visible: destinationBuddy.ip === "IP"
            anchors.left: localBuddy.left
            anchors.right: localBuddy.right
            anchors.bottom: localBuddy.bottom
            anchors.bottomMargin: 9
            anchors.leftMargin: 76
            anchors.rightMargin: 54
            border.color: destinationText.activeFocus ? theme.themeColor : theme.borderColor
            border.width: 1.5
            radius: 8
            height: 30
            color: theme.bgColor

            TextInput {
                id: destinationText
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                readOnly: false
                smooth: true
                font.pixelSize: 14
                color: theme.textColor
                selectByMouse: true
                focus: true
                text: guiBehind.remoteDestinationAddress
                clip: true

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: containsMouse ? Qt.IBeamCursor : Qt.ArrowCursor
                    acceptedButtons: Qt.NoButton
                }
            }

            SText {
                visible: destinationText.text === ""
                anchors.left: destinationText.left
                anchors.verticalCenter: parent.verticalCenter
                text: "es. 192.168.1.20"
                font.pixelSize: 14
                color: theme.inactiveTextColor
            }

            Rectangle {
                anchors.left: parent.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                height: 30
                radius: 8
                color: pasteHover.hovered ? theme.darkerBgColor : "transparent"
                border.color: theme.borderColor
                border.width: 1

                HoverHandler { id: pasteHover; cursorShape: Qt.PointingHandCursor }

                Icon {
                    anchors.centerIn: parent
                    name: "clipboard-text"
                    size: 18
                    color: theme.themeColor
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: guiBehind.pasteDestinationIp();
                }
            }

            Binding {
                target: guiBehind
                property: "remoteDestinationAddress"
                value: destinationText.text
            }
        }

        SText {
            id: labelAction
            anchors.left: localBuddy.left
            anchors.top: localBuddy.bottom
            anchors.topMargin: 35
            font.pixelSize: 17
            color: theme.textColor
            text: "Cosa vuoi inviare?"
        }

        ButtonDark {
            id: buttonSendText
            anchors.top: labelAction.bottom
            anchors.topMargin: 15
            anchors.left: localBuddy.left
            anchors.right: localBuddy.right
            buttonEnabled: guiBehind.currentTransferBuddy !== ""
            label: "Invia testo"
            icon: "message"
            Connections {
                function onClicked() {
                    sendPage.showTextPage();
                }
            }
        }

        ButtonDark {
            id: buttonSendClipboardText
            anchors.top: buttonSendText.bottom
            anchors.topMargin: 15
            anchors.left: localBuddy.left
            anchors.right: localBuddy.right
            label: "Invia testo dagli appunti"
            icon: "clipboard-text"
            buttonEnabled: guiBehind.clipboardTextAvailable && (guiBehind.currentTransferBuddy !== "")
            Connections {
                function onClicked() {
                    guiBehind.sendClipboardText()
                }
            }
        }

        ButtonDark {
            id: buttonSendFiles
            anchors.top: buttonSendClipboardText.bottom
            anchors.topMargin: 15
            anchors.left: localBuddy.left
            anchors.right: localBuddy.right
            buttonEnabled: guiBehind.currentTransferBuddy !== ""
            label: "Invia file"
            icon: "file"
            Connections {
                function onClicked() {
                    guiBehind.sendSomeFiles()
                }
            }
        }

        ButtonDark {
            id: buttonSendFolder
            anchors.top: buttonSendFiles.bottom
            anchors.topMargin: 15
            anchors.left: localBuddy.left
            anchors.right: localBuddy.right
            buttonEnabled: guiBehind.currentTransferBuddy !== ""
            label: "Invia una cartella"
            icon: "folder-up"
            Connections {
                function onClicked() {
                    guiBehind.sendFolder()
                }
            }
        }

        ButtonDark {
            id: buttonSendScreen
            visible: guiBehind.isDesktopApp()
            anchors.top: buttonSendFolder.bottom
            anchors.topMargin: 15
            anchors.left: localBuddy.left
            anchors.right: localBuddy.right
            buttonEnabled: guiBehind.currentTransferBuddy !== ""
            label: "Invia uno screenshot"
            icon: "screenshot"
            Connections {
                function onClicked() {
                    guiBehind.sendScreen()
                }
            }
        }

        SText {
            id: labelDrop
            visible: guiBehind.isDesktopApp()
            anchors.left: localBuddy.left
            anchors.right: localBuddy.right
            anchors.top: buttonSendScreen.bottom
            anchors.topMargin: 20
            wrapMode: Text.Wrap
            font.pixelSize: 14
            color: theme.dimmedTextColor
            text: "Oppure trascina file e cartelle su questa finestra per inviarli."
        }
    }
}
