import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import "Translator.js" as Tr

ColumnLayout {
    id: view

    required property string displayStyle
    required property var selectedMetrics
    required property color foreground
    required property color secondary
    required property color accent
    property Item monitor: null
    readonly property bool roomy: width >= 205 || height >= 108
    readonly property int chartHeight: Math.max(14, Math.min(74,
        Math.floor((height - spacing * (metrics.count - 1)) / Math.max(1, metrics.count))))
    spacing: 4

    PlasmaComponents.Label {
        visible: metrics.count === 0
        Layout.fillWidth: true
        text: Tr.t("No metrics selected")
        color: view.secondary
        elide: Text.ElideRight
    }

    Repeater {
        id: metrics
        model: ["cpu", "ram", "temp"].filter(key => view.selectedMetrics.includes(key))

        RowLayout {
            id: metric

            required property string modelData
            readonly property bool temperature: modelData === "temp"
            readonly property bool available: temperature ? (view.monitor?.tempAvailable ?? false)
                : modelData === "cpu" ? (view.monitor?.cpuAvailable ?? false) : (view.monitor?.ramAvailable ?? false)
            readonly property real reading: temperature ? (view.monitor?.cpuTemp ?? 0)
                : modelData === "cpu" ? (view.monitor?.cpuUsage ?? 0) : (view.monitor?.ramUsage ?? 0)
            readonly property real ratio: Math.max(0, Math.min(1, reading / 100))
            readonly property string unit: temperature ? " °C" : "%"
            property var samples: []
            Layout.fillWidth: true
            spacing: 6

            PlasmaComponents.Label {
                Layout.fillWidth: !(view.roomy && view.displayStyle === "graph")
                Layout.minimumWidth: 0
                Layout.maximumWidth: view.roomy ? Math.min(100, view.width / 3) : Number.POSITIVE_INFINITY
                text: metric.temperature ? Tr.t("CPU temperature") : metric.modelData.toUpperCase()
                color: view.secondary
                font.pointSize: 9
                elide: Text.ElideRight
            }

            Canvas {
                id: chart

                visible: metric.available && (view.displayStyle === "graph" || view.displayStyle === "gauge")
                Layout.fillWidth: view.roomy && view.displayStyle === "graph"
                Layout.preferredWidth: view.displayStyle === "gauge"
                    ? Math.min(view.roomy ? 70 : 29, view.chartHeight + 4)
                    : view.roomy ? 90 : 43
                Layout.minimumWidth: 24
                Layout.preferredHeight: Math.min(view.chartHeight, view.roomy ? 74 : 23)
                onVisibleChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.lineWidth = 2
                    ctx.lineCap = "round"
                    ctx.lineJoin = "round"

                    if (view.displayStyle === "gauge") {
                        const radius = Math.max(1, Math.min(width, height) / 2 - 2)
                        const start = Math.PI * 0.8
                        const sweep = Math.PI * 1.4
                        ctx.strokeStyle = view.secondary
                        ctx.beginPath()
                        ctx.arc(width / 2, height / 2, radius, start, start + sweep)
                        ctx.stroke()
                        ctx.strokeStyle = view.accent
                        ctx.beginPath()
                        ctx.arc(width / 2, height / 2, radius, start, start + sweep * metric.ratio)
                        ctx.stroke()
                    } else {
                        const samples = metric.samples.length > 1 ? metric.samples : [metric.reading, metric.reading]
                        if (view.roomy) {
                            ctx.strokeStyle = Qt.rgba(view.secondary.r, view.secondary.g, view.secondary.b, 0.30)
                            ctx.lineWidth = 1
                            ctx.beginPath()
                            ctx.moveTo(0, height / 2)
                            ctx.lineTo(width, height / 2)
                            ctx.stroke()
                            ctx.lineWidth = 2
                        }
                        ctx.strokeStyle = view.accent
                        ctx.beginPath()
                        for (let i = 0; i < samples.length; ++i) {
                            const x = 1 + (width - 2) * i / (samples.length - 1)
                            const y = height - 1 - (height - 2) * Math.max(0, Math.min(1, samples[i] / 100))
                            if (i === 0) ctx.moveTo(x, y)
                            else ctx.lineTo(x, y)
                        }
                        ctx.stroke()
                    }
                }
            }

            ColumnLayout {
                spacing: 1

                PlasmaComponents.Label {
                    Layout.alignment: Qt.AlignRight
                    text: metric.available ? Math.round(metric.reading) + metric.unit : "—"
                    color: view.foreground
                    font.pointSize: view.roomy ? 10 : 9
                }

                PlasmaComponents.Label {
                    visible: metric.available && view.roomy && view.width >= 205
                        && view.chartHeight >= 28 && metric.samples.length > 1
                    Layout.alignment: Qt.AlignRight
                    text: visible ? Math.round(Math.min.apply(null, metric.samples)) + "–"
                        + Math.round(Math.max.apply(null, metric.samples)) + metric.unit : ""
                    Accessible.name: Tr.t("Recorded range") + " " + text
                    color: view.secondary
                    font.pointSize: 8
                }
            }

            onRatioChanged: chart.requestPaint()

            Connections {
                target: view
                function onDisplayStyleChanged() { chart.requestPaint() }
                function onAccentChanged() { chart.requestPaint() }
            }

            Timer {
                interval: 1500
                running: view.displayStyle !== "text" && metric.available
                repeat: true
                triggeredOnStart: true
                onTriggered: {
                    metric.samples = metric.samples.slice(-119).concat(metric.reading)
                    chart.requestPaint()
                }
            }
        }
    }
}
