import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: appearancePage

    property alias cfg_autoScale: autoScaleCheck.checked
    property alias cfg_manualScale: manualScaleSpin.value
    property alias cfg_showIcons: showIconsCheck.checked
    property alias cfg_showSectionHeaders: showHeadersCheck.checked
    property alias cfg_barThickness: barThicknessSpin.value
    property alias cfg_barRounded: barRoundedCheck.checked
    property alias cfg_physicalColor: physicalColorField.text
    property alias cfg_removableColor: removableColorField.text
    property alias cfg_networkColor: networkColorField.text
    property alias cfg_warningThreshold: warningSpin.value
    property alias cfg_warningColor: warningColorField.text
    property alias cfg_criticalThreshold: criticalSpin.value
    property alias cfg_criticalColor: criticalColorField.text

    property var activeColorTarget: null

    ColorDialog {
        id: colorDialog
        title: "Выбор цвета"
        onAccepted: {
            if (appearancePage.activeColorTarget) {
                appearancePage.activeColorTarget.text = selectedColor.toString();
            }
        }
    }

    function openColorPicker(targetField) {
        activeColorTarget = targetField;
        colorDialog.selectedColor = targetField.text;
        colorDialog.open();
    }

    Kirigami.FormLayout {
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Масштаб и элементы"
        }

        QQC2.CheckBox {
            id: autoScaleCheck
            Kirigami.FormData.label: "Масштаб:"
            text: "Автоматически под размер виджета"
        }

        QQC2.SpinBox {
            id: manualScaleSpin
            Kirigami.FormData.label: "Ручной масштаб (%):"
            enabled: !autoScaleCheck.checked
            from: 60
            to: 300
            stepSize: 10
        }

        QQC2.CheckBox {
            id: showIconsCheck
            Kirigami.FormData.label: "Элементы:"
            text: "Показывать иконки устройств"
        }

        QQC2.CheckBox {
            id: showHeadersCheck
            text: "Показывать заголовки секций и разделители"
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Индикатор заполнения"
        }

        QQC2.SpinBox {
            id: barThicknessSpin
            Kirigami.FormData.label: "Толщина полосы (%):"
            from: 50
            to: 250
            stepSize: 10
        }

        QQC2.CheckBox {
            id: barRoundedCheck
            text: "Закруглённые края полосы"
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Цвета"
        }

        RowLayout {
            Kirigami.FormData.label: "Физические диски:"
            spacing: Kirigami.Units.smallSpacing
            QQC2.Button {
                implicitWidth: Kirigami.Units.gridUnit * 2
                implicitHeight: physicalColorField.implicitHeight
                onClicked: appearancePage.openColorPicker(physicalColorField)
                background: Rectangle {
                    color: physicalColorField.text
                    radius: 4
                    border.width: 1
                    border.color: Kirigami.Theme.disabledTextColor
                }
            }
            QQC2.TextField {
                id: physicalColorField
                implicitWidth: Kirigami.Units.gridUnit * 7
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Съёмные / USB:"
            spacing: Kirigami.Units.smallSpacing
            QQC2.Button {
                implicitWidth: Kirigami.Units.gridUnit * 2
                implicitHeight: removableColorField.implicitHeight
                onClicked: appearancePage.openColorPicker(removableColorField)
                background: Rectangle {
                    color: removableColorField.text
                    radius: 4
                    border.width: 1
                    border.color: Kirigami.Theme.disabledTextColor
                }
            }
            QQC2.TextField {
                id: removableColorField
                implicitWidth: Kirigami.Units.gridUnit * 7
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Сетевые хранилища:"
            spacing: Kirigami.Units.smallSpacing
            QQC2.Button {
                implicitWidth: Kirigami.Units.gridUnit * 2
                implicitHeight: networkColorField.implicitHeight
                onClicked: appearancePage.openColorPicker(networkColorField)
                background: Rectangle {
                    color: networkColorField.text
                    radius: 4
                    border.width: 1
                    border.color: Kirigami.Theme.disabledTextColor
                }
            }
            QQC2.TextField {
                id: networkColorField
                implicitWidth: Kirigami.Units.gridUnit * 7
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Пороги заполнения"
        }

        RowLayout {
            Kirigami.FormData.label: "Предупреждение (%):"
            spacing: Kirigami.Units.smallSpacing
            QQC2.SpinBox {
                id: warningSpin
                from: 50
                to: 99
            }
            QQC2.Button {
                implicitWidth: Kirigami.Units.gridUnit * 2
                implicitHeight: warningColorField.implicitHeight
                onClicked: appearancePage.openColorPicker(warningColorField)
                background: Rectangle {
                    color: warningColorField.text
                    radius: 4
                    border.width: 1
                    border.color: Kirigami.Theme.disabledTextColor
                }
            }
            QQC2.TextField {
                id: warningColorField
                implicitWidth: Kirigami.Units.gridUnit * 6
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Критично (%):"
            spacing: Kirigami.Units.smallSpacing
            QQC2.SpinBox {
                id: criticalSpin
                from: 50
                to: 100
            }
            QQC2.Button {
                implicitWidth: Kirigami.Units.gridUnit * 2
                implicitHeight: criticalColorField.implicitHeight
                onClicked: appearancePage.openColorPicker(criticalColorField)
                background: Rectangle {
                    color: criticalColorField.text
                    radius: 4
                    border.width: 1
                    border.color: Kirigami.Theme.disabledTextColor
                }
            }
            QQC2.TextField {
                id: criticalColorField
                implicitWidth: Kirigami.Units.gridUnit * 6
            }
        }
    }
}
