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

Rectangle {
    id: button
    width: 150
    height: 36
    radius: 10
    // primary: the one filled purple action of a page; others are neutral
    property bool primary: false
    readonly property color purple: theme.themeColor
    readonly property color labelColor: !buttonEnabled ? theme.disabledColor : (primary ? "#ffffff" : theme.textColor)
    border.color: !buttonEnabled ? theme.borderColor : (primary ? theme.themeColor : theme.disabledColor)
    border.width: primary ? 0 : 1
    color: primary
        ? (!buttonEnabled ? theme.borderColor : (buttonArea.pressed ? Qt.darker(purple, 1.2) : (buttonArea.containsMouse ? Qt.darker(purple, 1.1) : purple)))
        : (buttonArea.containsMouse ? (buttonArea.pressed ? theme.darkerBgColor : theme.lighterBgColor) : "transparent")
    Behavior on color { ColorAnimation { duration: 150 } }
    clip: true

    property bool buttonEnabled: true
    property alias label: textLabel.text
    property string icon: ""
    signal clicked()

    Icon {
        visible: button.icon !== ""
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        name: button.icon
        size: 18
        color: button.labelColor
    }

    SText {
        id: textLabel
        anchors.fill: parent
        color: button.labelColor
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: 14
    }

    MouseArea {
        id: buttonArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: button.buttonEnabled
        cursorShape: containsMouse ? Qt.PointingHandCursor : Qt.ForbiddenCursor
        onClicked: button.clicked();
    }
}
