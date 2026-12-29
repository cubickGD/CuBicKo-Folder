// OstState.hx v6.41 — reproductor de OST (1280x720). Va en scripts/states/
// Textos en lang/cbk_en|es|pt.lang (idioma del CBK HUD Editor, ingles por defecto)
// Imagenes en images/ost/. Secciones: data/weeks/freeplay/  Canciones: data/weeks/
import funkin.FunkinAssets;
import funkin.Mods;
import haxe.Json;
import sys.io.File;
import openfl.media.Sound;
import openfl.text.TextField;
import StringTools;
import Reflect;
import sys.FileSystem;
import Sys;
import haxe.Log;
import lime.media.AudioBuffer;
import flixel.FlxCamera;
import funkin.data.NoteSkin;
import funkin.utils.NoteUtil;
import funkin.objects.note.Note;
import funkin.objects.note.StrumNote;
import funkin.data.ClientPrefs;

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
var conImagen:Bool = false;   // images/ost/ostBG.png
var modOriginal:String = "";
var pausaAuto:Bool = true;    // como estaba antes de entrar
var imagenSec:FlxSprite;
var iconos:Array<Dynamic> = [];
var botones:Array<Dynamic> = [];
var stereo:FlxSprite = null;   // fondo del A-Bot
// visualizador propio: un analizador por cada pista (instrumental y voces)
var N_BARRAS:Int = 28;
var visPistas:Array<Dynamic> = [];    // {snd, canal, an}
var barrasVis:Array<FlxSprite> = [];
var topesVis:Array<FlxSprite> = [];
var barrasArriba:Array<FlxSprite> = [];   // capa degradada con el color del enemigo
// visualizador de pantalla completa (solo con la lista escondida)
var fondoBarras:Array<FlxSprite> = [];
var fondoArriba:Array<FlxSprite> = [];
var fondoTopes:Array<FlxSprite> = [];
var COLOR_PICO:Int = 0xFFFFFFFF;
// ---- Icono segun "Change Character" ----
var iconoEvento:String = "";      // "" = el icono de la cancion
var personajeEvento:String = "";
var barraProg:FlxSprite = null;   // avance de la cancion
var iconoCambios:Array<Dynamic> = [];   // {t, nombre} del rival
var iconoEventos:Dynamic = null;        // eventos de los que salio la lista
var chartListo:Bool = false;      // ya se leyo el chart de la cancion que carga
var tipoVis:Int = 0;          // 0 = barras, 1 = espejo, 2 = circulo (se guarda en saves/ost.sol)
var picosAbajo:Array<FlxSprite> = [];       // segundo pico del modo espejo
var fondoPicosAbajo:Array<FlxSprite> = [];
var colorAntes:Array<Int> = [0xFF5CFF4A, 0xFF4AFFFF];    // [enemigo, jugador]
var colorNuevo:Array<Int> = [0xFF5CFF4A, 0xFF4AFFFF];
var mezcla:Float = 1.0;
var claveColor:String = "";
var visAltos:Array<Float> = [];       // altura que se ve (suavizada)
var visMeta:Array<Float> = [];        // altura medida
var visTopes:Array<Float> = [];
var visReloj:Float = 0;
var visBaseX:Float = 0;
var visBaseY:Float = 0;
var relojSync:Float = 0;
var sel:Int = 0;
var sonando:Int = -1;    // posicion dentro de cola
var pausado:Bool = false;
var auto:Bool = false;
var robotAuto:Bool = false;
var voces:Array<Dynamic> = [];
var aviso:String = "";
var errJson:String = "";   // por que fallo el ultimo json
var iFila:Int = 0;         // siguiente cancion de la lista por mostrar
var relojFila:Float = 0.0;
var conVoces:Bool = true;
var conInst:Bool = true;
var velocidad:Float = 1.0;
var modo:String = "SEEK";       // hongo: SEEK (saltar 10 s), SONG (cambiar cancion) o SPEED (velocidad)
var terminada:Bool = false;  // la cancion llego al final
var capa:Array<Dynamic> = [];   // dibujo del menu abierto
var zonas:Array<Dynamic> = [];  // lo que se puede tocar en esa capa
var vista:String = "";          // "" cerrado, "mas", "secciones", "buscar"
var busqueda:String = "";
var hallados:Array<Dynamic> = [];  // {c, lista, i}
var pagBusca:Int = 0;
var campo:TextField = null;    // campo invisible: abre el teclado del celular
var teclasSonido:Array<Dynamic> = null;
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
var golpe:Float = 0.0;       // zoom de la camara (fondo)
var golpeHud:Float = 0.0;    // zoom del HUD
var camHUD:FlxCamera = null; // todo menos el fondo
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
var bpmMapa:Dynamic = null;   // mapa del que sale el numero en pantalla
var bpmVisto:Float = 0.0;     // numero que se esta mostrando
var bpmSale:Float = 0.0;      // desde donde empezo el cambio
var bpmMeta:Float = 0.0;      // BPM real en este momento
var bpmPaso:Float = 1.0;      // 0..1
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
var ultimaResta:Int = -1;
var chartActual:Dynamic = null;   // chart de la cancion cargada

// ---- Strums a los lados (solo con el tocadisco al centro) ----
var strums:Array<StrumNote> = [];    // 0-3 enemigo (izquierda), 4-7 jugador (derecha)
var strumVivas:Array<Dynamic> = [];  // notas en pantalla
var capaColas:FlxSpriteGroup = null;
var capaFlechas:FlxSpriteGroup = null;
var capaCabezas:FlxSpriteGroup = null;
var strumLista:Array<Dynamic> = [];  // {t, largo, col}
var strumChart:Dynamic = null;
var strumDesde:Int = 0;
var strumAntes:Float = 0.0;
var strumLineas:Int = 2;             // 2 normales; 3 o 4 si el chart trae strums extra (8-11, 12-15)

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

var instrucsccions:FlxText; // para decirle al usuario que hace cada cosa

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
    volverTxt.y = 678 - 38 * avance;   // que no lo tape el contador de FPS
    aplicarOpacidad();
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
    botones.push({id: id, spr: animado("buttons/" + archivo, x, y, 1, anims), pad: null, t: 0.0});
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

// el contador sube o baja poco a poco cuando la cancion cambia de BPM
function actualizarBpm(elapsed:Float):Void {
    if (bpmTxt == null || sonando < 0 || cargando() || mapaBpm.length == 0 || FlxG.sound.music == null) return;
    var t:Float = girando ? giroMeta : FlxG.sound.music.time;
    var i:Int = mapaBpm.length - 1;
    while (i > 0 && mapaBpm[i].t > t) i--;
    var real:Float = mapaBpm[i].bpm;
    if (bpmMapa != mapaBpm) {   // cancion nueva: sin animacion
        bpmMapa = mapaBpm;
        bpmVisto = bpmSale = bpmMeta = real;
        bpmPaso = 1;
    } else if (real != bpmMeta) {
        bpmSale = bpmVisto;
        bpmMeta = real;
        bpmPaso = 0;
    }
    bpmPaso = Math.min(1, bpmPaso + elapsed / 0.8);   // 0.8 segundos por cambio
    bpmVisto = bpmSale + (bpmMeta - bpmSale) * bpmPaso;
    bpmTxt.text = "BPM: " + (bpmPaso < 1 ? Math.round(bpmVisto) : bpmMeta);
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

function nuevaBarra(degradado:Bool):FlxSprite {
    var b:FlxSprite = new FlxSprite();
    if (degradado) {
        // blanco que se desvanece hacia abajo: al tenirlo se funde con el color de la base
        b.makeGraphic(1, 64, 0x00000000, true);
        for (y in 0...64) b.pixels.setPixel32(0, y, (Std.int(255 * (63 - y) / 63) << 24) | 0xFFFFFF);
        b.dirty = true;
        b.antialiasing = false;
    } else b.makeGraphic(1, 1, 0xFFFFFFFF);
    return b;
}

// se crea antes del panel y la mesa para que quede detras de todo
function crearVisFondo():Void {
    fondoBarras = []; fondoArriba = []; fondoTopes = []; fondoPicosAbajo = [];
    for (i in 0...N_BARRAS) {
        for (lista in [fondoBarras, fondoArriba, fondoTopes, fondoPicosAbajo]) {
            var b:FlxSprite = nuevaBarra(lista == fondoArriba);
            b.visible = false;
            b.cameras = [FlxG.camera];
            add(b);
            lista.push(b);
        }
    }
}

// llena la pantalla sin deformar la imagen: lo que sobra se recorta por igual
function ponerImagenFondo():Void {
    conImagen = false;
    try {
        var g:Dynamic = Paths.image("ost/ostBG");
        if (g == null) { registrar("[OST] falta images/ost/ostBG.png"); return; }
        fondo.loadGraphic(g);
        var k:Float = Math.max(FlxG.width / fondo.frameWidth, FlxG.height / fondo.frameHeight);
        fondo.scale.set(k, k);
        fondo.updateHitbox();
        fondo.setPosition((FlxG.width - fondo.width) / 2, (FlxG.height - fondo.height) / 2);
        fondo.antialiasing = true;
        conImagen = true;
    } catch(e:Dynamic) { registrar("[OST] fondo: " + Std.string(e)); }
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
    visBaseX = stereo.offset.x;
    visBaseY = stereo.offset.y;
    barrasVis = []; barrasArriba = []; topesVis = []; picosAbajo = []; visAltos = []; visMeta = []; visTopes = [];
    claveColor = "";
    for (i in 0...N_BARRAS) {
        for (lista in [barrasVis, barrasArriba, topesVis, picosAbajo]) {
            var b:FlxSprite = nuevaBarra(lista == barrasArriba);
            b.visible = false;
            add(b);
            lista.push(b);
        }
        visAltos.push(0.0); visMeta.push(0.0); visTopes.push(0.0);
    }
}

// color del icono de un personaje (se guarda para no volver a leerlo)
function colorDe(icono:String, mod:String, reserva:Int):Int {
    var nombre:String = mod + "/" + icono;
    var guardado:Dynamic = colores.get(nombre);
    if (guardado != null) return guardado;
    var res:Int = reserva;
    usarMod(mod);
    try {
        var ic:Dynamic = new HealthIcon(icono);
        res = colorIcono(ic, nombre, reserva);
        ic.destroy();
    } catch(e:Dynamic) { colores.set(nombre, reserva); }
    soltarMod(modOriginal);
    return res;
}

// icono del jugador: el "healthicon" del player1 del chart
function iconoJugador(personaje:String):String {
    for (r in raices()) {
        for (sub in ["/characters/", "/data/characters/"]) {
            var j:Dynamic = leerJson(r.ruta + sub + personaje + ".json");
            if (j == null) continue;
            if (j.healthicon != null) return Std.string(j.healthicon);
            if (j.healthIcon != null) return Std.string(j.healthIcon);
        }
    }
    return personaje;
}

function mezclar(a:Int, b:Int, k:Float):Int {
    var r:Int = Std.int(((a >> 16) & 255) * (1 - k) + ((b >> 16) & 255) * k);
    var g:Int = Std.int(((a >> 8) & 255) * (1 - k) + ((b >> 8) & 255) * k);
    var z:Int = Std.int((a & 255) * (1 - k) + (b & 255) * k);
    return 0xFF000000 | (r << 16) | (g << 8) | z;
}

// sin cancion va pasando por las de la lista; con cancion usa la suya
function colorearBarras(dt:Float):Void {
    var c:Dynamic = actual;
    if (c == null && canciones.length > 0) c = canciones[Std.int(tiempoAnim / 2.5) % canciones.length];
    if (c != null) {
        var chart:Dynamic = actual != null ? chartActual : null;
        var p1:String = (chart != null && chart.player1 != null) ? Std.string(chart.player1) : "bf";
        var nueva:String = c.mod + "/" + c.id + "/" + p1;
        if (nueva != claveColor) {
            claveColor = nueva;
            colorAntes = [mezclar(colorAntes[0], colorNuevo[0], mezcla), mezclar(colorAntes[1], colorNuevo[1], mezcla)];
            colorNuevo = [colorDe(c.icono, c.mod, c.color), colorDe(iconoJugador(p1), c.mod, 0xFF31B0D1)];
            mezcla = 0;
        }
    }
    mezcla = Math.min(1, mezcla + dt * 2);
    var arriba:Int = mezclar(colorAntes[0], colorNuevo[0], mezcla);
    var abajo:Int = mezclar(colorAntes[1], colorNuevo[1], mezcla);
    for (i in 0...barrasVis.length) {
        barrasVis[i].color = abajo;
        barrasArriba[i].color = arriba;
        topesVis[i].color = COLOR_PICO;
        fondoBarras[i].color = abajo;
        fondoArriba[i].color = arriba;
        fondoTopes[i].color = COLOR_PICO;
        picosAbajo[i].color = COLOR_PICO;
        fondoPicosAbajo[i].color = COLOR_PICO;
    }
}

// se sueltan los analizadores (al saltar, pausar o cambiar el canal de audio)
function abotSoltar():Void {
    visPistas = [];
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

// canal de audio con datos en memoria, o null (sin datos el analizador cierra el juego)
function canalDe(snd:Dynamic):Dynamic {
    if (!hayDatos(snd)) return null;
    return Reflect.getProperty(snd, "_channel");
}

// niveles 0..1 de una pista; el analizador se rehace si el canal cambio
function nivelesDe(snd:Dynamic, meta:Array<Float>):Bool {
    var canal:Dynamic = canalDe(snd);
    if (canal == null) return false;
    var p:Dynamic = null;
    for (q in visPistas) if (q.snd == snd) p = q;
    if (p == null) { p = {snd: snd, canal: null, an: null}; visPistas.push(p); }
    try {
        if (p.canal != canal) {
            p.canal = canal;
            var cls:Dynamic = Type.resolveClass("extensions.funkinvis.SpectralAnalyzerEx");
            p.an = Type.createInstance(cls, [Reflect.getProperty(canal, "__audioSource"), N_BARRAS, 1.0, 30]);
            Reflect.setProperty(Reflect.getProperty(p.an, "audioClip"), "trackedSource", snd);
            Reflect.setProperty(p.an, "minDb", -65);
            Reflect.setProperty(p.an, "maxDb", -25);
            Reflect.setProperty(p.an, "minFreq", 30);
            Reflect.setProperty(p.an, "maxFreq", 16000);
            Reflect.setProperty(p.an, "fftN", 1024);
        }
        if (p.an == null) return false;
        var niveles:Array<Dynamic> = p.an.getLevels();
        var total:Int = Std.int(Math.min(N_BARRAS, niveles.length));
        for (i in 0...total) if (niveles[i].value > meta[i]) meta[i] = niveles[i].value;
        return total > 0;
    } catch(e:Dynamic) {
        p.an = null;   // no se reintenta hasta que cambie el canal
        registrar("[OST] visualizador: " + Std.string(e));
    }
    return false;
}

// mide instrumental + voces; la pista silenciada no cuenta
function medirAudio():Void {
    var meta:Array<Float> = [];
    for (i in 0...N_BARRAS) meta.push(0.0);
    var activo:Bool = sonando >= 0 && !pausado && !girando && FlxG.sound.music != null && FlxG.sound.music.playing;
    if (activo && !FlxG.sound.muted && FlxG.sound.volume > 0) {
        var oidas:Array<Dynamic> = [];
        if (conInst) oidas.push(FlxG.sound.music);
        if (conVoces) for (v in voces) if (v.playing) oidas.push(v);
        var leido:Bool = false;
        for (snd in oidas) if (nivelesDe(snd, meta)) leido = true;
        // si no se puede leer el audio, las barras golpean con el beat
        if (!leido && oidas.length > 0) {
            var pos:Float = beatEn(FlxG.sound.music.time);
            var caida:Float = 1 - (pos - Math.floor(pos));
            for (i in 0...N_BARRAS) meta[i] = caida * (0.35 + 0.5 * Math.abs(Math.sin(i * 0.7 + Math.floor(pos))));
        }
    }
    visMeta = meta;
}

// se mide a 30 por segundo y se dibuja cada frame: sube rapido y baja suave
function moverBarras(elapsed:Float):Void {
    if (stereo == null) return;
    var dt:Float = Math.min(elapsed, 0.05);
    if (!ligero) {
        visReloj += dt;
        if (visReloj >= 1 / 30) { visReloj = 0; medirAudio(); }
    }
    var sw:Float = stereo.width;
    var sh:Float = stereo.height;
    var paso:Float = sw * 0.86 / N_BARRAS;
    var base:Float = stereo.y + sh * 0.86 - (stereo.offset.y - visBaseY);
    var x0:Float = stereo.x + sw * 0.07 - (stereo.offset.x - visBaseX);
    var libre:Bool = actual == null && !cargando();
    colorearBarras(dt);
    for (i in 0...barrasVis.length) {
        var meta:Float = ligero ? 0.0 : visMeta[i];
        // sin cancion las barras juegan solas
        if (libre && !ligero)
            meta = 0.12 + 0.8 * Math.abs(Math.sin(tiempoAnim * 2.6 + i * 0.45) * Math.sin(tiempoAnim * 1.3 - i * 0.23));
        var vel:Float = meta > visAltos[i] ? 28 : 9;
        visAltos[i] += (meta - visAltos[i]) * (1 - Math.exp(-vel * dt));
        visTopes[i] = Math.max(visAltos[i], visTopes[i] - dt * 0.7);
    }
    // monitor del tocadisco
    dibujarVis([barrasVis, barrasArriba, topesVis, picosAbajo], x0, base, sw * 0.86, sh * 0.72,
        2, opaco * (1 - avance), opaco * (1 - avance), stereo.cameras);
    // pantalla completa (lista escondida); suave para que se vean las notas
    dibujarVis([fondoBarras, fondoArriba, fondoTopes, fondoPicosAbajo], 0, FlxG.height, FlxG.width, FlxG.height * (tipoVis == 2 ? 0.85 : 0.6),
        5, 0.35 * avance, 0.8 * avance, [FlxG.camera]);
}

// deja la pieza en su forma recta (el circulo cambia origen y angulo)
function recta(s:FlxSprite, x:Float, y:Float, w:Float, h:Float):Void {
    s.angle = 0;
    s.scale.set(w, h / s.frameHeight);
    s.updateHitbox();
    s.setPosition(x, y);
}

// pone el centro de la pieza a "dist" del centro, mirando hacia afuera
function radial(s:FlxSprite, cx:Float, cy:Float, grados:Float, dist:Float, w:Float, h:Float):Void {
    var rad:Float = grados * Math.PI / 180;
    s.scale.set(w, h / s.frameHeight);
    s.origin.set(s.frameWidth / 2, s.frameHeight / 2);
    s.offset.set(0, 0);
    s.angle = grados + 90;
    s.setPosition(cx + Math.cos(rad) * dist - s.frameWidth / 2, cy + Math.sin(rad) * dist - s.frameHeight / 2);
}

// dibuja el visualizador dentro del area (x0 = izquierda, base = abajo)
function dibujarVis(piezas:Array<Dynamic>, x0:Float, base:Float, ancho:Float, altoMax:Float, grosor:Float, alfa:Float, alfaPico:Float, cams:Dynamic):Void {
    var paso:Float = ancho / N_BARRAS;
    var medio:Float = base - altoMax / 2;
    var cx:Float = x0 + ancho / 2;
    var radio:Float = altoMax * 0.24;
    var anchoCirculo:Float = 2 * Math.PI * radio / N_BARRAS * 0.65;
    for (i in 0...N_BARRAS) {
        var b:FlxSprite = piezas[0][i];
        var a:FlxSprite = piezas[1][i];
        var t:FlxSprite = piezas[2][i];
        var u:FlxSprite = piezas[3][i];
        if (alfa <= 0.01 && alfaPico <= 0.01) {   // juego de barras oculto: nada que calcular
            b.visible = false; a.visible = false; t.visible = false; u.visible = false;
            continue;
        }
        var largo:Float = altoMax * visAltos[i];
        var pico:Float = altoMax * visTopes[i];
        if (tipoVis == 2) { largo *= 0.3; pico *= 0.3; }
        b.visible = alfa > 0.01 && largo >= 2;
        a.visible = b.visible;
        t.visible = alfaPico > 0.01 && pico >= 2;
        u.visible = tipoVis == 1 && t.visible;
        b.cameras = cams; a.cameras = cams; t.cameras = cams; u.cameras = cams;
        b.alpha = a.alpha = alfa;
        t.alpha = u.alpha = alfaPico;
        var x:Float = x0 + paso * (i + 0.14);
        var w:Float = paso * 0.72;
        if (tipoVis == 2) {   // circulo
            var grados:Float = -90 + 360 * i / N_BARRAS;
            if (b.visible) {
                radial(b, cx, medio, grados, radio + largo / 2, anchoCirculo, largo);
                radial(a, cx, medio, grados, radio + largo / 2, anchoCirculo, largo);
            }
            if (t.visible) radial(t, cx, medio, grados, radio + pico + grosor / 2, anchoCirculo, grosor);
        } else if (tipoVis == 1) {   // espejo: crece desde la mitad
            if (b.visible) {
                recta(b, x, medio - largo / 2, w, largo);
                recta(a, x, medio - largo / 2, w, largo / 2);
            }
            if (t.visible) {
                recta(t, x, medio - pico / 2 - grosor, w, grosor);
                recta(u, x, medio + pico / 2, w, grosor);
            }
        } else {   // barras
            if (b.visible) {
                recta(b, x, base - largo, w, largo);
                recta(a, x, base - largo, w, largo);
            }
            if (t.visible) recta(t, x, base - pico - grosor, w, grosor);
        }
    }
}

// cambia entre barras, espejo y circulo
function cambiarVis():Void {
    tipoVis = (tipoVis + 1) % 3;
    guardarAjustes();
}

function nombreVis():String
    return [tr("ost.vis_bars", "BARS"), tr("ost.vis_mirror", "MIRROR"), tr("ost.vis_circle", "CIRCLE")][tipoVis];

// las voces se separan del instrumental con los saltos y la velocidad: se corrigen
function sincronizarVoces(elapsed:Float):Void {
    relojSync += elapsed;
    if (relojSync < 1) return;
    relojSync = 0;
    var t:Float = FlxG.sound.music.time;
    for (v in voces) if (v.playing && t < v.length - 200 && Math.abs(v.time - t) > 80) v.time = t;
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
        if (ajustes.vis != null) tipoVis = Std.int(FlxMath.bound(ajustes.vis, 0, 2));
    }
    fpsAntes = FlxG.drawFramerate;
    aplicarFps();
    cargarLista();
    // FlxG.camera = fondo y visualizador; camHUD = todo lo demas
    camHUD = new FlxCamera();
    camHUD.bgColor = 0x00000000;
    FlxG.cameras.add(camHUD, false);
    FlxG.cameras.setDefaultDrawTarget(FlxG.camera, false);
    FlxG.cameras.setDefaultDrawTarget(camHUD, true);
    fondo = caja(0, 0, FlxG.width, FlxG.height, 0xFFFFFFFF);
    fondo.cameras = [FlxG.camera];
    ponerImagenFondo();
    fondo.color = fondoMeta;
    fondoFlash = caja(0, 0, FlxG.width, FlxG.height, 0xFFFFFFFF);   // debajo del panel y la mesa
    fondoFlash.alpha = 0;
    fondoFlash.cameras = [FlxG.camera];
    crearVisFondo();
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
    robotChico.animation.add("toOn", [2, 3, 4, 5, 6, 7, 0], 24, false);
    robotChico.animation.add("toOff", [8, 9, 10, 11, 12, 13, 14], 24, false);
    robotChico.setPosition(FlxG.width - robotChico.width - 8, FlxG.height - robotChico.height - 8);
    volverTxt = texto(12, 678, 220, 22, false);
    volverTxt.text = tr("ost.back", "< BACK");
    masTxt = texto(FlxG.width - 232, 10, 220, 24, true);
    masTxt.text = tr("ost.more_things", "+ MÁS COSAS");
    crearStrums();
    crearPads();
    var camBarra:FlxCamera = new FlxCamera();
    camBarra.bgColor = 0x00000000;
    FlxG.cameras.add(camBarra, false);
    barraProg = new FlxSprite().makeGraphic(1, 1, 0xFFFFFFFF);
    barraProg.origin.set(0, 0);
    barraProg.cameras = [camBarra];
    barraProg.visible = false;
    add(barraProg);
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

var holsisoyjarrey:String = 'Bienvenido al modo reproduccion o comoo vergas le llame cubick
Puedes usar Boton V para silenciar las voces y Boton I para silenciar el instrumental
Tambien las flechas de la izquierda y derecha para cambiar de cancion
Como A para reproducir y S para pausar
Y R para cambiar la velocidad de reproduccion
';// "Hola"; // cuando explote lo lleno

    instrucsccions = new FlxText(0,0, null, holsisoyjarrey);
    instrucsccions.setFormat(
        Paths.font("PhantomMuff.ttf"),
        12,
        FlxColor.WHITE,
        "left"
    );

    instrucsccions.borderStyle = FlxTextBorderStyle.OUTLINE;
    instrucsccions.borderColor = FlxColor.BLACK;
    instrucsccions.borderSize = 2;

    // instrucsccions.screenCenter();
    instrucsccions.alpha = 1;
    instrucsccions.visible = false;
    instrucsccions.cameras = [FlxG.camera];

    add(instrucsccions);

    if (instrucsccions != null) {
        // trace("creado"); 
        instrucsccions.setPosition( // x,y
            20,
            (FlxG.height - instrucsccions.height) / 2
        );
        instrucsccions.text = holsisoyjarrey;

    } else {
        // trace("verga de toro");
    }
     

}

// en el centro o en pequeño, el tocadisco queda a media opacidad si no se usa
function atenuar(elapsed:Float):Void {
    var x:Float = FlxG.mouse.x;
    var y:Float = FlxG.mouse.y;
    var apretado:Bool = FlxG.mouse.pressed;
    for (t in FlxG.touches.list) if (t != null) { x = t.x; y = t.y; apretado = t.pressed; break; }
    var usando:Bool = apretado && !oculta && tocado(mesaImg, x, y);
    if (apretado && oculta) for (b in botones) if (b.pad != null && tocado(b.pad, x, y)) usando = true;
    if (girando || cargando() || usando) quieto = 0;
    else quieto += elapsed;
    var meta:Float = (oculta && vista == "" && quieto > 2) ? 0.5 : 1;
    if (opaco == meta) { if (opaco == 1) return; }
    else opaco = meta > opaco ? Math.min(meta, opaco + elapsed * 4) : Math.max(meta, opaco - elapsed * 4);
    aplicarOpacidad();
}

function aplicarOpacidad():Void {
    var textosMesa:Array<Dynamic> = [nomTxt, autorTxt, tiempoTxt, bpmTxt, velTxt, modoTxt, giroTxt];
    for (m in mesa) {
        if (textosMesa.indexOf(m.o) != -1) m.o.alpha = 1;
        else m.o.alpha = opaco * (1 - avance);   // el tocadisco desaparece al centro
    }
    if (cara != null) cara.alpha = opaco + (1 - opaco) * avance;   // al centro no se apaga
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
    actualizarBpm(0);
    if (aviso != "") { nomTxt.text = tr("ost.load_failed", "COULD NOT LOAD"); autorTxt.text = aviso; }
    velTxt.text = "SPEED: " + velocidad + "x";
    modoTxt.text = "REMIX MODE: " + modo;
    actualizarRobot(auto);
    if (cargando()) refrescarCarga();
}

function actualizarRobot(nuevo:Bool):Void {
    if (robotAuto == nuevo) return;
    robotAuto = nuevo;
    robotChico.animation.play(nuevo ? "toOn" : "toOff", true);
}

function ponerCara():Void {
    if (cara != null) { remove(cara); cara.destroy(); cara = null; }
    var c:Dynamic = cargandoC != null ? cargandoC : (sonando >= 0 ? actual : null);
    if (c == null) return;
    if (cargandoC != null && !chartListo) return;   // nunca el icono de la lista mientras carga
    // el del evento o, si no hay, el del enemigo del chart (player2)
    var icono:String = iconoEvento;
    if (icono == "" && chartActual != null && chartActual.player2 != null) icono = iconoDe(Std.string(chartActual.player2), c.mod);
    if (icono == "") icono = c.icono;   // sin chart no hay otro
    usarMod(c.mod);
    cara = new HealthIcon(icono);
    soltarMod(modOriginal);
    add(cara);
    acomodarMesa();
    aplicarOpacidad();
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
    iconoEvento = "";
    personajeEvento = "";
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

    chartListo = false;
    // el chart va primero para que el icono del enemigo salga de una
    agregarPaso("Chart", function() { datos(c); chartListo = true; ponerCara(); });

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

// pasados 5 s reinicia la cancion; antes de eso va a la anterior
function anterior():Void {
    if (sonando >= 0 && FlxG.sound.music != null && FlxG.sound.music.time > 5000) {
        var seguir:Bool = !pausado;
        reiniciar();
        if (seguir) reproducir();
    } else otraCancion(-1);
}

function flechas(dir:Int):Void {
    if (modo == "SONG") {
        if (dir > 0) otraCancion(1); else anterior();
    } else if (modo == "SPEED") velocidad = FlxMath.bound(velocidad + 0.25 * dir, 0.5, 2.0);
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

function reiniciarZoom():Void {
    golpe = 0;
    golpeHud = 0;
    FlxG.camera.zoom = 1;
    if (camHUD != null) camHUD.zoom = 1;
}

function cambiarBeats():Void {
    beats = !beats;
    if (!beats) reiniciarZoom();
    guardarAjustes();
}

function aplicarFps():Void {
    FlxG.drawFramerate = ligero ? Std.int(Math.min(30, fpsAntes)) : fpsAntes;
}

function guardarAjustes():Void {
    try {
        if (!FileSystem.exists(Sys.getCwd() + "saves")) FileSystem.createDirectory(Sys.getCwd() + "saves");
        File.saveContent(rutaAjustes(), Json.stringify({beats: beats, ligero: ligero, repetir: repetir, vis: tipoVis}));
    } catch(e:Dynamic) { registrar("[OST] " + Std.string(e)); }
}

// coloca todo el tocadisco segun "corrido"
function acomodarMesa():Void {
    if (mesaImg == null) return;
    for (m in mesa) m.o.setPosition(m.x + corrido, m.y);
    // con la lista escondida los datos de la cancion suben al centro
    var textosMesa:Array<Dynamic> = [nomTxt, autorTxt, tiempoTxt, bpmTxt, velTxt, modoTxt, giroTxt];
    // todo medido desde el centro: la pantalla no siempre mide 1280 de ancho
    var cx:Float = FlxG.width / 2;
    var destinos:Array<Dynamic> = [[cx - 182, 98], [cx - 182, 130], [cx - 81, 154], [cx - 182, 212], [cx - 300, 212], [cx + 75, 212], [cx - 182, 270]];
    for (i in 0...textosMesa.length) {
        var o:Dynamic = textosMesa[i];
        if (o == null) continue;
        o.x += (destinos[i][0] - o.x) * avance;
        o.y += (destinos[i][1] - o.y) * avance;
    }
    if (cara != null) {
        // centrado por el frame: el offset propio del HealthIcon no lo desalinea
        // al centro se achica y sube encima del nombre
        var base:Float = (155 - 65 * avance) / cara.frameWidth;
        cara.scale.set(base, base);
        cara.offset.set(0, 0);
        cara.origin.set(cara.frameWidth / 2, cara.frameHeight / 2);
        cara.x = (789 + corrido) * (1 - avance) + FlxG.width / 2 * avance - cara.frameWidth / 2;
        cara.y = 305 * (1 - avance) + 50 * avance - cara.frameHeight / 2;
    }
    acomodarBotones();
}

// ---- Botones moviles: solo en pantalla completa, en lugar de los del tocadisco ----
// images/mobile controls/virtualpad/<nombre>.png (2 cuadros: normal | presionado)
function crearPads():Void {
    var mapa:Dynamic = {vocals: "v", inst: "i", slow: "left", play: "a", pause: "b", speed: "right", remix: "r"};
    for (b in botones) {
        var g:Dynamic = Paths.image("mobile controls/virtualpad/" + Reflect.field(mapa, b.id));
        if (g == null) continue;
        var s:FlxSprite = new FlxSprite();
        s.loadGraphic(g, true, Std.int(g.width / 2), Std.int(g.height));
        s.visible = false;
        add(s);
        b.pad = s;
    }
}

// fila centrada abajo
function acomodarBotones():Void {
    if (robotChico == null) return;
    var orden:Array<Dynamic> = [];
    for (id in ["vocals", "inst", "slow", "play", "pause", "speed", "remix"])
        for (b in botones) if (b.id == id && b.pad != null) orden.push(b);
    if (orden.length == 0) return;
    var hueco:Float = 10;
    // mismo margen a los dos lados (libra "< BACK" y el robot)
    var margen:Float = Math.max(130, FlxG.width - robotChico.x + 16);
    var fw:Float = orden[0].pad.frameWidth;
    var fh:Float = orden[0].pad.frameHeight;
    // como mucho 96 px de alto, para no tapar las flechas en downscroll
    var k:Float = Math.min(96 / fh, (FlxG.width - margen * 2 - hueco * (orden.length - 1)) / (fw * orden.length));
    var x:Float = (FlxG.width - (fw * k * orden.length + hueco * (orden.length - 1))) / 2;
    for (b in orden) {
        b.pad.scale.set(k, k);
        b.pad.updateHitbox();
        b.pad.setPosition(x, FlxG.height - 8 - fh * k);
        x += fw * k + hueco;
    }
}

function actualizarPads():Void {
    for (b in botones) {
        if (b.pad == null) continue;
        b.pad.visible = avance > 0.01;
        b.pad.alpha = avance;
        b.pad.animation.frameIndex = b.t > 0 ? 1 : 0;
        var apagado:Bool = (b.id == "vocals" && !conVoces) || (b.id == "inst" && !conInst);
        b.pad.color = apagado ? 0xFF777777 : 0xFFFFFFFF;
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
    ultimoBeat = -1;
    reiniciarZoom();
    ultimaResta = -1;
    fondoReiniciar();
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

function sumarGolpe(cam:Float, hud:Float):Void {
    if (!beats || ligero || !ClientPrefs.camZooms) return;
    golpe = Math.min(0.12, golpe + cam);
    golpeHud = Math.min(0.12, golpeHud + hud);
}

// "duracion, intensidad" (value1 = camara, value2 = HUD)
function sacudir(cam:FlxCamera, v:String):Void {
    if (!beats || ligero || !ClientPrefs.camZooms) return;
    var p:Array<String> = v.split(",");
    if (p.length < 2) return;
    var dur:Float = evNum(StringTools.trim(p[0]), 0);
    var fuerza:Float = evNum(StringTools.trim(p[1]), 0);
    if (dur > 0 && fuerza > 0 && cam != null) cam.shake(fuerza, dur);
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
            if (!rapido) sumarGolpe(evNum(e.a, 0.015), evNum(e.b, 0.03));
        case "screen shake":
            // value1 = camara, value2 = HUD
            if (!rapido) { sacudir(FlxG.camera, e.a); sacudir(camHUD, e.b); }
        case "add mult zoom":
            if (!rapido) sumarGolpe(0.015 * evNum(e.a, 1), 0.03 * evNum(e.a, 1));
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
    if (conImagen) {   // se aclara para que el dibujo se vea con cualquier color
        r = Std.int(r + (255 - r) * 0.35);
        g = Std.int(g + (255 - g) * 0.35);
        b = Std.int(b + (255 - b) * 0.35);
    }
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
                golpeHud = Math.max(golpeHud, Math.min(0.12, nuevo));
            }
        }
    }
    if (golpe > 0) {
        golpe = golpe < 0.001 ? 0 : golpe * Math.exp(-7 * elapsed);
        FlxG.camera.zoom = 1 + golpe;
    }
    if (golpeHud > 0) {
        golpeHud = golpeHud < 0.001 ? 0 : golpeHud * Math.exp(-7 * elapsed);
        if (camHUD != null) camHUD.zoom = 1 + golpeHud;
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
        case "remix": modo = modo == "SEEK" ? "SONG" : (modo == "SONG" ? "SPEED" : "SEEK");
    }
    b.spr.animation.play(anim);
    b.t = 0.15;
    ajustar();
    refrescar();
    if (b.id == "remix") entrar(modoTxt, 0, 22, 0);
    else if ((b.id == "speed" || b.id == "slow") && modo == "SPEED") entrar(velTxt, 0, 22, 0);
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
    if (cual == "secciones") { dibujarSecciones(); return; }
    if (cual == "buscar") { dibujarBusqueda(); return; }
    fondoCapa(0, 0, FlxG.width, FlxG.height, 0xFF000000, 0.9);
    letra(0, 30, FlxG.width, 40, tr("ost.more_things", "+ MÁS COSAS"));
    var filas:Array<Dynamic> = [
        ["vis", tr("ost.m_vis", "VISUALIZER: ") + nombreVis()],
        ["beats", tr("ost.m_beats", "SCREEN BEATS: ") + (beats ? "ON" : "OFF")],
        ["ligero", tr("ost.m_lite", "LITE MODE: ") + (ligero ? "ON" : "OFF")],
        ["repetir", tr("ost.m_repeat", "REPEAT: ") + (repetir ? "ON" : "OFF")],
        ["azar", tr("ost.m_random", "RANDOM SONG")],
        ["buscar", tr("ost.search", "SEARCH SONG")],
    ];
    for (i in 0...filas.length) opcion(filas[i][0], filas[i][1], cx - 390 + (i % 2) * 400, 100 + Math.floor(i / 2) * 58, 380, 50);
    opcion("cerrar", tr("ost.close", "CLOSE"), cx - 100, 650, 200, 50);
}

// ---- Buscador ----
function buscar():Void {
    hallados = [];
    var q:String = clave(busqueda);
    var vistos:Array<String> = [];
    for (l in todas) for (i in 0...l.canciones.length) {
        var c:Dynamic = l.canciones[i];
        var k:String = c.mod + "/" + clave(c.id);
        if (vistos.indexOf(k) != -1 || (q != "" && clave(c.id).indexOf(q) == -1)) continue;
        vistos.push(k);
        hallados.push({c: c, lista: l, i: i});
    }
}

function dibujarBusqueda():Void {
    var cx:Float = FlxG.width / 2;
    buscar();
    var paginas:Int = Std.int(Math.max(1, Math.ceil(hallados.length / 6)));
    pagBusca = (pagBusca + paginas) % paginas;
    fondoCapa(0, 0, FlxG.width, FlxG.height, 0xFF000000, 0.95);
    fondoCapa(cx - 500, 12, 800, 54, 0xFF222222, 1);
    letra(cx - 500, 22, 800, 30, busqueda == "" ? tr("ost.search_hint", "TAP TO TYPE A SONG NAME") : busqueda + "_");
    zonas.push({id: "teclado", x: cx - 500, y: 12, w: 800, h: 54});
    opcion("cerrar", tr("ost.close", "CLOSE"), cx + 310, 14, 190, 50);
    var ini:Int = pagBusca * 6;
    for (i in ini...Std.int(Math.min(hallados.length, ini + 6))) {
        var n:Int = i - ini;
        opcion("res" + i, hallados[i].c.id, cx - 500 + (n % 2) * 510, 78 + Math.floor(n / 2) * 58, 490, 50);
    }
    if (hallados.length == 0) letra(0, 130, FlxG.width, 28, tr("ost.no_results", "NO RESULTS"));
    if (paginas > 1) {
        opcion("busAntes", "<", cx - 200, 254, 100, 50);
        letra(cx - 90, 266, 180, 24, (pagBusca + 1) + "/" + paginas);
        opcion("busSig", ">", cx + 100, 254, 100, 50);
    }
}

// ---- Teclado del celular ----
function enfocar():Void {
    if (campo == null) {
        campo = new TextField();
        campo.type = "input";
        campo.maxChars = 30;
        campo.width = 200;
        campo.height = 30;
        campo.alpha = 0;
        campo.needsSoftKeyboard = true;
        campo.text = busqueda;
        FlxG.stage.addChild(campo);
        // para que los numeros y signos no cambien el volumen al escribir
        teclasSonido = [FlxG.sound.muteKeys, FlxG.sound.volumeUpKeys, FlxG.sound.volumeDownKeys];
        FlxG.sound.muteKeys = null;
        FlxG.sound.volumeUpKeys = null;
        FlxG.sound.volumeDownKeys = null;
    }
    FlxG.stage.focus = null;
    FlxG.stage.focus = campo;
    campo.setSelection(campo.text.length, campo.text.length);
    campo.requestSoftKeyboard();
}

function quitarCampo():Void {
    if (campo == null) return;
    FlxG.stage.focus = null;
    FlxG.stage.removeChild(campo);
    campo = null;
    FlxG.sound.muteKeys = teclasSonido[0];
    FlxG.sound.volumeUpKeys = teclasSonido[1];
    FlxG.sound.volumeDownKeys = teclasSonido[2];
}

// se revisa en cada frame lo escrito
function leerCampo():Void {
    if (vista != "buscar") { quitarCampo(); return; }
    if (campo == null) return;
    var t:String = StringTools.replace(StringTools.replace(campo.text, "\n", ""), "\r", "");
    if (t != busqueda) {
        busqueda = t;
        pagBusca = 0;
        abrir("buscar");
    }
    if (FlxG.keys.justPressed.ENTER && hallados.length > 0) irAResultado(0);
}

// va a la seccion de la cancion y la carga
function irAResultado(n:Int):Void {
    var r:Dynamic = hallados[n];
    if (r == null) return;
    cerrar();
    filtro = "*";
    listas = todas;
    listaIdx = listas.indexOf(r.lista);
    pagSec = 0;
    canciones = r.lista.canciones;
    sel = r.i;
    oculta = false;
    desliz = r.i * ALTO;
    armarLista();
    tocar(r.i, canciones);
    refrescar();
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
    if (StringTools.startsWith(id, "ir")) {
        var n:Int = Std.parseInt(id.substr(2));
        cerrar();
        cambiarLista(n - listaIdx);
        refrescar();
        return;
    }
    if (StringTools.startsWith(id, "res")) { irAResultado(Std.parseInt(id.substr(3))); return; }
    switch (id) {
        case "buscar": busqueda = ""; pagBusca = 0; abrir("buscar"); enfocar(); return;
        case "teclado": enfocar(); return;
        case "busAntes": pagBusca--; abrir("buscar"); enfocar(); return;
        case "busSig": pagBusca++; abrir("buscar"); enfocar(); return;
        case "filtroAntes": cambiarFiltro(-1); abrir("secciones"); return;
        case "filtroSig": cambiarFiltro(1); abrir("secciones"); return;
        case "secciones": abrir("secciones"); return;
        case "pagAntes": pagSec--; abrir("secciones"); return;
        case "pagSig": pagSec++; abrir("secciones"); return;
        case "cerrar": cerrarAnim(); return;
        case "salir": cerrar(); salir(); return;
        case "auto": auto = !auto;
        case "vis": cambiarVis();
        case "beats": cambiarBeats();
        case "repetir": cambiarRepetir();
        case "azar": cerrar(); alAzar(); return;
        case "ligero":
            ligero = !ligero;
            guardarAjustes();
            aplicarFps();
            abotSoltar();
        case "lista": oculta = !oculta; cerrar(); refrescar(); return;
        case "antes": anterior();
        case "despues": otraCancion(1);
        case "reiniciar": if (sonando >= 0) { tocar(sonando, cola); reproducir(); }
        case "normal": velocidad = 1.0; ajustar();
        case "secAntes": cambiarLista(-1);
        case "secDespues": cambiarLista(1);
    }
    refrescar();
    abrir("mas");
}

function salir():Void {
    if (saliendo) return;
    saliendo = true;
    if (barraProg != null) barraProg.visible = false;
    actualizarStrums();   // se ocultan al salir
    salidaT = 0.45;
    cerrarCarga();
    cerrar();
    parar();
    reiniciarZoom();
    for (e in entradas) if (e.o.offset != null) e.o.offset.set(e.ox, e.oy);
    entradas = [];
    var fuera:Array<Dynamic> = [];
    for (o in [panel, tituloTxt, flechaIzq, flechaDer, imagenSec].concat(nombres).concat(iconos)) fuera.push({o: o, dx: -340, dy: 0});
    for (m in mesa) fuera.push({o: m.o, dx: 0, dy: 720});
    if (cara != null) fuera.push({o: cara, dx: 0, dy: 720});
    for (b in botones) if (b.pad != null) fuera.push({o: b.pad, dx: 0, dy: 140});
    for (o in [volverTxt, robotChico]) fuera.push({o: o, dx: 0, dy: 140});
    fuera.push({o: masTxt, dx: 0, dy: -60});
    for (f in fuera) entradas.push({o: f.o, ox: f.o.offset.x, oy: f.o.offset.y, dx: f.dx, dy: f.dy, t: 0.0, sale: true});
}

function terminarSalida():Void {
    cerrarCarga();
    FlxG.drawFramerate = fpsAntes;
    FlxG.autoPause = pausaAuto;
    reiniciarZoom();
    cerrar();
    parar();
    devolverGlobales();
    Mods.currentModDirectory = modOriginal;
    FlxG.switchState(() -> new funkin.states.MainMenuState());   // vuelve por donde entro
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
    // en pantalla completa responden los botones moviles; si no, los del tocadisco
    for (b in botones) {
        var o:Dynamic = oculta ? b.pad : b.spr;
        if (o != null && tocado(o, x, y)) { accion(b); return; }
    }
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
    if (nuevo && vista == "" && sonando >= 0 && avance < 0.5 && sobreDisco(x, y)) { empezarGiro(x, y); return; }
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
    if (k.R) tecla("remix");     // SEEK, SONG o SPEED
    if (k.N) otraCancion(1);      // siguiente
    if (k.B) anterior();            // anterior
    if (k.Z) alAzar();            // al azar
    if (k.L) cambiarRepetir();    // repetir
    if (k.T) cambiarVis();        // tipo de visualizador
}

// hace lo mismo que tocar ese boton del tocadiscos
function tecla(id:String):Void {
    for (b in botones) if (b.id == id) { accion(b); return; }
}

// ---- Strums (siempre la skin de notas por defecto) ----
// linea 0 = enemigo, 1 = jugador, 2 = extra izquierda, 3 = extra derecha
function strumCentroX(col:Int):Float {
    var linea:Int = Std.int(col / 4);
    var tam:Float = 64;   // todos del mismo tamaño
    var fila:Float = linea > 1 ? 4 * tam + 8 : 0;   // los extra van hacia el centro
    var inicio:Float = (linea % 2 == 0) ? 16 + fila : FlxG.width - 16 - 4 * tam - fila;
    return inicio + tam / 2 + (col % 4) * tam;
}

function strumCentroY():Float
    return ClientPrefs.downScroll ? FlxG.height - 175 : 100;

function crearStrums():Void {
    capaColas = new FlxSpriteGroup();
    capaFlechas = new FlxSpriteGroup();
    capaCabezas = new FlxSpriteGroup();
    for (g in [capaColas, capaFlechas, capaCabezas]) add(g);
}

function achicar(s:Dynamic, tam:Float):Void {
    var k:Float = tam / Note.swagWidth;
    s.scale.set(s.scale.x * k, s.scale.y * k);
    s.updateHitbox();
}

function quitarPiezas(n:Dynamic):Void {
    if (n.o == null) return;
    if (n.o.cabeza != null) { capaCabezas.remove(n.o.cabeza, true); n.o.cabeza.destroy(); }
    for (s in [n.o.cuerpo, n.o.punta]) if (s != null) { capaColas.remove(s, true); s.destroy(); }
    var moldes:Array<Dynamic> = n.o.moldes;
    for (m in moldes) m.destroy();
    n.o = null;
}

function limpiarStrums():Void {
    for (n in strumVivas) quitarPiezas(n);
    strumVivas = [];
    for (f in strums) { capaFlechas.remove(f, true); f.destroy(); }
    strums = [];
    strumLista = [];
    strumChart = null;
}

// p: 0 = jugador, 1 = enemigo
function leerStrums():Void {
    limpiarStrums();
    strumChart = chartActual;
    strumDesde = 0;
    strumLineas = 2;
    if (chartActual == null) return;
    // psych_v1 y nmv2: 0-3 siempre es el jugador. Charts viejos: depende de mustHitSection
    var nuevo:Bool = chartActual.format == "psych_v1" || chartActual.format == "nmv2";
    var secciones:Array<Dynamic> = chartActual.notes;
    for (sec in secciones) {
        if (sec == null || sec.sectionNotes == null) continue;
        var notas:Array<Dynamic> = sec.sectionNotes;
        for (n in notas) {
            var dato:Int = Std.int(n[1]);
            if (dato < 0 || dato > 15) continue;
            var linea:Int = Std.int(dato / 4);
            if (linea < 2) {
                var jugador:Bool = linea == 0;
                if (!nuevo && sec.mustHitSection != true) jugador = !jugador;
                linea = jugador ? 1 : 0;
            } else if (linea + 1 > strumLineas) strumLineas = linea + 1;
            var largo:Float = n[2] != null ? n[2] : 0;
            strumLista.push({t: n[0] + ClientPrefs.noteOffset, largo: largo, col: (dato % 4) + linea * 4, o: null,
                gf: n[3] == "GF Sing" || (sec.gfSection == true && linea == (sec.mustHitSection == true ? 1 : 0))});
        }
    }
    strumLista.sort(function(a, b) return a.t > b.t ? 1 : (a.t < b.t ? -1 : 0));

    try {
        NoteUtil.noteskins.resize(0);
        for (p in 0...2) {
            NoteUtil.noteskins.push(new NoteSkin("default", 4, p));
        }
        for (col in 0...strumLineas * 4) {
            var p:Int = (col >= 4 && col < 8) ? 0 : 1;
            var f:StrumNote = new StrumNote(p, 0, 0, col % 4);
            f.skin = NoteUtil.getSkinFromID(p);
            f.texture = f.skin.noteTexture;
            f.reloadNote();
            f.playAnim("static", true);
            achicar(f, 64);
            f.setPosition(strumCentroX(col) - f.width / 2, strumCentroY() - f.height / 2);
            f.scrollFactor.set();
            capaFlechas.add(f);
            strums.push(f);
        }
    } catch(e:Dynamic) { registrar("[OST] strums: " + Std.string(e)); }
}

// ---- color de las flechas segun el personaje (Char-Based Note Colors) ----
// color de la barra de vida del json; si no lo trae, el del icono
function colorPersonaje(personaje:String, mod:String):Int {
    var clv:String = "hc:" + mod + "/" + personaje;
    var guardado:Dynamic = colores.get(clv);
    if (guardado != null) return guardado;
    var orden:Array<Dynamic> = [];
    for (r in raices()) if (r.mod == mod) orden.push(r);
    for (r in raices()) if (r.mod != mod) orden.push(r);
    var res:Dynamic = null;
    for (r in orden) {
        for (sub in ["/characters/", "/data/characters/"]) {
            var j:Dynamic = leerJson(r.ruta + sub + personaje + ".json");
            if (j == null) continue;
            var c:Dynamic = j.healthbar_colors != null ? j.healthbar_colors : j.healthbar_colour;
            if (c == null) c = j.healthbar_color;
            if (c != null && Std.string(c).charAt(0) == "[") res = 0xFF000000 | (Std.int(c[0]) << 16) | (Std.int(c[1]) << 8) | Std.int(c[2]);
            else if (c != null) res = Std.parseInt(Std.string(c));
            break;
        }
        if (res != null) break;
    }
    if (res == null) res = colorDe(iconoDe(personaje, mod), mod, 0xFFA1A1A1);
    colores.set(clv, res);
    return res;
}

// quien canta esa nota en ese momento (respeta "Change Character")
function personajeEn(n:Dynamic):String {
    var rol:String = n.gf ? "gf" : ((n.col >= 4 && n.col < 8) ? "bf" : "dad");
    var nombre:Dynamic = rol == "bf" ? chartActual.player1 : (rol == "dad" ? chartActual.player2 : chartActual.gfVersion);
    if (nombre == null) nombre = rol == "gf" ? "gf" : (rol == "bf" ? "bf" : "dad");
    for (e in fondoEv) {
        if (e.t > n.t) break;
        if (e.n != "change character" || e.b == "") continue;
        var q:String = e.a.toLowerCase();
        var cual:String = (q == "bf" || q == "boyfriend" || q == "0") ? "bf" : ((q == "gf" || q == "girlfriend" || q == "2") ? "gf" : "dad");
        if (cual == rol) nombre = e.b;
    }
    return Std.string(nombre);
}

function coloresNota(n:Dynamic):Array<Int> {
    var c:Int = colorPersonaje(personajeEn(n), actual.mod);
    var oscuro:Int = 0xFF000000 | ((((c >> 16) & 255) >> 1) << 16) | ((((c >> 8) & 255) >> 1) << 8) | ((c & 255) >> 1);
    return [c, 0xFFFFFFFF, oscuro];
}

// nombre de la animacion: "scroll" o "scroll0..3" segun la skin; si no existe ninguna, se crea
function animNota(molde:Dynamic, anim:String, col:Int):String {
    if (molde.animation.exists(anim)) return anim;
    if (molde.animation.exists(anim + col)) return anim + col;
    var color:String = ["purple", "blue", "green", "red"][col];
    var prefijo:String = anim == "scroll" ? color + "0" : color + (anim == "hold" ? " hold piece" : " hold end");
    if (anim == "holdend" && col == 0) prefijo = "pruple end hold";   // asi viene escrito en NOTE_assets
    molde.animation.addByPrefix(anim, prefijo, 24, true);
    return anim;
}

// Note crea la skin y sus animaciones, pero aqui no se dibuja sola:
// lo que se ve es un FlxSprite normal que copia su aspecto
function pieza(n:Dynamic, anim:String):FlxSprite {
    var molde:Note = new Note(n.t, n.col % 4, null, anim != "scroll", false, (n.col >= 4 && n.col < 8) ? 0 : 1);
    if (anim == "holdend") molde.isSustainEnd = true;
    n.o.moldes.push(molde);
    var cols:Array<Int> = null;
    try { cols = coloresNota(n); molde.setCustomColor(cols); }
    catch(e:Dynamic) { registrar("[OST] color: " + Std.string(e)); }
    var nombre:String = animNota(molde, anim, n.col % 4);
    molde.animation.play(nombre, true);
    // motores nuevos: el color no va en "shader" sino en rgbGraphics, y un FlxSprite no lo dibuja
    var rgb:Dynamic = Reflect.getProperty(molde, "rgbGraphics");
    var usaRgb:Bool = molde.shader == null && rgb != null;
    var s:Dynamic = usaRgb ? new StrumNote((n.col >= 4 && n.col < 8) ? 0 : 1, 0, 0, n.col % 4) : new FlxSprite();
    s.frames = molde.frames;
    s.animation.copyFrom(molde.animation);
    s.animation.play(nombre, true);
    if (usaRgb) {
        s.rgbGraphics.setColors(rgb.getColors());
        s.rgbGraphics.enabled = molde.rgbEnabled;
        if (cols != null) { s.rgbGraphics.setColors(cols); s.rgbGraphics.enabled = true; }
    } else s.shader = molde.shader;
    s.antialiasing = molde.antialiasing;
    s.scale.set(molde.scale.x, molde.scale.y);
    achicar(s, 64);
    if (anim != "scroll") s.flipY = ClientPrefs.downScroll;
    s.scrollFactor.set();
    return s;
}

function crearPiezas(n:Dynamic):Void {
    var o:Dynamic = {cabeza: null, cuerpo: null, punta: null, moldes: []};
    n.o = o;
    strumVivas.push(n);
    try {
        if (n.largo > 0) {
            o.cuerpo = pieza(n, "hold");
            o.punta = pieza(n, "holdend");
            capaColas.add(o.cuerpo);
            capaColas.add(o.punta);
        }
        o.cabeza = pieza(n, "scroll");
        capaCabezas.add(o.cabeza);
    } catch(e:Dynamic) { registrar("[OST] nota: " + Std.string(e)); }
}

function moverPiezas(n:Dynamic, t:Float, px:Float):Void {
    var o:Dynamic = n.o;
    var sentido:Float = ClientPrefs.downScroll ? -1 : 1;
    var x:Float = strumCentroX(n.col);
    var cy:Float = strumCentroY();
    if (o.cabeza != null) {
        o.cabeza.setPosition(x - o.cabeza.width / 2, cy + sentido * (n.t - t) * px - o.cabeza.height / 2);
        o.cabeza.visible = t < n.t;
        o.cabeza.alpha = avance;
    }
    if (o.cuerpo == null || o.punta == null) return;
    var desde:Float = (Math.max(t, n.t) - t) * px;
    var hasta:Float = (n.t + n.largo - t) * px;
    var largo:Float = Math.max(0, hasta - desde - o.punta.height);
    o.cuerpo.visible = t < n.t + n.largo && largo > 0;
    o.punta.visible = t < n.t + n.largo;
    o.cuerpo.scale.y = largo / o.cuerpo.frameHeight;
    o.cuerpo.updateHitbox();
    o.cuerpo.setPosition(x - o.cuerpo.width / 2, ClientPrefs.downScroll ? cy - desde - largo : cy + desde);
    o.punta.setPosition(x - o.punta.width / 2, ClientPrefs.downScroll ? cy - desde - largo - o.punta.height : cy + desde + largo);
    o.cuerpo.alpha = 0.6 * avance;
    o.punta.alpha = 0.6 * avance;
}

// la flecha toma el color de la nota que se "toca"
function pintarStrum(f:Dynamic, molde:Dynamic):Void {
    try { f.copyNoteColor(molde); }
    catch(e:Dynamic) {
        var rgb:Dynamic = Reflect.getProperty(molde, "rgbGraphics");
        if (rgb != null) f.rgbGraphics.setColors(rgb.getColors());
    }
}

// velocidad de scroll en el ms t, con los eventos "Change Scroll Speed"
// value1 = multiplicador de la velocidad del chart, value2 = segundos de transicion
function velScrollEn(t:Float):Float {
    var base:Float = chartActual != null && chartActual.speed != null ? chartActual.speed : 1.5;
    var desde:Float = base;
    var meta:Float = base;
    var inicio:Float = 0.0;
    var dur:Float = 0.0;
    for (e in fondoEv) {
        if (e.t > t) break;
        if (e.n != "change scroll speed") continue;
        // si la transicion anterior no habia terminado, se parte de donde iba
        var k:Float = dur > 0 ? Math.min(1, (e.t - inicio) / dur) : 1;
        desde = desde + (meta - desde) * k;
        meta = base * evNum(e.a, 1);
        dur = evNum(e.b, 0) * 1000;
        inicio = e.t;
    }
    var avanceVel:Float = dur > 0 ? Math.min(1, (t - inicio) / dur) : 1;
    return Math.max(0.1, desde + (meta - desde) * avanceVel);
}

// healthicon del personaje, buscando primero en el mod de la cancion
function iconoDe(personaje:String, mod:String):String {
    var orden:Array<Dynamic> = [];
    for (r in raices()) if (r.mod == mod) orden.push(r);
    for (r in raices()) if (r.mod != mod) orden.push(r);
    for (r in orden) for (sub in ["/characters/", "/data/characters/"]) {
        var j:Dynamic = leerJson(r.ruta + sub + personaje + ".json");
        if (j == null) continue;
        if (j.healthicon != null) return Std.string(j.healthicon);
        if (j.healthIcon != null) return Std.string(j.healthIcon);
    }
    return personaje;
}

// el icono sigue al enemigo segun los eventos "Change Character"
function armarIconos():Void {
    iconoEventos = fondoEv;
    iconoCambios = [];
    for (e in fondoEv) {
        if (e.n != "change character") continue;
        var quien:String = e.a.toLowerCase();
        if ((quien == "dad" || quien == "opponent" || quien == "1") && e.b != "") iconoCambios.push({t: e.t, nombre: e.b});
    }
}

function actualizarIcono():Void {
    if (sonando < 0 || cargando() || actual == null || FlxG.sound.music == null) return;
    var t:Float = girando ? giroMeta : FlxG.sound.music.time;
    if (iconoEventos != fondoEv) armarIconos();
    var nombre:String = "";
    for (c in iconoCambios) {
        if (c.t > t) break;
        nombre = c.nombre;
    }
    if (nombre == personajeEvento) return;
    personajeEvento = nombre;
    iconoEvento = nombre == "" ? "" : iconoDe(nombre, actual.mod);
    ponerCara();
}


function actualizarStrums():Void {
    if (capaFlechas == null) return;
    var ver:Bool = !saliendo && vista == "" && avance > 0.01 && sonando >= 0 && !cargando() && FlxG.sound.music != null;
    for (g in [capaColas, capaFlechas, capaCabezas]) g.visible = ver;
    if (!ver) return;
    if (strumChart != chartActual) leerStrums();
    var t:Float = girando ? giroMeta : FlxG.sound.music.time;
    // solo suenan las flechas si la cancion avanza sin saltos
    var avanza:Bool = (!pausado || girando) && t > strumAntes && t - strumAntes < 500;
    var antes:Float = strumAntes;
    strumAntes = t;
    var px:Float = 0.45 * velScrollEn(t);   // pixeles por milisegundo
    var hasta:Float = t + FlxG.height / px;
    if (strumDesde > strumLista.length) strumDesde = 0;
    while (strumDesde > 0 && strumLista[strumDesde - 1].t + strumLista[strumDesde - 1].largo + 120 >= t) strumDesde--;
    while (strumDesde < strumLista.length && strumLista[strumDesde].t + strumLista[strumDesde].largo + 120 < t) strumDesde++;

    var k:Int = strumVivas.length - 1;
    while (k >= 0) {
        var v:Dynamic = strumVivas[k];
        if (v.t > hasta || v.t + v.largo + 120 < t) {
            quitarPiezas(v);
            strumVivas.splice(k, 1);
        }
        k--;
    }
    var i:Int = strumDesde;
    while (i < strumLista.length && strumLista[i].t <= hasta) {
        var n:Dynamic = strumLista[i];
        i++;
        if (n.t + n.largo + 120 < t) continue;
        if (n.o == null) crearPiezas(n);
        moverPiezas(n, t, px);
        var f:StrumNote = strums[n.col];
        if (f == null || !avanza) continue;
        if (antes < n.t && t >= n.t) {
            f.playAnim("confirm", true);
            if (n.o.cabeza != null) pintarStrum(f, n.o.moldes[n.o.moldes.length - 1]);
            f.resetAnim = 0.15;
        } else if (t > n.t && t < n.t + n.largo) f.resetAnim = 0.1;
    }
    for (f in strums) f.alpha = avance;
}

function actualizarInstrucsccions():Void {
    if (instrucsccions == null) return;
    instrucsccions.visible = !saliendo && vista == "" && oculta && avance > 0.99
        && sonando >= 0 && cara != null && !cargando();
}

function onUpdate(elapsed:Float):Void {
    if (tiempoTxt == null) return;   // la pantalla no termino de crearse
    leerCampo();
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
    if (vista == "" && FlxG.keys.justPressed.S) elegir("buscar");
    if (vista == "") {
    if (FlxG.keys.justPressed.UP) mover(-1);
    if (FlxG.keys.justPressed.DOWN) mover(1);
    if (FlxG.keys.justPressed.ENTER) tocar(sel, canciones);
    if (FlxG.keys.justPressed.LEFT) { cambiarLista(-1); }
    if (FlxG.keys.justPressed.RIGHT) { cambiarLista(1); }
    teclasExtra();
    if (FlxG.mouse.wheel != 0) { desliz -= FlxG.mouse.wheel * ALTO; colocar(); }
    if (FlxG.keys.justPressed.SPACE) { if (pausado || actual == null) reproducir(); else pausar(); }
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
    if (barraProg != null) {
        var ver:Bool = sonando >= 0 && FlxG.sound.music != null && FlxG.sound.music.length > 0 && !cargando();
        barraProg.visible = ver;
        if (ver) {
            var pos:Float = girando ? giroMeta : FlxG.sound.music.time;
            barraProg.scale.set(FlxG.width * FlxMath.bound(pos / FlxG.sound.music.length, 0, 1), 5);
        }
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
    if (cara != null) cara.angle = avance < 0.5 ? vinilo.angle : 0;   // al centro no gira

    tiempoAnim += elapsed;
    cargarFila(elapsed);
    var destino:Float = oculta ? 1 : 0;
    if (avance != destino) {
        avance += (destino - avance) * Math.min(1, elapsed * 10);
        if (Math.abs(destino - avance) < 0.005) avance = destino;
        acomodar();
    }
    if (activo) sincronizarVoces(elapsed);

    for (b in botones) {
        if (b.t <= 0) continue;
        b.t -= elapsed;
        var apagado:Bool = (b.id == "vocals" && !conVoces) || (b.id == "inst" && !conInst);
        if (b.t <= 0) b.spr.animation.play(apagado ? "normNo" : "norm");
    }

    actualizarPads();

    var toco:Bool = cargando();
    if (!toco) for (t in FlxG.touches.list) {
        if (t != null) { toco = true; puntero(t.x, t.y, t.justPressed, t.pressed, t.justReleased); break; }
    }
    if (!toco) puntero(FlxG.mouse.x, FlxG.mouse.y, FlxG.mouse.justPressed, FlxG.mouse.pressed, FlxG.mouse.justReleased);
    // el primer frame solo pone la pantalla de carga
    if (camCarga != null || !cargando()) cargarPasos();
    actualizarStrums();
    actualizarInstrucsccions();
    actualizarIcono();
    actualizarBpm(elapsed);
    if (vigilarCarga()) return;
    atenuar(elapsed);
    moverBarras(elapsed);
}

function onDestroy():Void {
    quitarCampo();
    NoteUtil.noteskins.resize(0);
    dejarDeEscuchar();
    FlxG.drawFramerate = fpsAntes;
    devolverGlobales();
    reiniciarZoom();
    FlxG.autoPause = pausaAuto;
}
