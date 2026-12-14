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

// Back button for overlay pages: rounded square like the header actions, thin arrow
Rectangle {
    width: 38
    height: 38
    radius: 12
    color: hover.hovered ? theme.darkerBgColor : theme.lighterBgColor
    border.color: hover.hovered ? theme.themeColor : theme.borderColor
    Behavior on border.color { ColorAnimation { duration: 120 } }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    Icon {
        anchors.centerIn: parent
        name: "arrow-left"
        size: 22
        color: hover.hovered ? theme.themeColor : theme.textColor
    }
}
