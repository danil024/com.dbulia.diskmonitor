import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    Plasmoid.title: Plasmoid.configuration.title || "Диски и хранилища"

    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : compactRepresentation

    property var physicalDisks: []
    property var removableDisks: []
    property var networkDisks: []
    property string lastError: ""

    readonly property string scriptPath: Qt.resolvedUrl("../scripts/disks.py").toString().replace(/^file:\/\//, "")

    function filterExcluded(list) {
        var raw = (Plasmoid.configuration.excludedMounts || "").trim();
        if (raw.length === 0) {
            return list;
        }
        var excluded = raw.split(",").map(s => s.trim()).filter(s => s.length > 0);
        if (excluded.length === 0) {
            return list;
        }
        return list.filter(item => excluded.indexOf(item.mount) === -1);
    }

    readonly property var visiblePhysical: (Plasmoid.configuration.showPhysical ?? true) ? filterExcluded(physicalDisks) : []
    readonly property var visibleRemovable: (Plasmoid.configuration.showRemovable ?? true) ? filterExcluded(removableDisks) : []
    readonly property var visibleNetwork: (Plasmoid.configuration.showNetwork ?? true) ? filterExcluded(networkDisks) : []

    function buildCommand() {
        var cmd = "python3 \"" + scriptPath + "\"";
        if (Plasmoid.configuration.showBoot) {
            cmd += " --show-boot";
        }
        if (Plasmoid.configuration.showUnmountedNetwork) {
            cmd += " --show-unmounted";
        }
        var quotas = (Plasmoid.configuration.s3Quotas || "").trim();
        if (quotas.length > 0) {
            cmd += " --quotas \"" + quotas.replace(/"/g, "") + "\"";
        }
        return cmd;
    }

    function refresh() {
        executable.connectSource(buildCommand());
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            var stdout = data["stdout"] || "";
            var stderr = data["stderr"] || "";
            executable.disconnectSource(sourceName);

            if (stdout.trim().length > 0) {
                try {
                    var parsed = JSON.parse(stdout);
                    root.physicalDisks = parsed.physical || [];
                    root.removableDisks = parsed.removable || [];
                    root.networkDisks = parsed.network || [];
                    root.lastError = "";
                } catch (e) {
                    root.lastError = "Ошибка разбора данных";
                }
            } else if (stderr.trim().length > 0) {
                root.lastError = stderr.trim();
            }
        }
    }

    Timer {
        id: hotplugRefreshTimer
        interval: 1500
        repeat: false
        onTriggered: root.refresh()
    }

    Plasma5Support.DataSource {
        id: hotplugSource
        engine: "hotplug"
        onSourceAdded: hotplugRefreshTimer.restart()
        onSourceRemoved: hotplugRefreshTimer.restart()
    }

    Timer {
        id: refreshTimer
        interval: Math.max(5, Plasmoid.configuration.updateInterval) * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Connections {
        target: Plasmoid.configuration
        function onShowBootChanged() { root.refresh(); }
        function onShowUnmountedNetworkChanged() { root.refresh(); }
        function onS3QuotasChanged() { root.refresh(); }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: "Обновить сейчас"
            icon.name: "view-refresh"
            onTriggered: root.refresh()
        }
    ]

    compactRepresentation: MouseArea {
        implicitWidth: Kirigami.Units.iconSizes.medium
        implicitHeight: Kirigami.Units.iconSizes.medium
        onClicked: root.expanded = !root.expanded

        Kirigami.Icon {
            anchors.fill: parent
            source: "drive-harddisk"
        }
    }

    fullRepresentation: Item {
        id: fullRep
        Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        Layout.minimumHeight: Kirigami.Units.gridUnit * 10
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.preferredHeight: Math.max(Kirigami.Units.gridUnit * 14, contentCol.implicitHeight + Kirigami.Units.largeSpacing * 2)

        readonly property bool autoScale: Plasmoid.configuration.autoScale ?? true
        readonly property real uiScale: autoScale
            ? Math.max(0.85, Math.min(3.0, Math.min(width / (Kirigami.Units.gridUnit * 18), height / (Kirigami.Units.gridUnit * 12))))
            : Math.max(0.6, Math.min(3.0, (Plasmoid.configuration.manualScale ?? 100) / 100.0))

        readonly property bool showSectionHeaders: Plasmoid.configuration.showSectionHeaders ?? true

        ColumnLayout {
            id: mainLayout
            anchors.fill: parent
            anchors.margins: Math.round(Kirigami.Units.smallSpacing * fullRep.uiScale)
            spacing: Math.round(Kirigami.Units.smallSpacing * fullRep.uiScale)

            RowLayout {
                Layout.fillWidth: true
                visible: Plasmoid.configuration.showTitle ?? true
                spacing: Math.round(Kirigami.Units.smallSpacing * fullRep.uiScale)

                Item {
                    Layout.preferredWidth: refreshBtn.implicitWidth
                }

                Kirigami.Heading {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    level: 2
                    font.pixelSize: Math.round(Kirigami.Theme.defaultFont.pixelSize * 1.25 * fullRep.uiScale)
                    text: root.Plasmoid.title
                }

                QQC2.ToolButton {
                    id: refreshBtn
                    icon.name: "view-refresh"
                    icon.width: Math.round(Kirigami.Units.iconSizes.smallMedium * fullRep.uiScale)
                    icon.height: Math.round(Kirigami.Units.iconSizes.smallMedium * fullRep.uiScale)
                    display: QQC2.AbstractButton.IconOnly
                    opacity: hovered ? 1.0 : 0.6
                    onClicked: root.refresh()
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: "Обновить"
                }
            }

            QQC2.ScrollView {
                id: scrollView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: availableWidth
                QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

                ColumnLayout {
                    id: contentCol
                    width: scrollView.availableWidth
                    spacing: Math.round(Kirigami.Units.smallSpacing * fullRep.uiScale)

                    QQC2.Label {
                        visible: fullRep.showSectionHeaders && root.visiblePhysical.length > 0
                        text: "Физические диски"
                        font.pixelSize: Math.round(Kirigami.Theme.smallFont.pixelSize * fullRep.uiScale)
                        opacity: 0.7
                        Layout.fillWidth: true
                    }

                    Repeater {
                        model: root.visiblePhysical
                        delegate: DiskRow {
                            required property var modelData
                            disk: modelData
                            uiScale: fullRep.uiScale
                            barColor: Plasmoid.configuration.physicalColor || "#6c53a6"
                        }
                    }

                    Kirigami.Separator {
                        Layout.fillWidth: true
                        Layout.topMargin: Math.round(Kirigami.Units.smallSpacing * fullRep.uiScale)
                        Layout.bottomMargin: Math.round(Kirigami.Units.smallSpacing * fullRep.uiScale)
                        visible: fullRep.showSectionHeaders && root.visiblePhysical.length > 0 && root.visibleRemovable.length > 0
                    }

                    QQC2.Label {
                        visible: fullRep.showSectionHeaders && root.visibleRemovable.length > 0
                        text: "Съёмные устройства"
                        font.pixelSize: Math.round(Kirigami.Theme.smallFont.pixelSize * fullRep.uiScale)
                        opacity: 0.7
                        Layout.fillWidth: true
                    }

                    Repeater {
                        model: root.visibleRemovable
                        delegate: DiskRow {
                            required property var modelData
                            disk: modelData
                            uiScale: fullRep.uiScale
                            barColor: Plasmoid.configuration.removableColor || "#8da653"
                        }
                    }

                    Kirigami.Separator {
                        Layout.fillWidth: true
                        Layout.topMargin: Math.round(Kirigami.Units.smallSpacing * fullRep.uiScale)
                        Layout.bottomMargin: Math.round(Kirigami.Units.smallSpacing * fullRep.uiScale)
                        visible: fullRep.showSectionHeaders && (root.visiblePhysical.length > 0 || root.visibleRemovable.length > 0) && root.visibleNetwork.length > 0
                    }

                    QQC2.Label {
                        visible: fullRep.showSectionHeaders && root.visibleNetwork.length > 0
                        text: "Сетевые хранилища"
                        font.pixelSize: Math.round(Kirigami.Theme.smallFont.pixelSize * fullRep.uiScale)
                        opacity: 0.7
                        Layout.fillWidth: true
                    }

                    Repeater {
                        model: root.visibleNetwork
                        delegate: DiskRow {
                            required property var modelData
                            disk: modelData
                            uiScale: fullRep.uiScale
                            barColor: Plasmoid.configuration.networkColor || "#53a695"
                        }
                    }

                    QQC2.Label {
                        visible: root.visiblePhysical.length === 0 && root.visibleRemovable.length === 0 && root.visibleNetwork.length === 0
                        text: root.lastError.length > 0 ? root.lastError : "Нет данных о дисках"
                        font.pixelSize: Math.round(Kirigami.Theme.defaultFont.pixelSize * fullRep.uiScale)
                        opacity: 0.7
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                        Layout.fillWidth: true
                        Layout.topMargin: Kirigami.Units.largeSpacing
                    }
                }
            }
        }
    }
}
