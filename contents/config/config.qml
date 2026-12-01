import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: "Данные"
        icon: "drive-harddisk"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: "Оформление"
        icon: "preferences-desktop-color"
        source: "configAppearance.qml"
    }
}
