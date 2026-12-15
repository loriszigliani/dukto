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
    id: mainElement
    color: theme.bgColor

    FontLoader {
        id: duktofont
        source: "FunnelDisplay-SemiBold.ttf"
    }

    FontLoader {
        id: duktofontsmall
        source: "FunnelSans-Regular.ttf"
    }

    FontLoader {
        id: iconfont
        source: "tabler-icons.ttf"
    }

    FontLoader {
        id: duktofonthappy
        source: "KGLikeASkyscraper.ttf"
    }

    Connections {
         target: guiBehind
         function onTransferStart() {
             duktoOverlay.state = "progress"
         }
         function onReceiveCompleted() {
             duktoOverlay.state = ""
             duktoInner.gotoPage("recent");
         }
         function onGotoTextSnippet() {
             duktoOverlay.state = "showtext"
         }
         function onGotoSendPage() {
             duktoOverlay.state = "send";
         }
         function onGotoMessagePage() {
             duktoOverlay.state = "message";
         }
         function onGotoProfilePage() {
             duktoOverlay.state = "profile";
         }
         function onHideAllOverlays() {
             duktoOverlay.state = "";
         }
    }

    // Window-wide fallback drop target (below everything): send page, message page,
    // or the only device in the list. Device cards have their own DropArea on top.
    DropArea {
        anchors.fill: parent
        onEntered: function(drag) { drag.accept(Qt.CopyAction) }
        onDropped: function(drop) {
            if (!drop.hasUrls) return;
            drop.accept(Qt.CopyAction);
            if (guiBehind.canAcceptDrop())
                guiBehind.sendDroppedUrls(drop.urls);
            else if (guiBehind.overlayState === "")
                dropHint.show();
        }
    }

    Rectangle {
        id: duktoTopPad
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: guiBehind.screenPadding.top
        color: theme.bgColor
    }

    Rectangle {
        id: duktoBottomPad
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: guiBehind.screenPadding.bottom
        color: theme.bgColor
    }

    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: duktoTopPad.bottom
        anchors.bottom: duktoBottomPad.top

        Rectangle {
            id: duktoLeftPad
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: guiBehind.screenPadding.left
            color: theme.bgColor
        }

        Rectangle {
            id: duktoRightPad
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: guiBehind.screenPadding.right
            color: theme.bgColor
        }

        // Wide window: two columns over the full width. Narrow: one column,
        // capped so it stays readable.
        readonly property int availWidth: width - duktoLeftPad.width - duktoRightPad.width
        readonly property bool wide: availWidth >= 640
        DuktoInner {
            id: duktoInner
            wide: parent.wide
            x: duktoLeftPad.width + Math.max(0, (parent.availWidth - width) / 2)
            width: parent.wide ? parent.availWidth : Math.min(parent.availWidth, 680)
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            Connections {
                function onShowIpList() {
                    duktoOverlay.state = "ip"
                }
                function onShowSettings() {
                    duktoOverlay.refreshSettingsColor();
                    duktoOverlay.state = "settings";
                }
            }
        }


        // Pages opened from the list (send, text, settings, progress...): over the
        // right column in the wide layout, over everything in the narrow one.
        DuktoOverlay {
            id: duktoOverlay
            x: duktoInner.x + (duktoInner.wide ? duktoInner.leftWidth + 1 : 0)
            y: duktoInner.y + (duktoInner.wide ? duktoInner.topHeight : 0)
            width: duktoInner.wide ? duktoInner.width - duktoInner.leftWidth - 1 : duktoInner.width
            height: duktoInner.height - (duktoInner.wide ? duktoInner.topHeight : 0)
            onAboutRequested: duktoInner.gotoPage("about")
        }

        UpdatesBox {
            z: 20
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 16
        }
    }

    Binding {
        target: guiBehind
        property: "overlayState"
        value: duktoOverlay.state
    }

    Rectangle {
        id: dropHint
        z: 100
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24 + guiBehind.screenPadding.bottom
        width: hintText.implicitWidth + 32
        height: 38
        radius: 19
        color: theme.textColor
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 200 } }

        function show() { opacity = 1; hintTimer.restart(); }

        SText {
            id: hintText
            anchors.centerIn: parent
            text: "Rilascia sopra un dispositivo"
            font.pixelSize: 13
            color: theme.bgColor
        }
        Timer {
            id: hintTimer
            interval: 2200
            onTriggered: dropHint.opacity = 0
        }
    }
}
