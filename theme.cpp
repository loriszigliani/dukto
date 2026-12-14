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

#include "theme.h"

#include <QColor>

// In Show brand accent (viola), see www.inshow.it
const QString Theme::DEFAULT_THEME_COLOR = "#6c3ae0";

Theme::Theme(QObject *parent) : QObject(parent)
{
}

void Theme::setThemeColor(const QString &color)
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 6, 0)
    QColor c = QColor::fromString(color);
#else
    QColor c;
    c.setNamedColor(color);
#endif
    if (mThemeColor == c.name()) {
        return;
    }
    int lightness = c.lightness();
    QColor lc, dc;
    if (lightness < 60) {
        lc = c.lighter(180);
    } else if (lightness <= 210) {
        lc = c.lighter(120);
    } else {
        lc = c;
    }
    if (lightness >= 20) {
        dc = c.darker(120);
    } else {
        dc = c;
    }
    mThemeColor = c.name();
    mThemeLighterColor = lc.name();
    mThemeDarkerColor = dc.name();
    if (lightness >= 200) {
        mThemeTextColor = "#555555";
        mThemeBgColor = "#aaaaaa";
    } else {
        mThemeTextColor = "#fcfcfc";
        mThemeBgColor = "#fcfcfc";
    }
    emit themeColorChanged();
    emit themeLighterColorChanged();
    emit themeDarkerColorChanged();
    emit themeTextColorChanged();
    emit themeBgColorChanged();
}

void Theme::setDarkMode(bool darkMode) {
    if (darkMode) {
        mTextColor = "#f2efed";
        mDimmedTextColor = "#a8a29e";
        mBgColor = "#161616";
        mLighterBgColor = "#222222";
        mDarkerBgColor = "#0e0e0e";
        mBorderColor = "#2e2e2e";
        mDisabledColor = "#4a4a4a";
        mInactiveTextColor = "#6b6662";
        mOverlayColor = "#1c1c1c";
    } else {
        // In Show palette: off-white #faf7f6, black #161616
        mTextColor = "#161616";
        mDimmedTextColor = "#6b6662";
        mBgColor = "#faf7f6";
        mLighterBgColor = "#ffffff";
        mDarkerBgColor = "#ebe5e2";
        mBorderColor = "#e6e0dc";
        mDisabledColor = "#d6cfcb";
        mInactiveTextColor = "#a8a29e";
        mOverlayColor = "#ffffff";
    }
    mDarkMode = darkMode;

    emit textColorChanged();
    emit dimmedTextColorChanged();
    emit bgColorChanged();
    emit lighterBgColorChanged();
    emit darkerBgColorChanged();
    emit borderColorChanged();
    emit inactiveTextColorChanged();
    emit disabledColorChanged();
    emit overlayColorChanged();
}

float Theme::getHue(const QString &color) {

#if QT_VERSION >= QT_VERSION_CHECK(6, 6, 0)
    QColor c = QColor::fromString(color);
#else
    QColor c;
    c.setNamedColor(color);
#endif
    QColor converted = c.toHsv();
    return converted.hsvHueF();
}

float Theme::getSaturation(const QString &color) {

#if QT_VERSION >= QT_VERSION_CHECK(6, 6, 0)
    QColor c = QColor::fromString(color);
#else
    QColor c;
    c.setNamedColor(color);
#endif
    QColor converted = c.toHsv();
    return converted.hsvSaturationF();
}

float Theme::getLightness(const QString &color) {

#if QT_VERSION >= QT_VERSION_CHECK(6, 6, 0)
    QColor c = QColor::fromString(color);
#else
    QColor c;
    c.setNamedColor(color);
#endif
    QColor converted = c.toHsv();
    return converted.valueF();
}
