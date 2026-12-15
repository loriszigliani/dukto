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

// Result / error message: a centred card with an outcome icon.
Rectangle {
    id: messagePage
    color: "transparent"

    signal back(string backState)

    readonly property bool isError: guiBehind.messagePageTitle.indexOf("Errore") === 0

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
                    color: messagePage.isError ? "#d63939" : theme.themeColor

                    Icon {
                        anchors.centerIn: parent
                        name: messagePage.isError ? "alert-circle" : "check"
                        size: 26
                        color: "#ffffff"
                    }
                }

                SText {
                    anchors.left: badge.right
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    font.family: duktofont.name
                    font.pixelSize: 21
                    color: theme.textColor
                    text: guiBehind.messagePageTitle
                }
            }

            Item { width: 1; height: 18 }

            SText {
                width: parent.width
                wrapMode: Text.Wrap
                font.pixelSize: 14
                lineHeight: 1.15
                color: theme.dimmedTextColor
                text: guiBehind.messagePageText
            }

            Item { width: 1; height: 22 }

            Item {
                width: parent.width
                height: 36

                ButtonDark {
                    anchors.right: parent.right
                    width: 120
                    label: "Chiudi"
                    onClicked: messagePage.back(guiBehind.messagePageBackState)
                }
            }
        }
    }
}
