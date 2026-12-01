import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_title: titleField.text
    property alias cfg_showTitle: showTitleCheck.checked
    property alias cfg_updateInterval: intervalSpin.value
    property alias cfg_showPhysical: showPhysicalCheck.checked
    property alias cfg_showRemovable: showRemovableCheck.checked
    property alias cfg_showNetwork: showNetworkCheck.checked
    property alias cfg_showBoot: showBootCheck.checked
    property alias cfg_showUnmountedNetwork: showUnmountedCheck.checked
    property alias cfg_showPercent: showPercentCheck.checked
    property alias cfg_showUsed: showUsedCheck.checked
    property alias cfg_showTotal: showTotalCheck.checked
    property alias cfg_showFree: showFreeCheck.checked
    property alias cfg_showMountPath: showMountPathCheck.checked
    property alias cfg_excludedMounts: excludedField.text
    property alias cfg_s3Quotas: s3QuotasField.text

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: showTitleCheck
            Kirigami.FormData.label: "Заголовок:"
            text: "Показывать заголовок виджета"
        }

        QQC2.TextField {
            id: titleField
            enabled: showTitleCheck.checked
            placeholderText: "Диски и хранилища"
        }

        QQC2.SpinBox {
            id: intervalSpin
            Kirigami.FormData.label: "Обновление (сек):"
            from: 5
            to: 3600
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Источники"
        }

        QQC2.CheckBox {
            id: showPhysicalCheck
            Kirigami.FormData.label: "Разделы:"
            text: "Физические диски"
        }

        QQC2.CheckBox {
            id: showRemovableCheck
            text: "Съёмные / USB-устройства"
        }

        QQC2.CheckBox {
            id: showNetworkCheck
            text: "Сетевые хранилища"
        }

        QQC2.CheckBox {
            id: showUnmountedCheck
            enabled: showNetworkCheck.checked
            text: "Непримонтированные сетевые из /etc/fstab"
        }

        QQC2.CheckBox {
            id: showBootCheck
            enabled: showPhysicalCheck.checked
            text: "Системные разделы /boot и /boot/efi"
        }

        QQC2.TextField {
            id: excludedField
            Kirigami.FormData.label: "Скрыть пути:"
            placeholderText: "Например: /mnt/iso-s3, /home/extra_data"
            Layout.fillWidth: true
        }

        QQC2.TextField {
            id: s3QuotasField
            Kirigami.FormData.label: "Квоты (лимиты):"
            placeholderText: "/mnt/tech-dep-s3=500G, /mnt/iso-s3=2T"
            Layout.fillWidth: true
        }

        QQC2.Label {
            text: "Формат: путь=размер (M, G, T) через запятую — для расчёта % и «Свободно» у S3"
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Поля в строке"
        }

        QQC2.CheckBox {
            id: showPercentCheck
            Kirigami.FormData.label: "Отображать:"
            text: "Проценты заполнения"
        }

        QQC2.CheckBox {
            id: showUsedCheck
            text: "Занято"
        }

        QQC2.CheckBox {
            id: showTotalCheck
            enabled: showUsedCheck.checked
            text: "Общий объём (рядом с «Занято»)"
        }

        QQC2.CheckBox {
            id: showFreeCheck
            text: "Свободно"
        }

        QQC2.CheckBox {
            id: showMountPathCheck
            text: "Путь монтирования рядом с названием"
        }
    }
}
