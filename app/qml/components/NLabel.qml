import QtQuick
import "Designs.js" as Designs

// Kleines Label. Nothing: Monospace in Großbuchstaben; andere Designs: Schrift und Schreibweise des Designs.
Text {
    property string mono: "Consolas"
    readonly property var ds: Designs.get(islandSettings.data.design)
    font.family: mono
    font.pixelSize: 10
    font.letterSpacing: ds.upperLabels ? 1.6 : ds.labelSpacing
    font.capitalization: ds.upperLabels ? Font.AllUppercase : (ds.lowerLabels ? Font.AllLowercase : Font.MixedCase)
    font.weight: ds.upperLabels ? Font.Normal : Font.DemiBold
    textFormat: Text.PlainText
}
