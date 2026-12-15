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

// Main area. Narrow: one page at a time (devices / recent / about).
// Wide: devices column on the left, Recenti or Info in the right pane.
Rectangle {
    id: inner
    state: "buddies"
    color: theme.bgColor

    property bool wide: false
    readonly property int leftWidth: wide ? 300 : width
    readonly property int topHeight: tabBar.topHeight

    signal showIpList()
    signal showSettings()

    function gotoPage(page) {
        tabBar.state = page;
        state = page;
    }

    // transfer running, terms or init error on screen: list and top bar inert
    readonly property bool busy: ["progress", "termspage", "initerr"].indexOf(guiBehind.overlayState) >= 0
    readonly property bool showBuddies: wide || state === "buddies"
    readonly property bool showRecent: state === "recent" || (wide && state === "buddies")
    readonly property bool showAbout: state === "about"

    TabBar {
        id: tabBar
        z: 10   // hover hints above the pages
        enabled: !inner.busy
        wide: inner.wide
        leftWidth: inner.leftWidth
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        Connections {
            function onClicked(tab) {
                state = tab
            }
            function onSettingsClicked() {
                showSettings()
            }
        }
    }

    BuddiesPage {
        id: buddiesPage
        enabled: inner.showBuddies && !inner.busy
        opacity: inner.showBuddies ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        anchors.top: tabBar.bottom
        anchors.topMargin: 8
        anchors.bottom: parent.bottom
        x: 0
        width: inner.leftWidth
    }

    Rectangle {
        visible: inner.wide
        x: inner.leftWidth
        y: tabBar.topHeight
        width: 1
        height: parent.height - y
        color: theme.borderColor
    }

    Item {
        id: rightPane
        x: inner.wide ? inner.leftWidth + 1 : 0
        width: inner.wide ? inner.width - inner.leftWidth - 1 : inner.width
        anchors.top: tabBar.bottom
        anchors.topMargin: 8
        anchors.bottom: parent.bottom

        RecentPage {
            id: recentPage
            anchors.fill: parent
            enabled: inner.showRecent
            opacity: inner.showRecent ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
        }

        AboutPage {
            id: aboutPage
            anchors.fill: parent
            enabled: inner.showAbout
            opacity: inner.showAbout ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
        }
    }
}
