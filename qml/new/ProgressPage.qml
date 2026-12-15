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

// Transfer in progress: a centred card over the dimmed page.
Rectangle {
    id: progressPage
    color: "transparent"

    readonly property bool sending: guiBehind.currentTransferSending

    MouseArea {
        anchors.fill: parent
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 460)
        height: content.height + 48
        radius: 16
        color: theme.lighterBgColor
        border.color: theme.borderColor
        border.width: 1

        Column {
            id: content
            x: 24
            y: 24
            width: card.width - 48

            Item {
                width: parent.width
                height: 48

                Rectangle {
                    id: badge
                    width: 48
                    height: 48
                    radius: 14
                    color: theme.themeColor

                    Icon {
                        anchors.centerIn: parent
                        name: progressPage.sending ? "upload" : "download"
                        size: 26
                        color: "#ffffff"
                    }
                }

                SText {
                    id: title
                    anchors.left: badge.right
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    anchors.bottom: parent.verticalCenter
                    anchors.bottomMargin: 1
                    elide: Text.ElideRight
                    font.family: duktofont.name
                    font.pixelSize: 21
                    color: theme.textColor
                    text: progressPage.sending ? "Invio in corso" : "Ricezione in corso"
                }

                SText {
                    anchors.left: title.left
                    anchors.right: parent.right
                    anchors.top: parent.verticalCenter
                    anchors.topMargin: 3
                    elide: Text.ElideRight
                    font.pixelSize: 13
                    color: theme.dimmedTextColor
                    text: (progressPage.sending ? "a " : "da ") + guiBehind.currentTransferBuddy
                }
            }

            Item { width: 1; height: 22 }

            Item {
                width: parent.width
                height: 22
                visible: guiBehind.currentTransferItem !== ""

                Icon {
                    id: fileIcon
                    anchors.verticalCenter: parent.verticalCenter
                    name: "file"
                    size: 18
                    color: theme.dimmedTextColor
                }

                SText {
                    anchors.left: fileIcon.right
                    anchors.leftMargin: 8
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideMiddle
                    font.pixelSize: 14
                    color: theme.textColor
                    text: guiBehind.currentTransferItem
                }
            }

            Item { width: 1; height: 12 }

            Rectangle {
                id: track
                width: parent.width
                height: 8
                radius: 4
                color: theme.darkerBgColor

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    radius: 4
                    color: theme.themeColor
                    width: Math.max(guiBehind.currentTransferProgress > 0 ? 8 : 0,
                                    track.width * guiBehind.currentTransferProgress / 100)
                    Behavior on width { NumberAnimation { duration: 180 } }
                }
            }

            Item { width: 1; height: 8 }

            Item {
                width: parent.width
                height: 18

                SText {
                    anchors.left: parent.left
                    anchors.right: percent.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    font.pixelSize: 13
                    color: theme.dimmedTextColor
                    text: guiBehind.currentTransferStats
                }

                SText {
                    id: percent
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 13
                    color: theme.textColor
                    text: Math.round(guiBehind.currentTransferProgress) + "%"
                }
            }

            Item { width: 1; height: 22 }

            Item {
                width: parent.width
                height: 36

                ButtonDark {
                    anchors.right: parent.right
                    width: 120
                    icon: "x"
                    label: "Annulla"
                    onClicked: guiBehind.abortTransfer()
                }
            }
        }
    }
}
