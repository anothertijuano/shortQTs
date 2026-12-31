# ShortQTs — turn scripts into GUI apps
#
# NOTE: the name in TARGET is repeated across the project: the QML entry file
# (qml/harbour-shortqts.qml), the .desktop file, the icon file, and translations.

TARGET = harbour-shortqts

CONFIG += \
    sailfishapp \
    link_pkgconfig

PKGCONFIG += \
    sailfishapp

SOURCES += \
    src/harbour-shortqts.cpp \
    src/launcherbackend.cpp

HEADERS += \
    src/launcherbackend.h

DISTFILES += \
    qml/harbour-shortqts.qml \
    qml/cover/*.qml \
    qml/pages/*.qml \
    qml/components/*.qml \
    rpm/harbour-shortqts.yaml \
    translations/*.ts \
    harbour-shortqts.desktop

SAILFISHAPP_ICONS = 86x86

# Shipped Material launcher icons, referenced by generated .desktop files.
material_icons.files = $$files(icons/material/*.png)
material_icons.path = /usr/share/$${TARGET}/icons/material
INSTALLS += material_icons

# ID-based translations. The translations/ directory must exist before the first
# build so lupdate can write the .ts; it is committed here.
CONFIG += sailfishapp_i18n
CONFIG += sailfishapp_i18n_idbased
# Ship unfinished (source-language) strings so the UI shows English, not raw ids.
CONFIG += sailfishapp_i18n_unfinished

TRANSLATIONS += \
    translations/harbour-shortqts.ts
