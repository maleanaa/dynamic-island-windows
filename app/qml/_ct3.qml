
import QtQuick
import "components"
Rectangle {
    width: 524; height: 192; color: "#111"
    Item {
        anchors.fill: parent
        Rectangle {
            id: card
            x: 12; y: 8; width: 500; height: 100; radius: 16; color: "#222"
            Column {
                id: infoCol
                x: 100
                y: 12
                width: card.width - 146
                spacing: 4
                Text {
                    width: parent.width - (likeBtn.visible ? 44 : 0)
                    text: ((page.st.player || "") + (page.st.album ? "  ·  " + page.st.album : "")).toUpperCase()
                    color: page.pink
                    font.family: page.host.uiFont
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width - (likeBtn.visible ? 44 : 0)
                    text: page.st.title || ""
                    color: page.host.fg
                    font.family: page.host.uiFont
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width - (likeBtn.visible ? 44 : 0)
                    text: page.st.artist || ""
                    color: "#ccc"
                    font.family: page.host.uiFont
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width - (likeBtn.visible ? 44 : 0)
                    visible: page.hasLyrics
                    text: page.hasSynced ? page.curLyric : page.plainLine
                    color: "#8ec"
                    font.family: page.host.uiFont
                    font.pixelSize: 10
                    font.weight: page.hasSynced ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                }
            }
            Item {
                id: likeBtn
                x: card.width - 46
                y: 12
                width: 30; height: 30
                visible: spotify.state.available === true
            }
        }
    }
    Timer { interval: 800; running: true; onTriggered: {
        var ys=[]; for(var i=0;i<infoCol.children.length;i++) ys.push(Math.round(infoCol.children[i].y))
        console.log("EXACT ys:", ys.join(","), "ih:", Math.round(infoCol.implicitHeight))
        Qt.quit()
    } }
}
