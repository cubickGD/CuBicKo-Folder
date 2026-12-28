// OstState.hx v6.21 — reproductor de OST (1280x720). Va en scripts/states/
// Textos en lang/cbk_en|es|pt.lang (idioma del CBK HUD Editor, ingles por defecto)
// Imagenes en images/ost/. Secciones: data/weeks/freeplay/  Canciones: data/weeks/
import funkin.FunkinAssets;
import funkin.Mods;
import haxe.Json;
import sys.io.File;
import openfl.media.Sound;
import StringTools;
import Reflect;
import sys.FileSystem;
import Sys;
import haxe.Log;
import lime.media.AudioBuffer;
import flixel.FlxCamera;
import funkin.data.ClientPrefs;

var VOLVER:String = "CBKModMenu";   // state al que regresa
var ALTO:Int = 80;      // alto de cada cancion
var ARRIBA:Int = 170;   // donde empieza la lista

var listas:Array<Dynamic> = [];   // {titulo, canciones}
var todas:Array<Dynamic> = [];    // sin filtrar
var filtro:String = "*";          // "*" todo, "" juego base, o carpeta del mod
var listaIdx:Int = 0;
var canciones:Array<Dynamic> = [];  // la lista que se ve
var cola:Array<Dynamic> = [];       // la lista de la que sale la cancion que suena
var actual:Dynamic = null;
var desliz:Float = 0.0;
var tocando:Bool = false;
var arrastro:Bool = false;
var inicioX:Float = 0.0;
var inicioY:Float = 0.0;
var inicioDesliz:Float = 0.0;
var tituloTxt:FlxText;
var nombres:Array<FlxText> = [];
var carpetas:Dynamic = new StringMap();    // nombre simplificado -> carpeta en songs/
var colores:Dynamic = new StringMap();     // color de cada icono
var fondo:FlxSprite;
var modOriginal:String = "";
var pausaAuto:Bool = true;    // como estaba antes de entrar
var imagenSec:FlxSprite;
var iconos:Array<Dynamic> = [];
var botones:Array<Dynamic> = [];
var stereo:FlxSprite = null;   // fondo del A-Bot
var vis:Dynamic = null;        // ABotVis (igual que en CBKModMenu)
var visFallo:Bool = false;
var visReal:Bool = false;      // true = las barras siguen el audio
var barrasVis:Array<Dynamic> = [];   // barras que si se ven, pegadas al monitor
var sel:Int = 0;
var sonando:Int = -1;    // posicion dentro de cola
var pausado:Bool = false;
var auto:Bool = false;
var voces:Array<Dynamic> = [];
var aviso:String = "";
var errJson:String = "";   // por que fallo el ultimo json
var iFila:Int = 0;         // siguiente cancion de la lista por mostrar
var relojFila:Float = 0.0;
var conVoces:Bool = true;
var conInst:Bool = true;
var velocidad:Float = 1.0;
var modo:String = "SPEED";      // hongo: SPEED (velocidad) o SEEK (saltar 10 s)
var terminada:Bool = false;  // la cancion llego al final
var capa:Array<Dynamic> = [];   // dibujo del menu / manual abierto
var zonas:Array<Dynamic> = [];  // lo que se puede tocar en esa capa
var vista:String = "";          // "" cerrado, "mas", "manual", "tema"
var temaIdx:Int = 0;
var tareas:Array<Dynamic> = [];       // pasos para cargar la cancion (uno por frame)
var totalTareas:Int = 1;
var cargandoC:Dynamic = null;         // cancion que se esta cargando
var sonarAlCargar:Bool = false;
var empezada:Bool = false;            // la cancion ya comenzo a sonar
var opaco:Float = 1.0;                // opacidad del tocadisco
var quieto:Float = 0.0;               // segundos sin usarlo
var pagSec:Int = 0;          // pagina del acceso rapido a secciones
var masTxt:FlxText;
var tiempoAnim:Float = 0.0;
var mesa:Array<Dynamic> = [];  // todo lo del tocadisco, con su x original
var armando:Bool = false;      // true mientras se crea el tocadisco
var panel:FlxSprite;
var oculta:Bool = false;       // lista escondida
var avance:Float = 0.0;        // 0 = lista a la vista, 1 = escondida
var corrido:Float = 0.0;       // cuanto esta movido el tocadisco
var derecha:Float = 0.0;       // corrimiento cuando esta a la derecha
var momentoToque:Float = 0.0;

// ---- Beats de pantalla ----
var beats:Bool = true;       // zoom de camara al ritmo (se guarda en saves/ost.sol)
var golpe:Float = 0.0;
var ultimoBeat:Int = -1;

// ---- Fondo: flashes, beats del HUD y cambio de color ----
var fondoFlash:FlxSprite = null;
var flashDur:Float = 0.5;
var flashAlfa:Float = 0.0;
var fondoEv:Array<Dynamic> = [];
var fondoSig:Int = 0;
var fondoUltimo:Float = -1.0;
var fondoBeats:Int = 4;
var fondoFuerza:Float = 1.0;
var fondoMeta:Int = 0xFF123D1C;
var fondoR:Float = 18.0;
var fondoG:Float = 61.0;
var fondoB:Float = 28.0;
var dirCambio:Int = 1;         // hacia donde se cambio de seccion

// ---- Girar el disco con el dedo ----
var MS_GRADO:Float = 11.111; // 1 vuelta = 4 segundos de cancion
var girando:Bool = false;
var giroAng:Float = 0.0;
var giroMeta:Float = 0.0;    // tiempo (ms) al que apunta el disco
var giroInicio:Float = 0.0;
var giroPrevio:Float = 0.0;  // meta del ultimo grano de sonido
var giroReloj:Float = 0.0;
var giroTxt:FlxText;

// ---- Chart ----
var mapaBpm:Array<Dynamic> = []; // {t, bpm, beat}
var mesaImg:FlxSprite = null;
var ligero:Bool = false;              // menos fps y efectos, sin A-Bot ni beats, audio por partes
var fpsAntes:Int = 60;
var repetir:Bool = false;
var sonidosPropios:Array<Dynamic> = [];

var cacheRaices:Array<Dynamic> = null;
var camCarga:FlxCamera = null;      // pantalla de carga
var cosasCarga:Array<FlxSprite> = [];
var barraCarga:FlxSprite = null;
var pasoTxtCarga:FlxText = null;
var etiquetas:Array<String> = [];   // que hace cada paso de "tareas"
// (en los scripts, una var debe ir antes de las funciones que la usan)
// ---- AJUSTES DE LAS FISICAS ----
var cacheCarpeta:Dynamic = new StringMap();
var cacheTemas:Array<Dynamic> = null;
var ultimaResta:Int = -1;
var chartActual:Dynamic = null;   // chart de la cancion cargada

var vinilo:FlxSprite; var cara:Dynamic = null; var robotChico:FlxSprite;
var flechaIzq:FlxSprite; var flechaDer:FlxSprite; var volverTxt:FlxText;
var velTxt:FlxText; var tiempoTxt:FlxText; var modoTxt:FlxText;
var nomTxt:FlxText; var autorTxt:FlxText; var bpmTxt:FlxText;

// variables declaradas antes de las funciones que las usan
var textos:Dynamic = null;
var modCarga:String = "";          // mod de lo que se esta cargando
var entradas:Array<Dynamic> = [];  // animaciones de entrada
var vistaAnim:String = "";
var salientes:Array<Dynamic> = [];  // menu que se esta cerrando
var salienteT:Float = 0.0;
var saliendo:Bool = false;          // saliendo de la pantalla
var salidaT:Float = 0.0;

var evLista:Array<Dynamic> = [];   // {t, n, a, b}

// ---- Logs de errores: logs/<cancion>Log.txt ----
var logVistos:Dynamic = new StringMap();   // para no repetir el mismo error cada frame
var logAbiertos:Dynamic = new StringMap(); // archivos con fecha ya escrita en esta sesion
var traceViejo:Dynamic = null;
var registrando:Bool = false;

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

// tambien guarda los errores que otros scripts mandan con trace
function escucharErrores():Void {
    try {
        traceViejo = Log.trace;
        Log.trace = function(v:Dynamic, ?info:Dynamic) {
            var bajo:String = Std.string(v).toLowerCase();
            var esError:Bool = bajo.indexOf("error") >= 0 || bajo.indexOf("exception") >= 0
                || bajo.indexOf("unknown variable") >= 0 || bajo.indexOf("null object") >= 0;
            if (!registrando && esError) registrar(v);
            else traceViejo(v, info);
        };
    } catch(e:Dynamic) { traceViejo = null; }
}

function dejarDeEscuchar():Void {
    if (traceViejo != null) Log.trace = traceViejo;
    traceViejo = null;
}

function poner(s:Dynamic):Void {
    add(s);
    if (armando) mesa.push({o: s, x: s.x, y: s.y, sx: s.scale.x, sy: s.scale.y});
}

// mueve la lista y el tocadisco segun "avance"
function acomodar():Void {
    var centro:Float = FlxG.width / 2 - 789;   // 789 = centro del vinilo
    corrido = derecha + (centro - derecha) * avance;
    acomodarMesa();
    var p:Float = -325 * avance;
    panel.x = p;
    tituloTxt.x = p;
    flechaIzq.x = 30 + p;
    flechaDer.x = 262 + p;
    colocar();
}

function texto(x:Float, y:Float, w:Float, size:Int, centrado:Bool):FlxText {
    var t:FlxText = new FlxText(x, y, w, "", size);
    if (centrado) t.alignment = "center";
    poner(t);
    return t;
}

function caja(x:Float, y:Float, w:Int, h:Int, col:Int):FlxSprite {
    var s:FlxSprite = new FlxSprite(x, y).makeGraphic(w, h, col);
    poner(s);
    return s;
}

function img(nombre:String, x:Float, y:Float):FlxSprite {
    var s:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image("ost/" + nombre));
    poner(s);
    return s;
}

function animado(ruta:String, x:Float, y:Float, escala:Float, anims:Array<Dynamic>):FlxSprite {
    var s:FlxSprite = new FlxSprite(x, y);
    s.frames = Paths.getSparrowAtlas("ost/" + ruta);
    for (a in anims) s.animation.addByPrefix(a[0], a[1], 24, a[0] == "on" || a[0] == "off");
    s.animation.play(anims[0][0]);
    s.scale.set(escala, escala);
    s.updateHitbox();
    poner(s);
    return s;
}

function boton(id:String, archivo:String, pre:String, x:Float, y:Float):Void {
    var anims:Array<Dynamic> = [["norm", pre + "_norm"], ["click", pre + "_click"]];
    if (id == "vocals" || id == "inst") {
        anims.push(["normNo", pre + "no_norm"]);
        anims.push(["clickNo", pre + "no_click"]);
    }
    botones.push({id: id, spr: animado("buttons/" + archivo, x, y, 1, anims), t: 0.0, x: x, y: y});
}

// quita las comas antes de ] o } (fuera de los textos), que Json.parse no acepta
function sinComasSobrantes(t:String):String {
    var out:StringBuf = new StringBuf();
    var enTexto:Bool = false;
    var i:Int = 0;
    while (i < t.length) {
        var c:String = t.charAt(i);
        if (enTexto) {
            if (c == "\\") { out.add(c + t.charAt(i + 1)); i += 2; continue; }
            if (c == "\"") enTexto = false;
        } else if (c == "\"") enTexto = true;
        else if (c == ",") {
            var j:Int = i + 1;
            while (j < t.length && " \t\r\n".indexOf(t.charAt(j)) >= 0) j++;
            if (t.charAt(j) == "]" || t.charAt(j) == "}") { i++; continue; }
        }
        out.add(c);
        i++;
    }
    return out.toString();
}

// quita comentarios // y /* */ (fuera de los textos)
function sinComentarios(t:String):String {
    var out:StringBuf = new StringBuf();
    var enTexto:Bool = false;
    var i:Int = 0;
    while (i < t.length) {
        var c:String = t.charAt(i);
        if (enTexto) {
            if (c == "\\") { out.add(c + t.charAt(i + 1)); i += 2; continue; }
            if (c == "\"") enTexto = false;
        } else if (c == "\"") enTexto = true;
        else if (c == "/" && t.charAt(i + 1) == "/") {
            while (i < t.length && t.charAt(i) != "\n") i++;
            continue;
        } else if (c == "/" && t.charAt(i + 1) == "*") {
            var fin:Int = t.indexOf("*/", i + 2);
            i = fin < 0 ? t.length : fin + 2;
            continue;
        }
        out.add(c);
        i++;
    }
    return out.toString();
}

function leerJson(ruta:String):Dynamic {
    errJson = "";
    // igual que el motor: JSON5 (claves sin comillas, comillas simples, comentarios...)
    try {
        if (FunkinAssets.exists(ruta)) {
            var j5:Dynamic = FunkinAssets.parseJson5(FunkinAssets.getContent(ruta));
            if (j5 != null) return j5;
        }
    } catch(e5:Dynamic) {}
    try {
        if (FunkinAssets.exists(ruta)) {
            var texto:String = sinComentarios(FunkinAssets.getContent(ruta));
            texto = texto.substring(texto.indexOf("{"), texto.lastIndexOf("}") + 1);
            try { return Json.parse(texto); } catch(e1:Dynamic) {}
            return Json.parse(sinComasSobrantes(texto));
        }
    } catch(e:Dynamic) { errJson = Std.string(e); }
    return null;
}

// nombre simplificado: sin mayusculas, espacios ni signos
function clave(n:String):String {
    var k:String = n.toLowerCase();
    for (x in [" ", "_", "-", "(", ")", "[", "]", "'", ".", ",", "!", "?", ":"]) k = StringTools.replace(k, x, "");
    return k;
}

function esCarpeta(ruta:String):Bool {
    try {
        var r:String = Sys.getCwd() + ruta;
        return FileSystem.exists(r) && FileSystem.isDirectory(r);
    } catch(e:Dynamic) {}
    return false;
}

// rutas donde buscar: el mod actual, los demas de content/ y assets
function raices():Array<Dynamic> {
    if (cacheRaices != null) return cacheRaices;
    var out:Array<Dynamic> = [];
    var mods:Array<String> = [];
    if (modOriginal != "") mods.push(modOriginal);
    for (m in FunkinAssets.readDirectory("content")) {
        if ((m.indexOf(".") == -1 || esCarpeta("content/" + m)) && mods.indexOf(m) == -1 && Mods.disabled.indexOf(m) == -1) mods.push(m);
    }
    for (m in mods) out.push({mod: m, ruta: "content/" + m});
    out.push({mod: "", ruta: "content"});
    out.push({mod: "", ruta: Paths.getPath("songs").split("/songs")[0]});
    cacheRaices = out;
    return out;
}

// busca las carpetas que hay en songs/ de cada mod
function buscarCarpetas():Void {
    for (r in raices()) {
        for (n in FunkinAssets.readDirectory(r.ruta + "/songs")) {
            if (n.indexOf(".") != -1) continue;
            var k:String = clave(n);
            if (!carpetas.exists(k)) carpetas.set(k, []);
            carpetas.get(k).push(r.ruta + "/songs/" + n);
        }
    }
}

// carpetas con ese nombre: primero las del mismo mod, luego las de cualquiera
function carpetasDe(c:Dynamic):Array<String> {
    var propias:Array<String> = [];
    var otras:Array<String> = [];
    var todas:Dynamic = carpetas.get(clave(c.id));
    if (todas != null) {
        for (d in todas) {
            if (c.mod != "" && StringTools.startsWith(d, "content/" + c.mod + "/")) propias.push(d);
            else if (c.mod == "") otras.push(d);
        }
    }
    return propias.concat(otras);
}

// archivos de audio de una carpeta (y su subcarpeta audio/) que empiezan por "inst" o "voices"
function pistas(dir:String, tipo:String):Array<String> {
    var out:Array<String> = [];
    for (sub in [dir + "/audio", dir]) {
        for (f in FunkinAssets.readDirectory(sub)) {
            var m:String = f.toLowerCase();
            if (!StringTools.startsWith(m, tipo)) continue;
            if (!StringTools.endsWith(m, ".ogg") && !StringTools.endsWith(m, ".wav")) continue;
            if (m == tipo + ".ogg") out.insert(0, sub + "/" + f);
            else out.push(sub + "/" + f);
        }
        if (out.length > 0) break;
    }
    return out;
}

// primera carpeta que de verdad tenga instrumental
function carpetaDe(c:Dynamic):String {
    if (c.dir != null) return c.dir;    // canciones del motor: carpeta fija
    var k:String = c.mod + "/" + c.id;
    var hallada:Dynamic = cacheCarpeta.get(k);
    if (hallada != null) return hallada;
    for (d in carpetasDe(c)) if (pistas(d, "inst").length > 0) { cacheCarpeta.set(k, d); return d; }
    return null;
}

// lee el chart (data/normal.json, hard.json o <cancion>.json): solo BPM y sus cambios
function datos(c:Dynamic):Void {
    mapaBpm = []; ultimoBeat = -1; chartActual = null;
    var carpeta:String = carpetaDe(c);
    if (carpeta == null) return;
    var chart:Dynamic = null;
    var id:String = c.id.toLowerCase();
    for (dir in [carpeta + "/data", carpeta + "/charts", carpeta]) {
        var nombres:Array<String> = ["normal.json", "hard.json", id + ".json", id + "-hard.json"];
        for (a in archivosJson(dir)) {
            var m:String = a.toLowerCase();
            if (m != "events.json" && nombres.indexOf(a) == -1) nombres.push(a);
        }
        for (n in nombres) {
            var j:Dynamic = leerJson(dir + "/" + n);
            if (j == null) continue;
            var d:Dynamic = (j.song != null && j.song.notes != null) ? j.song : j;
            if (d.notes == null) continue;
            chart = d;
            break;
        }
        if (chart != null) break;
    }
    if (chart == null) return;
    chartActual = chart;
    var bpm:Float = chart.bpm != null ? chart.bpm : 100;
    c.bpm = bpm;
    var t:Float = 0.0;
    var beat:Float = 0.0;
    mapaBpm.push({t: 0.0, bpm: bpm, beat: 0.0});
    var secciones:Array<Dynamic> = chart.notes;
    for (sec in secciones) {
        if (sec == null) continue;
        if (sec.changeBPM == true && sec.bpm != null && sec.bpm > 0 && sec.bpm != bpm) {
            bpm = sec.bpm;
            mapaBpm.push({t: t, bpm: bpm, beat: beat});
        }
        var largo:Float = sec.sectionBeats != null ? sec.sectionBeats : 4;
        beat += largo;
        t += largo * 60000 / bpm;
    }
}

// beat (con decimales) en el milisegundo t, respetando cambios de BPM
function beatEn(t:Float):Float {
    var i:Int = mapaBpm.length - 1;
    while (i > 0 && mapaBpm[i].t > t) i--;
    if (i < 0) return t / 600;
    var m:Dynamic = mapaBpm[i];
    return m.beat + (t - m.t) * m.bpm / 60000;
}

// prueba varias formas de abrir un audio; null si ninguna funciona
function cargarSonido(ruta:String):Dynamic {
    var absoluta:String = Sys.getCwd() + ruta;
    var snd:Dynamic = null;
    // LITE: sin A-Bot no hace falta el audio decodificado en memoria, se lee por partes
    if (ligero) { try { snd = FunkinAssets.getVorbisSound(absoluta); } catch(e0:Dynamic) {} }
    if (snd != null) { sonidosPropios.push(snd); return snd; }
    // primero entero en memoria: el visualizador necesita los datos del audio
    try {
        var buffer:Dynamic = AudioBuffer.fromBytes(File.getBytes(ruta));
        if (buffer != null && buffer.data != null) {
            snd = Sound.fromAudioBuffer(buffer);
            if (snd != null) sonidosPropios.push(snd);
        }
    } catch(e:Dynamic) {}
    if (snd == null) { try { snd = FunkinAssets.getSoundUnsafe(ruta); } catch(e:Dynamic) {} }
    if (snd == null) { try { snd = FunkinAssets.getSoundUnsafe(absoluta); } catch(e:Dynamic) {} }
    if (snd == null) { try { snd = FunkinAssets.getVorbisSound(absoluta); } catch(e:Dynamic) {} }
    return snd;
}

// para saber por que no abre: tamano y formato del archivo
function revisar(ruta:String):String {
    try {
        var b:Dynamic = File.getBytes(ruta);
        var cab:String = b.length > 64 ? b.getString(0, 4) : "";
        var tipo:String = tr("ost.unknown", "unknown");
        if (cab == "OggS") {
            var codec:String = b.getString(28, 8);
            tipo = (codec == "OpusHead") ? tr("ost.opus", "Ogg Opus (convert it to Ogg Vorbis)") : "Ogg";
        }
        return tr("ost.cant_open", "Can't open ") + ruta + "\n" + b.length + tr("ost.format", " bytes, format: ") + tipo;
    } catch(e:Dynamic) {
        return tr("ost.cant_read", "Could not read ") + ruta;
    }
}

// color que mas se repite en el icono (sin contar bordes negros ni blancos)
function colorIcono(ic:Dynamic, nombre:String, reserva:Int):Int {
    var guardado:Dynamic = colores.get(nombre);
    if (guardado != null) return guardado;
    var cuenta:Dynamic = new StringMap();
    var mejor:Int = 0;
    var res:Int = reserva;
    try {
        var x:Int = 0;
        while (x < ic.frameWidth) {
            var y:Int = 0;
            while (y < ic.frameHeight) {
                var p:Int = ic.pixels.getPixel32(x, y);
                var r:Int = (p >> 16) & 255;
                var g:Int = (p >> 8) & 255;
                var b:Int = p & 255;
                var claro:Int = Std.int(Math.max(r, Math.max(g, b)));
                var oscuro:Int = Std.int(Math.min(r, Math.min(g, b)));
                if (((p >> 24) & 255) > 200 && claro > 60 && oscuro < 225) {
                    var k:String = (r >> 4) + "_" + (g >> 4) + "_" + (b >> 4);
                    var v:Dynamic = cuenta.get(k);
                    var total:Int = (v == null) ? 1 : v + 1;
                    cuenta.set(k, total);
                    if (total > mejor) { mejor = total; res = 0xFF000000 | (r << 16) | (g << 8) | b; }
                }
                y += 4;
            }
            x += 4;
        }
    } catch(e:Dynamic) {}
    colores.set(nombre, res);
    return res;
}

function archivosJson(ruta:String):Array<String> {
    var out:Array<String> = [];
    for (a in FunkinAssets.readDirectory(ruta)) if (StringTools.endsWith(a, ".json")) out.push(a);
    out.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
    return out;
}

function seccion(id:String):Dynamic {
    for (l in listas) if (l.id.toLowerCase() == id.toLowerCase()) return l;   // sin importar mayusculas
    return null;
}

function leerSemana(r:Dynamic, ruta:String, archivo:String):Void {
    var semana:Dynamic = leerJson(ruta + "/" + archivo);
    if (semana == null) { aviso = "Bad JSON: " + ruta + "/" + archivo + " (" + errJson + ")"; return; }
    if (semana.songs == null || semana.hideFreeplay == true) return;   // fuera solo las ocultas
    var nombre:String = (semana.weekName != null) ? Std.string(semana.weekName) : archivo;
    var id:String = (semana.section != null) ? Std.string(semana.section) : nombre;
    var lista:Dynamic = seccion(id);
    if (lista == null) {
        lista = {id: id, titulo: id, orden: 999999, canciones: []};
        listas.push(lista);
    }
    for (dato in semana.songs) {
        var col:Int = 0xFFFFFFFF;
        if (dato.length > 2 && dato[2] != null) col = 0xFF000000 | (dato[2][0] << 16) | (dato[2][1] << 8) | dato[2][2];
        var repetida:Bool = false;
        for (c in lista.canciones) if (c.id == Std.string(dato[0]) && c.mod == r.mod) repetida = true;
        if (!repetida) lista.canciones.push({id: Std.string(dato[0]), icono: Std.string(dato[1]), color: col, bpm: 0, mod: r.mod});
    }
}

// true si la seccion tiene canciones del juego base
function esDeBase(l:Dynamic):Bool {
    for (c in l.canciones) if (c.mod == "") return true;
    return false;
}

// 1) data/weeks/freeplay/: las secciones {title, index}
// 2) data/weeks/: las canciones de cada semana van a su "section"
function carpetaSemanas(base:String):String {
    var ruta:String = base + "/data/weeks";
    return FunkinAssets.exists(ruta) ? ruta : base + "/weeks";
}

// si hay weekList.txt, las semanas van en ese orden; las demas, al final
function ordenSemanas(ruta:String):Array<String> {
    var archivos:Array<String> = archivosJson(ruta);
    var txt:String = ruta + "/weekList.txt";
    if (!FunkinAssets.exists(txt)) return archivos;
    var out:Array<String> = [];
    for (linea in FunkinAssets.getContent(txt).split("\n")) {
        var f:String = StringTools.trim(linea) + ".json";
        if (archivos.indexOf(f) != -1 && out.indexOf(f) == -1) out.push(f);
    }
    for (f in archivos) if (out.indexOf(f) == -1) out.push(f);
    return out;
}

function cargarLista():Void {
    buscarCarpetas();
    for (r in raices()) {
        var ruta:String = carpetaSemanas(r.ruta) + "/freeplay";
        for (archivo in archivosJson(ruta)) {
            var id:String = archivo.substr(0, archivo.length - 5);
            var sec:Dynamic = leerJson(ruta + "/" + archivo);
            if (sec == null || seccion(id) != null) continue;
            listas.push({id: id, titulo: Std.string(sec.title), orden: (sec.index != null) ? sec.index : 999999, canciones: []});
        }
    }

    for (r in raices()) {
        var ruta:String = carpetaSemanas(r.ruta);
        for (archivo in ordenSemanas(ruta)) {
            try { leerSemana(r, ruta, archivo); }
            catch(e:Dynamic) {
                aviso = "Week " + archivo + ": " + Std.string(e);
                registrar("[OST] " + aviso);
            }
        }
    }

    // fuera las secciones vacias y en el orden de "index"
    listas = listas.filter(function(l) return l.canciones.length > 0);
    // primero las secciones del motor en su orden, luego el resto del juego base y los mods
    var motor:Array<Array<String>> = [
        ["story", "Story Mode"], ["tt", "Triple Trouble"], ["jams", "Jorsawsee's Jams"],
        ["tomo", "Rosy Rival"], ["jads", "LIME GREEN JADSPOSTOR"], ["henry", "Battling the Boyfriend"],
        ["bonus", "Bonus Songs"], ["cvp", "Cval vs. Pip"]
    ];
    for (l in listas) {
        var puesto:Int = -1;
        for (i in 0...motor.length) if (l.id.toLowerCase() == motor[i][0]) puesto = i;
        if (puesto != -1 && l.titulo == l.id) l.titulo = motor[puesto][1];
        l.rango = puesto != -1 ? puesto : (esDeBase(l) ? 100 : 200);
    }
    listas.sort(function(a, b) return a.rango != b.rango ? a.rango - b.rango : a.orden - b.orden);
    // canciones del motor que no salen en ninguna semana
    todas = listas;
    var usadas:Array<String> = [];
    for (l in listas) for (c in l.canciones) usadas.push(clave(c.id));
    var resto:Array<Dynamic> = cancionesMotor().filter(function(c) return usadas.indexOf(clave(c.id)) == -1);
    if (resto.length > 0) listas.push({id: "motor", titulo: tr("ost.other", "OTHER"), orden: 999999, canciones: resto});
    todas = listas;
    if (listas.length > 0) canciones = listas[0].canciones;
    else if (aviso == "") {
        var vistas:Array<String> = [];
        for (r in raices()) vistas.push(r.ruta + " (" + archivosJson(carpetaSemanas(r.ruta)).length + ")");
        aviso = "No weeks. Searched: " + vistas.join(", ");
    }
}

// filtros disponibles: todo, juego base y cada mod con canciones
function filtros():Array<String> {
    var out:Array<String> = ["*"];
    for (l in todas) for (c in l.canciones) if (out.indexOf(c.mod) == -1) out.push(c.mod);
    return out;
}

function nombreFiltro():String {
    if (filtro == "*") return tr("ost.f_all", "ALL");
    return filtro == "" ? tr("ost.f_base", "BASE GAME") : filtro;
}

// canciones de songs/ del juego base, tengan semana o no
function cancionesMotor():Array<Dynamic> {
    var out:Array<Dynamic> = [];
    var vistas:Array<String> = [];
    for (r in raices()) {
        if (r.mod != "") continue;
        for (n in FunkinAssets.readDirectory(r.ruta + "/songs")) {
            var k:String = clave(n);
            var dir:String = r.ruta + "/songs/" + n;
            if (n.indexOf(".") != -1 || vistas.indexOf(k) != -1 || pistas(dir, "inst").length == 0) continue;
            vistas.push(k);
            var c:Dynamic = {id: n, icono: "face", color: 0xFFFFFFFF, bpm: 0, mod: "", dir: dir};
            // si sale en alguna semana, se usa su icono y color
            for (l in todas) for (x in l.canciones)
                if (x.mod == "" && clave(x.id) == k) { c.icono = x.icono; c.color = x.color; }
            out.push(c);
        }
    }
    out.sort(function(a, b) return a.id.toLowerCase() > b.id.toLowerCase() ? 1 : -1);
    return out;
}

function cambiarFiltro(paso:Int):Void {
    var f:Array<String> = filtros();
    filtro = f[(f.indexOf(filtro) + paso + f.length) % f.length];
    var nuevas:Array<Dynamic> = [];
    for (l in todas) {
        var c:Array<Dynamic> = l.canciones.filter(function(x) return filtro == "*" || x.mod == filtro);
        if (c.length > 0) nuevas.push({id: l.id, titulo: l.titulo, orden: l.orden, canciones: c});
    }
    listas = nuevas;
    listaIdx = 0;
    pagSec = 0;
    cambiarLista(0);
}

// imagen de una seccion; null si no tiene
function imagenSeccion(id:String):FlxSprite {
    var rel:String = "menu/freeplay/sections/" + id;
    for (r in raices()) {
        if (!FunkinAssets.exists(r.ruta + "/images/" + rel + ".png")) continue;
        usarMod(r.mod);
        var s:FlxSprite = new FlxSprite().loadGraphic(Paths.image(rel));
        soltarMod(modOriginal);
        return s;
    }
    return null;
}

// imagen de la seccion entre las dos flechas
function ponerImagen():Void {
    quitarEntrada(imagenSec);
    imagenSec.visible = false;
    if (listas.length == 0) return;
    var foto:FlxSprite = imagenSeccion(listas[listaIdx].id);
    if (foto == null) return;
    imagenSec.loadGraphic(foto.graphic);
    foto.destroy();
    imagenSec.setGraphicSize(120, 120);
    imagenSec.updateHitbox();
    imagenSec.setPosition(162 - imagenSec.width / 2, 92 - imagenSec.height / 2);
    imagenSec.visible = true;
    entrar(imagenSec, 0, -70, 0);
}

// fondo del A-Bot dentro del monitor
function ponerStereo(monitor:FlxSprite):Void {
    stereo = new FlxSprite().loadGraphic(Paths.image("characters/abot/stereoBG"));
    var k:Float = monitor.width * 0.85 / stereo.frameWidth;
    stereo.scale.set(k, k);
    stereo.updateHitbox();
    stereo.setPosition(monitor.x + (monitor.width - stereo.width) / 2,
        monitor.y + (monitor.height - stereo.height) / 2);
    poner(stereo);
    barrasVis = [];
    for (i in 0...7) {
        var b:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFFFFFFFF);
        b.color = 0xFF5CFF4A;
        b.visible = false;
        add(b);
        barrasVis.push(b);
    }
}

// ABotVis solo mide el audio; las barras se dibujan aqui, siempre dentro del monitor
function moverBarras():Void {
    if (stereo == null) return;
    var sw:Float = stereo.width;
    var sh:Float = stereo.height;
    var paso:Float = sw * 0.86 / 7;
    for (i in 0...barrasVis.length) {
        var b:Dynamic = barrasVis[i];
        var m:Dynamic = vis != null ? vis.members[i] : null;
        b.visible = m != null && m.visible && m.animation.curAnim != null;
        if (!b.visible) continue;
        var alto:Float = sh * 0.72 * (6 - m.animation.curAnim.curFrame) / 6;
        b.cameras = stereo.cameras;
        b.alpha = opaco;
        b.scale.set(paso * 0.7, alto);
        b.updateHitbox();
        b.setPosition(stereo.x + sw * 0.07 + paso * (i + 0.15), stereo.y + sh * 0.86 - alto);
    }
}

function abotSoltar():Void {
    if (vis != null) {
        try { vis.dumpSound(); } catch(e:Dynamic) {}
        try { remove(vis, true); vis.destroy(); } catch(e2:Dynamic) {}
    }
    vis = null;
    visFallo = false;
}

// sin datos en memoria el analizador cierra el juego, asi que se revisa antes
function hayDatos(snd:Dynamic):Bool {
    try {
        var canal:Dynamic = Reflect.getProperty(snd, "_channel");
        var fuente:Dynamic = Reflect.getProperty(canal, "__audioSource");
        return fuente.buffer.data != null;
    } catch(e:Dynamic) {}
    return false;
}

// visualizador del mod menu: se crea sobre la musica que suena y se ajusta al stereo
function abotMostrar():Void {
    var snd:Dynamic = FlxG.sound.music;
    if (ligero || vis != null || visFallo || stereo == null || snd == null || !snd.playing) return;
    try {
        var cls:Dynamic = Type.resolveClass("funkin.objects.stageobjects.ABotVis");
        vis = Type.createInstance(cls, [snd, false]);
        var base:Array<Dynamic> = [];
        for (m in vis.members) base.push({x: m.x, y: m.y});
        var mnx:Float = 99999.0; var mny:Float = 99999.0; var mxx:Float = -99999.0; var mxy:Float = -99999.0;
        for (i in 0...base.length) {
            var m:Dynamic = vis.members[i]; var o:Dynamic = base[i];
            mnx = Math.min(mnx, o.x); mny = Math.min(mny, o.y);
            mxx = Math.max(mxx, o.x + m.frameWidth); mxy = Math.max(mxy, o.y + m.frameHeight);
        }
        var k:Float = Math.min(stereo.width * 0.92 / Math.max(1.0, mxx - mnx), stereo.height * 0.84 / Math.max(1.0, mxy - mny));
        var ox:Float = stereo.x + (stereo.width - (mxx - mnx) * k) * 0.5;
        var oy:Float = stereo.y + (stereo.height - (mxy - mny) * k) * 0.5;
        for (i in 0...base.length) {
            var m2:Dynamic = vis.members[i]; var o2:Dynamic = base[i];
            m2.scale.set(k, k); m2.updateHitbox();
            m2.setPosition(ox + (o2.x - mnx) * k, oy + (o2.y - mny) * k);
        }
        for (m in vis.members) m.cameras = [];   // no se dibujan: ver moverBarras
        add(vis);
        aplicarOpacidad();
        visReal = hayDatos(snd);
        if (visReal) vis.initAnalyzer();
    } catch(e:Dynamic) {
        visFallo = true;
        registrar("[OST] A-Bot: " + Std.string(e));
    }
}

// vacia la lista; las filas se crean despues, una por una (cargarFila)
function armarLista():Void {
    for (o in nombres.concat(iconos)) { quitarEntrada(o); remove(o); o.destroy(); }
    nombres = []; iconos = [];
    iFila = 0;
    relojFila = 0;
    tituloTxt.text = listas.length > 0 ? listas[listaIdx].titulo : tr("ost.no_weeks", "No weeks in data/weeks");
    ponerImagen();
    colocar();
    entrar(tituloTxt, 0, -30, 0);
}

function cargarFila(elapsed:Float):Void {
    if (iFila >= canciones.length) return;
    relojFila += elapsed;
    if (relojFila < 0.04) return;   // segundos entre cancion y cancion
    relojFila = 0;
    var i:Int = iFila;
    iFila++;
    var n:FlxText = texto(27, 0, 0, 26, false);
    n.text = (i + 1) + ". " + canciones[i].id;
    usarMod(canciones[i].mod);
    var ic:Dynamic = new HealthIcon(canciones[i].icono);
    canciones[i].color = colorIcono(ic, canciones[i].mod + "/" + canciones[i].icono, canciones[i].color);
    ic.setGraphicSize(48);
    ic.updateHitbox();
    ic.offset.set((ic.frameWidth - 48) / 2, (ic.frameHeight - 48) / 2);
    while (n.width > 240 && n.size > 14) n.size -= 2;
    add(ic);
    nombres.push(n);
    iconos.push(ic);
    soltarMod(modOriginal);
    var desde:Float = dirCambio > 0 ? 90 : -340;
    entrar(n, desde, 0, 0);
    entrar(ic, desde, 0, 0);
    tituloTxt.text = listas[listaIdx].titulo + (iFila < canciones.length ? "  " + iFila + "/" + canciones.length : "");
    colocar();
    subirCapa();
}

function limite():Float return Math.max(0, canciones.length * ALTO - (FlxG.height - ARRIBA));

function colocar():Void {
    desliz = FlxMath.bound(desliz, 0, limite());
    if (imagenSec != null) imagenSec.x = 162 - imagenSec.width / 2 - 325 * avance;
    for (i in 0...nombres.length) {
        var y:Float = ARRIBA + i * ALTO - desliz;
        var visible:Bool = y >= ARRIBA - 10 && y < FlxG.height - 30;
        nombres[i].x = 27 - 325 * avance;
        iconos[i].x = Math.min(272, 34 + nombres[i].width) - 325 * avance;
        nombres[i].y = y; nombres[i].visible = visible;
        nombres[i].color = canciones[i].color;
        nombres[i].alpha = (i == sel) ? 1 : 0.55;
        iconos[i].y = y - 8; iconos[i].visible = visible;
    }
}

function cambiarLista(paso:Int):Void {
    if (listas.length == 0) return;
    dirCambio = paso < 0 ? -1 : 1;
    listaIdx = (listaIdx + paso + listas.length) % listas.length;
    canciones = listas[listaIdx].canciones;
    sel = 0;
    desliz = 0;
    armarLista();
}

// ---- Idioma: el mismo que se elige en el CBK HUD Editor (saves/stable.sol) ----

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

// texto traducido; si falta el .lang se usa el ingles escrito aqui
function tr(key:String, en:String):String {
    if (textos == null) leerIdioma();
    var v:Dynamic = Reflect.field(textos, key);
    return (v == null) ? en : v;
}

// termina la animacion de "o" y lo deja en su sitio
function quitarEntrada(o:Dynamic):Void {
    var i:Int = entradas.length - 1;
    while (i >= 0) {
        var e:Dynamic = entradas[i];
        if (e.o == o) {
            if (o.offset != null) { o.offset.x = e.ox; o.offset.y = e.oy; }
            entradas.splice(i, 1);
        }
        i--;
    }
}

function entrar(o:Dynamic, dx:Float, dy:Float, espera:Float):Void {
    if (o == null || ligero) return;   // Lite: sin animaciones de entrada
    quitarEntrada(o);
    var e:Dynamic = {o: o, ox: o.offset.x, oy: o.offset.y, dx: dx, dy: dy, t: -espera};
    o.offset.x = e.ox - dx;
    o.offset.y = e.oy - dy;
    entradas.push(e);
}

function animarEntradas(elapsed:Float):Void {
    if (vista != vistaAnim) {
        // menus: suben al abrirse
        vistaAnim = vista;
        if (vista != "") for (o in capa) entrar(o, 0, 50, 0);
    }
    var i:Int = entradas.length - 1;
    while (i >= 0) {
        var e:Dynamic = entradas[i];
        e.t += Math.min(elapsed, 0.05);
        var k:Float = Math.max(0, Math.min(1, e.t / 0.45));
        if (e.sale == true) {
            var q:Float = k * k * k;
            e.o.offset.x = e.ox - e.dx * q;
            e.o.offset.y = e.oy - e.dy * q;
            i--;
            continue;
        }
        var u:Float = k - 1;
        var falta:Float = -u * u * u;
        if (e.o != panel) falta = -(2.2 * u * u * u + 1.2 * u * u);   // rebote suave
        if (e.o.offset != null) {   // null = ya destruido
            e.o.offset.x = e.ox - e.dx * falta;
            e.o.offset.y = e.oy - e.dy * falta;
        }
        if (k >= 1) entradas.splice(i, 1);
        i--;
    }
}

// el menu baja y se desvanece antes de destruirse
function cerrarAnim():Void {
    if (vista == "") return;
    borrarSalientes();
    for (o in capa) {
        var i:Int = entradas.length - 1;
        while (i >= 0) {
            if (entradas[i].o == o) entradas.splice(i, 1);
            i--;
        }
        salientes.push({o: o, y: o.y, a: o.alpha});
    }
    capa = [];
    zonas = [];
    vista = "";
    salienteT = 0;
}

function borrarSalientes():Void {
    for (e in salientes) { remove(e.o, true); e.o.destroy(); }
    salientes = [];
}

// al cambiar de cancion, el nombre y la cara entran de nuevo
function animarCambio():Void {
    for (o in [nomTxt, autorTxt, bpmTxt]) entrar(o, 0, 30, 0);
    if (cara != null) entrar(cara, 0, -40, 0);
}

function animarSalientes(elapsed:Float):Void {
    if (salientes.length == 0) return;
    salienteT += Math.min(elapsed, 0.05);
    var k:Float = Math.min(1, salienteT / 0.22);
    for (e in salientes) {
        e.o.y = e.y + 70 * k * k;
        e.o.alpha = e.a * (1 - k);
    }
    if (k >= 1) borrarSalientes();
}

// ---- Solo archivos del mod seleccionado (y del juego base) ----
var globalesGuardados:Array<String> = [];
var nivelMod:Int = 0;

function listaGlobales():Dynamic {
    try { return Reflect.getProperty(Type.resolveClass("funkin.Mods"), "globalMods"); } catch(e:Dynamic) {}
    return null;
}

// Paths busca en este mod; los demas mods globales quedan apartados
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

function onCreate():Void {
    escucharErrores();
    FlxG.mouse.visible = true;
    pausaAuto = FlxG.autoPause;
    FlxG.autoPause = false;      // la musica sigue aunque salgas de la ventana
    modOriginal = (Mods.currentModDirectory != null) ? Mods.currentModDirectory : "";
    leerIdioma();
    var ajustes:Dynamic = null;
    try { ajustes = Json.parse(File.getContent(rutaAjustes())); } catch(e:Dynamic) {}
    if (ajustes != null) {
        if (ajustes.beats != null) beats = ajustes.beats == true;
        if (ajustes.ligero != null) ligero = ajustes.ligero == true;
        if (ajustes.repetir != null) repetir = ajustes.repetir == true;
    }
    fpsAntes = FlxG.drawFramerate;
    aplicarFps();
    cargarLista();
    fondo = caja(0, 0, FlxG.width, FlxG.height, 0xFFFFFFFF);
    fondo.color = fondoMeta;
    fondoFlash = caja(0, 0, FlxG.width, FlxG.height, 0xFFFFFFFF);   // debajo del panel y la mesa
    fondoFlash.alpha = 0;
    panel = caja(0, 0, 325, FlxG.height, 0xFF000000);
    panel.alpha = 0.6;
    armando = true;
    var tabla:FlxSprite = img("table", 352, 60);
    mesaImg = tabla;
    vinilo = img("vinyl", 567, 78);

    boton("play", "button_play", "buttonplay", 441, 111);
    boton("pause", "button_pause", "buttonpause", 441, 178);
    boton("speed", "button_speed", "buttonspeed", 441, 245);
    boton("slow", "button_slow", "buttonslow", 441, 309);
    boton("vocals", "button_vocals", "buttonvocal", 1040, 111);
    boton("inst", "button_instrumental", "buttoninst", 1040, 178);
    boton("remix", "button_remix", "buttonremix", 1040, 239);
    boton("manual", "button_manual", "buttonmanual", 1040, 344);

    img("monitor", 439, 534);
    var monitorDer:FlxSprite = img("monitor", 982, 536);
    velTxt = texto(417, 500, 200, 18, true);
    tiempoTxt = texto(439, 556, 162, 48, true);
    modoTxt = texto(940, 510, 250, 18, true);
    nomTxt = texto(610, 540, 364, 24, true);
    autorTxt = texto(610, 580, 364, 20, true);
    bpmTxt = texto(610, 620, 364, 20, true);
    ponerStereo(monitorDer);
    giroTxt = texto(610, 180, 364, 30, true);
    giroTxt.visible = false;
    armando = false;
    derecha = FlxG.width - 10 - Math.max(tabla.x + tabla.width, 1190);

    tituloTxt = texto(0, 148, 325, 16, true);

    flechaIzq = animado("arrow_left", 30, 76, 1.2, [["norm", "arrowleft_unselect"]]);
    flechaDer = animado("arrow_right", 262, 76, 1.2, [["norm", "arrowright_unselect"]]);
    var caraRobot:Array<Dynamic> = [["off", "playbot_unselected"], ["on", "playbot_selected"]];
    imagenSec = new FlxSprite();
    add(imagenSec);
    robotChico = animado("playrobot_ost", 0, 0, 0.75, caraRobot);
    robotChico.setPosition(FlxG.width - robotChico.width - 8, FlxG.height - robotChico.height - 8);
    volverTxt = texto(12, 678, 220, 22, false);
    volverTxt.text = tr("ost.back", "< BACK");
    masTxt = texto(FlxG.width - 232, 10, 220, 24, true);
    masTxt.text = tr("ost.more_things", "+ MÁS COSAS");
    armarLista();
    acomodar();
    refrescar();
    // entran todos menos el tocadisco
    for (o in [panel, tituloTxt, flechaIzq, flechaDer, imagenSec]) entrar(o, -340, 0, 0);
    for (i in 0...nombres.length) {
        var espera:Float = Math.min(i, 8) * 0.05;
        entrar(nombres[i], -340, 0, espera);
        entrar(iconos[i], -340, 0, espera);
    }
    for (m in mesa) entrar(m.o, 0, 720, 0.08);
    entrar(volverTxt, 0, 80, 0.15);
    entrar(robotChico, 0, 140, 0.2);
    entrar(masTxt, 0, -60, 0.15);
}

// en el centro o en pequeño, el tocadisco queda a media opacidad si no se usa
function atenuar(elapsed:Float):Void {
    var x:Float = FlxG.mouse.x;
    var y:Float = FlxG.mouse.y;
    var apretado:Bool = FlxG.mouse.pressed;
    for (t in FlxG.touches.list) if (t != null) { x = t.x; y = t.y; apretado = t.pressed; break; }
    if (girando || cargando() || (apretado && tocado(mesaImg, x, y))) quieto = 0;
    else quieto += elapsed;
    var meta:Float = (oculta && vista == "" && quieto > 2) ? 0.5 : 1;
    if (opaco == meta) { if (opaco == 1) return; }
    else opaco = meta > opaco ? Math.min(meta, opaco + elapsed * 4) : Math.max(meta, opaco - elapsed * 4);
    aplicarOpacidad();
}

function aplicarOpacidad():Void {
    for (m in mesa) m.o.alpha = opaco;
    if (cara != null) cara.alpha = opaco;
}

function refrescar():Void {
    colocar();
    var c:Dynamic = actual;
    nomTxt.text = c != null ? c.id : tr("ost.pick_song", "PICK A SONG");
    autorTxt.text = "";
    if (c != null) {
        // fondo con el color del icono (oscurecido el fondo)
        fondoMeta = 0xFF000000 | ((c.color & 0xFEFEFE) >> 1);
    }
    bpmTxt.text = (c != null && c.bpm > 0) ? "BPM: " + c.bpm : "";
    if (aviso != "") { nomTxt.text = tr("ost.load_failed", "COULD NOT LOAD"); autorTxt.text = aviso; }
    velTxt.text = "SPEED: " + velocidad + "x";
    modoTxt.text = "REMIX MODE: " + modo;
    robotChico.animation.play(auto ? "on" : "off");
    if (cargando()) refrescarCarga();
}

function ponerCara():Void {
    if (cara != null) { remove(cara); cara.destroy(); cara = null; }
    var c:Dynamic = cargandoC != null ? cargandoC : (sonando >= 0 ? actual : null);
    if (c == null) return;
    usarMod(c.mod);
    cara = new HealthIcon(c.icono);
    soltarMod(modOriginal);
    add(cara);
    acomodarMesa();
    subirCapa();
}

function ajustar():Void {
    if (FlxG.sound.music != null) {
        FlxG.sound.music.volume = conInst ? 1 : 0;
        try { FlxG.sound.music.pitch = velocidad; } catch(e:Dynamic) {}
    }
    for (v in voces) {
        v.volume = conVoces ? 1 : 0;
        try { v.pitch = velocidad; } catch(e:Dynamic) {}
    }
}

function parar():Void {
    girando = false;
    if (giroTxt != null) giroTxt.visible = false;
    mapaBpm = [];
    fondoEv = [];
    fondoReiniciar();
    flashAlfa = 0;
    if (fondoFlash != null) fondoFlash.alpha = 0;
    abotSoltar();
    if (FlxG.sound.music != null) {
        FlxG.sound.music.onComplete = null;
        FlxG.sound.music.stop();
        try { FlxG.sound.music.pitch = 1; } catch(e:Dynamic) {}
    }
    for (v in voces) { v.autoDestroy = true; v.stop(); }
    liberarAudio();
    terminada = false;
    tareas = [];
    cargandoC = null;
    empezada = false;
    voces = [];
    aviso = "";
    sonando = -1;
    actual = null;
    pausado = false;
}

function cargando():Bool return tareas.length > 0;

// deja la cancion cargada y en pausa; se carga en pasos para que el disco siga girando
function tocar(n:Int, desde:Array<Dynamic>):Void {
    if (n < 0 || n >= desde.length) return;
    parar();
    etiquetas = [];
    var c:Dynamic = desde[n];
    var carga:Dynamic = {dir: null, inst: null, voces: []};
    cargandoC = c;
    modCarga = c.mod;
    sonarAlCargar = false;
    if (desde == canciones) sel = n;
    totalTareas = 0;

    agregarPaso(tr("ost.l_inst", "Instrumental"), function() {
        carga.dir = carpetaDe(c);
        if (carga.dir == null) {
            var vistas:Array<String> = carpetasDe(c);
            fallar(vistas.length == 0 ? tr("ost.no_folder", "No folder in songs/") : tr("ost.no_inst", "No Inst in ") + vistas[0] + ": " + FunkinAssets.readDirectory(vistas[0]).join(", "));
            return;
        }
        var rutaInst:String = pistas(carga.dir, "inst")[0];
        carga.inst = cargarSonido(rutaInst);
        if (carga.inst == null) { fallar(revisar(rutaInst)); return; }
        // las voces van justo despues, en su orden
        var voz:Array<String> = pistas(carga.dir, "voices");
        var i:Int = voz.length - 1;
        while (i >= 0) {
            tareas.unshift(pasoVoz(voz[i], carga));
            etiquetas.unshift(tr("ost.l_voices", "Voices") + ": " + voz[i].substr(voz[i].lastIndexOf("/") + 1));
            totalTareas++;
            i--;
        }
    });
    agregarPaso("Chart", function() { datos(c); });
    agregarPaso("Events", function() { fondoCargar(carga.dir); });
    agregarPaso(tr("ost.l_audio", "Preparing audio"), function() {
        terminarCarga(n, desde, carga);
        agregarPaso("", sonarSiToca);
    });
    ponerCara();
    refrescar();
    animarCambio();
}

function agregarPaso(nombre:String, paso:Dynamic):Void {
    tareas.push(paso);
    etiquetas.push(nombre);
    totalTareas++;
}

function sonarSiToca():Void {
    if (sonarAlCargar) reproducir();
    sonarAlCargar = false;
}

function pasoVoz(ruta:String, carga:Dynamic):Dynamic {
    return function() {
        var snd:Dynamic = cargarSonido(ruta);
        if (snd != null) carga.voces.push(snd);
    };
}

function fallar(mensaje:String):Void {
    registrar("[OST] " + mensaje);   // antes de soltar la cancion
    tareas = [];
    aviso = mensaje;
    cargandoC = null;
    ponerCara();
    refrescar();
}

function terminarCarga(n:Int, desde:Array<Dynamic>, carga:Dynamic):Void {
    FlxG.sound.playMusic(carga.inst, 1, false);
    FlxG.sound.music.pause();
    FlxG.sound.music.time = 0;
    FlxG.sound.music.onComplete = function() { terminada = true; };
    for (snd in carga.voces) {
        var v:Dynamic = FlxG.sound.play(snd);
        v.autoDestroy = false;   // para poder saltar hacia atras
        v.pause();
        v.time = 0;
        voces.push(v);
    }
    sonando = n;
    cola = desde;
    actual = cargandoC;
    cargandoC = null;
    pausado = true;
    ajustar();
    ponerCara();
    refrescar();
    animarCambio();
}

function cosaCarga(x:Float, y:Float, w:Int, h:Int, col:Int):FlxSprite {
    var o:FlxSprite = new FlxSprite(x, y).makeGraphic(w, h, col);
    meterCarga(o);
    return o;
}

function meterCarga(o:FlxSprite):Void {
    o.scrollFactor.set();
    o.cameras = [camCarga];
    add(o);
    cosasCarga.push(o);
}

// la carga se ve en el tocadisco: solo una barra arriba de la mesa
function abrirCarga():Void {
    camCarga = new FlxCamera();
    camCarga.bgColor = 0x00000000;
    FlxG.cameras.add(camCarga, false);
    opaco = 1; quieto = 0;
    aplicarOpacidad();
    camCarga.alpha = 0;
    cosaCarga(0, 12, 370, 22, 0xFF444444);
    barraCarga = cosaCarga(0, 15, 364, 16, 0xFF5CFF4A);
    pasoTxtCarga = new FlxText(0, 36, 364, "", 16);
    pasoTxtCarga.alignment = "center";
    meterCarga(pasoTxtCarga);
    barraCarga.scale.x = 0.02;
}

function dibujarCarga(paso:String):Void {
    var k:Float = FlxMath.bound((totalTareas - tareas.length) / Math.max(1, totalTareas), 0.02, 1);
    var x:Float = 607 + corrido;   // centrado sobre el vinilo
    cosasCarga[0].x = x - 3;
    // la barra avanza suave hasta el porcentaje real
    var suave:Float = barraCarga.scale.x + (k - barraCarga.scale.x) * Math.min(1, FlxG.elapsed * 14);
    barraCarga.scale.x = suave;
    barraCarga.updateHitbox();
    barraCarga.x = x;
    pasoTxtCarga.x = x;
    pasoTxtCarga.text = tr("ost.loading", "Loading") + " " + Std.int(k * 100) + "%  -  " + paso;
}

function cerrarCarga():Void {
    for (o in cosasCarga) { remove(o, true); o.destroy(); }
    cosasCarga = [];
    barraCarga = null;
    pasoTxtCarga = null;
    if (camCarga != null) FlxG.cameras.remove(camCarga, true);
    camCarga = null;
}

// true mientras se esta cargando; al terminar, la barra se desvanece
function vigilarCarga():Bool {
    var paso:Float = Math.min(FlxG.elapsed, 0.05) / 0.18;
    if (cargando()) {
        if (camCarga == null) abrirCarga();
        camCarga.alpha = Math.min(1, camCarga.alpha + paso);
        dibujarCarga(etiquetas.length > 0 ? etiquetas[0] : "");
        return true;
    }
    if (camCarga != null) {
        camCarga.alpha = Math.max(0, camCarga.alpha - paso);
        if (camCarga.alpha <= 0) cerrarCarga();
    }
    return false;
}

// un paso de carga por frame
function cargarPasos():Void {
    if (!cargando()) return;
    var paso:Dynamic = tareas.shift();
    etiquetas.shift();
    usarMod(modCarga);
    try { paso(); } catch(e:Dynamic) { registrar("[OST] carga: " + Std.string(e)); fallar(Std.string(e)); }
    soltarMod(modOriginal);
    if (cargando()) refrescarCarga();
}

function refrescarCarga():Void {
    var pct:Int = Std.int(100 * Math.max(0, totalTareas - tareas.length) / totalTareas);
    nomTxt.text = tr("ost.loading_song", "LOADING SONG") + " " + pct + "%";
    autorTxt.text = cargandoC != null ? cargandoC.id : "";
}

function pausar():Void {
    if (sonando < 0 || pausado) return;
    pausado = true;
    abotSoltar();
    FlxG.sound.music.pause();
    for (v in voces) v.pause();
}

function reproducir():Void {
    if (actual == null && !cargando()) tocar(sel, canciones);
    if (cargando()) { sonarAlCargar = true; return; }
    if (actual == null || !pausado) return;
    if (!empezada) {
        empezada = true;
        arrancar();
        return;
    }
    pausado = false;
    FlxG.sound.music.resume();
    for (v in voces) v.resume();
}

// mueve instrumental y voces al mismo punto
function irA(t:Float, sonar:Bool):Void {
    var m:Dynamic = FlxG.sound.music;
    m.time = t;
    if (sonar) m.resume(); else m.pause();
    for (v in voces) {
        if (t >= v.length) { v.stop(); continue; }
        v.play(true, t);
        if (!sonar) v.pause();
    }
}

function flechas(dir:Int):Void {
    if (modo == "SPEED") velocidad = FlxMath.bound(velocidad + 0.25 * dir, 0.5, 2.0);
    else if (sonando >= 0) irA(FlxMath.bound(FlxG.sound.music.time + 10000 * dir, 0, FlxG.sound.music.length - 200), !pausado);
}

// ---- Scratch ----
function anguloDisco(x:Float, y:Float):Float {
    return Math.atan2(y - (vinilo.y + vinilo.height / 2), x - (vinilo.x + vinilo.width / 2)) * 180 / Math.PI;
}

function sobreDisco(x:Float, y:Float):Bool {
    var dx:Float = x - (vinilo.x + vinilo.width / 2);
    var dy:Float = y - (vinilo.y + vinilo.height / 2);
    var r:Float = vinilo.width / 2;
    return dx * dx + dy * dy <= r * r;
}

function empezarGiro(x:Float, y:Float):Void {
    girando = true;
    giroAng = anguloDisco(x, y);
    giroMeta = FlxG.sound.music.time;
    giroInicio = giroMeta;
    giroPrevio = giroMeta;
    giroReloj = 0;
    abotSoltar();   // el analizador no aguanta que se reinicie el canal
}

function girar(x:Float, y:Float):Void {
    var a:Float = anguloDisco(x, y);
    var d:Float = a - giroAng;
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    giroAng = a;
    vinilo.angle += d;
    giroMeta = FlxMath.bound(giroMeta + d * MS_GRADO, 0, FlxG.sound.music.length - 200);
}

// trocitos de sonido cada 80 ms: hacia atras suena a rebobinado, hacia delante acelera
function sonarGiro(elapsed:Float):Void {
    giroReloj += elapsed;
    if (giroReloj < 0.08) return;
    var paso:Float = giroMeta - giroPrevio;
    if (Math.abs(paso) < 8) {   // disco sujeto: silencio
        FlxG.sound.music.pause();
        for (v in voces) v.pause();
    } else {
        var tono:Float = FlxMath.bound(Math.abs(paso) / (giroReloj * 1000), 0.4, 2.5);
        irA(giroMeta, true);
        try { FlxG.sound.music.pitch = tono; } catch(e:Dynamic) {}
        for (v in voces) { try { v.pitch = tono; } catch(e2:Dynamic) {} }
    }
    var seg:Float = Math.round((giroMeta - giroInicio) / 100) / 10;
    giroTxt.text = (paso < 0 ? "<<  " : ">>  ") + (seg > 0 ? "+" : "") + seg + " s";
    giroTxt.visible = true;
    giroPrevio = giroMeta;
    giroReloj = 0;
}

function soltarGiro():Void {
    if (!girando) return;
    girando = false;
    giroTxt.visible = false;
    if (sonando < 0 || FlxG.sound.music == null) return;
    irA(giroMeta, !pausado);
    ajustar();
}

// ---- Beats de pantalla ----
function rutaAjustes():String {
    return Sys.getCwd() + "saves/ost.sol";
}

function cambiarBeats():Void {
    beats = !beats;
    if (!beats) { golpe = 0; FlxG.camera.zoom = 1; }
    guardarAjustes();
}

function aplicarFps():Void {
    FlxG.drawFramerate = ligero ? Std.int(Math.min(30, fpsAntes)) : fpsAntes;
}

function guardarAjustes():Void {
    try {
        if (!FileSystem.exists(Sys.getCwd() + "saves")) FileSystem.createDirectory(Sys.getCwd() + "saves");
        File.saveContent(rutaAjustes(), Json.stringify({beats: beats, ligero: ligero, repetir: repetir}));
    } catch(e:Dynamic) { registrar("[OST] " + Std.string(e)); }
}

// coloca todo el tocadisco segun "corrido"
function acomodarMesa():Void {
    if (mesaImg == null) return;
    for (m in mesa) m.o.setPosition(m.x + corrido, m.y);
    if (cara != null) {
        // centrado por el frame: el offset propio del HealthIcon no lo desalinea
        var base:Float = 155 / cara.frameWidth;
        cara.scale.set(base, base);
        cara.offset.set(0, 0);
        cara.origin.set(cara.frameWidth / 2, cara.frameHeight / 2);
        cara.x = 789 + corrido - cara.frameWidth / 2;
        cara.y = 305 - cara.frameHeight / 2;
    }
}

// ---- Memoria ----
// el audio decodificado es lo que mas pesa: se suelta al cambiar de cancion
function liberarAudio():Void {
    for (snd in sonidosPropios) try { snd.close(); } catch(e:Dynamic) {}
    sonidosPropios = [];
    try { Type.resolveClass("openfl.system.System").gc(); } catch(e2:Dynamic) {}
}

// fin de la cancion sin automatico: la misma cancion, desde el principio
function reiniciar():Void {
    if (actual == null || FlxG.sound.music == null) return;
    abotSoltar();
    FlxG.sound.music.play(true, 0);
    FlxG.sound.music.pause();
    for (v in voces) { v.play(true, 0); v.pause(); }
    ajustar();
    pausado = true;
    empezada = false;
    ultimoBeat = -1; golpe = 0;
    FlxG.camera.zoom = 1;
    ultimaResta = -1;
    refrescar();
}

// empieza a sonar la cancion
function arrancar():Void {
    if (actual == null) return;
    pausado = false;
    FlxG.sound.music.resume();
    for (v in voces) v.resume();
}

// ---- Flashes y beats del HUD en el fondo ----
// ---------------------------------------------------------------------
// EVENTOS: se leen del chart y de events.json
// ---------------------------------------------------------------------
function evNum(v:String, reserva:Float):Float {
    var n:Float = Std.parseFloat(v);
    return Math.isNaN(n) ? reserva : n;
}

function evTexto(v:Dynamic):String
    return v == null ? "" : StringTools.trim(Std.string(v));

function evAgregar(t:Float, n:Dynamic, a:Dynamic, b:Dynamic):Void {
    evLista.push({t: t + ClientPrefs.noteOffset, o: evTexto(n), n: evTexto(n).toLowerCase(), a: evTexto(a), b: evTexto(b)});
}

function evLeer(d:Dynamic):Void {
    if (d == null) return;
    if (d.events != null) {
        var grupos:Array<Dynamic> = d.events;
        for (g in grupos) {
            if (g == null || g[1] == null) continue;
            var lista:Array<Dynamic> = g[1];
            for (e in lista) evAgregar(g[0], e[0], e[1], e[2]);
        }
    }
    // charts viejos: eventos metidos entre las notas
    if (d.notes == null) return;
    var secciones:Array<Dynamic> = d.notes;
    for (sec in secciones) {
        if (sec == null || sec.sectionNotes == null) continue;
        var notas:Array<Dynamic> = sec.sectionNotes;
        for (n in notas)
            if (Std.int(n[1]) < 0) evAgregar(n[0], n[2], n[3], n[4]);
    }
}

function fondoCargar(carpeta:String):Void {
    evLista = [];
    evLeer(chartActual);
    if (carpeta != null) {
        for (dir in [carpeta + "/data", carpeta + "/charts", carpeta]) {
            var j:Dynamic = leerJson(dir + "/events.json");
            if (j == null) continue;
            evLeer(j.song != null ? j.song : j);
            break;
        }
    }
    evLista.sort(function(a, b) return a.t > b.t ? 1 : (a.t < b.t ? -1 : 0));
    fondoEv = evLista;
    evLista = [];
    fondoReiniciar();
}

function fondoReiniciar():Void {
    fondoSig = 0;
    fondoUltimo = -1;
    fondoBeats = 4;
    fondoFuerza = 1;
}

function destello(color:Int, dur:Float, fuerza:Float):Void {
    if (!ClientPrefs.flashing || !beats || ligero || fondoFlash == null) return;
    fondoFlash.color = 0xFF000000 | (color & 0xFFFFFF);
    flashDur = dur > 0 ? dur : 0.5;
    flashAlfa = fuerza;
    fondoFlash.alpha = fuerza;
}

function sumarGolpe(cuanto:Float):Void {
    if (beats && !ligero && ClientPrefs.camZooms) golpe = Math.min(0.12, golpe + cuanto);
}

// rapido = evento atrasado (salto en la cancion): sin flashes ni golpes
function fondoEvento(e:Dynamic, rapido:Bool):Void {
    switch (e.n) {
        case "setcamerabop":   // value1 = intensidad, value2 = cada cuantos beats
            fondoFuerza = evNum(e.a, 1);
            fondoBeats = Std.int(evNum(e.b, 4));
        case "bumpin beat", "alter camera bop":
            fondoFuerza = evNum(e.a, 1);
            fondoBeats = Std.int(evNum(e.b, 4));
        case "bumpin offset":
            fondoFuerza = evNum(e.a, fondoFuerza);
        case "add camera zoom":
            if (!rapido) sumarGolpe(evNum(e.a, 0.015) + evNum(e.b, 0.03));
        case "add mult zoom":
            if (!rapido) sumarGolpe(0.015 * evNum(e.a, 1));
        case "camera flash":
            if (!rapido) destello(0xFFFFFF, evNum(e.b, 0.5), 0.85);
        case "flash":
            if (!rapido) destello(0xFFFFFF, evNum(e.a, 0) >= 2 ? 0.55 : 0.35, 0.85);
        case "flashbang", "bangflash":
            var col:Dynamic = Std.parseInt(e.b);
            if (!rapido) destello(col == null ? 0xFFFFFF : col, e.n == "flashbang" ? 0.6 : 0.3, 0.9);
        case "flash camera", "flash cam":
            if (!rapido) destello(0xFFFFFF, evNum(e.b, 0.5), 0.4);
    }
}

function actualizarFondo(elapsed:Float):Void {
    if (fondo == null) return;
    if (sonando >= 0 && FlxG.sound.music != null && (!pausado || girando)) {
        var t:Float = girando ? giroMeta : FlxG.sound.music.time;
        if (t < fondoUltimo - 500) fondoReiniciar();
        fondoUltimo = t;
        while (fondoSig < fondoEv.length && fondoEv[fondoSig].t <= t) {
            var e:Dynamic = fondoEv[fondoSig];
            fondoSig++;
            fondoEvento(e, t - e.t > 500);
        }
    }
    if (flashAlfa > 0) {
        fondoFlash.alpha = Math.max(0, fondoFlash.alpha - flashAlfa * elapsed / flashDur);
        if (fondoFlash.alpha <= 0) flashAlfa = 0;
    }
    // el color cambia poco a poco y se aclara con cada golpe
    var k:Float = Math.min(1, elapsed * 5);
    fondoR += (((fondoMeta >> 16) & 255) - fondoR) * k;
    fondoG += (((fondoMeta >> 8) & 255) - fondoG) * k;
    fondoB += ((fondoMeta & 255) - fondoB) * k;
    var luz:Float = Math.min(0.35, golpe * 6);
    var r:Int = Std.int(fondoR + (255 - fondoR) * luz);
    var g:Int = Std.int(fondoG + (255 - fondoG) * luz);
    var b:Int = Std.int(fondoB + (255 - fondoB) * luz);
    fondo.color = 0xFF000000 | (r << 16) | (g << 8) | b;
}

// ---- Zoom de la pantalla al ritmo ----
function alRitmo(elapsed:Float):Void {
    if (sonando >= 0 && FlxG.sound.music != null) {
        var t:Float = FlxG.sound.music.time;
        var b:Int = Std.int(beatEn(t));
        if (b != ultimoBeat && (!pausado || girando)) {
            ultimoBeat = b;
            if (beats && !ligero) {
                // ritmo y fuerza que piden los eventos del HUD
                var fuerte:Bool = fondoBeats > 0 && b % fondoBeats == 0;
                var nuevo:Float = fuerte ? 0.035 * fondoFuerza : (fondoBeats == 4 ? 0.015 : 0);
                golpe = Math.max(golpe, Math.min(0.12, nuevo));
            }
        }
    }
    if (golpe > 0) {
        golpe = golpe < 0.001 ? 0 : golpe * Math.exp(-7 * elapsed);
        FlxG.camera.zoom = 1 + golpe;
    }
}

function mover(paso:Int):Void {
    if (canciones.length == 0) return;
    sel = Std.int(FlxMath.bound(sel + paso, 0, canciones.length - 1));
    desliz = sel * ALTO - ALTO * 2;
    colocar();
}

function accion(b:Dynamic):Void {
    var anim:String = "click";
    switch (b.id) {
        case "play": reproducir();
        case "pause": pausar();
        case "speed": flechas(1);
        case "slow": flechas(-1);
        case "vocals": conVoces = !conVoces; if (!conVoces) anim = "clickNo";
        case "inst": conInst = !conInst; if (!conInst) anim = "clickNo";
        case "remix": modo = (modo == "SPEED") ? "SEEK" : "SPEED";
        case "manual": abrir("manual");
    }
    b.spr.animation.play(anim);
    b.t = 0.15;
    ajustar();
    refrescar();
    if (b.id == "remix") entrar(modoTxt, 0, 22, 0);
    else if ((b.id == "speed" || b.id == "slow") && modo == "SPEED") entrar(velTxt, 0, 22, 0);
}

// ---- Menu "MAS" y manual con un tutorial por cada cosa ----
function temas():Array<Dynamic> {
    if (cacheTemas != null) return cacheTemas;
    var out:Array<Dynamic> = [];
    var datosTemas:Array<Dynamic> = [
        ["play", "PLAY", "Starts or resumes the loaded song. When a song ends, press it to hear it again. Key: SPACE."],
        ["pause", "PAUSE", "Freezes the song and the disc. Press PLAY to continue. Key: SPACE."],
        ["speed", "FORWARD / FASTER", "SPEED mode: raises the speed by 0.25 (up to 2x). SEEK mode: jumps 10 seconds ahead."],
        ["slow", "BACK / SLOWER", "SPEED mode: lowers the speed by 0.25 (down to 0.5x). SEEK mode: jumps 10 seconds back."],
        ["vocals", "VOICES", "Mutes or restores the voices. The button changes while they are muted."],
        ["inst", "INSTRUMENTAL", "Mutes or restores the instrumental. The button changes while it is muted."],
        ["remix", "REMIX MODE", "Switches the two arrow buttons between SPEED (change speed) and SEEK (jump 10 s)."],
        ["manual", "MANUAL", "Opens this list. Pick any item to see where it is and what it does."],
        ["sections", "SECTIONS", "The two arrows change the group of songs. Keys: LEFT and RIGHT."],
        ["list", "SONG LIST", "Swipe to scroll and tap a song to load it, then press PLAY. Keys: UP, DOWN, ENTER."],
        ["robot", "ROBOT", "Tap: hide or show the list. Hold half a second: turn auto-next on or off."],
        ["disc", "DISC", "It spins with the song. Drag it in circles: right to go forward, left to rewind."],
        ["time", "TIME AND SPEED", "Shows the time left and the current speed."],
        ["info", "SONG INFO", "Shows the song name and BPM, or the reason it could not be loaded."],
        ["abot", "A-BOT", "Shows the sound bars while the song plays."],
        ["more", "+ MORE", "Actions without a button on the turntable: auto-next, previous and next song, restart and more."],
        ["back", "BACK", "Stops the music and returns to the CBK menu. Key: ESC. Keys: SPACE play/pause, ENTER load, UP/DOWN song, LEFT/RIGHT list, A/D arrows, V vocals, I inst, R mode."]
    ];
    for (d in datosTemas) out.push({id: d[0], titulo: tr("ost.t_" + d[0], d[1]), texto: tr("ost.d_" + d[0], d[2])});
    cacheTemas = out;
    return out;
}

// donde esta en pantalla lo que se esta explicando
function objetivo(id:String):Dynamic {
    for (b in botones) if (b.id == id) return rect(b.spr);
    switch (id) {
        case "sections": return {x: flechaIzq.x, y: flechaIzq.y, w: flechaDer.x + flechaDer.width - flechaIzq.x, h: flechaIzq.height};
        case "list": return oculta ? rect(robotChico) : {x: 0.0, y: ARRIBA - 10.0, w: 325.0, h: FlxG.height - ARRIBA - 30.0};
        case "robot": return rect(robotChico);
        case "disc": return rect(vinilo);
        case "time": return {x: 417 + corrido, y: 495.0, w: 200.0, h: 125.0};
        case "info": return {x: 610 + corrido, y: 535.0, w: 364.0, h: 115.0};
        case "abot": return stereo != null ? rect(stereo) : null;
        case "more": return rect(masTxt);
        case "back": return {x: 8.0, y: 674.0, w: 110.0, h: 34.0};
    }
    return null;
}

function rect(o:Dynamic):Dynamic {
    return {x: o.x, y: o.y, w: o.width, h: o.height};
}

function cerrar():Void {
    borrarSalientes();
    for (o in capa) { remove(o, true); o.destroy(); }
    capa = [];
    zonas = [];
    vista = "";
}

function subirCapa():Void {
    for (o in capa) { remove(o, true); add(o); }
}

function fondoCapa(x:Float, y:Float, w:Float, h:Float, col:Int, a:Float):Void {
    if (w < 1 || h < 1) return;
    var s:FlxSprite = new FlxSprite(x, y).makeGraphic(Std.int(w), Std.int(h), col);
    s.alpha = a;
    add(s);
    capa.push(s);
}

function letra(x:Float, y:Float, w:Float, size:Int, str:String):Void {
    var t:FlxText = new FlxText(x, y, w, str, size);
    t.alignment = "center";
    add(t);
    capa.push(t);
}

function opcion(id:String, str:String, x:Float, y:Float, w:Float, h:Float):Void {
    fondoCapa(x, y, w, h, 0xFF2E7D45, 1);
    letra(x + 4, y + h / 2 - 14, w - 8, 20, str);
    zonas.push({id: id, x: x, y: y, w: w, h: h});
}

function abrir(cual:String):Void {
    cerrar();
    vista = cual;
    var cx:Float = FlxG.width / 2;
    if (cual == "tema") { dibujarTema(); return; }
    if (cual == "secciones") { dibujarSecciones(); return; }
    fondoCapa(0, 0, FlxG.width, FlxG.height, 0xFF000000, 0.9);
    letra(0, 30, FlxG.width, 40, cual == "manual" ? tr("ost.manual", "MANUAL") : tr("ost.more_things", "+ MÁS COSAS"));
    var filas:Array<Dynamic> = [];
    if (cual == "manual") {
        var lista:Array<Dynamic> = temas();
        for (i in 0...lista.length) filas.push(["tema" + i, lista[i].titulo]);
    } else {
        filas = [
            ["mini", "MINI PLAYSTATE"],
            ["beats", tr("ost.m_beats", "SCREEN BEATS: ") + (beats ? "ON" : "OFF")],
            ["ligero", tr("ost.m_lite", "LITE MODE: ") + (ligero ? "ON" : "OFF")],
            ["repetir", tr("ost.m_repeat", "REPEAT: ") + (repetir ? "ON" : "OFF")],
            ["azar", tr("ost.m_random", "RANDOM SONG")],
        ];
    }
    for (i in 0...filas.length) opcion(filas[i][0], filas[i][1], cx - 390 + (i % 2) * 400, 100 + Math.floor(i / 2) * 58, 380, 50);
    opcion("cerrar", tr("ost.close", "CLOSE"), cx - 100, 650, 200, 50);
}

function dibujarTema():Void {
    var lista:Array<Dynamic> = temas();
    var t:Dynamic = lista[temaIdx];
    var r:Dynamic = objetivo(t.id);
    var abajo:Bool = true;
    if (r == null) fondoCapa(0, 0, FlxG.width, FlxG.height, 0xFF000000, 0.8);
    else {
        // se oscurece todo menos lo que se explica
        fondoCapa(0, 0, FlxG.width, r.y, 0xFF000000, 0.8);
        fondoCapa(0, r.y + r.h, FlxG.width, FlxG.height - r.y - r.h, 0xFF000000, 0.8);
        fondoCapa(0, r.y, r.x, r.h, 0xFF000000, 0.8);
        fondoCapa(r.x + r.w, r.y, FlxG.width - r.x - r.w, r.h, 0xFF000000, 0.8);
        fondoCapa(r.x - 4, r.y - 4, r.w + 8, 4, 0xFFFFD84A, 1);
        fondoCapa(r.x - 4, r.y + r.h, r.w + 8, 4, 0xFFFFD84A, 1);
        fondoCapa(r.x - 4, r.y, 4, r.h, 0xFFFFD84A, 1);
        fondoCapa(r.x + r.w, r.y, 4, r.h, 0xFFFFD84A, 1);
        abajo = r.y + r.h / 2 < FlxG.height / 2;
    }
    var x:Float = FlxG.width / 2 - 360;
    var y:Float = abajo ? FlxG.height - 250 : 20;
    fondoCapa(x, y, 720, 230, 0xFF101010, 0.96);
    letra(x, y + 14, 720, 30, (temaIdx + 1) + "/" + lista.length + "  " + t.titulo);
    letra(x + 30, y + 64, 660, 22, t.texto);
    opcion("prevTema", tr("ost.prev", "< PREVIOUS"), x + 20, y + 168, 216, 48);
    opcion("indice", tr("ost.index", "LIST"), x + 252, y + 168, 216, 48);
    opcion("sigTema", tr("ost.next", "NEXT >"), x + 484, y + 168, 216, 48);
}

// acceso rapido: imagen y nombre de cada seccion, 15 por pagina
function dibujarSecciones():Void {
    var cx:Float = FlxG.width / 2;
    var paginas:Int = Std.int(Math.max(1, Math.ceil(listas.length / 15)));
    pagSec = (pagSec + paginas) % paginas;
    fondoCapa(0, 0, FlxG.width, FlxG.height, 0xFF000000, 0.9);
    letra(cx - 270, 30, 540, 30, tr("ost.sections", "SECTIONS") + ": " + nombreFiltro() + (paginas > 1 ? "  " + (pagSec + 1) + "/" + paginas : ""));
    opcion("filtroAntes", "< FILTER", cx - 470, 25, 180, 50);
    opcion("filtroSig", "FILTER >", cx + 290, 25, 180, 50);
    var ini:Int = pagSec * 15;
    for (i in ini...Std.int(Math.min(listas.length, ini + 15))) {
        var n:Int = i - ini;
        var x:Float = cx - 600 + (n % 5) * 244;
        var y:Float = 90 + Math.floor(n / 5) * 184;
        fondoCapa(x, y, 224, 174, i == listaIdx ? 0xFF2E7D45 : 0xFF222222, 1);
        var foto:FlxSprite = imagenSeccion(listas[i].id);
        if (foto != null) {
            var k:Float = Math.min(200 / foto.frameWidth, 110 / foto.frameHeight);
            foto.scale.set(k, k);
            foto.updateHitbox();
            foto.setPosition(x + (224 - foto.width) / 2, y + 6 + (110 - foto.height) / 2);
            add(foto);
            capa.push(foto);
        }
        letra(x + 4, y + 122, 216, 16, listas[i].titulo);
        zonas.push({id: "ir" + i, x: x, y: y, w: 224, h: 174});
    }
    opcion("cerrar", tr("ost.close", "CLOSE"), cx - 100, 650, 200, 50);
    if (paginas > 1) {
        opcion("pagAntes", tr("ost.prev", "< PREVIOUS"), cx - 390, 650, 216, 50);
        opcion("pagSig", tr("ost.next", "NEXT >"), cx + 174, 650, 216, 50);
    }
}

function otraCancion(paso:Int):Void {
    var desde:Array<Dynamic> = sonando >= 0 ? cola : canciones;
    if (desde.length == 0) return;
    var n:Int = sonando >= 0 ? sonando + paso : sel;
    tocar((n + desde.length) % desde.length, desde);
    reproducir();
}

function alAzar():Void {
    var desde:Array<Dynamic> = sonando >= 0 ? cola : canciones;
    if (desde.length == 0) return;
    var n:Int = FlxG.random.int(0, desde.length - 1);
    if (n == sonando && desde.length > 1) n = (n + 1) % desde.length;
    tocar(n, desde);
    reproducir();
}

function cambiarRepetir():Void {
    repetir = !repetir;
    guardarAjustes();
}

function elegir(id:String):Void {
    var total:Int = temas().length;
    if (StringTools.startsWith(id, "tema")) { temaIdx = Std.parseInt(id.substr(4)); abrir("tema"); return; }
    if (StringTools.startsWith(id, "ir")) {
        var n:Int = Std.parseInt(id.substr(2));
        cerrar();
        cambiarLista(n - listaIdx);
        refrescar();
        return;
    }
    switch (id) {
        case "filtroAntes": cambiarFiltro(-1); abrir("secciones"); return;
        case "filtroSig": cambiarFiltro(1); abrir("secciones"); return;
        case "secciones": abrir("secciones"); return;
        case "pagAntes": pagSec--; abrir("secciones"); return;
        case "pagSig": pagSec++; abrir("secciones"); return;
        case "cerrar": cerrarAnim(); return;
        case "mini": cerrar(); abrirMini(); return;
        case "indice": abrir("manual"); return;
        case "prevTema": temaIdx = (temaIdx + total - 1) % total; abrir("tema"); return;
        case "sigTema": temaIdx = (temaIdx + 1) % total; abrir("tema"); return;
        case "salir": cerrar(); salir(); return;
        case "auto": auto = !auto;
        case "beats": cambiarBeats();
        case "repetir": cambiarRepetir();
        case "azar": cerrar(); alAzar(); return;
        case "ligero":
            ligero = !ligero;
            guardarAjustes();
            aplicarFps();
            abotSoltar();
        case "lista": oculta = !oculta; cerrar(); refrescar(); return;
        case "antes": otraCancion(-1);
        case "despues": otraCancion(1);
        case "reiniciar": if (sonando >= 0) { tocar(sonando, cola); reproducir(); }
        case "normal": velocidad = 1.0; ajustar();
        case "secAntes": cambiarLista(-1);
        case "secDespues": cambiarLista(1);
    }
    refrescar();
    abrir("mas");
}

// el mini PlayState vive en scripts/substates/OstMini.hx
function abrirMini():Void {
    if (actual == null || chartActual == null || cargando()) return;
    tocando = false;
    golpe = 0;
    FlxG.camera.zoom = 1;
    var s:Dynamic = new ScriptedSubstate("OstMini");
    s.scriptGroup.call("recibir", [{
        cancion: actual, chart: chartActual, carpeta: carpetaDe(actual), mapaBpm: mapaBpm,
        eventos: fondoEv, ligero: ligero, modOriginal: modOriginal,
        pausado: function() return pausado,
        velocidad: function() return velocidad,
        terminada: function() return terminada,
        alternar: function() { if (pausado) reproducir(); else pausar(); },
        tecla: tecla
    }]);
    FlxG.state.persistentUpdate = false;
    FlxG.state.openSubState(s);
}

function salir():Void {
    if (saliendo) return;
    saliendo = true;
    salidaT = 0.45;
    cerrarCarga();
    cerrar();
    parar();
    FlxG.camera.zoom = 1;
    for (e in entradas) if (e.o.offset != null) e.o.offset.set(e.ox, e.oy);
    entradas = [];
    var fuera:Array<Dynamic> = [];
    for (o in [panel, tituloTxt, flechaIzq, flechaDer, imagenSec].concat(nombres).concat(iconos)) fuera.push({o: o, dx: -340, dy: 0});
    for (m in mesa) fuera.push({o: m.o, dx: 0, dy: 720});
    if (cara != null) fuera.push({o: cara, dx: 0, dy: 720});
    for (o in [volverTxt, robotChico]) fuera.push({o: o, dx: 0, dy: 140});
    fuera.push({o: masTxt, dx: 0, dy: -60});
    for (f in fuera) entradas.push({o: f.o, ox: f.o.offset.x, oy: f.o.offset.y, dx: f.dx, dy: f.dy, t: 0.0, sale: true});
}

function terminarSalida():Void {
    cerrarCarga();
    FlxG.drawFramerate = fpsAntes;
    FlxG.autoPause = pausaAuto;
    FlxG.camera.zoom = 1;
    cerrar();
    parar();
    devolverGlobales();
    Mods.currentModDirectory = modOriginal;
    FlxG.switchState(() -> new ScriptedState(VOLVER));
}

function tocado(o:Dynamic, x:Float, y:Float):Bool {
    return x >= o.x && x <= o.x + o.width && y >= o.y && y <= o.y + o.height;
}

function pulsar(x:Float, y:Float):Void {
    if (vista != "") {
        for (z in zonas) if (x >= z.x && x <= z.x + z.w && y >= z.y && y <= z.y + z.h) { elegir(z.id); return; }
        return;
    }
    if (tocado(masTxt, x, y)) { abrir("mas"); return; }
    for (b in botones) if (tocado(b.spr, x, y)) { accion(b); return; }
    // el cuadro entre las dos flechas abre todas las secciones
    if (!oculta && x >= 102 && x <= 222 && y >= 32 && y <= 168 && listas.length > 0) {
        pagSec = Std.int(listaIdx / 15);
        abrir("secciones");
        return;
    }
    if (tocado(flechaIzq, x, y)) cambiarLista(-1);
    else if (tocado(flechaDer, x, y)) cambiarLista(1);
    else if (tocado(robotChico, x, y)) {
        // toque: esconder/mostrar la lista. Mantener: auto siguiente
        if (tiempoAnim - momentoToque >= 0.5) auto = !auto;
        else oculta = !oculta;
        refrescar();
    }
    else if (tocado(volverTxt, x, y)) salir();
    else if (!oculta && x < 325 && y >= ARRIBA - 10) {
        var n:Int = Math.floor((y - ARRIBA + 10 + desliz) / ALTO);
        if (n >= 0 && n < nombres.length) tocar(n, canciones);
    }
}

// deslizar la lista con el dedo; si no se movio, cuenta como toque
function puntero(x:Float, y:Float, nuevo:Bool, apretado:Bool, soltado:Bool):Void {
    if (girando) {
        if (soltado || !apretado) soltarGiro(); else girar(x, y);
        return;
    }
    if (nuevo && vista == "" && sonando >= 0 && sobreDisco(x, y)) { empezarGiro(x, y); return; }
    if (nuevo) {
        tocando = true; arrastro = false;
        momentoToque = tiempoAnim;
        inicioX = x; inicioY = y; inicioDesliz = desliz;
    }
    if (!tocando) return;
    if (apretado && vista == "" && !oculta && inicioX < 325 && inicioY >= ARRIBA - 10 && Math.abs(y - inicioY) > 12) arrastro = true;
    if (arrastro) { desliz = inicioDesliz - (y - inicioY); colocar(); }
    if (soltado) {
        tocando = false;
        if (!arrastro) pulsar(x, y);
    }
}

// ---- MAPA DE TECLAS (cambia aqui las letras) ----
function teclasExtra():Void {
    var k:Dynamic = FlxG.keys.justPressed;
    if (k.A) tecla("slow");      // mas lento / 10 s atras (segun REMIX MODE)
    if (k.D) tecla("speed");     // mas rapido / 10 s adelante
    if (k.V) tecla("vocals");    // voces si/no
    if (k.I) tecla("inst");      // instrumental si/no
    if (k.R) tecla("remix");     // SPEED o SEEK
    if (k.M) tecla("manual");
    if (k.N) otraCancion(1);      // siguiente
    if (k.B) otraCancion(-1);     // anterior
    if (k.Z) alAzar();            // al azar
    if (k.L) cambiarRepetir();    // repetir
    if (k.F) abrirMini();         // mini PlayState
}

// hace lo mismo que tocar ese boton del tocadiscos
function tecla(id:String):Void {
    for (b in botones) if (b.id == id) { accion(b); return; }
}

function onUpdate(elapsed:Float):Void {
    if (tiempoTxt == null) return;   // la pantalla no termino de crearse
    animarEntradas(elapsed);
    animarSalientes(elapsed);
    if (saliendo) {
        salidaT -= Math.min(elapsed, 0.05);
        if (salidaT <= 0) { salidaT = 999; terminarSalida(); }
        return;
    }
    if (FlxG.keys.justPressed.ESCAPE) {
        if (vista != "") cerrarAnim();
        else { salir(); return; }
    }
    if (vista == "") {
    if (FlxG.keys.justPressed.UP) mover(-1);
    if (FlxG.keys.justPressed.DOWN) mover(1);
    if (FlxG.keys.justPressed.ENTER) tocar(sel, canciones);
    if (FlxG.keys.justPressed.LEFT) { cambiarLista(-1); }
    if (FlxG.keys.justPressed.RIGHT) { cambiarLista(1); }
    teclasExtra();
    if (FlxG.mouse.wheel != 0) { desliz -= FlxG.mouse.wheel * ALTO; colocar(); }
    if (FlxG.keys.justPressed.SPACE) { if (pausado) reproducir(); else pausar(); }
    }

    if (terminada) {
        terminada = false;
        if (repetir) { reiniciar(); reproducir(); }
        else if (auto) { tocar((sonando + 1) % cola.length, cola); reproducir(); }
        else {
            reiniciar();             // sin recargar: segundo 0 y en pausa
        }
        subirCapa();
        return;
    }
    var activo:Bool = sonando >= 0 && !pausado && !girando;
    var resta:Int = 0;
    if (sonando >= 0 && FlxG.sound.music != null)
        resta = Std.int(Math.max(0, FlxG.sound.music.length - (girando ? giroMeta : FlxG.sound.music.time)) / 1000);
    if (resta != ultimaResta) {
        ultimaResta = resta;
        tiempoTxt.text = Std.int(resta / 60) + ":" + (resta % 60 < 10 ? "0" : "") + (resta % 60);
    }
    if (activo && !ligero) vinilo.angle += 90 * elapsed * velocidad;
    if (cargando()) vinilo.angle += 180 * Math.min(elapsed, 0.05);
    if (girando) sonarGiro(elapsed);
    alRitmo(elapsed);
    actualizarFondo(elapsed);
    if (cara != null) cara.angle = vinilo.angle;

    tiempoAnim += elapsed;
    cargarFila(elapsed);
    var destino:Float = oculta ? 1 : 0;
    if (avance != destino) {
        avance += (destino - avance) * Math.min(1, elapsed * 10);
        if (Math.abs(destino - avance) < 0.005) avance = destino;
        acomodar();
    }
    if (activo && vis == null && !ligero) { abotMostrar(); subirCapa(); }
    // si no se puede leer el audio, las barras golpean con el beat
    if (activo && vis != null && !visReal) {
        var pos:Float = beatEn(FlxG.sound.music.time);
        var fuerza:Float = Math.min(1, (pos - Math.floor(pos)) * 2);
        var inicio:Array<Int> = [4, 3, 1, 0, 1, 2, 3];
        for (i in 0...7) {
            var anim:Dynamic = vis.members[i].animation.curAnim;
            anim.curFrame = Std.int(Math.round(inicio[i] + (5 - inicio[i]) * fuerza));
        }
    }

    for (b in botones) {
        if (b.t <= 0) continue;
        b.t -= elapsed;
        var apagado:Bool = (b.id == "vocals" && !conVoces) || (b.id == "inst" && !conInst);
        if (b.t <= 0) b.spr.animation.play(apagado ? "normNo" : "norm");
    }

    var toco:Bool = cargando();
    if (!toco) for (t in FlxG.touches.list) {
        if (t != null) { toco = true; puntero(t.x, t.y, t.justPressed, t.pressed, t.justReleased); break; }
    }
    if (!toco) puntero(FlxG.mouse.x, FlxG.mouse.y, FlxG.mouse.justPressed, FlxG.mouse.pressed, FlxG.mouse.justReleased);
    // el primer frame solo pone la pantalla de carga
    if (camCarga != null || !cargando()) cargarPasos();
    if (vigilarCarga()) return;
    atenuar(elapsed);
    moverBarras();
}

function onDestroy():Void {
    dejarDeEscuchar();
    FlxG.drawFramerate = fpsAntes;
    devolverGlobales();
    FlxG.camera.zoom = 1;
    FlxG.autoPause = pausaAuto;
}
