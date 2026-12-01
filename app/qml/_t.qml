
import QtQuick
import "components"
Rectangle {
    width: 524; height: 192
    color: "#0a0f1e"
    LunaraMedia { id: lm; anchors.fill: parent; host: winhost }
    Timer { interval: 1500; running: true; onTriggered: {
        function walk(it, depth){
            if(!it || depth>8) return
            var nm = "?"
            try { nm = it.toString().split("@")[0].split("{")[0].trim() } catch(e){}
            var p = it.mapToItem ? it.mapToItem(lm, 0, 0) : Qt.point(it.x, it.y)
            var chain = true, a = it
            while(a && a !== lm){ if(a.visible === false){ chain = false; break } a = a.parent }
            if(it.width>0 && it.height>0 && chain && it.opacity !== 0)
                console.log("GEO", depth, nm, Math.round(p.x), Math.round(p.y), Math.round(it.width), Math.round(it.height))
            for(var i=0;i<it.children.length;i++) walk(it.children[i], depth+1)
        }
        walk(lm, 0)
        // find infoCol: first QQuickColumn under card
        function findCol(it){
            if(!it) return null
            if(it.toString().indexOf("Column")>=0) return it
            for(var i=0;i<it.children.length;i++){ var r=findCol(it.children[i]); if(r) return r }
            return null
        }
        var cols = []
        ;(function rec(it){ if(!it) return; if(it.toString().indexOf("Column")>=0) cols.push(it); for(var i=0;i<it.children.length;i++) rec(it.children[i]) })(lm)
        for(var ci=0; ci<cols.length; ci++){
            var col=cols[ci]
            console.log("COL",ci,"children:",col.children.length,"w:",Math.round(col.width),"h:",Math.round(col.height),"ih:",Math.round(col.implicitHeight),"x:",Math.round(col.x),"y:",Math.round(col.y),"vis:",col.visible,"par:",col.parent?col.parent.toString().split("@")[0].split("{")[0].trim():"null","enabled:",col.enabled,"pos:",col.positioning!==undefined?col.positioning:"?")
            for(var i=0;i<col.children.length;i++){
                var c=col.children[i]
                console.log("  CHILD",i,"y=",Math.round(c.y),"h=",Math.round(c.height),"vis=",c.visible)
            }
        }
        Qt.quit()
    } }
}
