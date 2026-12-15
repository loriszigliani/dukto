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
    property var lastItem: linksBox
    property var lastSwitch: guiBehind.hasUpdater() ? uswitch : (guiBehind.isDesktopApp() ? cswitch : nswitch)

    id: settingsPage
    interactive: (lastItem.y + lastItem.height + 20) > height
    flickableDirection: Flickable.VerticalFlick
    contentHeight: (lastItem.y + lastItem.height + 20)
    boundsBehavior: Flickable.StopAtBounds

    signal back()
    signal showIp()
    signal showAbout()

    function refreshColor() {
        picker.setColor(theme.themeColor);
    }

    Rectangle {
        color: theme.bgColor
        height: settingsPage.height + settingsPage.contentY
        width: settingsPage.width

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
                onClicked: settingsPage.back();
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
            text: "Impostazioni"
            color: theme.textColor
        }

        SText {
            id: secReceive
            anchors.top: parent.top
            anchors.topMargin: 72
            anchors.left: parent.left
            anchors.leftMargin: 20
            text: "Ricezione"
            font.pixelSize: 12
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 0.6
            color: theme.dimmedTextColor
        }
        SText {
            id: labelPath
            anchors.left: parent.left
            anchors.top: secReceive.bottom
            anchors.leftMargin: 20
            anchors.topMargin: 10
            font.pixelSize: 14
            text: "Salva i file ricevuti in"
            color: theme.textColor
        }

        Rectangle {
            id: textPath
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: labelPath.bottom
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            anchors.topMargin: 8
            height: 36
            radius: 8
            color: theme.lighterBgColor
            border.color: theme.borderColor
            clip: true

            Image {
                anchors.top: parent.top
                anchors.left: parent.left
                source: "PanelGradient.png"; visible: false
            }

            SText {
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                anchors.fill: parent
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideMiddle
                font.pixelSize: 13
                color: theme.textColor
                text: guiBehind.destPath
            }
        }

        ButtonDark {
            id: buttonPath
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.top: textPath.bottom
            anchors.topMargin: 10
            width: 170
            icon: "folder"
            label: "Cambia cartella"
            Connections {
                function onClicked() {
                    guiBehind.changeDestinationFolder()
                }
            }
        }

        SText {
            id: labelColor
            anchors.left: labelPath.left
            anchors.top: buttonPath.bottom
            anchors.topMargin: 10
            font.pixelSize: 16
            text: "Theme color:"
            color: theme.textColor
            visible: false
        }

        ColorPicker {
            id: picker
            visible: false
            anchors.top: labelColor.bottom
            anchors.topMargin: 8
            anchors.left: labelColor.left
            width: Math.min(parent.width * 0.4, 200)
            height: width
            Connections {
                function onChanged() {
                    guiBehind.changeThemeColor(picker.colorValue);
                }
            }
        }

        Item {
            id: colorBoxes
            visible: false
            anchors.top: labelColor.bottom
            anchors.topMargin: 8
            anchors.bottom: picker.bottom
            anchors.left: picker.right
            anchors.leftMargin: picker.width / 4
            anchors.right: parent.right
            anchors.rightMargin: 17

            ColorBox {
                id: cbox1
                anchors.top: parent.top
                anchors.left: parent.left
                color: "#248B00"
                width: picker.width / 4
                Connections {
                    function onClicked(color) {
                        picker.setColor(color)
                    }
                }
            }

            ColorBox {
                id: cbox2
                anchors.top: cbox1.top
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#A80000"
                width: picker.width / 4
                Connections {
                    function onClicked(color) {
                        picker.setColor(color)
                    }
                }
            }

            ColorBox {
                id: cbox3
                anchors.top: cbox1.top
                anchors.right: parent.right
                color: "#3A6CBC"
                width: picker.width / 4
                Connections {
                    function onClicked(color) {
                        picker.setColor(color)
                    }
                }
            }

            ColorBox {
                id: cbox4
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: cbox1.left
                color: "#2e3436" // "#704214"
                width: picker.width / 4
                Connections {
                    function onClicked(color) {
                        picker.setColor(color)
                    }
                }
            }

            ColorBox {
                id: cbox5
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                color: "#B77994"
                width: picker.width / 4
                Connections {
                    function onClicked(color) {
                        picker.setColor(color)
                    }
                }
            }

            ColorBox {
                id: cbox6
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                color: "#5B2F42"
                width: picker.width / 4
                Connections {
                    function onClicked(color) {
                        picker.setColor(color)
                    }
                }
            }

            ColorBox {
                id: cbox7
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                color: "#353B56"
                width: picker.width / 4
                Connections {
                    function onClicked(color) {
                        picker.setColor(color)
                    }
                }
            }

            ColorBox {
                id: cbox8
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#FB8504"
                width: picker.width / 4
                Connections {
                    function onClicked(color) {
                        picker.setColor(color)
                    }
                }
            }

            ColorBox {
                id: cbox9
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                color: "#6D0D71"
                width: picker.width / 4
                Connections {
                    function onClicked(color) {
                        picker.setColor(color)
                    }
                }
            }
        }

        SText {
            id: secLook
            anchors.top: buttonPath.bottom
            anchors.topMargin: 24
            anchors.left: parent.left
            anchors.leftMargin: 20
            text: "Aspetto"
            font.pixelSize: 12
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 0.6
            color: theme.dimmedTextColor
        }
        CheckBox {
            id: tmswitch
            anchors.top: secLook.bottom
            anchors.left: labelPath.left
            anchors.topMargin: 10
            text: "Tema chiaro/scuro automatico"
            checked: guiBehind.autoMode

            Connections {
                function onClicked(checked) {
                    guiBehind.autoMode = checked
                }
            }
        }
        Row {
            id: modeSwitch
            visible: !tmswitch.checked
            height: visible ? 36 : 0
            anchors.top: tmswitch.bottom
            anchors.left: labelPath.left
            anchors.topMargin: visible ? 12 : 0
            spacing: 8
            Repeater {
                model: [ { dark: false, icon: "sun", label: "Chiaro" }, { dark: true, icon: "moon", label: "Scuro" } ]
                delegate: Rectangle {
                    readonly property bool active: guiBehind.darkMode === modelData.dark
                    width: 104
                    height: 36
                    radius: 10
                    color: active ? theme.themeColor : (segMouse.containsMouse ? theme.darkerBgColor : theme.lighterBgColor)
                    border.color: active ? theme.themeColor : theme.borderColor
                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: modelData.icon
                            size: 18
                            color: parent.parent.active ? "#ffffff" : theme.textColor
                        }
                        SText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            font.pixelSize: 14
                            color: parent.parent.active ? "#ffffff" : theme.textColor
                        }
                    }
                    MouseArea {
                        id: segMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: guiBehind.darkMode = modelData.dark
                    }
                }
            }
        }

        SText {
            id: secSystem
            anchors.top: modeSwitch.bottom
            anchors.topMargin: 24
            anchors.left: parent.left
            anchors.leftMargin: 20
            text: "Sistema"
            font.pixelSize: 12
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 0.6
            color: theme.dimmedTextColor
        }
        CheckBox {
            id: nswitch
            anchors.top: secSystem.bottom
            anchors.left: labelPath.left
            anchors.topMargin: 10
            text: "Attiva notifiche"
            checked: guiBehind.showNotification
            canToggle: function() {
                return guiBehind.canShowNotification(!checked);
            }

            Connections {
                function onClicked(checked) {
                    guiBehind.showNotification = checked;
                }
            }
        }

        CheckBox {
            id: cswitch
            visible: guiBehind.isDesktopApp()
            anchors.top: nswitch.bottom
            anchors.left: labelPath.left
            anchors.topMargin: 15
            text: "Alla chiusura resta nella barra menu"
            checked: guiBehind.closeToTray

            Connections {
                function onClicked(checked) {
                    guiBehind.closeToTray = checked
                }
            }
        }

        CheckBox {
            id: uswitch
            visible: guiBehind.hasUpdater()
            anchors.top: guiBehind.isDesktopApp() ? cswitch.bottom : nswitch.bottom
            anchors.left: labelPath.left
            anchors.topMargin: 15
            text: "Controlla aggiornamenti"
            checked: guiBehind.autoCheck === true

            Connections {
                function onClicked(checked) {
                    guiBehind.autoCheck = checked
                }
            }
        }
        SText {
            id: secMore
            anchors.top: settingsPage.lastSwitch.bottom
            anchors.topMargin: 24
            anchors.left: parent.left
            anchors.leftMargin: 20
            text: "Altro"
            font.pixelSize: 12
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 0.6
            color: theme.dimmedTextColor
        }
        Column {
            id: linksBox
            anchors.top: secMore.bottom
            anchors.topMargin: 10
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 8

            Repeater {
                model: [
                    { key: "ip", icon: "network", label: "I tuoi indirizzi IP" },
                    { key: "about", icon: "info-circle", label: "Info su LanBucket" }
                ]
                delegate: Rectangle {
                    width: linksBox.width
                    height: 44
                    radius: 8
                    color: rowMouse.containsMouse ? theme.lighterBgColor : "transparent"
                    border.color: theme.borderColor

                    Icon {
                        id: rowIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        name: modelData.icon
                        color: theme.textColor
                    }
                    SText {
                        anchors.left: rowIcon.right
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        font.pixelSize: 15
                        color: theme.textColor
                    }
                    Icon {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        name: "chevron-right"
                        size: 16
                        color: theme.dimmedTextColor
                    }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: modelData.key === "ip" ? settingsPage.showIp() : settingsPage.showAbout()
                    }
                }
            }
        }
    }
}
