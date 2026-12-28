// OstMini.hx — mini PlayState del reproductor de OST. Va en scripts/substates/
import funkin.FunkinAssets;
import funkin.Mods;
import haxe.Json;
import sys.io.File;
import StringTools;
import Reflect;
import sys.FileSystem;
import Sys;
import haxe.Log;
import flixel.FlxCamera;
import flixel.tweens.FlxEase;
import funkin.utils.CoolUtil;
import funkin.backend.Conductor;
import funkin.data.ClientPrefs;
import funkin.data.NoteSkin;
import funkin.utils.NoteUtil;
import funkin.objects.Stage;
import funkin.scripts.FunkinScript;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;
import funkin.objects.Character;
import funkin.objects.Bar;
import funkin.objects.FunkinSprite;
import funkin.objects.note.Note;
import funkin.objects.note.StrumNote;

var info:Dynamic = null;          // lo manda OstState
var cerrado:Bool = false;
// HUD como el del PlayState (PsychHUD)
var hudBarra:Bar = null;
var hudTiempo:Bar = null;
var hudIcono1:Dynamic = null;
var hudIcono2:Dynamic = null;
var hudScore:FlxText = null;
var hudReloj:FlxText = null;
var hudRating:FlxSprite = null;
var hudNums:Array<FlxSprite> = [];
var salud:Float = 1.0;
var saludSuave:Float = 1.0;
var progreso:Float = 0.0;
var puntos:Int = 0;
var combo:Int = 0;
var popT:Float = 1.0;
// "camera zoom chain" y "screen shake chain"
var cadenaZoom:Int = 0;
var cadenaCada:Float = 1;
var cadenaJuego:Float = 0.015;
var cadenaHud:Float = 0.03;
var cadenaTiembla:Bool = false;
var cadenaShake:Int = 0;
var shakeJuego:Float = 0.003;
var shakeHud:Float = 0.003;
var creado:Bool = false;
var avisoTxt:FlxText = null;
var fondoNegro:FlxSprite = null;
var actual:Dynamic = null;
var colores:Dynamic = new StringMap();
var modOriginal:String = "";
var pausado:Bool = false;
var velocidad:Float = 1.0;
var vista:String = "";
var tareas:Array<Dynamic> = [];
var cargandoC:Dynamic = null;
var fondoEv:Array<Dynamic> = [];
var girando:Bool = false;
var giroMeta:Float = 0.0;
var mapaBpm:Array<Dynamic> = [];
var ligero:Bool = false;
var repetir:Bool = false;
var camMarco:FlxCamera = null;
var scriptsEv:StringMap<Dynamic> = new StringMap();
var scriptsSong:Array<Dynamic> = [];
var pasoEv:Int = -1;
var compartidas:Dynamic = null;
var calientes:Array<Dynamic> = [];
var calentarFrames:Int = 0;
var soloPjs:Bool = false;
var camPjs:FlxCamera = null;
var cuerpos:Array<Dynamic> = [null, null, null, null];
var agarrado:Dynamic = null;
var GRAVEDAD:Float = 2600;
var REBOTE:Float = 0.5;
var TAM_PJS:Float = 0.4;
var flotante:Dynamic = null;
var scriptStage:Dynamic = null;
var juegoFalso:Dynamic = null;
var camTurnos:Dynamic = null;
var pasoScript:Int = -1;
var pixelAntes:Bool = false;
var tiempoPrevio:Float = 0.0;
var chartActual:Dynamic = null;
var textos:Dynamic = null;
var mini:Bool = false;
var miniLista:Bool = false;
var anchoMini:Int = 1280;
var altoMini:Int = 720;
var camUI:FlxCamera = null;
var botonesVentana:Array<Dynamic> = [];
var antesApretado:Bool = false;
var camMundo:FlxCamera = null;
var camFlechas:FlxCamera = null;
var stageMini:Stage = null;
var bfMini:Character = null;
var dadMini:Character = null;
var gfMini:Character = null;
var capaSus:FlxSpriteGroup = null;
var capaStrums:FlxSpriteGroup = null;
var capaNotas:FlxSpriteGroup = null;
var strumsMini:Array<Dynamic> = [[], []];
var colaMini:Array<Dynamic> = [];
var vivas:Array<Dynamic> = [];
var sigNota:Int = 0;
var beatMini:Int = -1;
var evLista:Array<Dynamic> = [];
var evSig:Int = 0;
var evUltimo:Float = -1.0;
var evZoom:Float = 1.0;
var evGolpeZoom:Float = 0.0;
var evGolpeHud:Float = 0.0;
var evExtra:Float = 0.0;
var evTween:Dynamic = null;
var evBeats:Int = 4;
var evFuerza:Float = 1.0;
var evObjetivo:String = "";
var evFijo:Dynamic = null;
var evVelCam:Float = 1.0;
var evTurnos:Dynamic = null;
var evOffBf:Array<Float> = null;
var evOffDad:Array<Float> = null;
var evOffGf:Array<Float> = null;
var evTwist:Float = 0.0;
var evTwist2:Float = 0.0;
var evTwistSigno:Int = 1;
var evMueve:Dynamic = null;
var DURACION_CAMARA:Float = 0.6;
var DURACION_ZOOM:Float = 0.6;
var txtLetra:FlxText = null;
var evDurCam:Float = 0.6;
var panIni:Float = -1.0;
var panDur:Float = 0.0;
var panX:Float = 0.0;
var panY:Float = 0.0;
var panEase:Dynamic = null;
var panPedido:Dynamic = null;
var camDestino:String = "";
var camCorte:Bool = false;
var zoomPuesto:Float = -1.0;
var defVisto:Float = 1.0;
var twistActivo:Bool = false;
var evDos:Bool = false;
var gfCada:Int = 1;
var scrollPaso:Dynamic = null;
var evAmbos:Bool = false;
var momMini:Character = null;
var extrasPjs:Array<Dynamic> = [];
var camposMini:Array<Dynamic> = null;
var tiposScript:Dynamic = new StringMap();
var notaActual:Dynamic = null;
var ultimoSnap:Dynamic = null;
var evScroll:Float = 1.0;
var evOscuro:FlxSprite = null;
var evBarraArriba:FlxSprite = null;
var evBarraAbajo:FlxSprite = null;
var evBarra:Float = 0.0;
var evBarraMeta:Float = 0.0;
var evCache:Dynamic = new StringMap();
var evOriginal:Dynamic = {};
var logVistos:Dynamic = new StringMap();
var logAbiertos:Dynamic = new StringMap();
var registrando:Bool = false;
var globalesGuardados:Array<String> = [];
var nivelMod:Int = 0;
var falsos:Array<Dynamic> = [];

function registrar(msg:Dynamic):Void {
    if (registrando) return;
    registrando = true;
    var texto:String = Std.string(msg);
    trace(texto);   // sigue saliendo en el cmd
    try {
        var c:Dynamic = cargandoC != null ? cargandoC : actual;
        var nombre:String = c != null ? Std.string(c.id) : "general";
        for (x in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]) nombre = StringTools.replace(nombre, x, "_");
        if (!logVistos.exists(nombre + "|" + texto)) {
            logVistos.set(nombre + "|" + texto, true);
            var dir:String = Sys.getCwd() + "logs";
            if (!FileSystem.exists(dir)) FileSystem.createDirectory(dir);
            var ruta:String = dir + "/" + nombre + "Log.txt";
            var antes:String = FileSystem.exists(ruta) ? File.getContent(ruta) : "";
            if (!logAbiertos.exists(nombre)) {
                logAbiertos.set(nombre, true);
                antes += "\n=== " + Date.now().toString() + " ===\n";
            }
            File.saveContent(ruta, antes + texto + "\n");
        }
    } catch(e:Dynamic) {}
    registrando = false;
}

function tr(key:String, en:String):String {
    if (textos == null) leerIdioma();
    var v:Dynamic = Reflect.field(textos, key);
    return (v == null) ? en : v;
}

function leerIdioma():Void {
    var code:String = "en";
    var base:String = "";
    try { base = Sys.getCwd(); } catch(e0:Dynamic) {}
    if (base == null || base == "" || base == "/") {
        try { base = Std.string(Type.resolveClass("lime.system.System").applicationStorageDirectory); } catch(e1:Dynamic) { base = ""; }
    }
    if (base != "" && !StringTools.endsWith(base, "/")) base += "/";
    try {
        var p:Dynamic = Json.parse(File.getContent(base + "saves/stable.sol"));
        var v:String = Std.string(Reflect.field(p, "ed_lang"));
        if (v == "es" || v == "pt") code = v;
    } catch(e2:Dynamic) {}

    textos = {};
    var rel:String = "lang/cbk_" + code + ".lang";
    var txt:String = null;
    try { txt = Paths.getTextFromFile(rel); } catch(e3:Dynamic) {}
    if (txt == null || txt.indexOf("=") < 0) {
        for (sub in ["", "assets/", "content/"]) {
            try { if (FileSystem.exists(base + sub + rel)) { txt = File.getContent(base + sub + rel); break; } } catch(e4:Dynamic) {}
        }
    }
    if (txt == null) return;
    for (line in txt.split("\n")) {
        var l:String = StringTools.replace(line, "\r", "");
        var i:Int = l.indexOf("=");
        if (i < 1 || l.charAt(0) == "#") continue;
        Reflect.setField(textos, l.substr(0, i), l.substr(i + 1));
    }
}

function listaGlobales():Dynamic {
    try { return Reflect.getProperty(Type.resolveClass("funkin.Mods"), "globalMods"); } catch(e:Dynamic) {}
    return null;
}

function usarMod(mod:String):Void {
    nivelMod++;
    Mods.currentModDirectory = mod;
    var g:Dynamic = listaGlobales();
    if (g == null) return;
    while (g.length > 0) globalesGuardados.push(g.pop());
}

function soltarMod(mod:String):Void {
    Mods.currentModDirectory = mod;
    if (nivelMod > 0) nivelMod--;
    if (nivelMod == 0) devolverGlobales();
}

function devolverGlobales():Void {
    nivelMod = 0;
    var g:Dynamic = listaGlobales();
    if (g == null) return;
    while (globalesGuardados.length > 0) g.push(globalesGuardados.pop());
}

function beatEn(t:Float):Float {
    var i:Int = mapaBpm.length - 1;
    while (i > 0 && mapaBpm[i].t > t) i--;
    if (i < 0) return t / 600;
    var m:Dynamic = mapaBpm[i];
    return m.beat + (t - m.t) * m.bpm / 60000;
}

function clave(n:String):String {
    var k:String = n.toLowerCase();
    for (x in [" ", "_", "-", "(", ")", "[", "]", "'", ".", ",", "!", "?", ":"]) k = StringTools.replace(k, x, "");
    return k;
}

function carpetaDe(c:Dynamic):String return info.carpeta;

function ladoVisible(p:Int):Bool
    return p == 0 || (!ClientPrefs.middleScroll && ClientPrefs.opponentStrums);

function centroX(p:Int, d:Int):Float {
    var x:Float = anchoMini / 2 + Note.swagWidth * (d - 1.5) - 3;
    if (!ClientPrefs.middleScroll) {
        var lado:Float = anchoMini / 2 - Note.swagWidth * 2 - 100;
        x += (p == 0) ? lado : -lado;
    }
    return x;
}

function centroY():Float return ClientPrefs.downScroll ? altoMini - 106 : 106;

function crearPersonaje(nombre:String, jugador:Bool, pos:Array<Float>, z:Dynamic, zBase:Int):Character {
    var c:Character = new Character(0, 0, nombre, jugador);
    c.setPosition(pos[0] + c.positionArray[0], pos[1] + c.positionArray[1]);
    c.zIndex = (z != null) ? z : zBase;
    stageMini.add(c);
    return c;
}

function evNum(v:String, reserva:Float):Float {
    var n:Float = Std.parseFloat(v);
    return Math.isNaN(n) ? reserva : n;
}

function evTexto(v:Dynamic):String
    return v == null ? "" : StringTools.trim(Std.string(v));

function evTiempo(v:String, desde:Int):Dynamic {
    var p:Array<String> = v.split(",");
    var dur:Float = p.length > desde ? evNum(StringTools.trim(p[desde]), -1) : -1;
    var nombre:String = p.length > desde + 1 ? StringTools.trim(p[desde + 1]) : "";
    return {dur: dur, ease: nombre == "" ? null : CoolUtil.getEaseFromString(nombre)};
}

function evRect(col:Int, alto:Int):FlxSprite {
    var s:FlxSprite = new FlxSprite(0, 0).makeGraphic(anchoMini, alto, col);
    s.cameras = [camFlechas];
    s.scrollFactor.set();
    add(s);
    return s;
}

function prepararEventos(chart:Dynamic):Void {
    evLista = fondoEv.copy();   // ya se leyeron en el paso "Events"
    evOscuro = evRect(0xFF000000, altoMini);
    evOscuro.alpha = 0;
    evBarraArriba = evRect(0xFF000000, altoMini);
    evBarraAbajo = evRect(0xFF000000, altoMini);
    evPrecargar();
    evReiniciar();
}

function evReiniciar():Void {
    cadenaZoom = 0; cadenaShake = 0;
    salud = 1; saludSuave = 1; puntos = 0; combo = 0;
    hudPuntos();
    evPoner("bf", evOriginal.bf);
    evPoner("dad", evOriginal.dad);
    evPoner("gf", evOriginal.gf);
    evSig = 0;
    evUltimo = -1;
    evZoom = stageMini.defaultZoom;
    evGolpeZoom = 0; evGolpeHud = 0; evExtra = 0;
    evTween = null;
    evBeats = 4; evFuerza = 1;
    evObjetivo = ""; evFijo = null;
    evTurnos = null; evOffBf = null; evOffDad = null; evOffGf = null;
    evTwist = 0; evTwist2 = 0;
    evMueve = null; evDos = false; evAmbos = false;
    camMundo.angle = 0; camFlechas.angle = 0;
    FlxTween.cancelTweensOf(camMundo);
    camMundo.alpha = 1;
    panIni = -1; panPedido = null; camDestino = ""; camCorte = true;
    zoomPuesto = -1; twistActivo = false;
    defVisto = stageMini.defaultZoom;
    if (juegoFalso != null) {
        FlxTween.cancelTweensOf(juegoFalso);
        juegoFalso.defaultCamZoom = defVisto;
        juegoFalso.isCameraOnForcedPos = false;
        if (juegoFalso.camFollow != null) juegoFalso.camFollow.setPosition(0, 0);
    }
    FlxTween.cancelTweensOf(camFlechas, ["alpha"]);
    camFlechas.alpha = 1;
    if (gfMini != null) gfMini.alpha = 1;
    if (txtLetra != null) txtLetra.text = "";
    camMundo.stopFX(); camFlechas.stopFX();
    evDurCam = DURACION_CAMARA;
    evVelCam = stageMini.stageData.camera_speed != null ? stageMini.stageData.camera_speed : 1;
    evScroll = 1; scrollPaso = null;
    gfCada = 1;
    // al retroceder, se quitan las animaciones "alt" que dejaron los eventos
    for (pj in [bfMini, dadMini, gfMini])
        if (pj != null && (pj.idleSuffix != "" || pj.animSuffix != "")) {
            pj.idleSuffix = ""; pj.animSuffix = "";
            pj.recalculateDanceIdle();
        }
    evBarra = 0; evBarraMeta = 0;
    evOscuro.alpha = 0;
    evBarraArriba.y = -altoMini;
    evBarraAbajo.y = altoMini;
}

function evZoomA(meta:Float, dur:Float, t:Float, rapido:Bool):Void {
    if (!rapido) dur = Math.max(dur, evDurCam);
    if (meta <= 0) return;
    if (rapido || dur <= 0) { evZoom = meta; evTween = null; return; }
    evTween = {de: evZoom, a: meta, ini: t, dur: dur, ease: null};
}

function evZoomE(meta:Float, dur:Float, t:Float, rapido:Bool, ease:Dynamic):Void {
    evZoomA(meta, dur, t, rapido);
    if (evTween != null) evTween.ease = ease;
}

function evMover(x:Float, y:Float, dur:Float, t:Float, rapido:Bool, ease:Dynamic):Void {
    if (!rapido) dur = Math.max(dur, evDurCam);
    if (rapido || dur <= 0) { evFijo = {x: x, y: y}; evMueve = null; return; }
    var x0:Float = evFijo != null ? evFijo.x : camMundo.scroll.x + camMundo.width / 2;
    var y0:Float = evFijo != null ? evFijo.y : camMundo.scroll.y + camMundo.height / 2;
    evFijo = {x: x0, y: y0};
    evMueve = {punto: evFijo, x0: x0, y0: y0, x: x, y: y, ini: t, dur: dur, ease: ease};
}

function evFlash(cam:FlxCamera, color:Int, dur:Float):Void {
    if (!ClientPrefs.flashing) return;
    cam.flash(color, dur > 0 ? dur : 0.5, null, true);
}

function evQuien(v:String):String {
    var q:String = v.toLowerCase();
    if (q == "0" || q == "bf" || q == "boyfriend") return "bf";
    if (q == "1" || q == "dad" || q == "opponent") return "dad";
    if (q == "2" || q == "gf" || q == "girlfriend") return "gf";
    return "";
}

function evPersonaje(q:String):Character {
    if (q == "bf") return bfMini;
    if (q == "dad") return dadMini;
    if (q == "gf") return gfMini;
    return null;
}

function evPosicion(q:String):Array<Float> {
    var sd:Dynamic = stageMini.stageData;
    return q == "bf" ? sd.boyfriend : (q == "dad" ? sd.opponent : sd.girlfriend);
}

function evPrecargar():Void {
    evCache = new StringMap();
    evOriginal = {bf: bfMini, dad: dadMini, gf: gfMini};
    for (q in ["bf", "dad", "gf"]) {
        var p:Character = evPersonaje(q);
        if (p != null) evCache.set(q + ":" + p.curCharacter, p);
    }
    if (ligero) return;   // Lite: los personajes se crean cuando tocan
    for (e in evLista) {
        if (e.n != "change character") continue;
        var q2:String = evQuien(e.a) == "" ? "bf" : evQuien(e.a);
        var k:String = q2 + ":" + e.b;
        var base:Character = evPersonaje(q2);
        if (base == null || e.b == "" || evCache.exists(k)) continue;
        try {
            var c:Character = crearPersonaje(e.b, q2 == "bf", evPosicion(q2), base.zIndex, 0);
            stageMini.remove(c, true);
            evCache.set(k, c);
        } catch(x:Dynamic) { registrar("[OST] precarga " + e.b + ": " + Std.string(x)); }
    }
}

function evGuardar(q:String, nombre:String):Void {
    var k:String = q + ":" + nombre;
    var base:Character = evPersonaje(q);
    if (base == null || nombre == null || nombre == "" || evCache.exists(k)) return;
    try {
        var c:Character = crearPersonaje(nombre, q == "bf", evPosicion(q), base.zIndex, 0);
        stageMini.remove(c, true);
        evCache.set(k, c);
    } catch(x:Dynamic) { registrar("[OST] precarga " + nombre + ": " + Std.string(x)); }
}

function precargarDeScript(nombre:String, ?tipo:Dynamic):Void
    evGuardar(tipo == 2 ? "gf" : (tipo == 1 ? "dad" : "bf"), nombre);

function empezarCalentar():Void {
    terminarCalentar();
    for (k in evCache.keys()) {
        var c:Dynamic = evCache.get(k);
        if (c == null || stageMini.members.indexOf(c) >= 0) continue;
        calientes.push({c: c, x: c.x, y: c.y, a: c.alpha, sx: c.scrollFactor.x, sy: c.scrollFactor.y});
        c.scrollFactor.set(0, 0);
        c.setPosition(anchoMini / 2 - c.width / 2, altoMini / 2 - c.height / 2);
        c.alpha = 0.001;
        stageMini.add(c);
    }
    calentarFrames = 4;
}

function terminarCalentar():Void {
    for (d in calientes) {
        stageMini.remove(d.c, true);
        d.c.setPosition(d.x, d.y);
        d.c.scrollFactor.set(d.sx, d.sy);
        d.c.alpha = d.a;
    }
    calientes = [];
    calentarFrames = 0;
}

function evPoner(q:String, nuevo:Character):Void {
    if (calientes.length > 0) terminarCalentar();
    var viejo:Character = evPersonaje(q);
    if (viejo == null || nuevo == null || viejo == nuevo) return;
    nuevo.zIndex = viejo.zIndex;
    nuevo.scrollFactor.set(viejo.scrollFactor.x, viejo.scrollFactor.y);
    nuevo.animSuffix = "";
    nuevo.holdTimer = 0;
    stageMini.remove(viejo, true);
    stageMini.add(nuevo);
    nuevo.dance();
    if (q == "bf") bfMini = nuevo;
    else if (q == "dad") dadMini = nuevo;
    else gfMini = nuevo;
    ordenarStage();
    hudPersonajes();
    if (juegoFalso != null) ponerVariables();
}

function evCambiarPersonaje(q:String, nombre:String):Void {
    evGuardar(q, nombre);
    var c:Dynamic = evCache.get(q + ":" + nombre);
    if (c != null) evPoner(q, c);
}

function evVaciarCache():Void {
    for (k in evCache.keys()) {
        var c:Dynamic = evCache.get(k);
        if (c != bfMini && c != dadMini && c != gfMini) c.destroy();
    }
    evCache = new StringMap();
    evOriginal = {};
}

function evAnimar(p:Character, anim:String):Void {
    if (p == null) return;
    p.playAnim(anim, true);
    p.specialAnim = true;   // el baile no la corta
    p.holdTimer = 0;
}

function evPropiedad(ruta:String, valor:String):Void {
    if (juegoFalso == null || ruta == "") return;
    var v:Dynamic = valor == "true" ? true : (valor == "false" ? false : valor);
    var num:Float = Std.parseFloat(valor);
    if (!Math.isNaN(num)) v = num;
    if (ruta == "cameraSpeed") { evVelCam = evNum(valor, evVelCam); return; }
    var partes:Array<String> = ruta.split(".");
    var obj:Dynamic = juegoFalso;
    for (i in 0...partes.length - 1) {
        obj = Reflect.getProperty(obj, partes[i]);
        if (obj == null) { registrar("[OST] set property: no existe " + ruta); return; }
    }
    Reflect.setProperty(obj, partes[partes.length - 1], v);
}

function evEjecutar(e:Dynamic, t:Float, rapido:Bool):Void {
    var a:String = e.a;
    var b:String = e.b;
    var base:Float = stageMini.defaultZoom;
    switch (e.n) {
        case "add camera zoom":
            if (!rapido && ClientPrefs.camZooms) {
                evGolpeZoom += evNum(a, 0.015);
                evGolpeHud += evNum(b, 0.03);
            }
        case "add mult zoom":
            if (!rapido && ClientPrefs.camZooms) evGolpeZoom = Math.min(0.2, evGolpeZoom + 0.015 * evNum(a, 1));
        case "setcamerabop":   // value1 = intensidad, value2 = cada cuantos beats (0 = sin bop)
            evFuerza = evNum(a, 1);
            evBeats = Std.int(evNum(b, 4));
        case "bumpin beat", "alter camera bop":
            evFuerza = evNum(a, 1);
            evBeats = Std.int(evNum(b, 4));
        case "bumpin offset":
            evFuerza = evNum(a, evFuerza);
        case "camera flash":
            if (!rapido) evFlash(camMundo, 0xFFFFFFFF, evNum(b, 0.5));
        case "flash":
            if (!rapido) evFlash(camFlechas, 0xFFFFFFFF, evNum(a, 0) >= 2 ? 0.55 : 0.35);
        case "flashbang", "bangflash":
            var col:Dynamic = Std.parseInt(b);
            if (!rapido) evFlash(e.n == "flashbang" ? camMundo : camFlechas, col == null ? 0xFFFFFFFF : col, e.n == "flashbang" ? 0.6 : 0.3);
        case "flash camera", "flash cam":
            if (!rapido) evFlash(camFlechas, 0x66FFFFFF, evNum(b, 0.5));
        case "dark screen":
            evOscuro.alpha = a == "1" ? 1 : 0;
        case "lights out":
            evOscuro.alpha = 0.85;
        case "lights on":
            evOscuro.alpha = 0;
        case "cinematic bars":
            evBarraMeta = evNum(a, 0);
            if (rapido) evBarra = evBarraMeta;
        case "cinematics":
            evBarraMeta = (a == "" || a == "0" || a == "false" || a == "off") ? 0 : 100;
            if (rapido) evBarra = evBarraMeta;
        case "camera movement", "set camera target":
            if (!rapido) panPedido = evTiempo(b, 0);
            evFijo = null;
            evObjetivo = evQuien(a);
        case "camera follow pos", "force camera pos":
            // value2 = "y,duracion,ease"
            if (!rapido) panPedido = evTiempo(b, 1);
            if (Math.isNaN(Std.parseFloat(a)) && Math.isNaN(Std.parseFloat(b))) evFijo = null;
            else evFijo = {x: evNum(a, 0), y: evNum(b, 0)};
        case "camtween", "camtweenplust":
            if (a == "") { evFijo = null; return; }
            var p:Array<String> = a.split(",");
            var tiempo:Array<String> = b.split(",");
            var dur:Float = evNum(tiempo[0], 0);
            var z:Float = 0;
            if (p.length >= 2) {
                var x:Float = evNum(p[0], -999999);
                var y:Float = evNum(p[1], -999999);
                var suaveT:Dynamic = CoolUtil.getEaseFromString(tiempo.length > 1 ? tiempo[1] : null);
                if (x != -999999 && y != -999999) evMover(x, y, dur, t, rapido, suaveT);
                if (p.length > 2) z = evNum(p[2], 0);
            } else z = evNum(p[0], 0);
            evZoomE(z, dur, t, rapido, CoolUtil.getEaseFromString(tiempo.length > 1 ? tiempo[1] : null));
        case "cool camera zoom":
            var partes:Array<String> = a.split(",");
            var tk:Dynamic = evTiempo(b, 0);
            evZoomE(evNum(partes[0], base), tk.dur >= 0 ? tk.dur : DURACION_ZOOM, t, rapido, tk.ease);
        case "tween cam zoom":
            var mult:Float = a == "stage" ? 1 : evNum(a, 1);
            evZoomA(base * mult, evNum(b, 0) * 15 / Conductor.bpm, t, rapido);
        case "blue", "rad":
            evZoomA(base * evNum(a, 0), 0, t, rapido);
        case "insta cam zoom":
            evZoomA(b == "1" ? evNum(a, evZoom) : evZoom + evNum(a, 0), 0, t, rapido);
        case "extra cam zoom":
            evExtra = evNum(a, 0);
        case "alt idle animation":
            var p3:Character = evPersonaje(evQuien(a) == "" ? "dad" : evQuien(a));
            if (p3 != null) {
                p3.idleSuffix = b;
                p3.recalculateDanceIdle();
            }
        case "opponent two":
            evDos = evNum(a, 0) == 1;
        case "both opponents":
            evAmbos = evNum(a, 0) == 1;
        case "set cam zoom":
            var tz:Dynamic = evTiempo(b, 0);
            evZoomE(evNum(a, evZoom), tz.dur >= 0 ? tz.dur : DURACION_ZOOM, t, rapido, tz.ease);
        case "camera duration":
            // value1 = segundos (vacio = 0.6, 0 = cortes directos)
            evDurCam = Math.max(0, evNum(a, DURACION_CAMARA));
        case "camera zoom":
            // como en el juego: multiplica el zoom que ya habia
            var antes:Float = evTween != null ? evTween.a : evZoom;
            var tc:Dynamic = evTiempo(b, 0);
            evZoomE(antes * evNum(a, 1), tc.dur >= 0 ? tc.dur : DURACION_ZOOM, t, rapido, tc.ease != null ? tc.ease : FlxEase.sineInOut);
        case "set cam pos":
            var xy:Array<String> = a.split(",");
            var par:Array<Float> = [evNum(xy[0], 0), evNum(xy.length > 1 ? xy[1] : "0", 0)];
            var quien:String = evQuien(b);
            if (quien == "bf") evOffBf = par;
            else if (quien == "dad") evOffDad = par;
            else if (quien == "gf") evOffGf = par;
        case "set cams":
            var c4:Array<String> = a.split(",");
            if (c4.length >= 4)
                evTurnos = [[evNum(c4[0], 0), evNum(c4[1], 0)], [evNum(c4[2], 0), evNum(c4[3], 0)]];
            evZoomA(evNum(b, 0), DURACION_ZOOM, t, rapido);
        case "reset cams":
            evTurnos = null; camTurnos = null;
        case "cam lock in who":
            if (a == "") { evFijo = {x: 1100, y: 1150}; evZoomA(0.7, 0, t, true); }
            else if (a == "in") {
                evFijo = {x: b == "dad" ? 762 : 1528.5, y: 1264};
                evZoomA(1.2, 0, t, true);
            }
        case "cam lock in voting time":
            if (a == "in") {
                evFijo = {x: b == "dad" ? 460 : 2100, y: 700};
                evZoomA(0.9, 0, t, true);
            } else if (a == "close") {
                evFijo = {x: b == "dad" ? 480 : 2100, y: 680};
                evZoomA(1, 0, t, true);
            } else {
                evFijo = {x: 1205, y: 575};
                evZoomA(0.55, 0, t, true);
            }
            if (!rapido) enfocar(1);   // corte directo
        case "camera twist":
            evTwist = evNum(a, 0);
            evTwist2 = evNum(b, 0);
            twistActivo = true;
        case "screen shake":
            if (rapido) return;
            var camaras:Array<FlxCamera> = [camMundo, camFlechas];
            var valores:Array<String> = [a, b];
            for (i in 0...2) {
                var sh:Array<String> = valores[i].split(",");
                if (sh.length < 2) continue;
                var segundos:Float = evNum(sh[0], 0);
                var fuerzaSh:Float = evNum(sh[1], 0);
                if (segundos > 0 && fuerzaSh != 0) camaras[i].shake(fuerzaSh, segundos);
            }
        case "hud fade", "change hud alpha":
            var alfa:Float = evNum(a, 1);
            var tarda:Float = evNum(b, 1);
            FlxTween.cancelTweensOf(camFlechas, ["alpha"]);
            if (rapido || tarda <= 0) camFlechas.alpha = alfa;
            else FlxTween.tween(camFlechas, {alpha: alfa}, tarda);
        case "set camera speed":
            evVelCam = evNum(a, evVelCam);
        case "change scroll speed":
            var dura:Float = evNum(b, 0);
            if (rapido || dura <= 0) { evScroll = evNum(a, 1); scrollPaso = null; }
            else scrollPaso = {de: evScroll, a: evNum(a, 1), ini: t, dur: dura};
        case "change character":
            evCambiarPersonaje(evQuien(a) == "" ? "bf" : evQuien(a), b);
        case "alt flicker":
            if (dadMini != null && (a == "true" || a == "false")) dadMini.animSuffix = a == "true" ? "-alt" : "";
            if (bfMini != null && (b == "true" || b == "false")) bfMini.animSuffix = b == "true" ? "-alt" : "";
        case "hey!", "play animation":
            if (rapido) return;
            var p2:Character = e.n == "hey!" ? bfMini : evPersonaje(evQuien(b) == "" ? "dad" : evQuien(b));
            if (p2 != null) {
                p2.playAnim(e.n == "hey!" ? "hey" : a, true);
                p2.specialAnim = true;   // el baile no la corta
                p2.holdTimer = 0;
            }
        case "cameraspeed":   // value1 = velocidad (vacio = la del stage)
            evVelCam = evNum(a, stageMini.stageData.camera_speed != null ? stageMini.stageData.camera_speed : 1);
        case "camera modulo change":   // value1 = cada cuantos beats, value2 = intensidad
            evBeats = Std.int(evNum(a, 4));
            evFuerza = evNum(b, evFuerza);
        case "hidegf":   // value1 = false o 0 para mostrarla otra vez
            var ver:String = a.toLowerCase();
            if (gfMini != null) gfMini.alpha = (ver == "false" || ver == "0") ? 1 : 0;
        case "lyrics":   // value1 = texto (vacio = quitar)
            if (txtLetra == null) {
                txtLetra = new FlxText(0, altoMini * 0.72, anchoMini, "", 32);
                txtLetra.alignment = "center";
                txtLetra.cameras = [camFlechas];
                add(txtLetra);
            }
            txtLetra.text = a;
        case "set gf speed":
            gfCada = Std.int(Math.max(1, evNum(a, 1)));
        case "play sound":
            if (!rapido && a != "") FlxG.sound.play(Paths.sound(a), evNum(b, 1));
        case "change noteskin":
            var campo:Int = (b.toLowerCase() == "dad" || b.toLowerCase() == "opponent") ? 1 : Std.int(evNum(b, 0));
            if (campo >= 0 && campo < NoteUtil.noteskins.length) {
                NoteUtil.noteskins[campo] = new NoteSkin(a, 4, campo);
                for (f in strumsMini[campo]) {
                    f.skin = NoteUtil.getSkinFromID(campo);
                    f.texture = f.skin.noteTexture;
                    f.reloadNote();
                    f.playAnim("static", true);
                }
            }
        case "camera zoom chain":
            // value1 = "juego,hud[,shakeJuego,shakeHud]", value2 = "veces,cada"
            var z1:Array<String> = a.split(",");
            var z2:Array<String> = b.split(",");
            cadenaJuego = evNum(z1[0], 0.015);
            cadenaHud = evNum(z1.length > 1 ? z1[1] : "", 0.03);
            cadenaTiembla = z1.length == 4;
            if (cadenaTiembla) { shakeJuego = evNum(z1[2], shakeJuego); shakeHud = evNum(z1[3], shakeHud); }
            cadenaZoom = Std.int(evNum(z2[0], 4));
            cadenaCada = evNum(z2.length > 1 ? z2[1] : "", 1);
        case "screen shake chain":
            var s1:Array<String> = a.split(",");
            shakeJuego = evNum(s1[0], shakeJuego);
            shakeHud = evNum(s1.length > 1 ? s1[1] : "", shakeHud);
            cadenaShake = Std.int(evNum(b, 4));
        case "set property":
            evPropiedad(a, b);
        default:
            if (e.n != "") registrar("[OST] evento sin efecto en el mini stage: " + e.o);
    }
}

function actualizarEventos(t:Float, elapsed:Float):Void {
    if (t < evUltimo - 500) evReiniciar();   // la cancion retrocedio
    evUltimo = t;
    actualizarScripts(t, elapsed);
    while (evSig < evLista.length && evLista[evSig].t <= t) {
        var e:Dynamic = evLista[evSig];
        evSig++;
        if (t - e.t <= 500 && !StringTools.startsWith(e.n, "cam lock in"))
            llamarStage("onEvent", [e.o, e.a, e.b]);
        if (t - e.t <= 500) llamarCancion("onEvent", [e.o, e.a, e.b]);
        try { if (!dispararScript(e, t - e.t > 500)) evEjecutar(e, e.t, t - e.t > 500); } catch(x:Dynamic) { registrar("[OST] evento " + e.n + ": " + Std.string(x)); }
    }
    // scripts que cambian game.defaultCamZoom (o lo animan con un tween)
    if (juegoFalso != null && juegoFalso.defaultCamZoom != defVisto) {
        defVisto = juegoFalso.defaultCamZoom;
        evZoomA(defVisto, DURACION_ZOOM, t, false);
    }
    if (evTween != null) {
        var k:Float = FlxMath.bound((t - evTween.ini) / (evTween.dur * 1000), 0, 1);
        var suave:Float = evTween.ease != null ? evTween.ease(k) : 1 - (1 - k) * (1 - k);
        evZoom = evTween.de + (evTween.a - evTween.de) * suave;
        if (k >= 1) evTween = null;
    }
    if (evMueve != null) {
        if (evFijo != evMueve.punto) evMueve = null;   // otro evento tomo la camara
        else {
            var km:Float = FlxMath.bound((t - evMueve.ini) / (evMueve.dur * 1000), 0, 1);
            var sm:Float = evMueve.ease != null ? evMueve.ease(km) : km;
            evFijo.x = evMueve.x0 + (evMueve.x - evMueve.x0) * sm;
            evFijo.y = evMueve.y0 + (evMueve.y - evMueve.y0) * sm;
            if (km >= 1) evMueve = null;
        }
    }
    if (pausado) return;
    var baja:Float = Math.max(0, 1 - elapsed * 4);
    evGolpeZoom *= baja;
    evGolpeHud *= baja;
    // zoom movido por un script (tween de camGame): se respeta y vuelve solo
    if (zoomPuesto > 0 && Math.abs(camMundo.zoom - zoomPuesto) > 0.0001)
        evGolpeZoom = camMundo.zoom - evZoom - evExtra;
    camMundo.zoom = Math.max(0.1, evZoom + evExtra + evGolpeZoom);
    zoomPuesto = camMundo.zoom;
    camFlechas.zoom = 1 + evGolpeHud;
    var giro:Float = evTwist2 != 0 ? evTwistSigno * evTwist : 0;
    // sin "camera twist", el angulo queda libre para los tweens de los scripts
    if (twistActivo) {
        camMundo.angle += (giro - camMundo.angle) * Math.min(1, elapsed * 10);
        if (evTwist2 == 0 && Math.abs(camMundo.angle) < 0.05) { camMundo.angle = 0; twistActivo = false; }
        camFlechas.angle = camMundo.angle;
    }
    var suave2:Float = Math.min(1, elapsed * 8);
    if (scrollPaso != null) {
        var ks:Float = FlxMath.bound((t - scrollPaso.ini) / (scrollPaso.dur * 1000), 0, 1);
        evScroll = scrollPaso.de + (scrollPaso.a - scrollPaso.de) * ks;
        if (ks >= 1) scrollPaso = null;
    }
    evBarra += (evBarraMeta - evBarra) * suave2;
    evBarraArriba.y = evBarra - altoMini;
    evBarraAbajo.y = altoMini - evBarra;
}

function ordenarStage():Void {
    if (stageMini == null) return;
    var m:Array<Dynamic> = stageMini.members;
    for (i in 1...m.length) {
        var o:Dynamic = m[i];
        if (o == null) continue;
        var j:Int = i - 1;
        while (j >= 0 && m[j] != null && m[j].zIndex > o.zIndex) {
            m[j + 1] = m[j];
            j--;
        }
        m[j + 1] = o;
    }
}

function meterEnStage(o:Dynamic):Void {
    if (o != null) stageMini.add(o);
}

function sacarDeStage(o:Dynamic, ?splice:Dynamic):Dynamic {
    if (o != null) stageMini.remove(o, true);
    return o;
}

function insertarEnStage(pos:Int, o:Dynamic):Dynamic {
    if (o == null) return o;
    var m:Array<Dynamic> = stageMini.members;
    // -1 = no encontro la referencia (ej. no hay GF): encima, para que se vea
    var n:Int = pos < 0 ? m.length : Std.int(Math.min(pos, m.length));
    // toma el zIndex del vecino para que ordenarStage() no lo mueva
    var vecino:Dynamic = n < m.length ? m[n] : (m.length > 0 ? m[m.length - 1] : null);
    if (vecino != null) o.zIndex = vecino.zIndex;
    stageMini.insert(n, o);
    return o;
}

function meterDetras(o:Dynamic, p:Character):Void {
    if (o == null) return;
    if (p != null) o.zIndex = p.zIndex - 1;
    stageMini.add(o);
}

function buscarScriptStage(nombre:String):String {
    for (base in ["data/stages/" + nombre + "/script", "data/stages/" + nombre, "stages/" + nombre + "/script", "stages/" + nombre]) {
        var ruta:String = FunkinScript.getPath(base);
        if (FunkinAssets.exists(ruta)) return ruta;
    }
    return null;
}

function ponerVariables():Void {
    var g:Dynamic = juegoFalso;
    g.boyfriend = bfMini; g.dad = dadMini; g.gf = gfMini;
    // los "grupos" del motor: aqui son el propio personaje
    g.boyfriendGroup = bfMini; g.dadGroup = dadMini; g.gfGroup = gfMini;
    var todos:Array<Dynamic> = [scriptStage];
    for (sc in scriptsEv) todos.push(sc);
    for (sc in todos) if (sc != null) ponerEn(sc);
}

function ponerEn(sc:Dynamic):Void {
    sc.set("boyfriend", bfMini);
    sc.set("dad", dadMini);
    sc.set("gf", gfMini);
    sc.set("boyfriendGroup", bfMini);
    sc.set("dadGroup", dadMini);
    sc.set("gfGroup", gfMini);
    if (gfMini == null) {
        // stages sin GF: un sprite de repuesto para que el script no falle
        var sinGf:Dynamic = falso(new FunkinSprite());
        sc.set("gf", sinGf);
        sc.set("gfGroup", sinGf);
    }
}

function falso(o:Dynamic):Dynamic {
    falsos.push(o);
    return o;
}

function prestar(sc:Dynamic, nombre:String, valor:Dynamic):Void {
    var ya:Dynamic = Reflect.field(juegoFalso, nombre);
    if (ya != null) valor = ya;   // todos los scripts ven el mismo objeto
    else Reflect.setField(juegoFalso, nombre, valor);
    if (!sc.exists(nombre)) sc.set(nombre, valor);
}

function irCamara(x:Float, y:Float, ?otro:Dynamic):Void {
    ultimoSnap = {x: x, y: y};
    camCorte = true;
    camMundo.scroll.x = x - camMundo.width / 2;
    camMundo.scroll.y = y - camMundo.height / 2;
}

function barraFalsa():Dynamic {
    var nada:Dynamic = function(?a, ?b, ?c, ?d) {};
    return {visible: true, alpha: 1.0, x: 0.0, y: 0.0, angle: 0.0, color: 0xFFFFFFFF, active: true,
        width: 600.0, height: 20.0, percent: 50.0, valueFunction: function() return 1.0,
        scale: new FlxSprite().scale, cameras: [camFlechas], setColors: nada, setColorTransform: nada,
        screenCenter: nada, setPosition: nada, updateHitbox: nada, kill: nada, revive: nada, destroy: nada};
}

// igual que PlayState.checkStageFlag: cambia de variante segun el stage
function revisarVariante(quien:Dynamic):Void {
    if (quien == null) return;
    try {
        var variantes:Dynamic = quien.getFlag("variants");
        if (variantes == null) return;
        var cancionFlags:Dynamic = chartActual.flags;
        for (flag in Reflect.fields(variantes)) {
            var enCancion:Bool = cancionFlags != null && Reflect.field(cancionFlags, flag) == true;
            if (stageMini.getFlag(flag) != true && !enCancion) continue;
            quien.loadCharacter(Reflect.field(variantes, flag));
            return;
        }
    } catch(e:Dynamic) { registrar("[OST] variante: " + Std.string(e)); }
}

function prestarPlayState(sc:Dynamic):Void {
    sc.set("checkStageFlag", revisarVariante);
    // los scripts ven las piezas reales del HUD
    if (hudBarra != null) {
        sc.set("healthBar", hudBarra);
        sc.set("timeBar", hudTiempo);
        sc.set("iconP1", hudIcono1);
        sc.set("iconP2", hudIcono2);
        sc.set("scoreTxt", hudScore);
        sc.set("timeTxt", hudReloj);
    }
    // sprites reales: asi un tween de alpha, x o scale sobre ellos no cierra nada
    for (n in ["vignette", "healthBar", "healthBarBG", "scoreTxt", "timeBar", "timeBarBG", "timeTxt",
            "botplayTxt", "camFollow", "camFollowPos"])
        prestar(sc, n, falso(new FlxSprite()));
    prestar(sc, "pet", falso(new FunkinSprite()));
    var p1:Dynamic = falso(new HealthIcon("face"));
    var p2:Dynamic = falso(new HealthIcon("face"));
    var nada:Dynamic = function(?a, ?b, ?c, ?d) {};
    prestar(sc, "global", juegoFalso.global != null ? juegoFalso.global : new StringMap());
    prestar(sc, "modManager", {setValue: nada, queueSet: nada, queueEase: nada, registerMod: nada, quickRegister: nada});
    var campos:Array<Dynamic> = [];
    camposMini = campos;
    for (i in 0...4)
        campos.push({ID: i, owner: null, isPlayer: i == 0, playerControls: i == 0, visible: true, zIndex: 0,
            alpha: 1, x: 0, y: 0, members: [], underlay: falso(new FlxSprite()), kill: nada, revive: nada,
            remove: nada, add: nada});
    prestar(sc, "playFields", {alpha: 1.0, visible: true, members: campos, iterator: function() return campos.iterator()});
    prestar(sc, "playerStrums", campos[0]);
    prestar(sc, "opponentStrums", campos[1]);
    var texto:Dynamic = falso(new FlxText(0, 0, 0, ""));
    prestar(sc, "playHUD", {visible: true, alpha: 1.0, x: 0, y: 0, angle: 0, iconP1: p1, iconP2: p2, scoreTxt: texto, timeTxt: texto,
        healthBar: barraFalsa(), timeBar: barraFalsa(), ratingPrefix: "", ratingSuffix: "", updateIconPos: nada,
        kill: nada, revive: nada, add: nada, remove: nada, setColorTransform: nada});
    prestar(sc, "startCharacterPos", function(c:Dynamic, ?g:Dynamic) {
        if (c == null) return;
        c.x += c.positionArray[0];
        c.y += c.positionArray[1];
    });
    for (dato in [["inCutscene", false], ["allowBFSkin", true], ["allowGFSkin", true], ["startedCountdown", true],
            ["startingSong", false], ["isDead", false], ["endingSong", false], ["isStoryMode", false],
            ["hasColor", false], ["showDevInfo", false], ["canFollow", true], ["camZoomingMult", 1], ["songStartCallback", null],
            ["songEndCallback", null], ["camCurTarget", null], ["curSection", 0], ["notes", []],
            ["cpuControlled", true],
            ["practiceMode", true],
            ["health", 1.0],
            ["healthGain", 1.0],
            ["healthLoss", 0.0],
            ["combo", 0],
            ["missCombo", 0],
            ["songScore", 0],
            ["songHits", 0],
            ["songMisses", 0],
            ["totalMisses", 0],
            ["sicks", 0],
            ["goods", 0],
            ["bads", 0],
            ["shits", 0],
            ["epics", 0],
            ["playbackRate", 1.0],
            ["songSpeed", chartActual.speed],
            ["cameraSpeed", 1.0],
            ["camZoomingDecay", 1.0],
            ["defaultHudZoom", 1.0],
            ["beatsPerZoom", 4],
            ["cameraLerping", true],
            ["skipCountdown", false],
            ["inGameOver", false],
            ["ingameCutscene", false],
            ["seenCutscene", false],
            ["BF_X", 770],
            ["BF_Y", 100],
            ["DAD_X", 100],
            ["DAD_Y", 100],
            ["GF_X", 400],
            ["GF_Y", 130],
            ["boyfriendCameraOffset", [0, 0]],
            ["opponentCameraOffset", [0, 0]],
            ["girlfriendCameraOffset", [0, 0]],
            ["noteKillOffset", 350],
            ["spawnTime", 3000],
            ["modchartObjects", new StringMap()],
            ["variables", new StringMap()],
            ["eventNotes", []],
            ["queueNotes", []],
            ["strumLineNotes", []],
            ["followingCams", []],
            ["arrowSkins", []],
            ["underlays", null],
            ["focusPlayer", null],
            ["pauseOverride", ""],
            ["transitioning", false],
            ["paused", false],
            ["canReset", true],
            ["canPause", true],
            ["canAccessEditors", true],
            ["skipArrowStartTween", false],
            ["countdownReady", null],
            ["countdownSet", null],
            ["countdownGo", null],
            ["startTimer", null],
            ["finishTimer", null],
            ["showCombo", true],
            ["showRating", true],
            ["totalPlayed", 0],
            ["totalNotesHit", 0.0],
            ["ratingPercent", 1.0],
            ["ratingFC", ""],
            ["popUpQueued", 0],
            ["canPlayAwardSound", false],
            ["popUpEndCallback", null],
            ["lastStepHit", -1],
            ["lastBeatHit", -1],
            ["lastSection", -1],
            ["songPercent", 0.0],
            ["updateTime", true],
            ["generatedMusic", true],
            ["countdownSounds", true],
            ["countdownDelay", 0.0],
            ["isPixelStage", false],
            ["instakillOnMiss", false],
            ["chartingMode", false],
            ["deathCounter", 0]])
        prestar(sc, dato[0], dato[1]);
    prestar(sc, "curSong", actual.id);
    prestar(sc, "songLength", FlxG.sound.music.length);
    prestar(sc, "changeUI", nada);
    prestar(sc, "startCountdown", nada);
    prestar(sc, "characterSing", cantarDeScript);
    var sd:Dynamic = stageMini.stageData;
    var vars:Dynamic = juegoFalso.global != null ? juegoFalso.global : sc.get("global");
    for (dato in [["playbackRate", velocidad], ["camZooming", true], ["camZoomingDecay", 1], ["canPause", false],
            ["pauseOverwrite", ""], ["songMisses", 0], ["healthGain", 1], ["healthLoss", 1], ["healthGainMult", 1],
            ["healthLossMult", 1], ["botPlay", true], ["practice", false], ["difficulty", 1], ["startTimer", null],
            ["isCameraOnForcedPos", false], ["bpm", chartActual.bpm], ["scrollSpeed", chartActual.speed],
            ["BF_X", sd.boyfriend[0]], ["BF_Y", sd.boyfriend[1]], ["DAD_X", sd.opponent[0]], ["DAD_Y", sd.opponent[1]],
            ["GF_X", sd.girlfriend[0]], ["GF_Y", sd.girlfriend[1]], ["PET_X", sd.boyfriend[0]], ["PET_Y", sd.boyfriend[1]]])
        prestar(sc, dato[0], dato[1]);
    sc.set("inPlaystate", true);
    prestar(sc, "audio", {volume: 1.0, pitch: 1.0});
    prestar(sc, "doDeathCheck", nada);
    prestar(sc, "initScript", nada);
    prestar(sc, "getInstance", function() return juegoFalso);
    prestar(sc, "setVar", function(k:String, v:Dynamic) vars.set(k, v));
    prestar(sc, "getVar", function(k:String) return vars.get(k));
    prestar(sc, "triggerEventNote", function(n:String, ?a:Dynamic, ?b:Dynamic) {
        var ev:Dynamic = {o: evTexto(n), n: evTexto(n).toLowerCase(), a: evTexto(a), b: evTexto(b)};
        if (!dispararScript(ev, false)) evEjecutar(ev, FlxG.sound.music.time, false);
    });
    prestar(sc, "changeCharacter", function(nombre:String, tipo:Int) {
        evCambiarPersonaje(tipo == 2 ? "gf" : (tipo == 1 ? "dad" : "bf"), nombre);
    });
    prestar(sc, "iconP1", p1);
    prestar(sc, "iconP2", p2);
    prestar(sc, "snapCamToPos", irCamara);
    prestar(sc, "extraTimers", []);
    prestar(sc, "extraTweens", []);
    prestar(sc, "health", 1.0);
    // funciones y valores del PlayState que usan los scripts de cancion
    for (n in ["videoCutscene", "readDialogue", "endSong", "videoCheckStory", "setSongTime",
            "clearNotesBefore", "openSubState"])
        prestar(sc, n, nada);
    for (dato in [["cameraSpeed", 1], ["defaultCamZoomAdd", 0], ["comboX", 0],
            ["persistentUpdate", true], ["persistentDraw", true]])
        prestar(sc, dato[0], dato[1]);
    prestar(sc, "mom", momMini);
    // puntaje y progreso (la vista previa juega sola)
    for (dato in [["songScore", 0], ["songHits", 0], ["combo", 0], ["ratingPercent", 0.0], ["ratingName", "N/A"],
            ["ratingFC", ""], ["songPercent", 0.0]])
        prestar(sc, dato[0], dato[1]);
    // tareas (Among Us) y modchart: no hacen nada aqui
    prestar(sc, "startTaskSong", nada);
    prestar(sc, "taskGroup", falso(new FlxSpriteGroup()));
    prestar(sc, "modchart", juegoFalso.modManager);
    prestar(sc, "getFlag", function(k:String, ?def:Dynamic) {
        var v:Dynamic = vars.get(k);
        return v != null ? v : (def != null ? def : false);
    });
    prestar(sc, "setFlag", function(k:String, v:Dynamic) vars.set(k, v));
    // los scripts que usan PlayState.instance / PlayState.SONG ven el juego falso
    sc.set("PlayState", {instance: juegoFalso, SONG: chartActual, isStoryMode: false, isPixelStage: false,
        seenCutscene: true, deathCounter: 0});
}

function soltarFalsos():Void {
    for (o in falsos) o.destroy();
    falsos = [];
}

function optimizarStage():Void {
    // los filtros de pantalla completa son lo mas pesado y en la ventana casi no se notan
    camMundo.filters = null;
    camFlechas.filters = null;
    var lista:Array<Dynamic> = stageMini.members;
    for (o in lista) {
        if (o == null || Type.getClass(o) != FlxSprite) continue;
        // imagen quieta y sin animaciones: no necesita actualizarse
        try {
            if (o.animation.getNameList().length == 0 && o.velocity.x == 0 && o.velocity.y == 0
                    && o.acceleration.x == 0 && o.acceleration.y == 0 && o.angularVelocity == 0)
                o.active = false;
        } catch(e:Dynamic) {}
    }
}

// songName, game y PlayState.instance tienen que existir ANTES de ejecutar el
// script. Van en la primera linea para no correr los numeros de linea.
function crearScript(ruta:String):Dynamic {
    if (compartidas == null) return FunkinScript.fromFile(ruta, null, null, compartidas);
    asegurarJuego();
    compartidas.set("__juego", juegoFalso);
    compartidas.set("__cancion", actual.id);
    compartidas.set("__PlayState", {instance: juegoFalso, SONG: chartActual, isStoryMode: false});
    var inicio:String = "game = __juego; songName = __cancion; PlayState = __PlayState; ";
    return FunkinScript.fromString(inicio + FunkinAssets.getContent(ruta), ruta, null, compartidas,
        Paths.getModFolder(ruta, "scripts"));
}

function asegurarJuego():Void {
    if (juegoFalso == null) juegoFalso = {
        camGame: camMundo, camHUD: camFlechas, camOther: camFlechas,
        stage: stageMini, members: stageMini.members, add: meterEnStage, remove: sacarDeStage, insert: insertarEnStage, pet: null,
        defaultCamZoom: stageMini.defaultZoom, camZooming: true, isCameraOnForcedPos: false,
        addCharacterToList: precargarDeScript, variables: new StringMap(), startCharacterScript: scriptDePersonaje
    };
}

// como PlayState.startCharacterScript
function scriptDePersonaje(nombre:String, quien:Dynamic):Void {
    var ruta:String = FunkinScript.getPath("data/characters/" + nombre);
    if (!FunkinAssets.exists(ruta)) ruta = FunkinScript.getPath("characters/" + nombre);
    if (!FunkinAssets.exists(ruta)) return;
    try {
        var sc:Dynamic = crearScript(ruta);
        if (sc == null) return;
        sc.set("parent", quien);
        llamarScript(sc, "onLoad", []);
    } catch(e:Dynamic) { registrar("[OST] script de personaje " + nombre + ": " + Std.string(e)); }
}

function cargarScriptStage(chart:Dynamic):Void {
    scriptStage = null;
    var clase:Dynamic = Type.resolveClass("extensions.hscript.Sharables");
    compartidas = clase != null ? Type.createInstance(clase, []) : null;
    camTurnos = null;
    pasoScript = -1;
    try {
        var ruta:String = buscarScriptStage(stageMini.curStage);
        if (ruta == null) { optimizarStage(); return; }
        var sc:Dynamic = crearScript(ruta);
        if (sc == null) return;
        scriptStage = sc;
        stageMini.script = sc;
        prepararEntorno(sc);
        ponerVariables();
        // como en el PlayState: onLoad arma el fondo ANTES de que entren los personajes
        var pjs:Array<Dynamic> = [gfMini, dadMini, bfMini, momMini];
        for (p in pjs) if (p != null) stageMini.remove(p, true);
        llamarStage("onLoad", []);
        for (p in pjs) if (p != null && stageMini.members.indexOf(p) < 0) stageMini.add(p);
        ordenarStage();
        optimizarStage();
    } catch(e:Dynamic) { registrar("[OST] stage: " + Std.string(e)); }
}

function camaraForzada():Bool {
    return (juegoFalso != null && juegoFalso.isCameraOnForcedPos == true)
        || (scriptStage != null && scriptStage.get("isCameraOnForcedPos") == true);
}

function notaFalsa(n:Dynamic):Dynamic {
    var f:Dynamic = {noteType: n.tipo, noteData: n.d, strumTime: n.t, mustPress: n.p == 0, isSustainNote: false,
        animSuffix: "", noAnimation: false, noMissAnimation: false, gfNote: n.gf, owner: null, ignoreNote: false,
        hitCausesMiss: false, canMiss: false, alpha: 1.0, color: 0xFFFFFFFF, visible: true, texture: null,
        colores: null, extras: [], skin: {singAnimations: ["singLEFT", "singDOWN", "singUP", "singRIGHT"]}};
    f.setCustomColor = function(c) f.colores = c;
    return f;
}

function scriptTipo(tipo:String):Dynamic {
    if (tipo == "") return null;
    if (tiposScript.exists(tipo)) {
        var g:Dynamic = tiposScript.get(tipo);
        return g == false ? null : g;
    }
    var sc:Dynamic = null;
    usarMod(actual != null ? actual.mod : modOriginal);
    try {
        for (base in ["data/notetypes/" + tipo, "notetypes/" + tipo]) {
            var ruta:String = FunkinScript.getPath(base);
            if (FunkinAssets.exists(ruta)) { sc = FunkinScript.fromFile(ruta); break; }
        }
    } catch(e:Dynamic) { registrar("[OST] nota " + tipo + ": " + Std.string(e)); }
    soltarMod(modOriginal);
    tiposScript.set(tipo, sc == null ? false : sc);
    return sc;
}

function llamarTipo(tipo:String, nombre:String, args:Array<Dynamic>):Void {
    var sc:Dynamic = scriptTipo(tipo);
    if (sc == null || !sc.exists(nombre)) return;
    sc.set("boyfriend", bfMini); sc.set("dad", dadMini); sc.set("gf", gfMini);
    sc.set("game", juegoFalso);
    sc.set("characterSing", cantarDeScript);
    try { sc.call(nombre, args); }
    catch(e:Dynamic) { registrar("[OST] nota " + tipo + " " + nombre + ": " + Std.string(e)); }
}

function cantarDeScript(p:Dynamic, nota:Dynamic, ?hold:Dynamic):Void {
    if (p == null || nota == null || notaActual == null) return;
    var copia:Dynamic = {t: notaActual.t, d: notaActual.d, tipo: notaActual.tipo, sufijo: nota.animSuffix};
    cantar(p, copia);
    if (nota.extras != null) nota.extras.push(p);
}

function llamarStage(nombre:String, args:Array<Dynamic>):Void {
    if (scriptStage == null || !scriptStage.exists(nombre)) return;
    var antes:String = Mods.currentModDirectory;
    usarMod(actual != null ? actual.mod : modOriginal);
    var zoomRepro:Float = FlxG.camera.zoom;
    ultimoSnap = null;
    try { scriptStage.call(nombre, args); }
    catch(e:Dynamic) { registrar("[OST] stage " + nombre + ": " + Std.string(e)); }
    soltarMod(antes);
    // los stages usan FlxG.camera como camara del juego: aqui es la del mini
    if (FlxG.camera.zoom != zoomRepro) {
        if (nombre == "onEvent") { evZoom = FlxG.camera.zoom; evTween = null; }
        FlxG.camera.zoom = zoomRepro;
    }
    if (ultimoSnap != null && (nombre == "onEvent" || (nombre == "onCreatePost" && camaraForzada())))
        evFijo = ultimoSnap;
}

function leerZoomScript(sc:Dynamic):Void {
    var z:Dynamic = sc.get("defaultCamZoom");
    if (z == null || z == sc.get("zoomVisto") || juegoFalso == null) return;
    sc.set("zoomVisto", z);
    juegoFalso.defaultCamZoom = z;
}

function actualizarStage(t:Float, elapsed:Float):Void {
    if (scriptStage == null || (pausado && !girando)) return;
    var i:Int = Std.int(Math.max(0, beatEn(t) / 4));
    var sec:Dynamic = chartActual.notes[i];
    scriptStage.set("mustHitSection", sec != null && sec.mustHitSection == true);
    var paso:Int = Std.int(beatEn(t) * 4);
    if (paso != pasoScript) {
        pasoScript = paso;
        scriptStage.set("curStep", paso);
        scriptStage.set("curBeat", Std.int(paso / 4));
        llamarStage("onStepHit", []);
        if (paso % 4 == 0) llamarStage("onBeatHit", []);
        ordenarStage();
    }
    llamarStage("onUpdate", [elapsed]);
    llamarStage("onUpdatePost", [elapsed]);
    leerZoomScript(scriptStage);
}

function prepararEntorno(sc:Dynamic):Void {
        asegurarJuego();
        sc.set("game", juegoFalso);
        sc.set("startCharacterScript", scriptDePersonaje);
        sc.set("stage", stageMini);
        sc.set("add", meterEnStage);
        sc.set("remove", sacarDeStage);
        sc.set("insert", insertarEnStage);
        sc.set("members", stageMini.members);
        sc.set("addBehindGF", function(o) meterDetras(o, gfMini));
        sc.set("addBehindDad", function(o) meterDetras(o, dadMini));
        sc.set("addBehindBF", function(o) meterDetras(o, bfMini));
        sc.set("refreshZ", function(?o) ordenarStage());
        sc.set("camGame", camMundo);
        sc.set("camHUD", camFlechas);
        sc.set("camOther", camFlechas);
        sc.set("camSpecialThing", function(a, b) camTurnos = [a, b]);
        sc.set("setHealthVisible", function(v) {});
        sc.set("setHealthAlpha", function(v) {});
        sc.set("addCharacterToList", precargarDeScript);
        sc.set("defaultCamZoom", stageMini.defaultZoom);
        sc.set("zoomVisto", stageMini.defaultZoom);
        sc.set("songName", actual.id);
        sc.set("mustHitSection", false);
        sc.set("curBeat", 0);
        sc.set("curStep", 0);
        sc.set("hasBfSkin", false);
        sc.set("hasGfSkin", false);
        sc.set("hasPet", false);
        sc.set("skipCountdown", false);
        prestarPlayState(sc);
        for (id in stageMini.objects.keys()) sc.set(id, stageMini.objects.get(id));
    ponerEn(sc);
}

function cargarScriptsEventos():Void {
    scriptsEv = new StringMap();
    scriptsSong = [];
    pasoEv = -1;
    for (e in evLista) {
        if (e.o == "" || scriptsEv.exists(e.n)) continue;
        for (base in ["data/events/" + e.o, "events/" + e.o, "custom_events/" + e.o]) {
            try {
                var ruta:String = FunkinScript.getPath(base);
                if (!FunkinAssets.exists(ruta)) continue;
                var sc:Dynamic = crearScript(ruta);
                if (sc == null) continue;
                prepararEntorno(sc);
                scriptsEv.set(e.n, sc);
                llamarScript(sc, "onLoad", []);
                llamarScript(sc, "onCreatePost", []);
                // como el motor: avisa de cada uso para que el script precargue
                var primero:Bool = true;
                for (ev in evLista) {
                    if (ev.n != e.n) continue;
                    var dato:Dynamic = {event: ev.o, value1: ev.a, value2: ev.b, strumTime: ev.t};
                    if (primero) llamarScript(sc, "onFirstPush", [dato]);
                    primero = false;
                    llamarScript(sc, "onPush", [dato]);
                }
                break;
            } catch(x:Dynamic) { registrar("[OST] script de evento " + e.o + ": " + Std.string(x)); }
        }
    }
    ordenarStage();
}

function cargarScriptsCancion():Void {
    scriptsSong = [];
    var rutas:Array<String> = [];
    // como en el PlayState: primero scripts/ (del mod y globales), luego los de la cancion
    for (f in Paths.listAllFilesInDirectory("scripts")) {
        // menus y mascota: solo sirven jugando, en la vista previa dan error
        var fuera:Bool = f.indexOf("cheatMenu") >= 0 || f.indexOf("rgbPetColors") >= 0;
        if (FunkinScript.isHxFile(f) && !fuera) rutas.push(f);
    }
    var carpeta:String = actual != null ? carpetaDe(actual) : null;
    if (carpeta != null) for (dir in [carpeta, carpeta + "/scripts"]) {
        var archivos:Array<String> = [];
        for (f in FunkinAssets.readDirectory(dir)) if (StringTools.endsWith(f.toLowerCase(), ".hx")) archivos.push(f);
        archivos.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
        for (f in archivos) rutas.push(dir + "/" + f);
    }
    for (ruta in rutas) {
        try {
            var sc:Dynamic = crearScript(ruta);
            if (sc == null) continue;
            prepararEntorno(sc);
            scriptsEv.set("song:" + ruta, sc);
            scriptsSong.push(sc);
            llamarScript(sc, "onCreate", []);
            llamarScript(sc, "onLoad", []);
            llamarScript(sc, "onCreatePost", []);
            llamarScript(sc, "onSongStart", []);
        } catch(x:Dynamic) { registrar("[OST] script " + ruta + ": " + Std.string(x)); }
    }
    ordenarStage();
}

function llamarCancion(nombre:String, args:Array<Dynamic>):Void {
    for (sc in scriptsSong) llamarScript(sc, nombre, args);
}

function llamarScript(sc:Dynamic, nombre:String, args:Array<Dynamic>):Void {
    if (sc == null || !sc.exists(nombre)) return;
    var camAntes:FlxCamera = FlxG.camera;
    ultimoSnap = null;
    FlxG.camera = camMundo;
    var modAntes:String = Mods.currentModDirectory;
    usarMod(actual != null ? actual.mod : modOriginal);
    try { sc.call(nombre, args); }
    catch(e:Dynamic) { registrar("[OST] script " + nombre + ": " + Std.string(e)); }
    soltarMod(modAntes);
    FlxG.camera = camAntes;
    if (nombre == "onTrigger" && ultimoSnap != null) evFijo = ultimoSnap;
}

function dispararScript(e:Dynamic, rapido:Bool):Bool {
    var sc:Dynamic = scriptsEv.get(e.n);
    if (sc == null || !sc.exists("onTrigger")) return false;
    // al saltar en la cancion no se repiten sustos ni destellos
    if (!rapido || (e.n.indexOf("flash") < 0 && e.n.indexOf("jumpscare") < 0))
        llamarScript(sc, "onTrigger", [e.a, e.b]);
    // estos tambien los hace el motor, con o sin script
    return ["play animation", "hey!", "change character", "change scroll speed", "add camera zoom",
        "camera follow pos", "alt idle animation", "screen shake", "set camera target", "camera zoom", "hud fade"].indexOf(e.n) < 0;
}

function actualizarScripts(t:Float, elapsed:Float):Void {
    if (pausado && !girando) return;
    var paso:Int = Std.int(beatEn(t) * 4);
    var nuevoPaso:Bool = paso != pasoEv;
    pasoEv = paso;
    for (sc in scriptsEv) {
        if (nuevoPaso) {
            sc.set("curStep", paso);
            sc.set("curBeat", Std.int(paso / 4));
            llamarScript(sc, "onStepHit", []);
            if (paso % 4 == 0) llamarScript(sc, "onBeatHit", []);
        }
        llamarScript(sc, "onUpdate", [elapsed]);
        llamarScript(sc, "onUpdatePost", [elapsed]);
        leerZoomScript(sc);
    }
}

function cerrarScriptStage():Void {
    for (sc in scriptsEv) llamarScript(sc, "onDestroy", []);
    scriptsEv = new StringMap();
    scriptsSong = [];
    llamarStage("onDestroy", []);
    scriptStage = null;
    juegoFalso = null;
    camTurnos = null;
    // que no queden tweens ni timers del stage sobre sprites destruidos
    FlxTween.globalManager.clear();
    FlxTimer.globalManager.clear();
    soltarFalsos();
    FlxG.camera.pixelPerfectRender = pixelAntes;
}

function pasoMini(nombre:String, fn:Dynamic):Void {
    tareas.push({nombre: nombre, fn: fn});
}

function armarStage():Void {
    var chart:Dynamic = chartActual;
    // siempre 16:9, aunque la pantalla del celular sea mas ancha o mas alta
    anchoMini = Std.int(Math.min(FlxG.width, FlxG.height * 16 / 9));
    altoMini = Std.int(Math.min(FlxG.height, FlxG.width * 9 / 16));
    var cx:Int = Std.int((FlxG.width - anchoMini) / 2);
    var cy:Int = Std.int((FlxG.height - altoMini) / 2);
    camMundo = new FlxCamera(cx, cy, anchoMini, altoMini);
    camFlechas = new FlxCamera(cx, cy, anchoMini, altoMini);
    camFlechas.bgColor = 0x00000000;
    camMarco = new FlxCamera();
    camMarco.bgColor = 0x00000000;
    FlxG.cameras.add(camMarco, false);   // debajo del juego de la ventana
    FlxG.cameras.add(camMundo, false);
    FlxG.cameras.add(camFlechas, false);
    for (c in [camMarco, camMundo, camFlechas]) c.visible = false;   // hasta que este lista

    var negro:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
    negro.cameras = [camMarco];
    add(negro);
    fondoNegro = negro;
    stageMini = new Stage(chart.stage != null ? chart.stage : "stage");
    pixelAntes = FlxG.camera.pixelPerfectRender;
    stageMini.buildStage();
    stageMini.cameras = [camMundo];
    add(stageMini);
    camMundo.zoom = stageMini.defaultZoom;
}

function armarPersonaje(quien:String):Void {
    var chart:Dynamic = chartActual;
    var sd:Dynamic = stageMini.stageData;
    if (quien == "gf") {
        var gf:String = chart.gfVersion != null ? chart.gfVersion : chart.player3;
        if (gf != null && sd.hide_girlfriend != true) gfMini = crearPersonaje(gf, false, sd.girlfriend, sd.gfZIndex, 0);
        if (gfMini != null) gfMini.scrollFactor.set(0.95, 0.95);
    } else if (quien == "dad") {
        dadMini = crearPersonaje(chart.player2 != null ? chart.player2 : "dad", false, sd.opponent, sd.dadZIndex, 0);
    } else {
        bfMini = crearPersonaje(chart.player1 != null ? chart.player1 : "bf", true, sd.boyfriend, sd.bfZIndex, 0);
        var cancion:String = clave(actual.id);
        if (cancion == "armed") momMini = crearPersonaje("reginald", false, [-60, 210], 3, 3);
        else if (cancion == "reinforcements") {
            momMini = crearPersonaje("ellie", false, [-60, 210], 1, 1);
            momMini.visible = false;   // aparece cuando le toca cantar
        }
    }
}

function armarFlechas():Void {
    var chart:Dynamic = chartActual;
    empezarCalentar();
    ordenarStage();

    // las flechas
    NoteUtil.noteskins.resize(0);
    for (p in 0...2) {
        var piel:String = (chart.arrowSkins != null && chart.arrowSkins[p] != null) ? chart.arrowSkins[p] : "default";
        NoteUtil.noteskins.push(new NoteSkin(piel, 4, p));
    }
    capaSus = new FlxSpriteGroup();
    capaStrums = new FlxSpriteGroup();
    capaNotas = new FlxSpriteGroup();
    for (g in [capaSus, capaStrums, capaNotas]) g.cameras = [camFlechas];
    add(capaSus);
    add(capaStrums);
    add(capaNotas);
    strumsMini = [[], []];
    for (p in 0...2) {
        if (!ladoVisible(p)) continue;
        for (d in 0...4) {
            var f:StrumNote = new StrumNote(p, 0, 0, d);
            f.skin = NoteUtil.getSkinFromID(p);
            f.texture = f.skin.noteTexture;
            f.reloadNote();
            f.playAnim("static", true);
            f.setPosition(centroX(p, d) - f.width / 2, centroY() - f.height / 2);
            f.cameras = [camFlechas];
            capaStrums.add(f);
            strumsMini[p].push(f);
        }
    }

    // notas del chart (charts viejos: se cambian de lado segun mustHitSection)
    colaMini = [];
    var viejo:Bool = chart.format != "psych_v1" && chart.format != "nmv2";
    var secciones:Array<Dynamic> = chart.notes;
    for (sec in secciones) {
        if (sec == null || sec.sectionNotes == null) continue;
        var lista:Array<Dynamic> = sec.sectionNotes;
        for (n in lista) {
            var col:Int = Std.int(n[1]);
            if (col < 0 || col > 7) continue;
            if (viejo && sec.mustHitSection != true) col = (col + 4) % 8;
            var lado:Int = Std.int(col / 4);
            var tipo:String = n[3] != null ? Std.string(n[3]) : "";
            var num:Dynamic = Std.parseInt(tipo);
            if (num != null && Std.string(num) == tipo) {   // tipo guardado como numero
                var clasicos:Array<String> = ["", "Alt Animation", "Hey!", "Hurt Note", "GF Sing", "No Animation"];
                tipo = num > 0 && num < clasicos.length ? clasicos[num] : "";
            }
            if (sec.altAnim == true && tipo == "") tipo = "Alt Animation";
            var deGf:Bool = tipo == "GF Sing" || (sec.gfSection == true && lado == (sec.mustHitSection == true ? 0 : 1));
            colaMini.push({t: n[0] + ClientPrefs.noteOffset, d: col % 4, p: lado, l: n[2] != null ? n[2] : 0, tipo: tipo, gf: deGf});
        }
    }
    colaMini.sort(function(a, b) return a.t > b.t ? 1 : (a.t < b.t ? -1 : 0));
    vivas = [];
    sigNota = 0;
    beatMini = -1;
    tiempoPrevio = FlxG.sound.music.time;
    enfocar(1);
    crearUI();
    for (c in [camMarco, camMundo, camFlechas, camUI]) c.visible = true;
    miniLista = true;
    if (ligero) for (o in stageMini.members) { try { o.antialiasing = false; } catch(e:Dynamic) {} }
}

function encima(o:Dynamic, x:Float, y:Float):Bool
    return x >= o.x && x <= o.x + o.width && y >= o.y && y <= o.y + o.height;

function pieza(n:Dynamic, anim:String):Note {
    var s:Note = new Note(n.t, n.d, null, anim != "scroll", false, n.p);
    if (anim == "holdend") s.isSustainEnd = true;
    s.playAnim(anim, true);
    s.updateHitbox();
    if (anim != "scroll") {
        s.alpha = 0.6;
        s.flipY = ClientPrefs.downScroll;
    }
    if (n.tipo == "Ghost Note") { s.color = 0xFFA19F9F; s.alpha *= 0.8; }
    if (n.tipo == "Hurt Note") s.setCustomColor([0xFF101010, 0xFFFF0000, 0xFF990022]);
    s.cameras = [camFlechas];
    s.visible = true;
    s.active = false;   // que la nota no se oculte sola fuera del PlayState
    s.scrollFactor.set();
    return s;
}

function crearNota(n:Dynamic):Void {
    var o:Dynamic = {n: n, cabeza: null, cuerpo: null, punta: null, tocada: false, quien: [], paso: -1};
    var f:Dynamic = null;
    if (n.tipo != "" && scriptTipo(n.tipo) != null) {
        f = notaFalsa(n);
        llamarTipo(n.tipo, "setupNote", [f]);
    }
    if (n.l > 0) {
        o.cuerpo = pieza(n, "hold");
        o.punta = pieza(n, "holdend");
        capaSus.add(o.cuerpo);
        capaSus.add(o.punta);
    }
    if (ladoVisible(n.p)) {
        o.cabeza = pieza(n, "scroll");
        capaNotas.add(o.cabeza);
    } else if (o.cuerpo != null) {
        o.cuerpo.visible = false;
        o.punta.visible = false;
    }
    if (f != null) for (s in [o.cabeza, o.cuerpo, o.punta]) {
        if (s == null) continue;
        try {
            if (f.texture != null) { s.texture = f.texture; s.playAnim(s == o.cabeza ? "scroll" : (s == o.cuerpo ? "hold" : "holdend"), true); s.updateHitbox(); }
            if (f.colores != null) s.setCustomColor(f.colores);
            if (f.color != 0xFFFFFFFF) s.color = f.color;
            s.alpha *= f.alpha;
            if (!f.visible) s.visible = false;
        } catch(e:Dynamic) { registrar("[OST] nota " + n.tipo + ": " + Std.string(e)); }
    }
    vivas.push(o);
}

function quitar(capaDe:FlxSpriteGroup, s:Note):Void {
    if (s == null) return;
    capaDe.remove(s, true);
    s.destroy();
}

function moverNota(o:Dynamic, t:Float, vel:Float):Bool {
    var n:Dynamic = o.n;
    var sentido:Float = ClientPrefs.downScroll ? -1 : 1;
    var dano:Bool = n.tipo == "Hurt Note" && n.p == 0;   // esta no se toca
    if (dano && t > n.t + n.l + 500) return false;
    if (!dano && !o.tocada && t >= n.t) {
        o.tocada = true;
        if (o.cabeza != null) {
            var f:StrumNote = strumsMini[n.p][n.d];
            f.copyNoteColor(o.cabeza);
            f.playAnim("confirm", true);
            f.resetAnim = 0.15;
            quitar(capaNotas, o.cabeza);
            o.cabeza = null;
        }
        o.quien = cantantes(n);
        if (n.p == 0 && !dano) hudGolpe();
        o.paso = Std.int(beatEn(t) * 4);
    }
    var x:Float = centroX(n.p, n.d);
    if (o.cabeza != null) {
        o.cabeza.x = x - o.cabeza.width / 2;
        o.cabeza.y = centroY() + sentido * 0.45 * vel * (n.t - t) - o.cabeza.height / 2;
    }
    if (o.cuerpo == null) return !o.tocada;
    var fin:Float = n.t + n.l;
    if (t >= fin) return false;
    if (o.tocada) {
        // nota sostenida: la flecha y el personaje se quedan cantando
        // sostenida: con animacion en loop se deja correr; si no, se repite en cada step
        var pasoN:Int = Std.int(beatEn(t) * 4);
        var repetir:Bool = pasoN != o.paso && !pausado;
        o.paso = pasoN;
        for (c in o.quien) {
            c.holdTimer = 0;
            if (repetir && !c.vSliceSustains) cantar(c, n);
        }
        if (ladoVisible(n.p)) strumsMini[n.p][n.d].resetAnim = 0.1;
    }
    var desde:Float = 0.45 * vel * (Math.max(t, n.t) - t);
    var hasta:Float = 0.45 * vel * (fin - t);
    var altoPunta:Float = o.punta.height;
    var largo:Float = Math.max(0, hasta - desde - altoPunta);
    o.cuerpo.scale.y = largo / o.cuerpo.frameHeight;
    o.cuerpo.updateHitbox();
    o.cuerpo.x = x - o.cuerpo.width / 2;
    o.punta.x = x - o.punta.width / 2;
    if (ClientPrefs.downScroll) {
        o.cuerpo.y = centroY() - desde - largo;
        o.punta.y = o.cuerpo.y - altoPunta;
    } else {
        o.cuerpo.y = centroY() + desde;
        o.punta.y = o.cuerpo.y + largo;
    }
    return true;
}

function cantantes(n:Dynamic):Array<Character> {
    var f:Dynamic = notaFalsa(n);
    notaActual = n;
    llamarTipo(n.tipo, "setupNote", [f]);
    var gancho:String = n.p == 0 ? "goodNoteHitPre" : "opponentNoteHitPre";
    var delStage:Bool = scriptStage != null && scriptStage.exists(gancho);
    llamarTipo(n.tipo, gancho, [f]);
    llamarStage(gancho, [f]);
    llamarCancion(gancho, [f]);
    llamarTipo(n.tipo, n.p == 0 ? "goodNoteHit" : "opponentNoteHit", [f]);
    llamarCancion(n.p == 0 ? "goodNoteHit" : "opponentNoteHit", [f]);
    notaActual = null;
    n.sufijo = f.animSuffix;
    var lista:Array<Dynamic> = f.extras.copy();   // los que ya puso a cantar el script
    if (n.tipo == "No Animation" || f.noAnimation) return lista;
    var duenio:Dynamic = f.owner;
    if (duenio == null && camposMini != null && camposMini[n.p] != null) duenio = camposMini[n.p].owner;
    if (duenio != null) lista.push(duenio);
    else if ((n.gf || f.gfNote) && gfMini != null) lista.push(gfMini);
    else if (n.p == 0) lista.push(bfMini);
    else if (delStage) lista.push(dadMini);
    else {
        var dos:Bool = n.tipo == "Opponent 2 Sing" || evDos;
        var ambos:Bool = n.tipo == "Both Opponents Sing" || evAmbos;
        var otro:Character = momMini;
        if (otro != null && (ambos || dos)) {
            otro.visible = true;
            lista.push(otro);
            if (ambos) lista.push(dadMini);
        } else lista.push(dadMini);
    }
    for (c in lista) {
        sumarPersonaje(c);
        if (f.extras.indexOf(c) < 0) cantar(c, n);
    }
    return lista;
}

function sumarPersonaje(c:Dynamic):Void {
    if (c == null || c == bfMini || c == dadMini || c == gfMini || c == momMini || extrasPjs.indexOf(c) >= 0) return;
    // un reemplazo por evento "change character" no es un personaje nuevo
    for (k in evCache.keys()) if (evCache.get(k) == c) return;
    extrasPjs.push(c);
    if (stageMini.members.indexOf(c) < 0) stageMini.add(c);
    ordenarStage();
}

function cantar(p:Character, n:Dynamic):Void {
    if (p == null) return;
    if (n.tipo == "Hey!" && p.animation.exists("hey")) {
        p.playAnim("hey", true);
        p.specialAnim = true;
        p.holdTimer = 0;
        return;
    }
    var anims:Array<String> = ["singLEFT", "singDOWN", "singUP", "singRIGHT"];
    var anim:String = anims[n.d];
    // animacion alt, solo si el personaje la tiene
    if (n.tipo == "Alt Animation" && p.animSuffix != "-alt" && p.hasAnim(anim + "-alt" + p.animSuffix)) anim += "-alt";
    else if (n.sufijo != null && n.sufijo != "" && p.hasAnim(anim + n.sufijo + p.animSuffix)) anim += n.sufijo;
    if (n.tipo == "Ghost Note") p.playGhostAnim(n.d, anim, true);
    else {
        // dos notas a la vez: la anterior queda como sombra
        if (!ligero && ClientPrefs.jumpGhosts && Math.abs(p.lastHitTime - n.t) < 3 && StringTools.startsWith(p.getAnimName(), "sing"))
            p.playGhostAnim(n.d, p.getAnimName(), true);
        p.playAnim(anim, true);
        p.lastHitTime = n.t;
    }
    p.holdTimer = 0;
}

function enfocar(fuerza:Float):Void {
    var i:Int = Std.int(Math.max(0, beatEn(FlxG.sound.music.time) / 4));
    var sec:Dynamic = chartActual.notes[i];
    var deBf:Bool = sec != null && sec.mustHitSection == true;
    var p:Character = deBf ? bfMini : dadMini;
    if (sec != null && sec.gfSection == true && gfMini != null) p = gfMini;
    var forzado:Character = evPersonaje(evObjetivo);
    if (forzado != null) { p = forzado; deBf = evObjetivo == "bf"; }
    var medio:Dynamic = p.getMidpoint();
    var x:Float = medio.x + (deBf ? -100 - p.cameraPosition[0] : 150 + p.cameraPosition[0]);
    var y:Float = medio.y - 100 + p.cameraPosition[1];
    var sd:Dynamic = stageMini.stageData;
    var mas:Array<Float> = deBf ? sd.camera_boyfriend : sd.camera_opponent;
    if (p == gfMini) {
        x = medio.x + p.cameraPosition[0];
        y = medio.y + p.cameraPosition[1];
        mas = sd.camera_girlfriend;
    }
    var cambiado:Array<Float> = p == gfMini ? evOffGf : (deBf ? evOffBf : evOffDad);
    if (cambiado != null) mas = cambiado;
    if (mas != null) { x += mas[0]; y += mas[1]; }
    var turnos:Dynamic = evTurnos != null ? evTurnos : camTurnos;
    if (turnos != null) {
        x = turnos[deBf ? 1 : 0][0]; y = turnos[deBf ? 1 : 0][1];
    }
    var destino:String = "p" + deBf + (p == gfMini) + evObjetivo;
    // scripts que mueven camFollow con la camara forzada
    var sigue:Dynamic = juegoFalso != null ? juegoFalso.camFollow : null;
    if (sigue != null && camaraForzada() && (sigue.x != 0 || sigue.y != 0)) {
        x = sigue.x; y = sigue.y; destino = "s";
    }
    if (evFijo != null) { x = evFijo.x; y = evFijo.y; destino = "f" + x + "," + y; }

    var t:Float = FlxG.sound.music.time;
    if (evMueve != null) {   // "camtween": ya trae su duracion, sin retraso extra
        fuerza = 1; panIni = -1; destino = "m";
    } else if (camCorte || fuerza >= 1) {
        fuerza = 1; panIni = -1;
    } else if (destino != camDestino) {
        panDur = (panPedido != null && panPedido.dur >= 0) ? Math.max(panPedido.dur, evDurCam) : evDurCam;
        panEase = (panPedido != null && panPedido.ease != null) ? panPedido.ease : FlxEase.sineInOut;
        panIni = panDur > 0 ? t : -1;
        panX = camMundo.scroll.x + camMundo.width / 2;
        panY = camMundo.scroll.y + camMundo.height / 2;
    }
    camDestino = destino;
    camCorte = false;
    panPedido = null;
    if (panIni >= 0) {
        var k:Float = FlxMath.bound((t - panIni) / (panDur * 1000), 0, 1);
        var av:Float = panEase(k);
        x = panX + (x - panX) * av;
        y = panY + (y - panY) * av;
        fuerza = 1;
        if (k >= 1) panIni = -1;
    }
    camMundo.scroll.x += (x - camMundo.width / 2 - camMundo.scroll.x) * fuerza;
    camMundo.scroll.y += (y - camMundo.height / 2 - camMundo.scroll.y) * fuerza;
}

function limpiarNotas():Void {
    for (o in vivas) {
        quitar(capaNotas, o.cabeza);
        quitar(capaSus, o.cuerpo);
        quitar(capaSus, o.punta);
    }
    vivas = [];
    sigNota = 0;
}

function bordeX():Float return FlxG.width / 2 - FlxG.width / (2 * TAM_PJS);

function bordeY():Float return FlxG.height / 2 - FlxG.height / (2 * TAM_PJS);

function aMundoX(x:Float):Float return bordeX() + x / TAM_PJS;

function aMundoY(y:Float):Float return bordeY() + y / TAM_PJS;

function cajaIdle(c:Dynamic):Dynamic {
    try {
        if (c.animation.exists("idle")) c.playAnim("idle", true);
        else if (c.animation.exists("danceLeft")) c.playAnim("danceLeft", true);
        else c.dance();
    } catch(e:Dynamic) {}
    var ex:Float = Math.abs(c.scale.x);
    var ey:Float = Math.abs(c.scale.y);
    var w:Float = c.frameWidth * ex;
    var h:Float = c.frameHeight * ey;
    // rx, ry: de la posicion del personaje a la esquina de lo que se dibuja
    var rx:Float = c.origin.x * (1 - ex) - c.offset.x;
    var ry:Float = c.origin.y * (1 - ey) - c.offset.y;
    // sin el borde transparente del frame
    try {
        var fr:Dynamic = c.frame;
        if (fr != null && fr.frame != null && fr.frame.width > 1) {
            var girado:Bool = fr.angle != 0;
            w = (girado ? fr.frame.height : fr.frame.width) * ex;
            h = (girado ? fr.frame.width : fr.frame.height) * ey;
            rx += fr.offset.x * ex;
            ry += fr.offset.y * ey;
        }
    } catch(e2:Dynamic) {}
    if (w <= 1 || h <= 1) { w = c.width; h = c.height; rx = 0; ry = 0; }
    return {w: w, h: h, rx: rx, ry: ry};
}

function cuerpoEn(x:Float, y:Float):Dynamic {
    var mx:Float = aMundoX(x);
    var my:Float = aMundoY(y);
    for (b in cuerpos)
        if (b != null && b.c.visible && mx >= b.x && mx <= b.x + b.w && my >= b.y && my <= b.y + b.h) return b;
    return null;
}

function agarrar(x:Float, y:Float):Bool {
    var b:Dynamic = cuerpoEn(x, y);
    if (b == null) return false;
    agarrado = {b: b, dx: aMundoX(x) - b.x, dy: aMundoY(y) - b.y};
    return true;
}

function soltarCuerpo(b:Dynamic):Void {
    b.c.cameras = null;
    b.c.setPosition(b.ox, b.oy);
    b.c.scrollFactor.set(b.sx, b.sy);
}

function quitarSoloPjs():Void {
    for (b in cuerpos) if (b != null) soltarCuerpo(b);
    cuerpos = [null, null, null, null];
    agarrado = null;
    if (camPjs != null) FlxG.cameras.remove(camPjs, true);
    camPjs = null;
}

function pintarSoloPjs(elapsed:Float):Void {
    if (!soloPjs) {
        if (camPjs != null) quitarSoloPjs();
        return;
    }
    if (camPjs == null) {
        camPjs = new FlxCamera();
        camPjs.bgColor = 0x00000000;
        camPjs.zoom = TAM_PJS;
        FlxG.cameras.add(camPjs, false);
    }
    camPjs.visible = vista == "";
    camMundo.visible = false;
    camFlechas.visible = false;
    camMarco.visible = false;
    if (vista != "") { agarrado = null; return; }

    var lista:Array<Dynamic> = [bfMini, dadMini, gfMini, momMini];
    for (e in extrasPjs) if (lista.indexOf(e) < 0) lista.push(e);
    while (cuerpos.length < lista.length) cuerpos.push(null);
    for (i in 0...lista.length) {
        var p:Dynamic = lista[i];
        var b:Dynamic = cuerpos[i];
        if (p == null || (b != null && b.c == p)) continue;
        // personaje nuevo (o cambiado): hereda el sitio y el impulso del anterior
        var caja:Dynamic = cajaIdle(p);
        var nuevo:Dynamic = {c: p, ox: p.x, oy: p.y, w: caja.w, h: caja.h, rx: caja.rx, ry: caja.ry, sx: p.scrollFactor.x, sy: p.scrollFactor.y,
            x: aMundoX(FlxG.width * (0.2 + (i % 5) * 0.15)), y: aMundoY(FlxG.height * 0.25), vx: 0.0, vy: 0.0};
        if (b != null) {
            nuevo.x = b.x + (b.w - nuevo.w) / 2;
            nuevo.y = b.y + b.h - nuevo.h;
            nuevo.vx = b.vx;
            nuevo.vy = b.vy;
            soltarCuerpo(b);
            if (agarrado != null && agarrado.b == b) agarrado = null;
        }
        cuerpos[i] = nuevo;
    }

    var mx:Float = FlxG.mouse.x;
    var my:Float = FlxG.mouse.y;
    var apretado:Bool = FlxG.mouse.pressed;
    for (d in FlxG.touches.list) if (d != null && d.pressed) { mx = d.x; my = d.y; apretado = true; }
    if (!apretado) agarrado = null;

    var dt:Float = Math.min(elapsed, 0.033);
    if (dt <= 0) return;
    var izq:Float = bordeX();
    var der:Float = izq + FlxG.width / TAM_PJS;
    var techo:Float = bordeY();
    var suelo:Float = techo + FlxG.height / TAM_PJS;
    for (b in cuerpos) {
        if (b == null) continue;
        if (agarrado != null && agarrado.b == b) {
            var x2:Float = aMundoX(mx) - agarrado.dx;
            var y2:Float = aMundoY(my) - agarrado.dy;
            // la velocidad del dedo es el impulso al soltar
            b.vx = FlxMath.bound((x2 - b.x) / dt, -5000, 5000);
            b.vy = FlxMath.bound((y2 - b.y) / dt, -5000, 5000);
            b.x = x2;
            b.y = y2;
        } else {
            b.vy += GRAVEDAD * dt;
            b.x += b.vx * dt;
            b.y += b.vy * dt;
            if (b.x < izq) { b.x = izq; b.vx = -b.vx * REBOTE; }
            if (b.x + b.w > der) { b.x = der - b.w; b.vx = -b.vx * REBOTE; }
            if (b.y < techo) { b.y = techo; b.vy = -b.vy * REBOTE; }
            if (b.y + b.h >= suelo) {
                b.y = suelo - b.h;
                b.vy = Math.abs(b.vy) < 150 ? 0 : -b.vy * REBOTE;
                b.vx *= Math.max(0, 1 - dt * 6);   // rozamiento
            }
        }
    }
    // se empujan entre ellos
    for (i in 0...cuerpos.length) for (j in (i + 1)...cuerpos.length) {
        var a:Dynamic = cuerpos[i];
        var o:Dynamic = cuerpos[j];
        if (a == null || o == null || !a.c.visible || !o.c.visible) continue;
        var dx:Float = (o.x + o.w / 2) - (a.x + a.w / 2);
        var dy:Float = (o.y + o.h / 2) - (a.y + a.h / 2);
        var choque:Float = (a.w + o.w) * 0.5 - Math.abs(dx);
        if (choque <= 0 || Math.abs(dy) > (a.h + o.h) * 0.5) continue;
        var lado:Float = dx < 0 ? -1 : 1;
        var empuje:Float = choque * dt * 30;
        a.vx -= lado * empuje;
        o.vx += lado * empuje;
    }
    // va al final del frame: pisa lo que hayan movido los scripts (volar, tweens...)
    for (b in cuerpos) {
        if (b == null) continue;
        b.c.cameras = [camPjs];
        b.c.scrollFactor.set(1, 1);
        b.c.setPosition(b.x - b.rx, b.y - b.ry);
    }
}

function cubrir(o:Dynamic):Void {
    if (o == null || !o.exists || !o.visible || o.alpha <= 0) return;
    try {
        if (o.scrollFactor.x != 0 || o.scrollFactor.y != 0) return;
        var w:Float = o.frameWidth * Math.abs(o.scale.x);
        var h:Float = o.frameHeight * Math.abs(o.scale.y);
        if (w < anchoMini * 0.85 || h < altoMini * 0.85) return;
        var cam:FlxCamera = o.camera == camFlechas ? camFlechas : camMundo;
        var zoom:Float = Math.max(0.1, cam.zoom);
        var k:Float = Math.max((anchoMini / zoom + 4) / w, (altoMini / zoom + 4) / h);
        if (k <= 1) return;
        o.scale.set(o.scale.x * k, o.scale.y * k);
        o.x = anchoMini / 2 + o.offset.x - o.origin.x;
        o.y = altoMini / 2 + o.offset.y - o.origin.y;
    } catch(e:Dynamic) {}   // grupos y otros objetos sin imagen
}

function ponerProgreso(t:Float):Void {
    if (juegoFalso == null || FlxG.sound.music.length <= 0) return;
    var p:Float = FlxMath.bound(t / FlxG.sound.music.length, 0, 1);
    juegoFalso.songPercent = p;
    if (scriptStage != null) scriptStage.set("songPercent", p);
    for (sc in scriptsEv) sc.set("songPercent", p);
}

function cerrarMini():Void {
    if (!mini) return;
    mini = false;
    miniLista = false;
    FlxG.camera.angle = 0;
    FlxG.camera.flashSprite.scaleX = 1;
    FlxG.camera.flashSprite.scaleY = 1;
    terminarCalentar();
    quitarSoloPjs();
    cerrarScriptStage();
    cerrarVentana();
    if (fondoNegro != null) { remove(fondoNegro, true); fondoNegro.destroy(); fondoNegro = null; }
    evVaciarCache();
    tiposScript = new StringMap();
    for (g in [stageMini, capaSus, capaStrums, capaNotas, evOscuro, evBarraArriba, evBarraAbajo, txtLetra,
            hudBarra, hudTiempo, hudIcono1, hudIcono2, hudScore, hudReloj, hudRating].concat(hudNums)) {
        if (g == null) continue;
        remove(g, true);
        g.destroy();
    }
    stageMini = null; capaSus = null; capaStrums = null; capaNotas = null;
    bfMini = null; dadMini = null; gfMini = null; momMini = null;
    extrasPjs = [];
    camposMini = null;
    evOscuro = null; evBarraArriba = null; evBarraAbajo = null;
    txtLetra = null;
    hudBarra = null; hudTiempo = null; hudIcono1 = null; hudIcono2 = null;
    hudScore = null; hudReloj = null; hudRating = null; hudNums = [];
    evLista = []; evTween = null; evFijo = null;
    vivas = []; colaMini = []; strumsMini = [[], []];
    if (camMundo != null) FlxG.cameras.remove(camMundo, true);
    if (camFlechas != null) FlxG.cameras.remove(camFlechas, true);
    camMundo = null; camFlechas = null;
    NoteUtil.noteskins.resize(0);
}

function actualizarMini(elapsed:Float):Void {
    if (calentarFrames > 0) { calentarFrames--; if (calentarFrames == 0) terminarCalentar(); }
    for (c in [camMarco, camMundo, camFlechas]) c.visible = !soloPjs;
    var quietoSong:Bool = pausado && !girando;
    stageMini.active = !quietoSong;
    capaStrums.active = !quietoSong;
    var t:Float = girando ? giroMeta : FlxG.sound.music.time;
    if (t < tiempoPrevio - 100 || t > tiempoPrevio + 2000) limpiarNotas();
    tiempoPrevio = t;
    Conductor.songPosition = t;
    var i:Int = mapaBpm.length - 1;
    while (i > 0 && mapaBpm[i].t > t) i--;
    if (i >= 0) Conductor.bpm = mapaBpm[i].bpm;

    ponerProgreso(t);
    actualizarStage(t, elapsed);
    actualizarEventos(t, elapsed);
    var vel:Float = (chartActual.speed != null ? chartActual.speed : 1) * evScroll;
    while (sigNota < colaMini.length && colaMini[sigNota].t - t < 1800 / vel) {
        var n:Dynamic = colaMini[sigNota];
        sigNota++;
        if (n.t + n.l >= t) crearNota(n);
    }
    var k:Int = vivas.length - 1;
    while (k >= 0) {
        var o:Dynamic = vivas[k];
        if (!moverNota(o, t, vel)) {
            quitar(capaNotas, o.cabeza);
            quitar(capaSus, o.cuerpo);
            quitar(capaSus, o.punta);
            vivas.splice(k, 1);
        }
        k--;
    }

    var b:Int = Std.int(beatEn(t));
    if (!quietoSong && b != beatMini) {
        beatMini = b;
        if (!ligero && ClientPrefs.camZooms && evBeats > 0 && b % evBeats == 0) {
            evGolpeZoom = Math.min(0.2, evGolpeZoom + 0.015 * evFuerza);
            evGolpeHud += 0.03 * evFuerza;
        }
        if (!ligero && evTwist2 != 0 && ClientPrefs.camZooms) {
            evTwistSigno = b % 2 == 0 ? 1 : -1;
            camMundo.angle = evTwistSigno * evTwist2;
            camFlechas.angle = camMundo.angle;
        }
        hudBeat();
        cadenas(b);
        for (p in [dadMini, bfMini, gfMini, momMini])
            if (p != null && !StringTools.startsWith(p.getAnimName(), "sing") && (p != gfMini || b % gfCada == 0)) p.dance();
    }
    enfocar(Math.min(1, elapsed * 3 * evVelCam));
    hudActualizar(t, elapsed);
    var piezas:Array<Dynamic> = stageMini.members;
    for (o in piezas) cubrir(o);
    cubrir(evOscuro);
    pintarSoloPjs(elapsed);
}

// ---- HUD del PlayState ----
function meterHud(o:Dynamic):Dynamic {
    o.cameras = [camFlechas];
    o.scrollFactor.set();
    add(o);
    return o;
}

function crearHud():Void {
    var y:Float = altoMini * (ClientPrefs.downScroll ? 0.11 : 0.89);
    hudBarra = new Bar(0, y, "healthBar", function() return saludSuave, 0, 2);
    hudBarra.x = (anchoMini - hudBarra.width) / 2;
    hudBarra.leftToRight = false;
    meterHud(hudBarra);
    hudIcono1 = meterHud(new HealthIcon(bfMini.healthIcon, true));
    hudIcono2 = meterHud(new HealthIcon(dadMini.healthIcon, false));
    hudIcono1.y = y - 75;
    hudIcono2.y = y - 75;
    hudScore = new FlxText(0, y + 40, anchoMini, "", 20);
    hudScore.setFormat(Paths.font("vcr.ttf"), 20, 0xFFFFFFFF, "center");
    hudScore.setBorderStyle(FlxTextBorderStyle.OUTLINE, 0xFF000000, 1.25);
    meterHud(hudScore);
    var arriba:Float = ClientPrefs.downScroll ? altoMini - 44 : 19;
    hudReloj = new FlxText(0, arriba, anchoMini, "", 32);
    hudReloj.setFormat(Paths.DEFAULT_FONT, 32, 0xFFFFFFFF, "center");
    hudTiempo = new Bar(0, arriba + 10, "timeBar", function() return progreso, 0, 1);
    hudTiempo.x = (anchoMini - hudTiempo.width) / 2;
    meterHud(hudTiempo);
    meterHud(hudReloj);
    hudRating = new FlxSprite();
    meterHud(hudRating);
    hudRating.alpha = 0;
    var ver:Bool = !ClientPrefs.hideHud;
    for (o in [hudBarra, hudIcono1, hudIcono2, hudScore]) o.visible = ver;
    var reloj:Bool = ClientPrefs.timeBarType != "Disabled";
    hudTiempo.visible = reloj;
    hudReloj.visible = reloj;
    hudPersonajes();
    hudPuntos();
}

function hudPersonajes():Void {
    if (hudBarra == null) return;
    hudBarra.setColors(dadMini.healthColour, bfMini.healthColour);
    hudIcono1.changeIcon(bfMini.healthIcon);
    hudIcono2.changeIcon(dadMini.healthIcon);
}

function hudPuntos():Void {
    if (hudScore == null) return;
    var nota:String = puntos > 0 ? "100%" : "N/A";
    hudScore.text = "Score: " + puntos + " | Misses: 0 | Accuracy: " + nota;
}

// nota del jugador acertada (la vista previa juega sola, siempre "sick")
function hudGolpe():Void {
    combo++;
    puntos += 350;
    salud = Math.min(2, salud + 0.023);
    hudPuntos();
    if (hudRating == null || ligero || ClientPrefs.hideHud) return;
    popT = 0;
    hudRating.loadGraphic(Paths.image("sick"));
    hudRating.scale.set(0.7, 0.7);
    hudRating.updateHitbox();
    hudRating.setPosition(anchoMini * 0.35 - 40, altoMini / 2 - hudRating.height / 2 - 60);
    var texto:String = Std.string(combo);
    while (texto.length < 3) texto = "0" + texto;
    while (hudNums.length < texto.length) {
        var nuevo:FlxSprite = new FlxSprite();
        meterHud(nuevo);
        hudNums.push(nuevo);
    }
    for (i in 0...texto.length) {
        var n:FlxSprite = hudNums[i];
        n.loadGraphic(Paths.image("num" + texto.charAt(i)));
        n.scale.set(0.5, 0.5);
        n.updateHitbox();
        n.setPosition(anchoMini * 0.35 + 43 * i - 90, altoMini / 2 + 40);
    }
}

function hudBeat():Void {
    if (hudIcono1 == null) return;
    for (i in [hudIcono1, hudIcono2]) {
        i.scale.set(1.2, 1.2);
        i.updateHitbox();
    }
}

function hudActualizar(t:Float, elapsed:Float):Void {
    if (hudBarra == null) return;
    saludSuave += (salud - saludSuave) * 0.15;
    var largo:Float = FlxG.sound.music.length;
    var ahora:Float = FlxMath.bound(t, 0, largo);
    progreso = largo > 0 ? ahora / largo : 0;
    var seg:Int = Std.int((ClientPrefs.timeBarType == "Time Left" ? largo - ahora : ahora) / 1000);
    hudReloj.text = ClientPrefs.timeBarType == "Song Name" ? actual.id.toUpperCase()
        : Std.int(seg / 60) + ":" + (seg % 60 < 10 ? "0" : "") + (seg % 60);
    var centro:Float = hudBarra.barCenter;
    for (i in [hudIcono1, hudIcono2]) {
        var k:Float = 1 + (i.scale.x - 1) * Math.exp(-9 * elapsed);
        i.scale.set(k, k);
        i.updateHitbox();
    }
    hudIcono1.x = centro + (150 * hudIcono1.scale.x - 150) / 2 - 26;
    hudIcono2.x = centro - (150 * hudIcono2.scale.x) / 2 - 52;
    hudIcono1.updateIconAnim(salud / 2);
    hudIcono2.updateIconAnim(1 - salud / 2);
    popT += elapsed;
    var alfa:Float = FlxMath.bound(1 - (popT - 0.2) * 3, 0, 1);
    if (popT > 1) alfa = 0;
    hudRating.alpha = alfa;
    for (n in hudNums) n.alpha = alfa;
}

// eventos en cadena: actuan en cada beat
function cadenas(b:Int):Void {
    var dur:Float = 30 / Conductor.bpm * cadenaCada;
    if (cadenaZoom > 0 && b % Std.int(Math.max(1, cadenaCada)) == 0) {
        cadenaZoom--;
        if (ClientPrefs.camZooms) { evGolpeZoom += cadenaJuego; evGolpeHud += cadenaHud; }
        if (cadenaTiembla) { camMundo.shake(shakeJuego, dur); camFlechas.shake(shakeHud, dur); }
    }
    if (cadenaShake > 0) {
        cadenaShake--;
        camMundo.shake(shakeJuego, dur);
        camFlechas.shake(shakeHud, dur);
    }
}

// ---- Botones ----
function cajaUI(x:Float, str:String, col:Int):Dynamic {
    var c:FlxSprite = new FlxSprite(x, 8).makeGraphic(56, 40, col);
    var t:FlxText = new FlxText(x, 16, 56, str, 20);
    t.alignment = "center";
    for (o in [c, t]) {
        o.scrollFactor.set();
        o.cameras = [camUI];
        add(o);
    }
    return {spr: c, txt: t};
}

function crearUI():Void {
    camUI = new FlxCamera();
    camUI.bgColor = 0x00000000;
    FlxG.cameras.add(camUI, false);
    var w:Float = FlxG.width;
    botonesVentana = [
        {id: "salir", b: cajaUI(w - 64, "X", 0xFFC0392B)},
        {id: "pausa", b: cajaUI(w - 126, "> ||", 0xFF6A6A88)},
        {id: "pjs", b: cajaUI(w - 188, "PJ", 0xFF27AE60)}
    ];
    if (Sys.systemName() == "Windows") botonesVentana.push({id: "pip", b: cajaUI(w - 250, "PIP", 0xFF2E86C1)});
}

// en el celular o con el mouse; "PJ": arrastrar personajes
function tocarUI():Void {
    var x:Float = FlxG.mouse.x;
    var y:Float = FlxG.mouse.y;
    var apretado:Bool = FlxG.mouse.pressed;
    for (d in FlxG.touches.list) if (d != null && d.pressed) { x = d.x; y = d.y; apretado = true; }
    var nuevo:Bool = apretado && !antesApretado;
    antesApretado = apretado;
    if (!nuevo) return;
    for (e in botonesVentana) {
        var s:Dynamic = e.b.spr;
        if (x < s.x || x > s.x + s.width || y < s.y || y > s.y + s.height) continue;
        if (e.id == "salir") salir();
        else if (e.id == "pausa") info.alternar();
        else if (e.id == "pjs") soloPjs = !soloPjs;
        else if (flotante == null) ponerFlotante();
        else quitarFlotante();
        return;
    }
    if (soloPjs) agarrar(x, y);
}

// SOLO WINDOWS: la ventana del juego se encoge
function ponerFlotante():Void {
    if (flotante != null || Sys.systemName() != "Windows") return;
    var v:Dynamic = FlxG.stage.window;
    flotante = {w: v.width, h: v.height, x: v.x, y: v.y, full: v.fullscreen, max: v.maximized};
    v.fullscreen = false;
    v.maximized = false;
    v.resize(640, 360);
}

function quitarFlotante():Void {
    if (flotante == null) return;
    var f:Dynamic = flotante;
    flotante = null;
    var v:Dynamic = FlxG.stage.window;
    v.resize(f.w, f.h);
    v.move(f.x, f.y);
    v.maximized = f.max;
    v.fullscreen = f.full;
}

function cerrarVentana():Void {
    quitarFlotante();
    for (e in botonesVentana) for (o in [e.b.spr, e.b.txt]) { remove(o, true); o.destroy(); }
    botonesVentana = [];
    if (camUI != null) FlxG.cameras.remove(camUI, true);
    camUI = null;
    if (camMarco != null) FlxG.cameras.remove(camMarco, true);
    camMarco = null;
}

function salir():Void {
    if (cerrado) return;
    cerrado = true;
    cerrarMini();
    close();
}

// ---- Vida del substate ----
// OstState la llama antes de abrir el substate
function recibir(d:Dynamic):Void {
    info = d;
}

function onCreate():Void {
    if (info == null) return;
    actual = info.cancion;
    chartActual = info.chart;
    mapaBpm = info.mapaBpm;
    fondoEv = info.eventos;
    ligero = info.ligero;
    modOriginal = info.modOriginal;
    pausado = info.pausado();
    velocidad = info.velocidad();
    mini = true;
    antesApretado = true;
    var cargaTxt:FlxText = new FlxText(0, FlxG.height - 50, FlxG.width, tr("ost.loading", "Loading") + "...", 24);
    cargaTxt.alignment = "center";
    avisoTxt = cargaTxt;
    add(cargaTxt);
    pasoMini("Stage", armarStage);
    pasoMini("GF", function() { armarPersonaje("gf"); });
    pasoMini("Dad", function() { armarPersonaje("dad"); });
    pasoMini("BF", function() { armarPersonaje("bf"); prepararEventos(chartActual); crearHud(); });
    pasoMini("Scripts: stage", function() { cargarScriptStage(chartActual); });
    pasoMini("Scripts: events + song", function() { if (!ligero) { cargarScriptsEventos(); cargarScriptsCancion(); } });
    pasoMini("Notes", armarFlechas);
    // como en el PlayState: el onCreatePost del stage va DESPUES de scripts/,
    // que es donde se crean cosas que el stage usa
    pasoMini("Stage: post", function() {
        llamarStage("onCreatePost", []);
        llamarStage("onSongStart", []);
        ordenarStage();
    });
    creado = true;
}

function onUpdate(elapsed:Float):Void {
    if (cerrado) return;
    // si no se pudo crear, se cierra en vez de repetir el error cada frame
    if (!creado) { salir(); return; }
    // al terminar la cancion se vuelve al tocadisco (repetir / auto siguen ahi)
    if (FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.X || info.terminada()) { salir(); return; }
    if (tareas.length > 0) {
        var paso:Dynamic = tareas.shift();
        usarMod(actual.mod);
        try { paso.fn(); }
        catch(e:Dynamic) {
            registrar("[OST] mini " + paso.nombre + ": " + Std.string(e));
            soltarMod(modOriginal);
            salir();
            return;
        }
        soltarMod(modOriginal);
        return;
    }
    if (!miniLista) return;
    if (avisoTxt != null) { remove(avisoTxt, true); avisoTxt.destroy(); avisoTxt = null; }
    if (FlxG.keys.justPressed.SPACE) info.alternar();
    if (FlxG.keys.justPressed.C) soloPjs = !soloPjs;
    var k:Dynamic = FlxG.keys.justPressed;
    if (k.A || k.LEFT) info.tecla("slow");
    if (k.D || k.RIGHT) info.tecla("speed");
    if (k.V) info.tecla("vocals");
    if (k.I) info.tecla("inst");
    if (k.R) info.tecla("remix");
    pausado = info.pausado();
    velocidad = info.velocidad();
    tocarUI();
    if (cerrado) return;
    actualizarMini(elapsed);
}

function onDestroy():Void {
    cerrarMini();
    devolverGlobales();
}
