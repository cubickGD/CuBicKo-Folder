// CBKStageEditor.hx — va en scripts/states/
import StringTools;
import Reflect;
import haxe.Json;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.text.FlxText;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.display.BitmapData;
import lime.system.System;
import funkin.objects.Character;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

var root:String = "";
var jsonPath:String = "";
var stageName:String = "";
var data:Dynamic = null;
var canSave:Bool = true;
var dirty:Bool = false;
var reordered:Bool = false;
var askExit:Bool = false;
var askSave:Bool = false;

// cámaras: 0 = bf, 1 = oponente, 2 = gf
var camMode:Bool = false;
var camSel:Int = 0;
var camOff:Array<Dynamic> = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
var camGfx:Array<Dynamic> = [];
var camKeys:Array<String> = ["camera_boyfriend", "camera_opponent", "camera_girlfriend"];
var camIds:Array<String> = ["boyfriend", "dad", "girlfriend"];
var camNames:Array<String> = ["BF", "Oponente", "GF"];
var camCols:Array<Int> = [0xFF33BBFF, 0xFFFF4455, 0xFF55FF66];
var msg:String = "";

// cada item: {id, key, obj, spr, x, y, sx, sy, fx, fy, a, z, offX, offY, show}
var items:Array<Dynamic> = [];
var sel:Dynamic = null;
var history:Array<Dynamic> = [];
var images:Array<String> = [];
var sent:Dynamic = {}; // imágenes ya pasadas a su carpeta
var adding:Bool = false;
var page:Int = 0;
var fine:Bool = false;
var hud:Bool = true;

var worldCam:FlxCamera;
var uiCam:FlxCamera;
var previewCam:FlxCamera;
var previewK:Float = 0.25; // tamaño de la ventanita respecto a 1280x720
var previewX:Float = 0.0;
var previewY:Float = 0.0;
var ui:Array<Dynamic> = [];
var btns:Array<Dynamic> = [];
var s:Float = 1.0;
var panelX:Float = 0.0;
var colX:Float = 0.0; // columna de modos
var tab:Int = 0; // 0 = posición, 1 = apariencia
var changing:Bool = false;

var drag:String = "";
var info:FlxText = null;
var moved:Bool = false;
var downX:Float = 0.0;
var downY:Float = 0.0;
var baseX:Float = 0.0;
var baseY:Float = 0.0;

var names:Array<String> = ["X", "Y", "Escala X", "Escala Y", "Scroll X", "Scroll Y", "Alpha"];

function getProp(it:Dynamic, i:Int):Float {
    return [it.x, it.y, it.sx, it.sy, it.fx, it.fy, it.a][i];
}

function setProp(it:Dynamic, i:Int, v:Float):Void {
    if (i == 0) it.x = v;
    else if (i == 1) it.y = v;
    else if (i == 2) it.sx = v;
    else if (i == 3) it.sy = v;
    else if (i == 4) it.fx = v;
    else if (i == 5) it.fy = v;
    else it.a = v;
}

// ---------- carga ----------

function baseDir():String {
    var base:String = "";
    try { base = Sys.getCwd(); } catch(e:Dynamic) {}
    if (base == null || base == "" || base == "/") {
        try { base = Std.string(System.applicationStorageDirectory); } catch(e2:Dynamic) { base = ""; }
    }
    if (base != "" && !StringTools.endsWith(base, "/")) base += "/";
    return base;
}

function modData():String { return baseDir() + "content/CuBicKo-Folder/data/stages/"; }

function isFolderStage(path:String):Bool { return StringTools.endsWith(path, "/data.json"); }

function hxPath(path:String):String {
    return isFolderStage(path) ? path.substr(0, path.length - 9) + "script.hx" : path.substr(0, path.length - 5) + ".hx";
}

// ruta del JSON dentro de data/stages/, con el mismo formato que el original
function dataPath():String {
    var parts:Array<String> = jsonPath.split("/");
    if (isFolderStage(jsonPath)) return modData() + parts[parts.length - 2] + "/data.json";
    return modData() + parts[parts.length - 1];
}

function modImages():String { return baseDir() + "content/CuBicKo-Folder/images/"; }

function num(v:Dynamic, i:Int, fb:Float):Float {
    if (v == null || Std.string(Type.typeof(v)) != "TClass(Class<Array>)") return fb;
    var list:Array<Dynamic> = v;
    return (list.length > i) ? list[i] : fb;
}

function round2(v:Float):Float { return Math.round(v * 100) / 100; }

function loadStage():Void {
    root = baseDir() + "CBK Stages/";
    if (!FileSystem.exists(root)) FileSystem.createDirectory(root);
    if (!FileSystem.exists(root + "images")) FileSystem.createDirectory(root + "images");

    var path:String = FlxG.save.data.cbkStagePath;
    stageName = FlxG.save.data.cbkStageName;
    if (path == null || stageName == null) {
        var n:Int = 1;
        while (FileSystem.exists(root + "stage" + n + ".json")) n++;
        stageName = "stage" + n;
        jsonPath = root + stageName + ".json";
        data = {directory: "", defaultZoom: 0.9, isPixelStage: false, boyfriend: [770, 100], girlfriend: [400, 130], opponent: [100, 100]};
        dirty = true;
    } else {
        jsonPath = (FileSystem.exists(path) && FileSystem.isDirectory(path)) ? path + "/data.json" : path;
        try {
            data = FileSystem.exists(jsonPath) ? Json.parse(StringTools.replace(File.getContent(jsonPath), "\uFEFF", "")) : {};
        } catch(e:Dynamic) {
            data = {}; canSave = false; msg = "JSON con errores: no se guardará";
        }
    }

    addChar("girlfriend", "girlfriend", "gf", [400, 130], data.gfZIndex, 100, data.girlfriend);
    addChar("dad", "opponent", "yellow", [100, 100], data.dadZIndex, 200, data.opponent);
    addChar("boyfriend", "boyfriend", "bf", [770, 100], data.bfZIndex, 300, data.boyfriend);
    var objs:Array<Dynamic> = data.stageObjects;
    if (objs != null) for (o in objs) addObj(o);
    items.sort(function(a:Dynamic, b:Dynamic):Int { return Std.int(a.z - b.z); });
    var saved:Array<Dynamic> = [data.camera_boyfriend, data.camera_opponent, data.camera_girlfriend];
    for (i in 0...3) camOff[i] = [num(saved[i], 0, 0), num(saved[i], 1, 0)];
}

function addChar(id:String, key:String, who:String, fb:Array<Float>, z:Dynamic, zfb:Int, pos:Dynamic):Void {
    var gf:Bool = id == "girlfriend";
    var it:Dynamic = {id: id, key: key, obj: null, spr: null, x: num(pos, 0, fb[0]), y: num(pos, 1, fb[1]), sx: 1.0, sy: 1.0,
        fx: gf ? 0.95 : 1.0, fy: gf ? 0.95 : 1.0, a: 1.0, z: (z == null) ? zfb : z, offX: 0.0, offY: 0.0, show: true};
    try {
        it.spr = new Character(0, 0, who, id == "boyfriend");
        it.offX = it.spr.positionArray[0];
        it.offY = it.spr.positionArray[1];
    } catch(e:Dynamic) {
        if (it.spr == null) it.spr = new FlxSprite().makeGraphic(300, 500, 0x88FFFFFF);
    }
    items.push(it);
}

function addObj(o:Dynamic):Dynamic {
    var spr:FlxSprite = new FlxSprite();
    try {
        var disk:String = root + "images/" + o.asset;
        if (!FileSystem.exists(disk + ".png")) disk = modImages() + o.asset;
        if (!FileSystem.exists(disk + ".png") && FileSystem.exists(modImages() + "stages/" + o.asset + ".png")) disk = modImages() + "stages/" + o.asset;
        var gfx:Dynamic = null;
        if (FileSystem.exists(disk + ".png")) gfx = BitmapData.fromFile(disk + ".png");
        if (o.animations != null && o.animations.length > 0) {
            spr.frames = (gfx != null) ? FlxAtlasFrames.fromSparrow(gfx, File.getContent(disk + ".xml")) : Paths.getSparrowAtlas(o.asset);
            spr.animation.addByPrefix("a", o.animations[0].name, 24, true);
            spr.animation.play("a");
        } else spr.loadGraphic((gfx != null) ? gfx : Paths.image(o.asset));
    } catch(e:Dynamic) { spr.makeGraphic(200, 200, 0x88FF00FF); }

    var it:Dynamic = {id: o.id, key: "", obj: o, spr: spr, x: num(o.position, 0, 0), y: num(o.position, 1, 0),
        sx: num(o.scale, 0, 1), sy: num(o.scale, 1, 1), fx: num(o.scrollFactor, 0, 1), fy: num(o.scrollFactor, 1, 1),
        a: (o.alpha == null) ? 1.0 : o.alpha, z: (o.zIndex == null) ? 0 : o.zIndex, offX: 0.0, offY: 0.0, show: true};
    items.push(it);
    return it;
}

// ---------- mundo ----------

function place(it:Dynamic):Void {
    var p:FlxSprite = it.spr;
    if (it.obj != null) {
        p.scale.set(it.sx, it.sy);
        p.updateHitbox();
        p.alpha = Math.max(0.2, it.a); // nunca invisible del todo en el editor
    }
    p.scrollFactor.set(it.fx, it.fy);
    p.setPosition(it.x + it.offX, it.y + it.offY);
    p.visible = it.show;
}

function redrawWorld():Void {
    for (it in items) remove(it.spr);
    for (it in items) { it.spr.cameras = [worldCam, previewCam]; add(it.spr); place(it); }
}

function hit(it:Dynamic, px:Float, py:Float):Bool {
    var wx:Float = (px - FlxG.width * 0.5) / worldCam.zoom + FlxG.width * 0.5 + worldCam.scroll.x * it.fx;
    var wy:Float = (py - FlxG.height * 0.5) / worldCam.zoom + FlxG.height * 0.5 + worldCam.scroll.y * it.fy;
    return wx >= it.spr.x && wx <= it.spr.x + it.spr.width && wy >= it.spr.y && wy <= it.spr.y + it.spr.height;
}

// ---------- cámaras ----------

function stageZoom():Float {
    var t:String = (data.defaultZoom == null) ? "" : Std.string(Type.typeof(data.defaultZoom));
    return (t == "TInt" || t == "TFloat") ? data.defaultZoom : 0.9;
}

// punto al que mira la cámara del juego (fórmula de Psych)
function camPoint(i:Int):Dynamic {
    for (it in items) {
        if (it.obj != null || it.id != camIds[i]) continue;
        var cx:Float = 0;
        var cy:Float = 0;
        try { cx = it.spr.cameraPosition[0]; cy = it.spr.cameraPosition[1]; } catch(e:Dynamic) {}
        var mx:Float = it.spr.x + it.spr.width * 0.5;
        var my:Float = it.spr.y + it.spr.height * 0.5;
        if (i == 0) { mx += -100 - cx; my += -100 + cy; }
        else if (i == 1) { mx += 150 + cx; my += -100 + cy; }
        else { mx += cx; my += cy; }
        return {x: mx + camOff[i][0], y: my + camOff[i][1]};
    }
    return {x: 0.0, y: 0.0};
}

function camRect(n:Int, x:Float, y:Float, w:Float, h:Float, col:Int, show:Bool):Void {
    if (camGfx[n] == null) {
        var g:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFFFFFFFF);
        g.cameras = [worldCam];
        camGfx[n] = g;
    }
    var spr:FlxSprite = camGfx[n];
    remove(spr);
    add(spr); // siempre encima del escenario
    spr.setGraphicSize(Std.int(Math.max(1, w)), Std.int(Math.max(1, h)));
    spr.updateHitbox();
    spr.setPosition(x, y);
    spr.color = col;
    spr.visible = show;
}

// cruz por cada cámara y marco de la seleccionada
function updateCams():Void {
    var on:Bool = camMode && hud;
    for (i in 0...3) {
        var c:Dynamic = camPoint(i);
        camRect(i * 2, c.x - 30, c.y - 4, 60, 8, camCols[i], on);
        camRect(i * 2 + 1, c.x - 4, c.y - 30, 8, 60, camCols[i], on);
    }
    var t:Dynamic = camPoint(camSel);
    var w:Float = 1280 / stageZoom();
    var h:Float = 720 / stageZoom();
    var col:Int = camCols[camSel];
    camRect(6, t.x - w * 0.5, t.y - h * 0.5, w, 6, col, on);
    camRect(7, t.x - w * 0.5, t.y + h * 0.5 - 6, w, 6, col, on);
    camRect(8, t.x - w * 0.5, t.y - h * 0.5, 6, h, col, on);
    camRect(9, t.x + w * 0.5 - 6, t.y - h * 0.5, 6, h, col, on);
}

function onCamCross(px:Float, py:Float):Bool {
    var c:Dynamic = camPoint(camSel);
    var sx:Float = (c.x - worldCam.scroll.x - FlxG.width * 0.5) * worldCam.zoom + FlxG.width * 0.5;
    var sy:Float = (c.y - worldCam.scroll.y - FlxG.height * 0.5) * worldCam.zoom + FlxG.height * 0.5;
    return Math.abs(px - sx) <= 50 * s && Math.abs(py - sy) <= 50 * s;
}

function row(y:Float, str:String, minus:String, plus:String, i:Int):Void {
    var pw:Float = FlxG.width - panelX;
    box(panelX + 8 * s, y, pw - 16 * s, 56 * s, 0xFF46687F);
    box(panelX + 12 * s, y + 4 * s, pw - 152 * s, 48 * s, 0xFF1D2B33);
    label(panelX + 12 * s, y + 19 * s, pw - 152 * s, str, 16, "center");
    button(FlxG.width - 136 * s, y + 4 * s, 60 * s, 48 * s, "-", 0xFF3A647C, minus, i);
    button(FlxG.width - 72 * s, y + 4 * s, 60 * s, 48 * s, "+", 0xFF3A647C, plus, i);
}

function arrows(y:Float, str:String):Void {
    var pw:Float = FlxG.width - panelX;
    box(panelX + 8 * s, y, pw - 16 * s, 56 * s, 0xFF46687F);
    box(panelX + 12 * s, y + 4 * s, pw - 232 * s, 48 * s, 0xFF1D2B33);
    label(panelX + 12 * s, y + 19 * s, pw - 232 * s, str, 14, "center");
    var icons:Array<String> = ["<", ">", "^", "v"];
    for (i in 0...4) button(FlxG.width - (216 - i * 52) * s, y + 4 * s, 48 * s, 48 * s, icons[i], 0xFF3A647C, "move", i);
}

function header(str:String):Void {
    box(panelX + 8 * s, 8 * s, FlxG.width - panelX - 16 * s, 40 * s, 0xFF5893A0);
    label(panelX, 17 * s, FlxG.width - panelX, str, 20, "center");
}

function drawCamPanel(pw:Float):Void {
    header("CÁMARA: " + camNames[camSel]);
    arrows(64 * s, "X: " + camOff[camSel][0] + "  Y: " + camOff[camSel][1]);
    row(128 * s, "Zoom juego: " + stageZoom(), "camMinus", "camPlus", 2);
    button(panelX + 8 * s, 192 * s, pw - 16 * s, 52 * s, "Ver esta cámara", 0xFF3E8E5A, "camView", 0);
    button(panelX + 8 * s, 252 * s, pw - 16 * s, 52 * s, "Reiniciar cámara", 0xFFB84848, "camReset", 0);
    button(panelX + 8 * s, 660 * s, pw - 16 * s, 52 * s, fine ? "Paso fino" : "Paso normal", 0xFF4560AC, "fine", 0);
}

// ---------- ventanita del PlayState ----------

function updatePreview():Void {
    if (previewCam == null || data == null) return;
    previewCam.visible = hud && !askSave;
    var c:Dynamic = camPoint(camSel);
    previewCam.zoom = stageZoom();
    previewCam.scroll.set(c.x - 640, c.y - 360);
}

// marco de la ventanita (tocar cambia de cámara)
function drawPreviewFrame():Void {
    var x:Float = previewX;
    var y:Float = previewY;
    var w:Float = 1280 * previewK;
    var h:Float = 720 * previewK;
    var col:Int = camCols[camSel];
    box(x - 3, y - 3, w + 6, 3, col);
    box(x - 3, y + h, w + 6, 3, col);
    box(x - 3, y, 3, h, col);
    box(x + w, y, 3, h, col);
    btns.push({x: x, y: y, w: w, h: h, act: "nextCam", i: 0});
}

// ---------- historial ----------

function snapshot():Void {
    var snap:Array<Dynamic> = [];
    for (it in items) snap.push({it: it, v: [it.x, it.y, it.sx, it.sy, it.fx, it.fy, it.a], z: it.z});
    var cams:Array<Dynamic> = [];
    for (c in camOff) cams.push([c[0], c[1]]);
    history.push({list: snap, reordered: reordered, cams: cams, zoom: data.defaultZoom});
    if (history.length > 40) history.shift();
    dirty = true;
}

function undo():Void {
    if (history.length == 0) { msg = "Nada que deshacer"; return; }
    var h:Dynamic = history.pop();
    for (it in items) remove(it.spr);
    items = [];
    var list:Array<Dynamic> = h.list;
    for (e in list) {
        var it:Dynamic = e.it;
        for (i in 0...7) setProp(it, i, e.v[i]);
        it.z = e.z;
        items.push(it);
    }
    reordered = h.reordered;
    camOff = h.cams;
    data.defaultZoom = h.zoom;
    if (items.indexOf(sel) < 0) sel = null;
    dirty = true;
    redrawWorld();
}

// ---------- interfaz ----------

function box(x:Float, y:Float, w:Float, h:Float, col:Int):Void {
    var b:FlxSprite = new FlxSprite(x, y).makeGraphic(Std.int(w), Std.int(h), col);
    b.cameras = [uiCam];
    add(b);
    ui.push(b);
}

function label(x:Float, y:Float, w:Float, str:String, size:Int, align:String):Void {
    var t:FlxText = new FlxText(x, y, w, str, Std.int(size * s));
    t.setFormat(Paths.font("vcr.ttf"), Std.int(size * s), 0xFFFFFFFF, align);
    t.cameras = [uiCam];
    add(t);
    ui.push(t);
}

function button(x:Float, y:Float, w:Float, h:Float, str:String, col:Int, act:String, i:Int):Void {
    box(x, y, w, h, col);
    label(x, y + (h - 18 * s) * 0.5, w, str, 16, "center");
    btns.push({x: x, y: y, w: w, h: h, act: act, i: i});
}

function drawUI():Void {
    for (o in ui) { remove(o, true); o.destroy(); }
    ui = []; btns = [];
    updateCams();
    updatePreview();
    if (!hud) {
        if (camMode) {
            // barras negras: solo se ve el área 16:9
            var vw:Float = Math.min(FlxG.width, FlxG.height * 16 / 9);
            var vh:Float = vw * 9 / 16;
            var mx:Float = (FlxG.width - vw) * 0.5;
            var my:Float = (FlxG.height - vh) * 0.5;
            if (mx >= 1) { box(0, 0, mx, FlxG.height, 0xFF000000); box(FlxG.width - mx, 0, mx, FlxG.height, 0xFF000000); }
            if (my >= 1) { box(0, 0, FlxG.width, my, 0xFF000000); box(0, FlxG.height - my, FlxG.width, my, 0xFF000000); }
        }
        button(8 * s, 8 * s, 110 * s, 44 * s, "Menú", 0xEE5B3A75, "hud", 0);
        return;
    }

    var W:Float = FlxG.width;
    var H:Float = FlxG.height;
    var pw:Float = W - panelX;

    if (askSave) {
        var bx:Float = (W - 460 * s) * 0.5;
        box(0, 0, W, H, 0xBB000000);
        box(bx, 180 * s, 460 * s, 330 * s, 0xFF2A2C4E);
        label(bx, 205 * s, 460 * s, "¿Dónde guardar?", 24, "center");
        button(bx + 30 * s, 260 * s, 400 * s, 64 * s, "Mantener stage", 0xFF3E8E5A, "saveKeep", 0);
        button(bx + 30 * s, 340 * s, 400 * s, 64 * s, "Enviar al data", 0xFF4560AC, "saveData", 0);
        button(bx + 30 * s, 430 * s, 400 * s, 52 * s, "Cancelar", 0xFFB84848, "saveCancel", 0);
        return;
    }

    // arriba del escenario
    button(8 * s, 8 * s, 80 * s, 44 * s, "Zoom -", 0xDD2A2C4E, "zoomOut", 0);
    button(96 * s, 8 * s, 80 * s, 44 * s, "Zoom +", 0xDD2A2C4E, "zoomIn", 0);
    button(184 * s, 8 * s, 90 * s, 44 * s, "Ocultar", 0xDD2A2C4E, "hud", 0);
    label(284 * s, 22 * s, colX - 292 * s, stageName + (dirty ? " *" : "") + "  " + msg, 16, "left");

    // columna: ventanita, modos, guardar, inicio
    box(colX, 0, W - colX, H, 0xFF6461A8);
    drawPreviewFrame();
    var cw:Float = panelX - colX - 16 * s;
    var cx:Float = colX + 8 * s;
    button(cx, 112 * s, cw, 64 * s, "Cámaras", camMode ? 0xFF4560AC : 0xFF23345C, "cams", 0);
    button(cx, 184 * s, cw, 64 * s, "Objetos", (!camMode && !adding) ? 0xFF4560AC : 0xFF23345C, "objs", 0);
    button(cx, 256 * s, cw, 64 * s, "Sprites", adding ? 0xFF4560AC : 0xFF23345C, "add", 0);
    button(cx, 400 * s, cw, 64 * s, "Guardar", 0xFF3E8E5A, "save", 0);
    button(cx, 472 * s, cw, 64 * s, "Deshacer", 0xFF23345C, "undo", 0);
    button(cx, 648 * s, cw, 64 * s, "Inicio", 0xFF8A93C0, "exit", 0);

    drawBar();
    box(panelX, 0, pw, H, 0xFF273D49);
    if (adding) drawSprites(pw);
    else if (camMode) drawCamPanel(pw);
    else drawObject(pw);
}

// barra inferior: selector y acciones
function drawBar():Void {
    var y:Float = FlxG.height - 132 * s;
    box(0, y, colX, 132 * s, 0xEE6461A8);
    var bw:Float = (colX - 48 * s) / 5;
    button(8 * s, y + 8 * s, bw, 52 * s, "<", 0xFF8A93C0, "prevSel", -1);
    button(colX - bw - 8 * s, y + 8 * s, bw, 52 * s, ">", 0xFF8A93C0, "prevSel", 1);
    var mid:Float = colX - 2 * bw - 32 * s;
    var cell:Float = mid / 3;
    var idx:Int = camMode ? camSel : Std.int(Math.max(0, items.indexOf(sel)));
    var first:Int = Std.int(idx / 3) * 3;
    var total:Int = camMode ? 3 : items.length;
    for (n in 0...3) {
        var i:Int = first + n;
        if (i >= total) break;
        var on:Bool = camMode ? i == camSel : items[i] == sel;
        button(bw + 16 * s + n * cell, y + 8 * s, cell - 6 * s, 52 * s, camMode ? camNames[i] : items[i].id,
            on ? 0xFF6B68B0 : 0xFF2A2C4E, camMode ? "camSel" : "select", i);
    }
    if (camMode) return;
    var names2:Array<String> = ["Borrar", "Agregar", "Duplicar", "Atrás", "Frente"];
    var acts:Array<String> = ["del", "add", "dup", "layer", "layer"];
    var cols:Array<Int> = [0xFFB84848, 0xFF64AC50, 0xFF4560AC, 0xFF8A93C0, 0xFF8A93C0];
    for (i in 0...5) button(8 * s + i * (bw + 8 * s), y + 68 * s, bw, 56 * s, names2[i], cols[i], acts[i], i == 3 ? -1 : 1);
}

function drawObject(pw:Float):Void {
    header("OBJETO");
    var half:Float = (pw - 16 * s) * 0.5;
    button(panelX + 8 * s, 48 * s, half, 40 * s, "POSICIÓN", tab == 0 ? 0xFF46727D : 0xFF345A61, "tab", 0);
    button(panelX + 8 * s + half, 48 * s, half, 40 * s, "APARIENCIA", tab == 1 ? 0xFF46727D : 0xFF345A61, "tab", 1);
    if (sel == null) {
        label(panelX + 16 * s, 140 * s, pw - 32 * s, "Toca un objeto para editarlo", 18, "center");
        return;
    }
    var full:Bool = sel.obj != null;
    if (tab == 0) {
        arrows(100 * s, "X: " + sel.x + "  Y: " + sel.y);
        if (full) {
            row(164 * s, "Factor de scroll X: " + sel.fx, "minus", "plus", 4);
            row(228 * s, "Factor de scroll Y: " + sel.fy, "minus", "plus", 5);
            row(292 * s, "Escala X: " + sel.sx, "minus", "plus", 2);
            row(356 * s, "Escala Y: " + sel.sy, "minus", "plus", 3);
        }
    } else {
        if (full) {
            button(panelX + 8 * s, 100 * s, pw - 16 * s, 56 * s, "Imagen: " + sel.obj.asset + "  (cambiar)", 0xFF46687F, "change", 0);
            row(164 * s, "Opacidad: " + sel.a, "minus", "plus", 6);
        }
        button(panelX + 8 * s, 228 * s, pw - 16 * s, 56 * s, "Visible en editor: " + (sel.show ? "SÍ" : "NO"), 0xFF46687F, "visible", 0);
    }
    button(panelX + 8 * s, 660 * s, pw - 16 * s, 52 * s, fine ? "Paso fino" : "Paso normal", 0xFF4560AC, "fine", 0);
}

// gestor de sprites: miniaturas 3 x 3
function drawSprites(pw:Float):Void {
    header(changing ? "CAMBIAR IMAGEN" : "GESTOR DE SPRITES");
    var total:Int = Std.int(Math.max(1, Math.ceil(images.length / 9)));
    page = (page + total) % total;
    var cell:Float = (pw - 32 * s) / 3;
    for (n in 0...9) {
        var i:Int = page * 9 + n;
        if (i >= images.length) break;
        var x:Float = panelX + 8 * s + (n % 3) * (cell + 8 * s);
        var y:Float = 56 * s + Std.int(n / 3) * (cell + 36 * s);
        box(x, y, cell, cell + 28 * s, 0xFF46687F);
        var src:String = findAsset(images[i]);
        if (src != null) {
            var t:FlxSprite = new FlxSprite().loadGraphic(BitmapData.fromFile(src + ".png"));
            var k:Float = Math.min((cell - 12 * s) / t.frameWidth, (cell - 12 * s) / t.frameHeight);
            t.scale.set(k, k);
            t.updateHitbox();
            t.setPosition(x + (cell - t.width) * 0.5, y + (cell - t.height) * 0.5);
            t.cameras = [uiCam];
            add(t);
            ui.push(t);
        }
        var parts:Array<String> = images[i].split("/");
        label(x, y + cell + 4 * s, cell, parts[parts.length - 1].substr(0, 12), 12, "center");
        btns.push({x: x, y: y, w: cell, h: cell + 28 * s, act: "pick", i: i});
    }
    if (images.length == 0) label(panelX + 16 * s, 120 * s, pw - 32 * s, "Pon tus PNG en\nCBK Stages/images/", 18, "center");
    button(panelX + 8 * s, 660 * s, 110 * s, 52 * s, "< Pág", 0xFF3A647C, "page", -1);
    label(panelX + 122 * s, 678 * s, pw - 244 * s, (page + 1) + "/" + total, 18, "center");
    button(FlxG.width - 118 * s, 660 * s, 110 * s, 52 * s, "Pág >", 0xFF3A647C, "page", 1);
}

// ---------- acciones ----------

function scanImages(base:String, sub:String):Void {
    var dir:String = base + sub;
    if (!FileSystem.exists(dir)) return;
    for (f in FileSystem.readDirectory(dir)) {
        if (FileSystem.isDirectory(dir + f)) scanImages(base, sub + f + "/");
        else if (StringTools.endsWith(f.toLowerCase(), ".png")) images.push(sub + f.substr(0, f.length - 4));
    }
}

function uniqueId(name:String):String {
    var id:String = name;
    var n:Int = 2;
    var taken:Bool = true;
    while (taken) {
        taken = false;
        for (it in items) if (it.id == id) taken = true;
        if (taken) { id = name + n; n++; }
    }
    return id;
}

function topZ():Float {
    var z:Float = 10;
    for (it in items) if (it.z >= z) z = it.z + 10;
    return z;
}

// busca el PNG de un asset; devuelve la ruta sin extensión
function findAsset(asset:String):String {
    if (FileSystem.exists(root + "images/" + asset + ".png")) return root + "images/" + asset;
    if (FileSystem.exists(modImages() + asset + ".png")) return modImages() + asset;
    if (FileSystem.exists(modImages() + "stages/" + asset + ".png")) return modImages() + "stages/" + asset;
    return null;
}

// nombre del stage según su json / hx
function stageFolder(path:String):String {
    var parts:Array<String> = path.split("/");
    if (isFolderStage(path)) return parts[parts.length - 2];
    var file:String = parts[parts.length - 1];
    return file.substr(0, file.length - 5);
}

// copia la imagen (y su XML) a images/stages/<stage>/ y devuelve el nuevo asset
function sendToStages(asset:String, folder:String):String {
    var sub:String = "stages/" + folder + "/";
    if (StringTools.startsWith(asset, sub)) return asset;
    var src:String = findAsset(asset);
    if (src == null) {
        var prev:String = Reflect.field(sent, folder + "|" + asset);
        return (prev != null) ? prev : asset;
    }
    var dir:String = modImages() + sub;
    if (!FileSystem.exists(dir)) FileSystem.createDirectory(dir);
    var parts:Array<String> = asset.split("/");
    var base:String = parts[parts.length - 1];
    var name:String = base;
    var n:Int = 2;
    // nunca pisa otra imagen distinta con el mismo nombre
    while (FileSystem.exists(dir + name + ".png") && FileSystem.stat(dir + name + ".png").size != FileSystem.stat(src + ".png").size) {
        name = base + "_" + n;
        n++;
    }
    for (ext in [".png", ".xml"])
        if (FileSystem.exists(src + ext)) File.copy(src + ext, dir + name + ext);
    Reflect.setField(sent, folder + "|" + asset, sub + name);
    return sub + name;
}

// escribe el JSON con el mismo orden y formato que los stages del juego
function fmt(v:Dynamic, pad:String):String {
    var t:String = Std.string(Type.typeof(v));
    if (t == "TNull" || t == "TInt" || t == "TFloat" || t == "TBool" || t == "TClass(Class<String>)") return Json.stringify(v);
    if (t == "TClass(Class<Array>)") {
        var list:Array<Dynamic> = v;
        if (list.length == 0) return "[]";
        var inner:String = pad + "\t";
        var out:Array<String> = [];
        var simple:Bool = true;
        for (e in list) {
            var et:String = Std.string(Type.typeof(e));
            if (et != "TNull" && et != "TInt" && et != "TFloat" && et != "TBool" && et != "TClass(Class<String>)") simple = false;
            out.push(fmt(e, inner));
        }
        if (simple) return "[ " + out.join(", ") + " ]";
        return "[\n" + inner + out.join(",\n" + inner) + "\n" + pad + "]";
    }
    var inner:String = pad + "\t";
    var out:Array<String> = [];
    for (k in Reflect.fields(v)) out.push(Json.stringify(k) + ": " + fmt(Reflect.field(v, k), inner));
    return "{\n" + inner + out.join(",\n" + inner) + "\n" + pad + "}";
}

function stageJson():String {
    if (data.directory == null || Std.string(Type.typeof(data.directory)) != "TClass(Class<String>)") data.directory = "";
    var zoomType:String = (data.defaultZoom == null) ? "" : Std.string(Type.typeof(data.defaultZoom));
    if (zoomType != "TInt" && zoomType != "TFloat") data.defaultZoom = 0.9;
    if (data.isPixelStage == null || Std.string(Type.typeof(data.isPixelStage)) != "TBool") data.isPixelStage = false;
    return Json.stringify(data) + "\n";
}

function save(toData:Bool):Void {
    if (!canSave) { msg = "No se puede guardar: JSON con errores"; return; }
    try {
        var folder:String = stageFolder(toData ? dataPath() : jsonPath);
        for (it in items) if (it.obj != null) it.obj.asset = sendToStages(it.obj.asset, folder);
    } catch(e0:Dynamic) { msg = "No se pudieron pasar las imágenes"; report("ERROR imágenes: " + Std.string(e0), 0xFFFF5555); return; }
    var objs:Array<Dynamic> = [];
    var hasObjs:Bool = false;
    for (it in items) if (it.obj != null) hasObjs = true;
    for (i in 0...items.length) {
        var it:Dynamic = items[i];
        if (reordered) it.z = (i + 1) * 100;
        if (it.obj == null) {
            var writeZ:Bool = reordered || hasObjs || data.stageObjects != null;
            if (it.id == "boyfriend") {
                data.boyfriend = [it.x, it.y];
                if (writeZ) data.bfZIndex = it.z;
            } else if (it.id == "dad") {
                data.opponent = [it.x, it.y];
                if (writeZ) data.dadZIndex = it.z;
            } else {
                data.girlfriend = [it.x, it.y];
                if (writeZ) data.gfZIndex = it.z;
            }
        } else {
            it.obj.position = [it.x, it.y];
            it.obj.scale = [it.sx, it.sy];
            it.obj.scrollFactor = [it.fx, it.fy];
            it.obj.zIndex = it.z;
            if (it.a < 1 || it.obj.alpha != null) it.obj.alpha = it.a;
            objs.push(it.obj);
        }
    }
    if (objs.length > 0 || data.stageObjects != null) data.stageObjects = objs;
    if (data.camera_boyfriend != null || camOff[0][0] != 0 || camOff[0][1] != 0) data.camera_boyfriend = [camOff[0][0], camOff[0][1]];
    if (data.camera_opponent != null || camOff[1][0] != 0 || camOff[1][1] != 0) data.camera_opponent = [camOff[1][0], camOff[1][1]];
    if (data.camera_girlfriend != null || camOff[2][0] != 0 || camOff[2][1] != 0) data.camera_girlfriend = [camOff[2][0], camOff[2][1]];
    try {
        var dest:String = toData ? dataPath() : jsonPath;
        var dir:String = dest.substr(0, dest.lastIndexOf("/"));
        if (!FileSystem.exists(dir)) FileSystem.createDirectory(dir);
        File.saveContent(dest, stageJson());

        var src:String = hxPath(jsonPath);
        var hx:String = hxPath(dest);
        if (src != hx && FileSystem.exists(src)) {
            var code:String = File.getContent(src);
            // si ya había un script distinto en data, deja una copia .bak
            if (FileSystem.exists(hx) && File.getContent(hx) != code) File.copy(hx, hx + ".bak");
            File.saveContent(hx, code);
        } else if (!FileSystem.exists(hx)) File.saveContent(hx, "function onLoad() {}\n");

        FlxG.save.data.cbkStageName = stageName;
        FlxG.save.data.cbkStagePath = dest;
        FlxG.save.flush();
        dirty = false; msg = toData ? "Enviado a data/stages" : "Guardado en la carpeta original";
    } catch(e:Dynamic) { msg = "No se pudo guardar"; report("ERROR al guardar: " + Std.string(e), 0xFFFF5555); }
}

function trySave(toData:Bool):Void {
    try { save(toData); }
    catch(e:Dynamic) { msg = "No se pudo guardar"; report("ERROR al guardar: " + Std.string(e), 0xFFFF5555); }
}

function doAction(act:String, i:Int):Void {
    msg = "";
    if (act != "exit") askExit = false;
    var needsObj:Bool = act == "del" || act == "dup";
    if ((needsObj && (sel == null || sel.obj == null)) || ((act == "layer" || act == "move" && !camMode) && sel == null)) {
        msg = "Elige un objeto"; drawUI(); return;
    }
    switch (act) {
        case "exit":
            if (dirty && canSave && !askExit) { askExit = true; msg = "Sin guardar: toca Salir otra vez"; }
            else { FlxG.switchState(() -> new ScriptedState("CBKStageList")); return; }
        case "save":
            if (canSave) askSave = true;
            else msg = "No se puede guardar: JSON con errores";
        case "saveKeep": askSave = false; trySave(false);
        case "saveData": askSave = false; trySave(true);
        case "saveCancel": askSave = false;
        case "undo": undo();
        case "cams": camMode = true; adding = false;
        case "objs": camMode = false; adding = false;
        case "tab": tab = i;
        case "visible": sel.show = !sel.show; place(sel);
        case "prevSel":
            if (camMode) camSel = (camSel + i + 3) % 3;
            else if (items.length > 0) sel = items[(items.indexOf(sel) + i + items.length) % items.length];
        case "move":
            snapshot();
            var st:Float = fine ? 1 : 10;
            var mx:Float = (i == 0) ? -st : ((i == 1) ? st : 0);
            var my:Float = (i == 2) ? -st : ((i == 3) ? st : 0);
            if (camMode) camOff[camSel] = [camOff[camSel][0] + mx, camOff[camSel][1] + my];
            else { sel.x += mx; sel.y += my; place(sel); }
        case "camSel": camSel = i;
        case "nextCam": camSel = (camSel + 1) % 3;
        case "camMinus", "camPlus":
            snapshot();
            var dir:Float = (act == "camPlus") ? 1 : -1;
            if (i == 2) data.defaultZoom = round2(Math.max(0.1, stageZoom() + dir * (fine ? 0.01 : 0.05)));
            else camOff[camSel][i] = camOff[camSel][i] + dir * (fine ? 1 : 10);
        case "camReset": snapshot(); camOff[camSel] = [0.0, 0.0];
        case "camView":
            var c:Dynamic = camPoint(camSel);
            worldCam.zoom = stageZoom() * Math.min(FlxG.width, FlxG.height * 16 / 9) / 1280;
            worldCam.scroll.set(c.x - FlxG.width * 0.5, c.y - FlxG.height * 0.5);
            hud = false;
        case "zoomOut": worldCam.zoom = Math.max(0.15, worldCam.zoom - 0.05);
        case "zoomIn": worldCam.zoom = Math.min(2.0, worldCam.zoom + 0.05);
        case "hud": hud = !hud;
        case "select": sel = items[i];
        case "page": page += i;
        case "fine": fine = !fine;
        case "add", "change":
            changing = act == "change";
            camMode = false;
            images = [];
            scanImages(root + "images/", "");
            scanImages(modImages(), "EditorStage/");
            scanImages(modImages(), "stages/");
            adding = true; page = 0;
        case "pick":
            snapshot();
            var parts:Array<String> = images[i].split("/");
            if (changing && sel != null && sel.obj != null) {
                var old:Dynamic = sel;
                var o:Dynamic = Json.parse(Json.stringify(old.obj));
                o.asset = images[i];
                o.animations = null;
                o.position = [old.x, old.y];
                o.scale = [old.sx, old.sy];
                o.scrollFactor = [old.fx, old.fy];
                o.alpha = old.a;
                o.zIndex = old.z;
                var at:Int = items.indexOf(old);
                remove(old.spr);
                items.remove(old);
                sel = addObj(o);
                items.remove(sel);
                items.insert(at, sel);
            } else sel = addObj({id: uniqueId(parts[parts.length - 1]), asset: images[i], position: [0, 0], zIndex: topZ()});
            adding = false; changing = false; page = 0;
            redrawWorld();
        case "dup":
            snapshot();
            var copy:Dynamic = Json.parse(Json.stringify(sel.obj));
            copy.id = uniqueId(sel.id);
            copy.position = [sel.x + 40, sel.y + 40];
            copy.scale = [sel.sx, sel.sy];
            copy.scrollFactor = [sel.fx, sel.fy];
            copy.alpha = sel.a;
            copy.zIndex = topZ();
            sel = addObj(copy);
            redrawWorld();
        case "del":
            snapshot();
            remove(sel.spr);
            items.remove(sel);
            sel = null;
        case "minus", "plus":
            snapshot();
            var steps:Array<Float> = fine ? [1, 1, 0.01, 0.01, 0.01, 0.01, 0.01] : [10, 10, 0.1, 0.1, 0.05, 0.05, 0.1];
            var v:Float = getProp(sel, i) + ((act == "plus") ? steps[i] : -steps[i]);
            if (i == 2 || i == 3) v = Math.max(0.05, v);
            if (i == 6) v = Math.max(0, Math.min(1, v));
            setProp(sel, i, round2(v));
            place(sel);
        case "layer":
            var from:Int = items.indexOf(sel);
            var to:Int = from + i;
            if (to >= 0 && to < items.length) {
                snapshot();
                items[from] = items[to];
                items[to] = sel;
                reordered = true;
                redrawWorld();
            }
    }
    drawUI();
}

// ---------- entrada ----------

// mismo método de toques que CBKModMenu.hx
function getPointerPos():Dynamic {
    if (FlxG.touches != null) {
        for (t in FlxG.touches.list) {
            if (t != null && (t.justPressed || t.pressed || t.justReleased)) return {x: t.x, y: t.y, jp: t.justPressed, pr: t.pressed, jr: t.justReleased};
        }
    }
    var m:Dynamic = FlxG.mouse;
    if (m != null && (m.justPressed || m.pressed || m.justReleased)) return {x: m.x, y: m.y, jp: m.justPressed, pr: m.pressed, jr: m.justReleased};
    return null;
}

function overUI(px:Float, py:Float):Bool {
    if (askSave) return true;
    for (b in btns) if (px >= b.x && px <= b.x + b.w && py >= b.y && py <= b.y + b.h) return true;
    return hud && (px >= colX || py < 56 * s || py > FlxG.height - 132 * s);
}

function onPress(p:Dynamic):Void {
    moved = false; downX = p.x; downY = p.y;
    if (overUI(p.x, p.y)) { drag = "ui"; return; }
    if (camMode) {
        if (hud && onCamCross(p.x, p.y)) { drag = "cam"; baseX = camOff[camSel][0]; baseY = camOff[camSel][1]; }
        else { drag = "pan"; baseX = worldCam.scroll.x; baseY = worldCam.scroll.y; }
        return;
    }
    // el seleccionado tiene prioridad; si no, el de más al frente
    var target:Dynamic = (sel != null && sel.show && hit(sel, p.x, p.y)) ? sel : null;
    var i:Int = items.length - 1;
    while (target == null && i >= 0) {
        if (items[i].show && hit(items[i], p.x, p.y)) target = items[i];
        i--;
    }
    // un objeto ya seleccionado se arrastra; si no, se mueve la cámara
    if (target != null && target == sel) { drag = "item"; baseX = sel.x; baseY = sel.y; }
    else { drag = "pan"; baseX = worldCam.scroll.x; baseY = worldCam.scroll.y; }
}

function onRelease(p:Dynamic):Void {
    var mode:String = drag;
    drag = "";
    if ((mode == "item" || mode == "cam") && moved) { drawUI(); return; }
    if (moved) return;
    if (mode == "ui") {
        for (b in btns)
            if (p.x >= b.x && p.x <= b.x + b.w && p.y >= b.y && p.y <= b.y + b.h) { doAction(b.act, b.i); return; }
    } else if (mode == "pan" && !adding && !camMode) {
        var i:Int = items.length - 1;
        while (i >= 0) {
            if (items[i].show && hit(items[i], p.x, p.y)) { sel = items[i]; drawUI(); return; }
            i--;
        }
        if (sel != null) { sel = null; drawUI(); }
    }
}

function report(str:String, col:Int):Void {
    if (info == null) {
        info = new FlxText(10 * s, 96 * s, colX - 20 * s, "", Std.int(18 * s));
        info.cameras = [uiCam];
    }
    remove(info);
    add(info); // siempre encima
    info.color = col;
    info.text = str;
}

function onUpdate(elapsed:Float):Void {
    try { updateInput(); updatePreview(); } catch(e:Dynamic) { report("ERROR: " + Std.string(e), 0xFFFF5555); }
}

function updateInput():Void {
    #if android
    if (FlxG.android.justReleased.BACK) { doAction(askSave ? "saveCancel" : "exit", 0); return; }
    #end
    var p:Dynamic = getPointerPos();
    if (p == null) { drag = ""; return; }
    if (p.jp) {
        onPress(p);
    }
    if (drag == "") return;

    if (p.pr) {
        if (!moved && (Math.abs(p.x - downX) > 10 || Math.abs(p.y - downY) > 10)) {
            moved = true;
            if (drag == "item" || drag == "cam") snapshot();
        }
        if (moved) {
            var dx:Float = (p.x - downX) / worldCam.zoom;
            var dy:Float = (p.y - downY) / worldCam.zoom;
            if (drag == "item") {
                sel.x = Math.round(baseX + dx);
                sel.y = Math.round(baseY + dy);
                place(sel);
            } else if (drag == "cam") {
                camOff[camSel][0] = Math.round(baseX + dx);
                camOff[camSel][1] = Math.round(baseY + dy);
                updateCams();
            } else if (drag == "pan") worldCam.scroll.set(baseX - dx, baseY - dy);
        }
    }
    if (p.jr) onRelease(p);
}

// ---------- ciclo de vida ----------

function onCreate():Void {
    s = FlxG.height / 720.0;
    panelX = FlxG.width - 420 * s;
    colX = panelX - 160 * s;
    FlxG.mouse.visible = true;
    worldCam = new FlxCamera();
    worldCam.bgColor = 0xFF3A2E3F;
    uiCam = new FlxCamera();
    uiCam.bgColor = 0x00000000;
    FlxG.cameras.add(worldCam, false);
    previewK = 144 * s / 1280;
    previewX = colX + 8 * s;
    previewY = 12 * s;
    // cámara de 1280x720 igual que la del juego, encogida hasta el tamaño de la ventanita
    previewCam = new FlxCamera(previewX + 640 * previewK - 640, previewY + 360 * previewK - 360, 1280, 720);
    previewCam.flashSprite.scaleX = previewK;
    previewCam.flashSprite.scaleY = previewK;
    previewCam.bgColor = 0xFF000000;
    FlxG.cameras.add(previewCam, false);
    FlxG.cameras.add(uiCam, false);
    try { loadStage(); } catch(e:Dynamic) { report("ERROR al cargar: " + Std.string(e), 0xFFFF5555); }
    worldCam.zoom = 0.5;
    worldCam.scroll.set(700 - FlxG.width * 0.5 + (FlxG.width - colX) * 0.5 / worldCam.zoom, 420 - FlxG.height * 0.5);
    try {
        redrawWorld();
        drawUI();
    } catch(e2:Dynamic) { report("ERROR al dibujar: " + Std.string(e2), 0xFFFF5555); }
}

function onDestroy():Void {
    if (worldCam != null) FlxG.cameras.remove(worldCam);
    if (previewCam != null) FlxG.cameras.remove(previewCam);
    if (uiCam != null) FlxG.cameras.remove(uiCam);
}
