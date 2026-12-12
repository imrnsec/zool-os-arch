// زول OS — أيقونة Phosphor مُضمَّنة (بلا ملفات SVG خارجية، بلا اعتماديات جديدة)
// الاستخدام: Icon { glyph: Icons.wifi; color: Theme.gold; size: 20 }
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string glyph: ""
    property color color: "#f3e6c8"
    property real size: 20
    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { xScale: root.size / 256; yScale: root.size / 256 }
        ShapePath {
            fillColor: root.color
            strokeWidth: -1
            PathSvg { path: root.glyph }
        }
    }
}
