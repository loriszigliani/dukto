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
    id: showTextPage
    color: theme.bgColor

    signal back()
    signal backOnSend()

    function setTextEditFocus() {
        textEditSnippet.focus = true;
    }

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
            onClicked: {
                if (guiBehind.textSnippetSending)
                    showTextPage.backOnSend();
                else
                    showTextPage.back();
            }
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
        text: "Testo"
        color: theme.textColor
    }

    SText {
        id: boxSender
        anchors.left: backIcon.left
        anchors.top: backIcon.bottom
        anchors.topMargin: 14
        anchors.right: parent.right
        anchors.rightMargin: 12
        elide: Text.ElideRight
        font.pixelSize: 14
        text: (guiBehind.textSnippetSending ? "Destinatario: " : "Ricevuto da: ") + guiBehind.textSnippetBuddy
        color: theme.dimmedTextColor
    }


    Rectangle {
        id: rectangleText
        border.color: textEditSnippet.activeFocus && guiBehind.textSnippetSending ? theme.themeColor : theme.borderColor
        border.width: 1
        radius: 12
        anchors.top: boxSender.bottom
        anchors.topMargin: 10
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.bottom: buttonCopy.top
        anchors.bottomMargin: 14
        anchors.right: parent.right
        anchors.rightMargin: 12
        color: theme.lighterBgColor

        SText {
            visible: guiBehind.textSnippetSending && textEditSnippet.text === ""
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 12
            text: "Scrivi qui il testo da inviare…"
            font.pixelSize: 14
            color: theme.inactiveTextColor
        }

        Flickable {
            id: flickableText
            anchors.fill: parent
            anchors.margins: 12
            contentHeight: textEditSnippet.paintedHeight
            flickableDirection: Flickable.VerticalFlick

            clip: true

            function ensureVisible(r) {
                if (contentX >= r.x)
                    contentX = r.x;
                else if (contentX+width <= r.x+r.width)
                    contentX = r.x+r.width-width;
                if (contentY >= r.y)
                    contentY = r.y;
                else if (contentY+height <= r.y+r.height)
                    contentY = r.y+r.height-height;
            }

            TextEdit {
                id: textEditSnippet
                color: theme.textColor
                width: rectangleText.width - 24
                font.family: duktofontsmall.name
                font.pixelSize: 14
                focus: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                readOnly: guiBehind.textSnippetSending ? false : true
                text: guiBehind.textSnippet
                Connections {
                    function onCursorRectangleChanged() {
                        flickableText.ensureVisible(textEditSnippet.cursorRectangle)
                    }
                }
            }
        }
    }

    ButtonDark {
        id: buttonCopy
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 12
        anchors.bottomMargin: 14
        width: 200
        icon: guiBehind.textSnippetSending ? "clipboard-text" : "copy"
        buttonEnabled: guiBehind.textSnippetSending ? guiBehind.clipboardTextAvailable : true
        label: guiBehind.textSnippetSending ? "Incolla dagli appunti" : "Copia negli appunti"
        Connections {
            function onClicked() {
                if (guiBehind.textSnippetSending)
                    textEditSnippet.paste();
                else {
                    guiBehind.setClipboardText(textEditSnippet.selectedText ? textEditSnippet.selectedText : textEditSnippet.text);
                }
            }
        }
    }

    ButtonDark {
        id: buttonSend
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 12
        anchors.bottomMargin: 14
        width: 120
        primary: true
        icon: "upload"
        label: "Invia"
        visible: guiBehind.textSnippetSending
        buttonEnabled: textEditSnippet.text !== ""
        Connections {
            function onClicked() {
                guiBehind.textSnippet = textEditSnippet.text;
                guiBehind.sendText();
            }
        }
    }
}
