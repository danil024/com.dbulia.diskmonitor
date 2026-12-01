import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmaCore.ToolTipArea {
    id: rowRoot

    required property var disk
    required property color barColor
    property real uiScale: 1.0

    readonly property int warnThresh: Plasmoid.configuration.warningThreshold ?? 85
    readonly property int critThresh: Plasmoid.configuration.criticalThreshold ?? 93
    readonly property color warnColor: Plasmoid.configuration.warningColor || "#d49a3a"
    readonly property color critColor: Plasmoid.configuration.criticalColor || "#d9534f"
    readonly property bool showIcons: Plasmoid.configuration.showIcons ?? true
    readonly property bool showPercent: Plasmoid.configuration.showPercent ?? true
    readonly property bool showUsed: Plasmoid.configuration.showUsed ?? true
    readonly property bool showTotal: Plasmoid.configuration.showTotal ?? true
    readonly property bool showFree: Plasmoid.configuration.showFree ?? true
    readonly property bool showMountPath: Plasmoid.configuration.showMountPath ?? false
    readonly property real barThicknessScale: (Plasmoid.configuration.barThickness ?? 100) / 100.0
    readonly property bool barRounded: Plasmoid.configuration.barRounded ?? true

    Layout.fillWidth: true
    Layout.bottomMargin: Math.round(Kirigami.Units.smallSpacing * uiScale)
    implicitHeight: col.implicitHeight

    mainText: disk.name + " (" + disk.mount + ")"
    subText: {
        if (disk.mounted) {
            if (disk.noQuota) {
                return "Источник: " + disk.source + "\nФС: " + disk.fs + "\nЗанято: " + disk.usedStr + " (" + disk.freeStr + ")";
            }
            return "Источник: " + disk.source + "\nФС: " + disk.fs + "\nВсего: " + disk.totalStr + "  •  Занято: " + disk.usedStr + " (" + disk.percent + "%)\nСвободно: " + disk.freeStr;
        }
        if (disk.hasCache) {
            return "Источник: " + disk.source + "\nФС: " + disk.fs + "\nПоследнее подключение: " + disk.lastSeenStr + "\nЗанято: " + disk.usedStr + "  •  Свободно: " + disk.freeStr;
        }
        return "Источник: " + disk.source + "\nФС: " + disk.fs + "\nСтатус: не примонтировано";
    }

    readonly property bool showBarFill: (disk.mounted || disk.hasCache) && !disk.noQuota

    readonly property color effectiveColor: {
        if (!showBarFill) {
            return "transparent";
        }
        if (disk.percent >= critThresh) {
            return critColor;
        }
        if (disk.percent >= warnThresh) {
            return warnColor;
        }
        return barColor;
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: disk.mounted ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (disk.mounted) {
                Qt.openUrlExternally(disk.openUrl || ("file://" + disk.mount));
            }
        }
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Math.max(2, Math.round((Kirigami.Units.smallSpacing / 2) * rowRoot.uiScale))
        opacity: disk.mounted ? 1.0 : 0.6

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Kirigami.Units.smallSpacing * rowRoot.uiScale)

            Kirigami.Icon {
                visible: rowRoot.showIcons
                source: disk.isMtp ? "phone" : (disk.isNetwork ? "folder-remote" : (disk.isRemovable ? "drive-removable-media-usb" : "drive-harddisk"))
                Layout.preferredWidth: Math.round(Kirigami.Units.iconSizes.small * rowRoot.uiScale)
                Layout.preferredHeight: Math.round(Kirigami.Units.iconSizes.small * rowRoot.uiScale)
            }

            QQC2.Label {
                Layout.fillWidth: true
                text: rowRoot.showMountPath && disk.name !== disk.mount ? (disk.name + "  (" + disk.mount + ")") : disk.name
                elide: Text.ElideRight
                font.weight: Font.Medium
                font.pixelSize: Math.round(Kirigami.Theme.defaultFont.pixelSize * rowRoot.uiScale)
            }

            QQC2.Label {
                visible: rowRoot.showPercent
                text: {
                    if (disk.noQuota) return "S3";
                    if (disk.mounted || disk.hasCache) return disk.percent + "%";
                    return "—";
                }
                font.weight: Font.DemiBold
                font.pixelSize: Math.round(Kirigami.Theme.defaultFont.pixelSize * rowRoot.uiScale)
                color: {
                    if (!disk.mounted && !disk.hasCache) return Kirigami.Theme.textColor;
                    if (disk.noQuota) return Kirigami.Theme.textColor;
                    if (disk.percent >= rowRoot.critThresh) return rowRoot.critColor;
                    if (disk.percent >= rowRoot.warnThresh) return rowRoot.warnColor;
                    return Kirigami.Theme.textColor;
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.max(3, Math.round(Kirigami.Units.largeSpacing * rowRoot.uiScale * rowRoot.barThicknessScale))
            radius: rowRoot.barRounded ? height / 2 : 2
            color: Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, 0.1)

            Rectangle {
                width: rowRoot.showBarFill ? Math.max(height, parent.width * Math.min(1.0, Math.max(0.0, disk.percent / 100.0))) : 0
                visible: rowRoot.showBarFill && disk.percent > 0
                height: parent.height
                radius: rowRoot.barRounded ? height / 2 : 2
                color: rowRoot.effectiveColor
                opacity: disk.mounted ? 1.0 : 0.55

                Behavior on width {
                    NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: !disk.mounted || rowRoot.showUsed || rowRoot.showFree
            spacing: Math.round(Kirigami.Units.smallSpacing * rowRoot.uiScale)

            QQC2.Label {
                Layout.fillWidth: true
                visible: !disk.mounted || rowRoot.showUsed
                font.pixelSize: Math.round(Kirigami.Theme.smallFont.pixelSize * rowRoot.uiScale)
                opacity: 0.75
                elide: Text.ElideRight
                text: {
                    if (!disk.mounted) {
                        if (disk.hasCache) {
                            return "Не в сети (" + disk.lastSeenStr + ") • Занято: " + disk.usedStr;
                        }
                        return disk.unmountedText || "Не примонтировано";
                    }
                    if (disk.noQuota) {
                        return "Занято: " + disk.usedStr;
                    }
                    return rowRoot.showTotal ? ("Занято: " + disk.usedStr + " / " + disk.totalStr) : ("Занято: " + disk.usedStr);
                }
            }

            QQC2.Label {
                visible: !disk.mounted || rowRoot.showFree
                font.pixelSize: Math.round(Kirigami.Theme.smallFont.pixelSize * rowRoot.uiScale)
                opacity: 0.75
                text: {
                    if (disk.mounted) {
                        return disk.noQuota ? disk.freeStr : ("Свободно: " + disk.freeStr);
                    }
                    if (disk.hasCache) {
                        return disk.noQuota ? disk.freeStr : ("Свободно: " + disk.freeStr);
                    }
                    return disk.fs;
                }
            }
        }
    }
}
