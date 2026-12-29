// CBKStageList.hx — va en scripts/states/
// Lista lo que hay en "CBK Stages/" (al lado de "saves/")
import StringTools;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;

#if sys
import sys.FileSystem;
#end

var menuState:String = "CBKModMenu";   // nombre del script del menu (sin .hx)
var editorClasses:Array<String> = [];   // vacio: se usa el editor propio
var editorState:String = "CBKStageEditor";   // scripts/states/CBKStageEditor.hx

var stages:Array<Dynamic> = [];
var entries:Array<Dynamic> = [];   // {txt, plus}
var backBg:FlxSprite;
var sel:Int = 0;                   // 0 = NEW STAGE
var cur:Float = 0.0;               // posicion animada de la lista
var s:Float = 1.0;                 // escala segun la altura (base 720)
var startY:Float = 0.0;
var startSel:Int = 0;
var moved:Bool = false;
var pressing:Bool = false;
var leaving:Bool = false;

function baseDir():String {
    var base:String = "";
    #if sys
    try { base = Sys.getCwd(); } catch(e:Dynamic) {}
    if (base == null || base == "" || base == "/") {
        try { base = Std.string(Type.resolveClass("lime.system.System").applicationStorageDirectory); } catch(e2:Dynamic) { base = ""; }
    }
    if (base != "" && !StringTools.endsWith(base, "/")) base += "/";
    #end
    return base;
}

// cada carpeta o archivo .json cuenta como un stage
function readStages():Array<Dynamic> {
    var out:Array<Dynamic> = [];
    #if sys
    try {
        var base:String = baseDir();
        if (base == "") return out;
        var dir:String = base + "CBK Stages/";
        if (!FileSystem.exists(dir)) FileSystem.createDirectory(dir);
        var files:Array<String> = FileSystem.readDirectory(dir);
        files.sort(function(a:String, b:String):Int { var x:String = a.toLowerCase(); var y:String = b.toLowerCase(); return (x < y) ? -1 : ((x > y) ? 1 : 0); });
        for (f in files) {
            if (f.charAt(0) == "." || f == "images") continue;
            if (FileSystem.isDirectory(dir + f)) out.push({name: f, path: dir + f});
            else if (StringTools.endsWith(f.toLowerCase(), ".json")) out.push({name: f.substr(0, f.length - 5), path: dir + f});
        }
    } catch(e:Dynamic) { trace("[CBK] stages: " + Std.string(e)); }
    #end
    return out;
}

function label(x:Float, y:Float, str:String, size:Int, col:Int, fontName:String):FlxText {
    var t:FlxText = new FlxText(x, y, 0, str, size);
    var font:String = "vcr.ttf";
    try { font = Paths.font(fontName); } catch(e:Dynamic) {}
    t.setFormat(font, size, col, "left");
    add(t);
    return t;
}

function onCreate():Void {
    s = FlxG.height / 720.0;
    FlxG.mouse.visible = true;
    var bg:FlxSprite = new FlxSprite(0, 0);
    bg.makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
    add(bg);

    stages = readStages();
    entries = [{txt: label(0, 0, "NEW STAGE", Std.int(84 * s), 0xFF00FF00, "PhantomMuff.ttf"), plus: label(0, 0, "+", Std.int(100 * s), 0xFF22B14C, "PhantomMuff.ttf")}];
    for (st in stages) entries.push({txt: label(0, 0, Std.string(st.name).toUpperCase(), Std.int(84 * s), 0xFFFFFFFF, "PhantomMuff.ttf"), plus: null});

    label(16 * s, 4 * s, "Stage Editor >", Std.int(36 * s), 0xFFFFFFFF, "vcr.ttf");
    label(16 * s, 44 * s, "Select a stage to edit.\nTap NEW STAGE to create a new stage.", Std.int(18 * s), 0xFFFFFFFF, "vcr.ttf");

    // boton para salir, arriba a la derecha
    backBg = new FlxSprite(FlxG.width - 190 * s, 16 * s);
    backBg.makeGraphic(Std.int(170 * s), Std.int(64 * s), 0xFF8B1E2D);
    add(backBg);
    var salir:FlxText = label(backBg.x, backBg.y, "SALIR", Std.int(30 * s), 0xFFFFFFFF, "PhantomMuff.ttf");
    salir.setPosition(backBg.x + (backBg.width - salir.width) * 0.5, backBg.y + (backBg.height - salir.height) * 0.5);
    place();
}

function place():Void {
    for (i in 0...entries.length) {
        var e:Dynamic = entries[i];
        var d:Float = i - cur;
        var x:Float = (110.0 - d * 25.0) * s;
        var y:Float = FlxG.height * 0.48 + d * 145.0 * s - e.txt.height * 0.5;
        var a:Float = (i == sel) ? 1.0 : 0.6;
        e.txt.setPosition(x + ((e.plus != null) ? 90.0 * s : 0.0), y);
        e.txt.alpha = a;
        e.txt.visible = (y > 70 * s && y < FlxG.height);   // no tapar el titulo
        if (e.plus != null) {
            e.plus.setPosition(x, y - 10.0 * s);
            e.plus.alpha = a;
            e.plus.visible = e.txt.visible;
        }
    }
}

function select(v:Int):Void {
    sel = Std.int(Math.max(0, Math.min(v, entries.length - 1)));
}

function goBack():Void {
    if (leaving) return;
    leaving = true;
    FlxG.switchState(() -> new ScriptedState(menuState));
}

// stage == null: crear uno nuevo
function openEditor(stage:Dynamic):Void {
    if (leaving) return;
    leaving = true;
    try {
        FlxG.save.data.cbkStageName = (stage == null) ? null : stage.name;
        FlxG.save.data.cbkStagePath = (stage == null) ? null : stage.path;
        FlxG.save.flush();
    } catch(e:Dynamic) {}
    for (name in editorClasses) {
        var cls:Dynamic = Type.resolveClass(name);
        if (cls == null) continue;
        FlxG.switchState(() -> {
            var st:Dynamic = null;
            if (stage != null) { try { st = Type.createInstance(cls, [stage.name]); } catch(e2:Dynamic) {} }
            if (st == null) st = Type.createInstance(cls, []);
            return st;
        });
        return;
    }
    FlxG.switchState(() -> new ScriptedState(editorState));
}

function accept(i:Int):Void {
    openEditor((i == 0) ? null : stages[i - 1]);
}

// toque o raton
function pointer():Dynamic {
    if (FlxG.touches != null) {
        for (t in FlxG.touches.list) return {x: t.x, y: t.y, jp: t.justPressed, pr: t.pressed, jr: t.justReleased};
    }
    var m:Dynamic = FlxG.mouse;
    return {x: m.x, y: m.y, jp: m.justPressed, pr: m.pressed, jr: m.justReleased};
}

function tap(x:Float, y:Float):Void {
    if (x >= backBg.x && x <= backBg.x + backBg.width && y >= backBg.y && y <= backBg.y + backBg.height) { goBack(); return; }
    for (i in 0...entries.length) {
        var t:FlxText = entries[i].txt;
        var izq:Float = (entries[i].plus != null) ? entries[i].plus.x : t.x;
        if (t.visible && x >= izq && x <= t.x + t.width && y >= t.y && y <= t.y + t.height) { select(i); accept(i); return; }
    }
}

function onUpdate(elapsed:Float):Void {
    if (leaving) return;
    #if android
    if (FlxG.android.justReleased.BACK) { goBack(); return; }   // atras del telefono
    #end
    if (FlxG.keys != null) {
        if (FlxG.keys.justPressed.ESCAPE) { goBack(); return; }
        if (FlxG.keys.justPressed.UP) select(sel - 1);
        if (FlxG.keys.justPressed.DOWN) select(sel + 1);
        if (FlxG.keys.justPressed.ENTER) { accept(sel); return; }
    }
    if (FlxG.mouse.wheel != 0) select(sel - ((FlxG.mouse.wheel > 0) ? 1 : -1));

    var p:Dynamic = pointer();
    if (p.jp) { pressing = true; moved = false; startY = p.y; startSel = sel; }
    if (pressing && p.pr && Math.abs(p.y - startY) > 12) {
        moved = true;
        select(startSel - Math.round((p.y - startY) / (110.0 * s)));
    }
    if (pressing && p.jr) {
        pressing = false;
        if (!moved) tap(p.x, p.y);
    }

    cur += (sel - cur) * Math.min(1.0, elapsed * 10.0);
    place();
}
