// CBK_Core.hx v5.5.0 — script unico: nucleo + todos los modulos HUD (camera, cheer anim, combos, date and time,
// device image, disk, edges, error meter, health drain, modifiers, name song, progress bar, tps).
// Las preferencias se cargan una sola vez (loadSavedPreferences) y todos los modulos leen de cbkPrefs.
import StringTools;
import Reflect;
import Date;
import funkin.backend.Conductor;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.text.FlxText;
import flixel.math.FlxMath;
import flixel.util.FlxSave;
import flixel.util.FlxTimer;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.util.FlxStringUtil;
import funkin.data.Highscore;
import funkin.FunkinAssets;
import flixel.text.FlxTextFormat;
import haxe.Json;
import haxe.Unserializer;
import haxe.Timer;

#if sys
import Sys;
import sys.io.File;
import sys.FileSystem;
#end

// ---- Variables de los modulos (declaradas aqui para existir antes de cualquier llamada) ----
var stm_mc:Bool = false;             // interruptor: modcharts personalizados
var cbkAdded:Array<Dynamic> = [];
var cbkLangCode:String = "";
var cbkLangTable:Dynamic = {};
var st_botMsg:String = "";
var st_pracMsg:String = "";
var st_cMode:Int = -1;
var cbkFont:String = "";
var cam_flashSaved:Bool = false;
var cam_flashOrig:Dynamic = null;
var cam_hideNames:Array<String> = ["scoreTxt", "timeBar", "timeBarBG", "timeTxt", "botplayTxt", "judgementCounter", "songTxt"];
var cam_showNames:Array<String> = ["healthBarBG", "healthBar", "iconP1", "iconP2"];
var cam_hideObjs:Array<Dynamic> = null;
var cam_rescanT:Float = 0.0;
var cam_showObjs:Array<Dynamic> = null;
var cam_wasHiding:Bool = false;   // true = 'health only' estuvo activo (para devolver la HUD al apagarlo)
var cmb_on:Bool = false;
var cmb_colName:String = "disabled";
var cmb_lastMilestone:Int = 0;
var timezoneTxt:FlxText = null;
var dt_lastSec:Int = -1;
var dt_lastStr:String = "";
var dt_showTime:Bool = false;
var dt_showDate:Bool = false;
var dt_format:String = "24 Hours";
var dt_pos:String = "Center";
var dt_colName:String = "disabled";
var dev_spr:FlxSprite = null;
var dev_loaded:Bool = false;
var vinylExtra:FlxSprite = null;
var disk_path:String = "";
var disk_speed:Float = 90.0;
var disk_layoutKey:String = "";
var disk_ending:Bool = false;
var disk_on:Bool = false;
var disk_type:String = "vinyl";
var disk_mode:String = "BPM";
var disk_colName:String = "disabled";
var disk_namePos:String = "Top-Left";
var leftEdge:FlxSprite = null;
var rightEdge:FlxSprite = null;
var edge_key:String = "";
var em_on:Bool = false;
var em_pos:String = "Down";
var em_prec:String = "Normal";
var em_started:Bool = false;
var em_hudAppeared:Bool = false;
var em_lastHitNote:Dynamic = null;
var em_bg:FlxSprite = null;
var em_parts:Array<FlxSprite> = [];
var em_center:FlxSprite = null;
var em_pointer:FlxText = null;
var em_ms:FlxText = null;
var em_width:Float = 420;
var em_height:Float = 14;
var em_ratios:Array<Float> = [0.10, 0.12, 0.13, 0.30, 0.13, 0.12, 0.10];
var em_colors:Array<Int> = [0xFFFF0000, 0xFFFF6666, 0xFFFFFF33, 0xFF33FF33, 0xFFFFFF33, 0xFFFF6666, 0xFFFF0000];
var em_maxRange:Float = 100.0;
var em_keepW:Float = 0.70;
var em_hitW:Float = 0.30;
var em_lerpSpeed:Float = 12.0;
var em_avg:Float = 0.0;
var em_pointerX:Float = 0.0;
var botplayIndicator:FlxText = null;
var songTimeText:FlxText = null;
var songNameText:FlxText = null;
var ns_fullName:String = "";
var ns_lastTime:String = "";
var ns_layoutKey:String = "";
var ns_ending:Bool = false;
var ns_lastBot:Bool = false;
var ns_show:Bool = false;
var ns_pos:String = "Top-Left";
var ns_colName:String = "disabled";
var ns_vinyl:Bool = false;
var screenTimeBarBg:FlxSprite = null;
var screenTimeBarFill:FlxSprite = null;
var pb_layoutKey:String = "";
var pb_lastRatio:Float = -1.0;
var pb_ending:Bool = false;
var pb_thick:Int = 18;
var pb_on:Bool = false;
var pb_pos:String = "Top";
var pb_colName:String = "disabled";
var cbkSlowAcc:Float = 0.0;
var cbkOtherPasses:Int = 0;
var tpsTxt:FlxText = null;
var tps_stamps:Array<Float> = [];
var tps_cur:Int = 0;
var tps_max:Int = 0;
var tps_lastShown:String = "";
var tps_lastTap:Float = -1.0;
var tps_lastCombo:Int = 0;
var tps_lastHits:Int = 0;
var tps_callbackUsed:Bool = false;
var tps_on:Bool = false;
var tps_pos:String = "Left";
var tps_colName:String = "disabled";
var hd_prev:Float = -1.0;
var hd_ourFrame:Float = 0.0;
var hd_oppFlag:Bool = false;
var hd_plyFlag:Bool = false;
var hd_lastMisses:Float = 0.0;
var hd_hits:Int = 0;
var hd_external:Bool = false;
var hd_quiet:Int = 0;
var mod_perfWarned:Bool = false;
var mod_perfDrainBase:Float = 0.04;     // vida (0 a 2) por segundo al empezar a bajar del porcentaje
var mod_perfDrainMax:Float = 0.60;      // tope del drenaje por segundo
var mod_perfRampSecs:Float = 40.0;      // segundos bajo el porcentaje hasta llegar al tope
var mod_perfBelowTime:Float = 0.0;      // tiempo acumulado bajo el porcentaje (sube el drenaje)
var mod_multStep:Int = 100;   // notas seguidas necesarias para subir un nivel
var mod_multTxt:Dynamic = null;
var mod_multPop:Float = 0.0;   // rebote al subir de nivel
var mod_multLast:Float = 0.0;
var mod_multInit:Bool = false;
var mod_multShown:Int = 0;
var sh_active:Bool = false;
var sh_score:Int = 0;
var sh_sicks:Int = 0;
var sh_goods:Int = 0;
var sh_bads:Int = 0;
var sh_shits:Int = 0;
var sh_misses:Int = 0;
var sh_played:Int = 0;        // notas jugadas (aciertos + fallos)
var sh_mod:Float = 0.0;       // suma del peso de precision de cada acierto
var sh_combo:Int = 0;
var sh_earn:Float = 0.0;      // puntos base ganados desde el ultimo frame (los consume el multiplicador)
var sh_lastHit:Dynamic = null;
var sh_lastMiss:Dynamic = null;
var sh_txt:Dynamic = null;
var sh_key:String = "";
var mod_healCount:Int = 0;
var mod2_lastHp:Float = -1.0;
var mod2_freeLeft:Int = 0;
var mod3_secondUsed:Bool = false;
var mod3_hwBase:Float = -1.0;
var cbkHudOffOverlay:Bool = false;   // true = se apago por un elemento a pantalla completa (reversible)
var cbkOverlayGone:Int = 0;
var ab_vis:Dynamic = null;
var ab_bg:Dynamic = null;
var ab_on:Bool = false;
var ab_started:Bool = false;
var ab_failed:Bool = false;
var ab_shown:Int = -1;                       // ultimo estado aplicado (1 visible / 0 oculto): evita repetir trabajo
var ab_frames:Array<Int> = [5, 4, 3, 2, 1, 0, 1, 2, 3, 4, 5];
var ab_shift:Int = 0;                        // la ola de espera gira con un indice, sin mover el array
var ab_tick:Float = 0.0;
var ab_int:Float = 1.0;                      // intensidad del visualizador (1.0 = normal)
var ab_rate:Float = 0.0;                     // segundos entre actualizaciones (0 = cada fotograma)
var ab_acc:Float = 0.0;
var ab_lastSet:Array<Int> = [];              // ultimo frame que puse yo en cada barra (evita reescalar dos veces)
var ab_natOk:Bool = false;                   // posiciones originales de las barras ya capturadas
var ab_natX:Array<Float> = [];               // posicion original (sin escalar) de cada barra
var ab_natY:Array<Float> = [];
var ab_natW:Array<Float> = [];
var ab_natH:Array<Float> = [];

var perf_frame:Float = 0.0166;
var perf_low:Bool = false;
var perf_hudAcc:Float = 0.0;
var perf_hudStep:Float = 0.0;
var perf_hudTick:Bool = true;

// ---- Caches de rendimiento ----
var fr_bot:Bool = false;          // botplay / practica: se leen una vez por frame
var fr_prac:Bool = false;
var cbkDirCache:String = "";
var cbkLangNow:String = "";       // idioma elegido (se recalcula al cambiar preferencias)
var cbkLayerT:Float = 0.0;
var em_posT:Float = 0.0;
var em_free:Array<Dynamic> = [];  // barras de golpe apagadas, listas para reutilizar
var pb_keyPos:String = "";
var pb_keyW:Int = -1;
var pb_keyH:Int = -1;
var mc_d:Dynamic = {x: 0.0, y: 0.0, angle: 0.0, alpha: 1.0, scaleX: 1.0, scaleY: 1.0};
var mc_beatK:Float = 1.0;

var sh_on:Bool = true;
var sh_pos:String = "Left";
var sh_colName:String = "disabled";
var sh_size:String = "normal";
var isScriptActive:Bool = true;
var started:Bool = false;
var hudAppeared:Bool = true;
var assetsLoaded:Bool = false;
var isSongEnding:Bool = false;

// Revision / otra HUD (declaradas arriba para que existan desde el primer momento)
var cbkErrCount:Int = 0;            // errores de modulos (para el aviso final)
var cbkFixMsgs:Array<String> = [];  // ajustes hechos por la revision
var cbkFixCount:Int = 0;
var cbkHudOff:Bool = false;         // true = la HUD de CBK esta apagada por otra HUD
var cbkHudOffWhy:String = "";
var cbkOtherHudT:Float = 0.0;
var cbkOverlayHits:Int = 0;

var isMobile:Bool = false;
var isPC:Bool = false;
var customFont:String = 'PhantomMuff.ttf';
var saveNamespace:String = "saves";
var cbkSolCmdSeq:Int = 0;

var legacyScoreTxt:FlxText;
var randomPoses:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

// Preferencias
var userShowTPS:Bool = true;
var userShowABotViz:Bool = false;
var userTPSPosition:String = "Left";
var userTPSColor:String = "White";
var userShowVinyl:Bool = false;
var userShowSongName:Bool = false;
var userSongProgressBar:Bool = false;
var userComboCounters25:Bool = false;
var userCountdownCheers:Bool = false;
var userSongNamePosition:String = "Top-Left";
var userDiscSpeedMode:String = "BPM";
var userBarPosition:String = "Top";
var userTimePosition:String = "Center";
var userEdgePosition:String = "hud";
var userNameDiskPosition:String = "hud";
var userProgressBarPosition:String = "hud";
var userCombosPosition:String = "hud";
var userDateTimePosition:String = "hud";
var userEdgesStyle:String = "disabled";
var userEdgeTint:String = "disabled";
var userSongNameColor:String = "White";
var userProgressBarColor:String = "White";
var userComboTextColor:String = "White";
var userDiscType:String = "vinyl";
var userDiscTintColor:String = "White";
var userDeviceShowImage:Bool = false;
var userDeviceTintStyle:String = "White";
var userTimezoneColor:String = "White";
var userShowTime:Bool = false;
var userShowDate:Bool = false;
var userTimeFormat:String = "24 Hours";

// Preferencias Cheer Anim ("no" / "yes")
var userCheerCountdown:String = "no";
var userCheerAnimBF:String = "no";
var userCheerAnimGF:String = "no";
var userCheerAnimDad:String = "no";

// Preferencias extra del menu (modulos: error meter, health drain, modificadores, camara)
var userShowErrorMeter:Bool = false;
var userErrorMeterPosition:String = "disabled";
var userErrorMeterPrecision:String = "disabled";
var enableHealthDrain:Bool = false;
var intensityDrainage:Float = 0.0;
var drainageLimit:Float = 0.0;
var gpPractice:Bool = false;
var gpInstaKill:Bool = false;
var gpBotplay:Bool = false;
var gpNoSustains:Bool = false;
var gpPerfectsOnly:String = "disabled";
var userCamBump:String = "default";
var userFlashLights:String = "default";
var userHudOpacity:String = "100%";

// Carga desde el .sol del menu (CBK_Saves_stable -> CBK_Saves_backup)
var cbkSolSlots:Array<String> = ["stable", "backup"];
var cbkPrefs:Dynamic = {};
var cbkPrefsSource:String = "none";
var cbkLoadedSolMtime:Float = -1.0;
var cbkSolPollTimer:Float = 0.0;

// ---- Config cacheada: se recalcula solo al cargar/cambiar preferencias, no en cada frame ----
var cbkRandomPose:Bool = false;
var cbkCPerf:Float = -1.0;
var cbkCMultMax:Int = 1;
var cbkCHeal:Float = 0.0;
var cbkCCap:Float = 2.0;
var cbkCRegen:Int = 0;
var cbkCDrain:Int = 0;
var cbkCMissPen:Int = 0;
var cbkCDmg:Float = 1.0;
var cbkCDiffWin:Float = 1.0;     // nivelador de dificultad: factor del margen de acierto
var cbkCDiffSpeed:Float = 1.0;   // nivelador de dificultad: factor de la velocidad de notas
var cbkCHide:String = "";
var cbkCHd:Bool = false;
var cbkCHdAmt:Float = 0.0;
var cbkCHdFloor:Float = 0.1;
var cbkCHideHud:Bool = false;
var cbkOtherHudScans:Int = 0;
var cbkTints:Array<Dynamic> = [];

// Estilo de HUD: se declaran arriba porque el script no ve variables declaradas despues de la funcion que las usa
var hs_style:String = "Default";
var hs_simTxt:Dynamic = null;    // aviso "simulado" bajo el puntaje
var hs_sim:Bool = false;
var hs_main:Dynamic = null;          // el scoreTxt original: cada estilo solo lo acomoda
var hs_txts:Array<Dynamic> = [];     // extras solo para StF, DnB DDE y RetroSpecter (nunca repiten el puntaje)
var hs_accTxt:Dynamic = null;
var hs_accX:Float = 0;
var hs_accY:Float = 0;
var hs_last:String = "";
var hs_notasDeGracia:Int = 10;   // PaRappa: con 0 no hay margen al empezar
var hs_cols:Int = 0;          // ancho en letras para repartir columnas (vcr es monoespaciada)
var hs_redPart:String = "";   // tramo de precision que se pinta de rojo (Solo perfectos)
var hs_red:Bool = false;
var hs_redraw:Int = 2;
var hs_perfect:Float = -1.0;
// ultimos valores dibujados: si nada cambia, no se arman textos (menos basura para el GC)
var hs_kScore:Int = -1;
var hs_kMiss:Int = -1;
var hs_kPlayed:Float = -1;
var hs_kCombo:Int = -1;
var hs_kNps:Int = -1;
var hs_kVida:Int = -1;
var hs_hits:Array<Float> = [];
var hs_clock:Float = 0;
var hs_maxNps:Int = 0;
var hs_lastHits:Int = 0;
var hs_lastEpic:Int = 0;
var hs_lastSick:Int = 0;
var hs_lastGood:Int = 0;
var hs_lastBad:Int = 0;
var hs_lastShit:Int = 0;
var hs_lastRating:String = "";

// ---- Archivos de CBK: saves/stable.sol, saves/backup.sol y saves/.songs.sol (oculto), dentro de la data de la app ----
function cbkSaveDir():String {
    if (cbkDirCache != "") return cbkDirCache;
    var base:String = "";
    #if sys
    try { base = Sys.getCwd(); } catch(e0:Dynamic) {}
    if (base == null || base == "" || base == "/") {
        try { base = Std.string(Type.resolveClass("lime.system.System").applicationStorageDirectory); } catch(e1:Dynamic) { base = ""; }
    }
    if (base == "") return "";
    if (!StringTools.endsWith(base, "/")) base += "/";
    base += "saves/";
    try { if (!FileSystem.exists(base)) FileSystem.createDirectory(base); } catch(e2:Dynamic) {}
    if (FileSystem.exists(base)) cbkDirCache = base;
    #end
    return base;
}

function cbkReadFile(slot:String):Dynamic {
    #if sys
    try {
        var path:String = cbkSaveDir() + slot + ".sol";
        if (FileSystem.exists(path)) return Json.parse(File.getContent(path));
    } catch(e:Dynamic) {}
    #end
    return null;
}

function cbkWriteFile(slot:String, data:Dynamic):Bool {
    #if sys
    try {
        var path:String = cbkSaveDir() + slot + ".sol";
        File.saveContent(path + ".tmp", Json.stringify(data));
        if (FileSystem.exists(path)) FileSystem.deleteFile(path);
        FileSystem.rename(path + ".tmp", path);
        return true;
    } catch(e:Dynamic) {}
    #end
    return false;
}

// .songs.sol: ultimas canciones y tiempo total jugado
function cbkSongsData():Dynamic {
    var d:Dynamic = cbkReadFile(".songs");
    if (d == null) d = {songs: [], playMs: 0.0, sessionStart: 0.0, sessionMs: 0.0};
    return d;
}

// Suma el tiempo del engine abierto desde la ultima vez que se anoto
function cbkAddPlayTime(d:Dynamic):Void {
    var ticks:Float = FlxG.game.ticks;
    var start:Float = Date.now().getTime() - ticks;
    var same:Bool = Math.abs(start - d.sessionStart) < 10000;
    d.playMs += Math.max(0.0, same ? ticks - d.sessionMs : ticks);
    d.sessionStart = start;
    d.sessionMs = ticks;
}

// modo de la partida: queda marcado aunque se apague a mitad de cancion
var cbkUsedBot:Bool = false;
var cbkUsedPractice:Bool = false;

function cbkCacheConfig():Void {
	cbkLangNow = cbkLang();
	cbkRandomPose = cbkOn("cbkRandomPose");
	cbkCPerf = mod_perfCalc();
	cbkCMultMax = mod_multCalc();
	cbkCCap = mod_capCalc();
	cbkCHeal = mod_healCalc();
	cbkCRegen = mod2_levelCalc("gpRegen");
	cbkCDrain = mod2_levelCalc("gpPassiveDrain");
	cbkCMissPen = mod2_levelCalc("gpMissPenalty");
	var dl:Array<Float> = mod_diffCalc();
	cbkCDiffWin = dl[1];
	cbkCDiffSpeed = dl[2];
	cbkCDmg = mod3_parseMult("gpDamageTaken") * dl[0];

	cbkCHide = "";
	var hm:Dynamic = cbkGet("gpHideNotes");
	if (!cbkIsOff(hm)) {
		var hs:String = Std.string(hm).toLowerCase();
		if (hs == "hidden" || hs == "sudden") cbkCHide = hs;
	}

	cbkCHd = cbkOn("enableHealthDrain");
	var amt:Float = Std.parseFloat(Std.string(cbkGet("intensityDrainage")));
	cbkCHdAmt = (Math.isNaN(amt) || amt <= 0.0) ? 0.0 : amt;
	var lim:Float = Std.parseFloat(Std.string(cbkGet("drainageLimit")));
	cbkCHdFloor = (Math.isNaN(lim) || lim <= 0.0) ? 0.1 : lim;

	var hh:Dynamic = cbkGet("userHideHud");
	cbkCHideHud = (hh != null && Std.string(hh) == "health only");
}

function mod_perfThreshold():Float { return cbkCPerf; }
function mod_multMax():Int { return cbkCMultMax; }
function mod_healAmount():Float { return cbkCHeal; }
function mod_healthCap():Float { return cbkCCap; }
function mod2_level(key:String):Int {
	if (key == "gpRegen") return cbkCRegen;
	if (key == "gpPassiveDrain") return cbkCDrain;
	if (key == "gpMissPenalty") return cbkCMissPen;
	return mod2_levelCalc(key);
}

// Los colores "Pulse/Glow/Wave/Flare/Aura/Prism" respiran: se registran y se animan todos en un solo bucle.
function cbkColorAnimated(name:Dynamic):Bool {
	if (name == null) return false;
	var s:String = Std.string(name);
	return (s == "Crimson Pulse" || s == "Amber Glow" || s == "Emerald Wave" || s == "Sky Flare" || s == "Violet Aura" || s == "Rose Prism");
}

function cbkTint(spr:Dynamic, name:Dynamic, def:Int):Void {
	if (spr == null) return;
	var ti:Int = cbkTints.length - 1;   // un solo registro por sprite (los modulos se reaplican en vivo)
	while (ti >= 0) { if (cbkTints[ti].s == spr) cbkTints.splice(ti, 1); ti--; }
	spr.color = cbkColor(name, def, cbkNow());
	if (cbkColorAnimated(name)) cbkTints.push({s: spr, n: name, d: def});
}

var cbkTintT:Float = 0.0;
function cbkTintUpdate():Void {
	if (cbkTints.length == 0) return;
	var t:Float = cbkNow();
	if (t - cbkTintT < 0.033) return;   // la respiracion de color a ~30 Hz se ve igual de suave y cuesta la mitad
	cbkTintT = t;
	for (o in cbkTints) {
		try { o.s.color = cbkColor(o.n, o.d, t); } catch(e:Dynamic) {}
	}
}

function cbkGetMemberSafe(memberName:String):Dynamic {
	try {
		var v:Dynamic = Reflect.field(this, memberName);
		if (v != null) return v;
	} catch(e:Dynamic) {}
	try {
		var g:Dynamic = getGameRef();
		if (g != null) {
			var gv:Dynamic = Reflect.field(g, memberName);
			if (gv != null) return gv;
		}
	} catch(e:Dynamic) {}
	return null;
}


var cbkGameCache:Dynamic = null;   // la referencia al juego no cambia durante la cancion: se busca una sola vez
function getGameRef():Dynamic {
	if (cbkGameCache != null) return cbkGameCache;
	try { if (game != null) { cbkGameCache = game; return cbkGameCache; } } catch(e:Dynamic) {}
	try { if (PlayState != null && PlayState.instance != null) { cbkGameCache = PlayState.instance; return cbkGameCache; } } catch(e:Dynamic) {}
	return null;
}

function getSafeTopCamera() {
	var g:Dynamic = getGameRef();
	try {
		if (g != null && g.camHUD != null) return g.camHUD;
		if (g != null && g.camOther != null) return g.camOther;
	} catch(e:Dynamic) {}
	return null;
}

function resolveLayerCamera(posMode:String) {
	var g:Dynamic = getGameRef();
	try {
		if (g != null && g.camHUD != null) return g.camHUD;
	} catch(e:Dynamic) {}
	return getSafeTopCamera();
}



function sanitizeLayerMode(mode:String):String {
	return "hud";
}

function sanitizeHorizontalPos(pos:String, fallback:String):String {
	if (pos == "Left" || pos == "Center" || pos == "Right") return pos;
	return fallback;
}

function sanitizeTimePosition(pos:String):String {
	return sanitizeHorizontalPos(pos, "Center");
}

function sanitizeYesNoValue(val:Dynamic):String {
	if (val == null) return "no";
	if (val == true) return "yes";
	var s:String = StringTools.trim(Std.string(val)).toLowerCase();
	if (s == "yes" || s == "true" || s == "1" || s == "on") return "yes";
	return "no";
}

function moveMemberToFront(parentGroup:Dynamic, child:Dynamic):Void {
	if (parentGroup == null || parentGroup.members == null || child == null) return;
	try {
		var idx:Int = parentGroup.members.indexOf(child);
		if (idx != -1 && idx < parentGroup.members.length - 1) {
			parentGroup.remove(child, false);
			parentGroup.add(child);
		}
	} catch(e:Dynamic) {}
}

function detectPlatform():Void {
	isMobile = false;
	isPC = false;
	#if android
	isMobile = true;
	#elseif desktop
	isPC = true;
	#else
	if (FlxG != null && FlxG.onMobile) isMobile = true; else isPC = true;
	#end
}


function applyPreferencesObject(parsedData:Dynamic):Void {
	if (parsedData == null) return;

	if (parsedData.userEdgesStyle != null) userEdgesStyle = Std.string(parsedData.userEdgesStyle);
	if (parsedData.userEdgeTint != null) userEdgeTint = Std.string(parsedData.userEdgeTint);
	userEdgePosition = sanitizeLayerMode(null);
	userNameDiskPosition = sanitizeLayerMode(null);
	userProgressBarPosition = sanitizeLayerMode(null);
	userCombosPosition = sanitizeLayerMode(null);
	userDateTimePosition = sanitizeLayerMode(null);
	if (parsedData.userTPSPosition != null) userTPSPosition = sanitizeHorizontalPos(Std.string(parsedData.userTPSPosition), "Left");

	if (parsedData.userTimePosition != null) userTimePosition = sanitizeTimePosition(Std.string(parsedData.userTimePosition));
	if (parsedData.userSongNameColor != null) userSongNameColor = Std.string(parsedData.userSongNameColor);
	if (parsedData.userProgressBarColor != null) userProgressBarColor = Std.string(parsedData.userProgressBarColor);
	if (parsedData.userComboTextColor != null) userComboTextColor = Std.string(parsedData.userComboTextColor);
	if (parsedData.userCountdownCheers != null) userCountdownCheers = cbkToBool(parsedData.userCountdownCheers);
	if (parsedData.userDiscType != null) userDiscType = Std.string(parsedData.userDiscType);
	if (parsedData.userDiscTintColor != null) userDiscTintColor = Std.string(parsedData.userDiscTintColor);
	if (parsedData.userDeviceShowImage != null) userDeviceShowImage = cbkToBool(parsedData.userDeviceShowImage);
	if (parsedData.userDeviceTintStyle != null) userDeviceTintStyle = Std.string(parsedData.userDeviceTintStyle);
	if (parsedData.userShowTime != null) userShowTime = cbkToBool(parsedData.userShowTime);
	else if (parsedData.userShowTimezone != null) userShowTime = cbkToBool(parsedData.userShowTimezone);
	if (parsedData.userShowDate != null) userShowDate = cbkToBool(parsedData.userShowDate);
	if (parsedData.userTimezoneColor != null) userTimezoneColor = Std.string(parsedData.userTimezoneColor);
	if (parsedData.userTimeFormat != null) userTimeFormat = Std.string(parsedData.userTimeFormat);
	if (parsedData.userShowVinyl != null) userShowVinyl = cbkToBool(parsedData.userShowVinyl);
	if (parsedData.userShowSongName != null) userShowSongName = cbkToBool(parsedData.userShowSongName);
	if (parsedData.userSongProgressBar != null) userSongProgressBar = cbkToBool(parsedData.userSongProgressBar);
	if (parsedData.userComboCounters25 != null) userComboCounters25 = cbkToBool(parsedData.userComboCounters25);
	if (parsedData.userSongNamePosition != null) userSongNamePosition = Std.string(parsedData.userSongNamePosition);
	if (parsedData.userDiscSpeedMode != null) userDiscSpeedMode = Std.string(parsedData.userDiscSpeedMode);
	if (parsedData.userBarPosition != null) userBarPosition = Std.string(parsedData.userBarPosition);
	if (parsedData.userShowTPS != null) userShowTPS = cbkToBool(parsedData.userShowTPS);
	if (parsedData.userShowABotViz != null) userShowABotViz = cbkToBool(parsedData.userShowABotViz);
	if (parsedData.userTPSColor != null) userTPSColor = Std.string(parsedData.userTPSColor);

	if (parsedData.userCheerCountdown != null) userCheerCountdown = sanitizeYesNoValue(parsedData.userCheerCountdown);
	if (parsedData.userCheerAnimBF != null) userCheerAnimBF = sanitizeYesNoValue(parsedData.userCheerAnimBF);
	if (parsedData.userCheerAnimGF != null) userCheerAnimGF = sanitizeYesNoValue(parsedData.userCheerAnimGF);
	if (parsedData.userCheerAnimDad != null) userCheerAnimDad = sanitizeYesNoValue(parsedData.userCheerAnimDad);

	if (parsedData.userShowErrorMeter != null) userShowErrorMeter = cbkToBool(parsedData.userShowErrorMeter);
	if (parsedData.userErrorMeterPosition != null) userErrorMeterPosition = Std.string(parsedData.userErrorMeterPosition);
	if (parsedData.userErrorMeterPrecision != null) userErrorMeterPrecision = Std.string(parsedData.userErrorMeterPrecision);
	if (parsedData.enableHealthDrain != null) enableHealthDrain = cbkToBool(parsedData.enableHealthDrain);
	if (parsedData.intensityDrainage != null) intensityDrainage = cbkToFloat(parsedData.intensityDrainage, intensityDrainage);
	if (parsedData.drainageLimit != null) drainageLimit = cbkToFloat(parsedData.drainageLimit, drainageLimit);
	if (parsedData.gpPractice != null) gpPractice = cbkToBool(parsedData.gpPractice);
	if (parsedData.gpInstaKill != null) gpInstaKill = cbkToBool(parsedData.gpInstaKill);
	if (parsedData.gpBotplay != null) gpBotplay = cbkToBool(parsedData.gpBotplay);
	if (parsedData.gpNoSustains != null) gpNoSustains = cbkToBool(parsedData.gpNoSustains);
	if (parsedData.gpPerfectsOnly != null) gpPerfectsOnly = Std.string(parsedData.gpPerfectsOnly);
	if (parsedData.userCamBump != null) userCamBump = Std.string(parsedData.userCamBump);
	if (parsedData.userFlashLights != null) userFlashLights = Std.string(parsedData.userFlashLights);
	if (parsedData.userHudOpacity != null) userHudOpacity = Std.string(parsedData.userHudOpacity);
}

function cbkToBool(v:Dynamic):Bool {
	if (v == true) return true;
	if (v == null || v == false) return false;
	var s:String = StringTools.trim(Std.string(v)).toLowerCase();
	return (s == "true" || s == "yes" || s == "1" || s == "on");
}

function cbkToFloat(v:Dynamic, fallback:Float):Float {
	var f:Float = Std.parseFloat(Std.string(v));
	return Math.isNaN(f) ? fallback : f;
}

// Ya no escribe CuBicKo.sol (formato antiguo): los modulos leen del .sol del menu.
// Se conserva la firma porque otras funciones la llaman; solo lleva la cuenta de comandos.

function cbkCopyFields(src:Dynamic):Dynamic {
	var o:Dynamic = {};
	if (src == null) return o;
	for (f in Reflect.fields(src)) Reflect.setField(o, f, Reflect.field(src, f));
	return o;
}

function cbkHasFields(o:Dynamic):Bool {
	if (o == null) return false;
	try { return Reflect.fields(o).length > 0; } catch(e:Dynamic) {}
	return false;
}


// Lee un slot (.sol) tal como lo guarda el menu: FlxSave primero, archivo directo despues.
function cbkReadSlot(slot:String):Dynamic {
	var d:Dynamic = cbkReadFile(slot);
	if (cbkHasFields(d)) return cbkCopyFields(d);
	if (slot != "stable") return null;
	// una sola vez: recupera la configuracion del nombre anterior
	try {
		var sv:FlxSave = new FlxSave();
		if (sv.bind("CBK_Saves_stable", saveNamespace) && sv.data != null) d = cbkCopyFields(sv.data);
		sv.close();
	} catch(e:Dynamic) {}
	return cbkHasFields(d) ? d : null;
}

function cbkSolFileMtime():Float {
	#if sys
	try { return FileSystem.stat(cbkSaveDir() + "stable.sol").mtime.getTime(); } catch(e:Dynamic) {}
	#end
	return -1.0;
}

function cbkMergePrefs(patch:Dynamic):Void {
	if (patch == null) return;
	for (k in Reflect.fields(patch)) Reflect.setField(cbkPrefs, k, Reflect.field(patch, k));
}

function cbkApplyPacket(pkt:Dynamic, source:String):Void {
	cbkMergePrefs(pkt);
	applyPreferencesObject(pkt);
	cbkPrefsSource = source;
	try {
		if (pkt.solCmdId != null && Std.int(pkt.solCmdId) > cbkSolCmdSeq) cbkSolCmdSeq = Std.int(pkt.solCmdId);
	} catch(e:Dynamic) {}
}

// Compatibilidad con el menu: recibe el documento por secciones y lo aplica.
function cbkCoreSyncFromSave(doc:Dynamic):Void {
	if (doc == null) return;
	try {
		var flat:Dynamic = {};
		var secs:Dynamic = doc.sections;
		if (secs != null) {
			for (sn in Reflect.fields(secs)) {
				var sec:Dynamic = Reflect.field(secs, sn);
				if (sec == null) continue;
				for (k in Reflect.fields(sec)) Reflect.setField(flat, k, Reflect.field(sec, k));
			}
		}
		cbkMergePrefs(flat);
		applyPreferencesObject(flat);
		cbkPrefsSource = "menu";
		try { cbkReviewPrefs(); } catch(eRv:Dynamic) {}
		cbkCacheConfig();   // sin esto los modificadores (vida, drenaje, multiplicador) no cambiaban al sincronizar con el menu
	} catch(e:Dynamic) {}
}


// Orden: CBK_Saves_stable -> CBK_Saves_backup -> formatos antiguos (CuBicKo).
function loadSavedPreferences():Void {
	var loaded:Bool = false;
	for (slot in cbkSolSlots) {
		var pkt:Dynamic = cbkReadSlot(slot);
		if (pkt != null) {
			cbkApplyPacket(pkt, slot);
			loaded = true;
			break;
		}
	}
	cbkLoadedSolMtime = cbkSolFileMtime();
	if (!loaded) cbkPrefsSource = "defaults";
	try { cbkReviewPrefs(); } catch(eRv:Dynamic) {}
	cbkCacheConfig();
}

// Envia las preferencias (valores tal cual estan en el .sol del menu) a los demas scripts:
// variable "cbkCorePrefs" + llamada a onCBKPreferencesUpdated(prefs, motivo) en cada modulo CBK.
function cbkBroadcastPrefs(reason:String):Void {
	if (reason != "load") { try { cbkModulesRefresh(); } catch(eMr:Dynamic) {} }
}


function cbkPollSolChange(elapsed:Float):Void {
	cbkSolPollTimer += elapsed;
	if (cbkSolPollTimer < 3.0) return;
	cbkSolPollTimer = 0.0;
	var m:Float = cbkSolFileMtime();
	if (m < 0.0 || m <= cbkLoadedSolMtime) return;
	loadSavedPreferences();
	cbkBroadcastPrefs("file_changed");
}

function cbkSetPreference(key:String, value:Dynamic, saveToDisk:Bool = true):Void {
	var patch:Dynamic = {};
	Reflect.setField(patch, key, value);
	cbkMergePrefs(patch);
	applyPreferencesObject(patch);
	try { cbkCacheConfig(); } catch(eC:Dynamic) {}

	if (saveToDisk) {
	}
}

function applyRandomPoseToCharacter(isPlayer:Bool):Void {
	try {
		var g:Dynamic = getGameRef();
		var targetChar:Dynamic = isPlayer
			? ((g != null && g.boyfriend != null) ? g.boyfriend : boyfriend)
			: ((g != null && g.dad != null) ? g.dad : dad);
		if (targetChar != null && targetChar.animation != null) {
			var chosenPose = randomPoses[FlxG.random.int(0, 3)];
			targetChar.playAnim(chosenPose, true);
			targetChar.holdTimer = 0;
		}
	} catch(e:Dynamic) {}
}

function cbkHasAnyExplicitCheerCharacter():Bool {
	return (userCheerAnimBF == "yes" || userCheerAnimGF == "yes" || userCheerAnimDad == "yes");
}

function cbkPlayCharacterCheerAnim(charRef:Dynamic, isGF:Bool):Void {
	if (charRef == null) return;
	try {
		if (isGF) {
			if (charRef.animOffsets != null && charRef.animOffsets.exists('cheer')) {
				charRef.playAnim('cheer', true);
				charRef.specialAnim = true;
			}
		} else {
			if (charRef.animOffsets != null && charRef.animOffsets.exists('hey')) {
				charRef.playAnim('hey', true);
			} else {
				charRef.playAnim('singUP', true);
			}
			charRef.specialAnim = true;
		}
	} catch(e:Dynamic) {}
}

function cbkTriggerCheersForEnabledCharacters(?fallbackAllIfNoneExplicit:Bool = false):Void {
	var g:Dynamic = getGameRef();
	var dadChar:Dynamic = null;
	var bfChar:Dynamic = null;
	var gfChar:Dynamic = null;

	try { dadChar = (g != null && g.dad != null) ? g.dad : dad; } catch(e:Dynamic) {}
	try { bfChar = (g != null && g.boyfriend != null) ? g.boyfriend : boyfriend; } catch(e:Dynamic) {}
	try { gfChar = (g != null && g.gf != null) ? g.gf : gf; } catch(e:Dynamic) {}

	var anyExplicit:Bool = cbkHasAnyExplicitCheerCharacter();
	var allowDad:Bool = (userCheerAnimDad == "yes") || (!anyExplicit && fallbackAllIfNoneExplicit);
	var allowBF:Bool = (userCheerAnimBF == "yes") || (!anyExplicit && fallbackAllIfNoneExplicit);
	var allowGF:Bool = (userCheerAnimGF == "yes") || (!anyExplicit && fallbackAllIfNoneExplicit);

	if (allowDad) cbkPlayCharacterCheerAnim(dadChar, false);
	if (allowBF) cbkPlayCharacterCheerAnim(bfChar, false);
	if (allowGF) cbkPlayCharacterCheerAnim(gfChar, true);
}

function cbkTriggerCountdownCheers(counter:Int):Void {
	if (!isScriptActive || counter != 3) return;
	var countdownEnabled:Bool = (userCheerCountdown == "yes") || (userCountdownCheers && !cbkHasAnyExplicitCheerCharacter());
	if (!countdownEnabled) return;

	cbkTriggerCheersForEnabledCharacters(true);
}

function cbkRefreshAllModules():Void {
	cbkEnforceLayerOrder();
	cbkBroadcastPrefs("refresh");
}

// Orden de capas (de abajo hacia arriba). El orden entre camaras lo decide el motor.
var cbkLayerTop:Dynamic = null;   // ultimo miembro tras ordenar: si cambia, se vuelve a ordenar
var cbkPopups:Array<Dynamic> = [];
var em_hits:Array<Dynamic> = [];

function cbkLayerList():Array<Dynamic> {
	var list:Array<Dynamic> = [];
	// 1. los bordes no van aqui: los coloca cbkPlaceEdges()
	// 2. adornos
	list.push(ab_bg); list.push(ab_vis); list.push(dev_spr); list.push(vinylExtra);
	// 3. barras y medidor de error
	list.push(screenTimeBarBg); list.push(screenTimeBarFill);
	list.push(em_bg);
	for (p in em_parts) list.push(p);
	for (b in em_hits) list.push(b);
	list.push(em_center); list.push(em_pointer); list.push(em_ms);
	// 4. iconos (solo si el estilo de HUD los saco al frente)
	if (hs_iconsFront) {
		try { list.push(game.playHUD.iconP2); list.push(game.playHUD.iconP1); } catch(e:Dynamic) {}
	}
	// 5. textos
	list.push(songNameText); list.push(songTimeText); list.push(timezoneTxt); list.push(tpsTxt);
	list.push(hs_main);
	for (t in hs_txts) list.push(t);
	list.push(hs_simTxt); list.push(dg_acc); list.push(mod_multTxt); list.push(botplayIndicator);
	// 6. popups de combo (siempre arriba)
	for (c in cbkPopups) list.push(c);
	return list;
}

var cbkLayerCount:Int = -1;

// Barra de la cancion: sprite (no texto) casi tan ancho como la pantalla, pegado arriba o abajo.
function cbkIsBar(o:Dynamic, ours:Array<Dynamic>):Bool {
	if (o == null || o == leftEdge || o == rightEdge || ours.indexOf(o) != -1) return false;
	try {
		if (Reflect.getProperty(o, "text") != null) return false;
		var w:Float = o.frameWidth * Math.abs(o.scale.x);
		var h:Float = o.frameHeight * Math.abs(o.scale.y);
		if (w < FlxG.width * 0.9 || h <= 1 || h >= FlxG.height * 0.5) return false;
		var mid:Float = o.y + o.frameHeight * 0.5;
		return mid < FlxG.height * 0.25 || mid > FlxG.height * 0.75;
	} catch(e:Dynamic) {}
	return false;
}

// Bordes: justo encima de las barras y debajo de todo lo demas. Sin barras, al fondo de la HUD.
function cbkPlaceEdges(g:Dynamic, ours:Array<Dynamic>):Void {
	if (leftEdge == null || rightEdge == null) return;
	g.remove(leftEdge, true);
	g.remove(rightEdge, true);
	var at:Int = 0;
	var cam:Dynamic = mx_hudCam();
	for (i in 0...g.members.length) {
		var o:Dynamic = g.members[i];
		if (cbkIsBar(o, ours)) {
			// solo cuentan las barras de la HUD: los bordes nunca cambian de camara
			try { if (o.cameras == null || o.cameras.length == 0 || o.cameras[0] == cam) at = i + 1; } catch(e:Dynamic) {}
		}
	}
	leftEdge.cameras = [cam];
	rightEdge.cameras = [cam];
	g.insert(at, leftEdge);
	g.insert(at + 1, rightEdge);
}

function cbkEnforceLayerOrder():Void {
	if (cbkHudOff) return;
	try {
		var g:Dynamic = getGameRef();
		if (g == null || g.members == null) return;
		var ours:Array<Dynamic> = cbkLayerList();
		for (el in ours) {
			// solo se mueve lo que ya esta directamente en el estado
			if (el != null && g.members.indexOf(el) != -1) {
				g.remove(el, true);
				g.add(el);
			}
		}
		cbkPlaceEdges(g, ours);
		cbkLayerTop = g.members[g.members.length - 1];
		cbkLayerCount = g.members.length;
	} catch(e:Dynamic) {}
}

// Reordena solo cuando algo nuevo quedo encima.
function cbkLayerWatch():Void {
	var g:Dynamic = getGameRef();
	if (g == null || g.members == null || g.members.length == 0) return;
	if (g.members.length != cbkLayerCount || g.members[g.members.length - 1] != cbkLayerTop) cbkEnforceLayerOrder();
}

// Saca de pantalla la barra de tiempo, su texto y el texto de botplay (antes no_native.hx)
function cbkRemoveNative():Void {
	var hud:Dynamic = game.playHUD;
	for (n in ["timeBar", "timeBarBG", "timeTxt", "botplayTxt"]) {
		for (owner in [game, hud]) {
			var o:Dynamic = null;
			try { o = Reflect.getProperty(owner, n); } catch(e0:Dynamic) {}
			if (o == null) continue;
			// kill + remove y no destroy(): el engine las sigue actualizando y destruidas puede cerrarse el juego
			try { o.visible = false; o.kill(); } catch(e1:Dynamic) {}
			try { game.remove(o, true); } catch(e2:Dynamic) {}
			try { if (hud != null) hud.remove(o, true); } catch(e3:Dynamic) {}
		}
	}
}

function onCreatePost():Void {
	cbkGameCache = null;
	isScriptActive = true;
	cbkUsedBot = false;
	cbkUsedPractice = false;
	hudAppeared = true;
	isSongEnding = false;
	cbkTints = [];
	cbkOtherHudScans = 0;
	cbkOtherPasses = 0;
	cbkPopups = [];
	em_hits = [];
	em_free = [];
	cbkLayerTop = null;
	cbkLayerCount = -1;

	cbkLangCode = "";
	detectPlatform();
	loadSavedPreferences();
	cbkBroadcastPrefs("load");
	assetsLoaded = true;
	cbkCreateModules();
	try { stm_reset(); stm_apply(); } catch(eSt:Dynamic) { cbkModuleError("strums", eSt); }
	try { var hw:String = cbkDetectScriptHud(); if (hw != "") cbkHudSuspend(hw); } catch(eHd:Dynamic) {}
    try { hs_onCreatePost(); } catch(eHs:Dynamic) { cbkModuleError("hud style", eHs); }
	try { cbkRemoveNative(); } catch(eNn:Dynamic) { cbkModuleError("no native", eNn); }
	cbkEnforceLayerOrder();
}

function onCountdownTick(counter:Int):Void {
	cbkTriggerCountdownCheers(counter);
	try { cheer_onCountdownTick(counter); } catch(e:Dynamic) { cbkModuleError("cheer anim", e); }
}

function onUpdate(elapsed:Float):Void {
	if (!isScriptActive) return;
	cbkLayerT += elapsed;
	if (cbkLayerT >= 0.2) { cbkLayerT = 0.0; try { cbkLayerWatch(); } catch(eLw:Dynamic) {} }
	if (game.cpuControlled) cbkUsedBot = true;
	if (game.practiceMode) cbkUsedPractice = true;
	// sondeo del .sol del menu (cada 3 s, un solo stat()): antes nunca se llamaba y los cambios no se aplicaban en vivo
	try { cbkPollSolChange(elapsed); } catch(ePl:Dynamic) {}
    try { hs_onUpdate(elapsed); } catch(eHs:Dynamic) { cbkModuleError("hud style", eHs); }
}

function onGoodNoteHit(note:Dynamic):Void {
	if (cbkRandomPose) applyRandomPoseToCharacter(true);
}

function onOpponentNoteHit(note:Dynamic):Void {
	if (cbkRandomPose) applyRandomPoseToCharacter(false);
}

function noteMiss(note:Dynamic):Void {
	try { sh_noteMiss(note); } catch(eSm:Dynamic) { cbkModuleError("simulated run", eSm); }
	try { cmb_noteMiss(note); } catch(e0:Dynamic) { cbkModuleError("combos", e0); }
	try { mod2_noteMiss(note); } catch(e:Dynamic) { cbkModuleError("modifiers", e); }
}

function onSongStart():Void {
	started = true;
	try { cbkRemoveNative(); } catch(eNn:Dynamic) {}
	hudAppeared = true;
	cbkEnforceLayerOrder();
		try { em_onSongStart(); } catch(eEm:Dynamic) { cbkModuleError("error meter", eEm); }
	try { ab_onSongStart(); } catch(eAb:Dynamic) { cbkModuleError("abot viz", eAb); }
	}

// Guarda hasta 5 canciones (la mas nueva primero); la que pasaria al puesto 6 se elimina
function cbkRecordSong():Void {
	var mode:String = (cbkUsedBot || game.cpuControlled) ? "bot" : ((cbkUsedPractice || game.practiceMode) ? "practice" : "normal");
	// en botplay/practica el juego no puntua igual: se guarda la jugada simulada, la misma que muestra la HUD
	var sim:Bool = mode != "normal" && sh_on;
	var score:Int = sim ? sh_score : game.songScore;
	var misses:Int = sim ? sh_misses : game.songMisses;
	var rating:Float = sim ? (sh_played > 0 ? sh_mod / sh_played : 0.0) : game.ratingPercent;
	var pct:Float = Math.floor(rating * 10000) / 100;
	var fc:String = "" + game.ratingFC;
	if (sim) fc = misses >= 10 ? "Clear" : (misses > 0 ? "SDCB" : (sh_bads + sh_shits > 0 ? "FC" : (sh_goods > 0 ? "GFC" : "SFC")));

	var d:Dynamic = cbkSongsData();
	var name:String = Std.string(PlayState.SONG.song);
	var old:Array<Dynamic> = d.songs;
	var veces:Int = 1;
	var mejor:Int = score;
	var rest:Array<Dynamic> = [];
	// cada modo se guarda aparte: un botplay no pisa la jugada normal
	for (s in old) {
		var m:String = s.mode != null ? s.mode : "normal";
		if (s.song == name && m == mode) {
			if (s.plays != null) veces = s.plays + 1;
			if (s.best != null && s.best > mejor) mejor = s.best;
		} else rest.push(s);
	}
	var list:Array<Dynamic> = [{song: name, mode: mode, date: Date.now().getTime(), score: score, misses: misses, accuracy: pct,
		rank: Highscore.getLetterRank(pct, misses), fc: fc, epics: sim ? 0 : game.epics, sicks: sim ? sh_sicks : game.sicks,
		goods: sim ? sh_goods : game.goods, bads: sim ? sh_bads : game.bads, shits: sim ? sh_shits : game.shits, plays: veces, best: mejor}];
	for (s in rest) if (list.length < 5) list.push(s);
	d.songs = list;
	cbkAddPlayTime(d);
	cbkWriteFile(".songs", d);
}

function onEndSong():Void {
	isSongEnding = true;
	try { cbkRecordSong(); } catch(eRs:Dynamic) { cbkModuleError("songs", eRs); }
	try { mx_onEndSong(); } catch(eEs:Dynamic) {}
	try { ab_onEndSong(); } catch(eAe:Dynamic) {}
	perf_gc();
}

function onDestroy():Void {
	isScriptActive = false;
	try { ab_onDestroy(); } catch(eAb:Dynamic) {}
	perf_gc();
	try { var sd:Dynamic = cbkSongsData(); cbkAddPlayTime(sd); cbkWriteFile(".songs", sd); } catch(eT:Dynamic) {}
	try { cam_restore(); } catch(eR0:Dynamic) {}
	try { mod3_restore(); } catch(eR1:Dynamic) {}
}

// ============================================================================
// MODULOS HUD (antes scripts separados "CBK {categoria}.hx")
// ============================================================================
var cbkTag:String = "CBK";

function cbkModuleError(name:String, e:Dynamic):Void { trace("[CBK] " + name + ": " + Std.string(e)); }

// Lectura de preferencias: valores tal cual estan en el .sol del menu (cbkPrefs, cargado por el Core).
function cbkGet(key:String):Dynamic {
    if (cbkPrefs == null) return null;
    return Reflect.field(cbkPrefs, key);
}
function cbkOn(key:String):Bool {
    var v:Dynamic = cbkGet(key);
    if (v == true) return true;
    if (v == null || v == false) return false;
    var t:String = Std.string(v).toLowerCase();
    return (t == "true" || t == "1" || t == "on" || t == "yes");
}
function cbkIsOff(v:Dynamic):Bool {
    if (v == null) return true;
    var s:String = Std.string(v).toLowerCase();
    return (s == "" || s == "disabled" || s == "no" || s == "false" || s == "off" || s == "none");
}

function cbkState():Dynamic { return FlxG.state; }


function cbkAdd(spr:Dynamic):Dynamic {
    var g:Dynamic = cbkState();
    if (spr != null && cbkAdded.indexOf(spr) < 0) cbkAdded.push(spr);
    try { spr.cameras = [g.camHUD]; } catch(e:Dynamic) {}
    try { spr.scrollFactor.set(0, 0); } catch(e:Dynamic) {}
    try { g.add(spr); } catch(e:Dynamic) {}
    return spr;
}

function cbkNormalizeColor(raw:Dynamic, def:Int):Int {
    if (raw == null) return def;
    var v:Int = 0;
    try {
        v = Std.int(raw);
    } catch(e:Dynamic) {
        return def;
    }
    // Si viene sin alfa (0x00RRGGBB), fuerza opaco; si ya trae alfa (ARGB), lo conserva.
    if ((v & 0xFF000000) == 0) v = v | 0xFF000000;
    return v;
}

// ---- Deteccion de la HUD del juego: prueba nombres alternativos y avisa si no encuentra algo ----
var hud_scoreNames:Array<String> = ["scoreTxt", "scoreText", "scoreTXT", "scoreLabel"];
var hud_barNames:Array<String> = ["healthBar", "healthbar"];
var hud_bgNames:Array<String> = ["healthBarBG", "healthBarBg", "healthBar_bg", "healthBg"];
var hud_scoreCache:Dynamic = null;

function hud_find(g:Dynamic, names:Array<String>):Dynamic {
    if (g == null) return null;
    // Impostor Legacy (NMV): la HUD vive en game.playHUD, no directamente en PlayState.
    var hud:Dynamic = null;
    try { hud = Reflect.getProperty(g, "playHUD"); } catch(eH:Dynamic) {}
    for (n in names) {
        try { var o:Dynamic = Reflect.getProperty(g, n); if (o != null) return o; } catch(e0:Dynamic) {}
        if (hud != null) {
            try { var h:Dynamic = Reflect.getProperty(hud, n); if (h != null) return h; } catch(e1:Dynamic) {}
        }
    }
    return null;
}

// Texto del puntaje del juego (se busca una vez por cancion).
function hud_scoreTxt(g:Dynamic):Dynamic {
    if (hud_scoreCache != null) return hud_scoreCache;
    var t:Dynamic = hud_find(g, hud_scoreNames);
    if (t != null) hud_scoreCache = t;
    return t;
}

// Color real de la barra de vida: oponente = lado izquierdo, jugador = lado derecho. 0 = no se pudo leer.
function cbkBarColor(who:String):Int {
    try {
        var hb:Dynamic = hud_find(cbkState(), hud_barNames);
        if (hb == null) return 0;
        var bar:Dynamic = null;
        try { bar = (who == "dad") ? hb.leftBar : hb.rightBar; } catch(e0:Dynamic) {}
        if (bar != null && bar.color != null) return cbkNormalizeColor(bar.color, 0);
        try {
            var c2:Dynamic = (who == "dad") ? hb.leftColor : hb.rightColor;
            if (c2 != null) return cbkNormalizeColor(c2, 0);
        } catch(e0b:Dynamic) {}
    } catch(e1:Dynamic) {}
    return 0;
}

function cbkCharColor(who:String, def:Int):Int {
    var bc:Int = cbkBarColor(who);
    if (bc != 0) return bc;
    var ch:Dynamic = null;
    try { ch = Reflect.getProperty(cbkState(), who); } catch(e0:Dynamic) {}
    if (ch == null) return def;
    try {
        var a:Dynamic = ch.healthColorArray;
        if (a != null) return 0xFF000000 | (Std.int(a[0]) << 16) | (Std.int(a[1]) << 8) | Std.int(a[2]);
    } catch(e1:Dynamic) {}
    try { if (ch.healthbar_colour != null) return cbkNormalizeColor(ch.healthbar_colour, def); } catch(e2:Dynamic) {}
    try { if (ch.healthColour != null) return cbkNormalizeColor(ch.healthColour, def); } catch(e3:Dynamic) {}
    try { if (ch.healthColor != null) return cbkNormalizeColor(ch.healthColor, def); } catch(e4:Dynamic) {}
    return def;
}

// Colores con nombre. Los "Pulse/Glow/Wave/Flare/Aura/Prism" respiran con el tiempo t.
function cbkColor(name:Dynamic, def:Int, t:Float):Int {
    if (cbkIsOff(name)) return cbkNormalizeColor(def, 0xFFFFFFFF);
    var n:String = Std.string(name);
    var base:Int = cbkNormalizeColor(def, 0xFFFFFFFF);
    var anim:Bool = false;
    if (n == "White") base = 0xFFFFFFFF;
    else if (n == "Black") base = 0xFF000000;
    else if (n == "Player") base = cbkCharColor("boyfriend", base);
    else if (n == "Opponent") base = cbkCharColor("dad", base);
    else if (n == "CBK") base = 0xFF00FFA0;   // healthbar_colour de CBK.json (-16711776)
    else if (n == "Crimson Pulse") { base = 0xFFDC143C; anim = true; }
    else if (n == "Amber Glow") { base = 0xFFFFBF00; anim = true; }
    else if (n == "Emerald Wave") { base = 0xFF50C878; anim = true; }
    else if (n == "Sky Flare") { base = 0xFF38BDF8; anim = true; }
    else if (n == "Violet Aura") { base = 0xFF8B5CF6; anim = true; }
    else if (n == "Rose Prism") { base = 0xFFF472B6; anim = true; }
    if (!anim) return base;
    var k:Float = 0.72 + 0.28 * Math.sin(t * 3.0);
    var r:Int = Std.int(((base >> 16) & 0xFF) * k);
    var g:Int = Std.int(((base >> 8) & 0xFF) * k);
    var b:Int = Std.int((base & 0xFF) * k);
    return 0xFF000000 | (r << 16) | (g << 8) | b;
}


function cbkFontPath():String {
    if (cbkFont != "") return cbkFont;
    var f:String = "vcr.ttf";
    try { var p:String = Paths.font("PhantomMuff.ttf"); if (p != null && p != "") f = p; } catch(e:Dynamic) {}
    cbkFont = f;
    return f;
}

function cbkText(w:Float, size:Int, align:String):FlxText {
    var t:FlxText = new FlxText(0, 0, w, "", size);
    try { t.setFormat(cbkFontPath(), size, 0xFFFFFFFF, align, FlxTextBorderStyle.OUTLINE, 0xFF000000); t.borderSize = 1.4; }
    catch(e:Dynamic) { try { t.setFormat(cbkFontPath(), size, 0xFFFFFFFF, align); } catch(e2:Dynamic) {} }
    t.scrollFactor.set(0, 0);
    return cbkAdd(t);
}



function cbkNow():Float { return Timer.stamp(); }



function cbkCombo():Int { try { return Std.int(Reflect.getProperty(cbkState(), "combo")); } catch(e:Dynamic) {} return 0; }


function cbkSongPos():Float { try { return FlxG.sound.music.time; } catch(e:Dynamic) {} return 0.0; }


function cbkBpm():Float { try { return Conductor.bpm; } catch(e:Dynamic) {} return 120.0; }

function setProp(name, val) {
    try { Reflect.setProperty(cbkState(), name, val); } catch (e:Dynamic) {}
}

// ---------------- MODULO: camera ----------------


function cam_cbkSetClientPref(name:String, val:Dynamic):Void {
    // guarda el valor original para devolverlo al salir (si no, el ajuste del jugador quedaria cambiado para siempre)
    if (name == "flashing" && !cam_flashSaved) {
        try { cam_flashOrig = Reflect.getProperty(ClientPrefs.data, name); cam_flashSaved = (cam_flashOrig != null); } catch(e0:Dynamic) {}
        if (!cam_flashSaved) { try { cam_flashOrig = Reflect.getProperty(ClientPrefs, name); cam_flashSaved = (cam_flashOrig != null); } catch(e1:Dynamic) {} }
    }
    try { Reflect.setProperty(ClientPrefs.data, name, val); return; } catch(e:Dynamic) {}
    try { Reflect.setProperty(ClientPrefs, name, val); } catch(e2:Dynamic) {}
}

function cam_restore():Void {
    if (!cam_flashSaved) return;
    cam_flashSaved = false;
    cam_cbkSetClientPref("flashing", cam_flashOrig);
}

function cam_onCreatePost() {
    cam_hideObjs = null; cam_showObjs = null; cam_rescanT = 0.0;
    hud_scoreCache = null;
    var b = cbkGet("userCamBump");
    if (b == "soft") setProp("camZoomingMult", 0.5);
    else if (b == "strong") setProp("camZoomingMult", 1.5);
    else if (b == "still") setProp("camZoomingMult", 0.0);

    var f = cbkGet("userFlashLights");
    if (f == "reduced" || f == "hide") cam_cbkSetClientPref("flashing", false);

    cam_applyOpacity();
}

function cam_applyOpacity():Void {
    var o = cbkGet("userHudOpacity");
    var a = 1.0;
    if (o == "75%") a = 0.75; else if (o == "50%") a = 0.5; else if (o == "25%") a = 0.25;
    if (a < 1.0) { try { cbkState().camHUD.alpha = a; } catch (e:Dynamic) {} }
}

// Ocultar HUD: "health only" deja visibles solo la barra de vida y los iconos
// (las notas y las flechas siguen, si no no se podria jugar).


// Se ejecuta en cada frame (sin parpadeos); los objetos se buscan una sola vez.

function cam_buildHideLists(g:Dynamic):Void {
    cam_hideObjs = []; cam_showObjs = [];
    for (n in cam_hideNames) {
        try { var o:Dynamic = hud_find(g, [n]); if (o != null) cam_hideObjs.push(o); } catch(e0:Dynamic) {}
    }
    try { if (legacyScoreTxt != null) cam_hideObjs.push(legacyScoreTxt); } catch(e1:Dynamic) {}
    try {
        var sc:Dynamic = hud_scoreTxt(g);
        if (sc != null && cam_hideObjs.indexOf(sc) < 0) cam_hideObjs.push(sc);
    } catch(e1b:Dynamic) {}
    for (n in cam_showNames) {
        try { var o2:Dynamic = hud_find(g, [n]); if (o2 != null) cam_showObjs.push(o2); } catch(e2:Dynamic) {}
    }
    try {
        var hb:Dynamic = hud_find(g, hud_barNames);
        var bg:Dynamic = hud_find(g, hud_bgNames);
        if (hb != null && cam_showObjs.indexOf(hb) < 0) cam_showObjs.push(hb);
        if (bg != null && cam_showObjs.indexOf(bg) < 0) cam_showObjs.push(bg);
    } catch(e2b:Dynamic) {}
    // lo que sea de la barra de vida nunca se oculta, aunque tambien este en la lista de ocultar
    var keep:Array<Dynamic> = [];
    for (o in cam_hideObjs) { if (cam_showObjs.indexOf(o) < 0) keep.push(o); }
    cam_hideObjs = keep;
}

// Devuelve la HUD del juego cuando "health only" se apaga durante la cancion.
function cam_unhide():Void {
    cam_wasHiding = false;
    if (cam_hideObjs != null) { for (o in cam_hideObjs) { try { o.visible = true; } catch(e0:Dynamic) {} } }
    cam_hideObjs = null; cam_showObjs = null;
    try { cbkModulesRefresh(); } catch(e1:Dynamic) {}   // los elementos del CBK vuelven a su estado segun sus opciones
}

function cam_onUpdatePost(e) {
    if (cbkHudOff) return;
    if (!cbkCHideHud) { if (cam_wasHiding) cam_unhide(); return; }
    cam_wasHiding = true;
    var g:Dynamic = cbkState();
    if (g == null) return;
    // se vuelve a buscar cada 2 s: el juego puede crear elementos despues del primer frame
    cam_rescanT -= e;
    if (cam_hideObjs == null || cam_rescanT <= 0.0) { cam_rescanT = 2.0; cam_buildHideLists(g); }
    for (o in cam_hideObjs) { try { o.visible = false; } catch(e0:Dynamic) {} }
    for (o in cbkAdded) { try { o.visible = false; } catch(e1:Dynamic) {} }
    for (o in cam_showObjs) { try { o.visible = true; } catch(e2:Dynamic) {} }
}

// ---------------- MODULO: cheer anim ----------------

function cheer_cbkChar(who:String):Dynamic { try { return Reflect.getProperty(cbkState(), who); } catch(e:Dynamic) {} return null; }

function cheer_cbkHasAnim(ch:Dynamic, name:String):Bool {
    try { if (ch.animOffsets != null && ch.animOffsets.exists(name)) return true; } catch(e:Dynamic) {}
    try { if (ch.animation != null && ch.animation.getByName(name) != null) return true; } catch(e:Dynamic) {}
    return false;
}

function cheer_onCreatePost() { }

function cheer_cheer(who) {
    var ch = cheer_cbkChar(who);
    if (ch == null) return;
    var anim = "cheer";
    if (!cheer_cbkHasAnim(ch, "cheer")) {
        if (cheer_cbkHasAnim(ch, "hey")) anim = "hey";
        else {
            // sin cheer ni hey (p. ej. Yellow): una de sus animaciones v1..v5 al azar
            var vs:Array<String> = [];
            for (n in 1...6) { if (cheer_cbkHasAnim(ch, "v" + n)) vs.push("v" + n); }
            if (vs.length == 0) return;
            anim = vs[FlxG.random.int(0, vs.length - 1)];
        }
    }
    try { ch.playAnim(anim, true); ch.specialAnim = true; ch.heyTimer = 0.6; } catch (e:Dynamic) {}
}

function cheer_cheerAll() {
    if (cbkGet("userCheerAnimBF") == "yes") cheer_cheer("boyfriend");
    if (cbkGet("userCheerAnimGF") == "yes") cheer_cheer("gf");
    if (cbkGet("userCheerAnimDad") == "yes") cheer_cheer("dad");
}

function cheer_onCountdownTick(counter) {
    if (cbkGet("userCheerCountdown") == "yes" && counter == 3) cheer_cheerAll();
}

// ============================================================================
// AYUDAS COMUNES DE LOS MODULOS HUD
// Todo lo que se crea pasa por cbkAdd (camara HUD + lista de "Ocultar HUD" / otra HUD en pantalla).
// ============================================================================
function mx_str(key:String, def:String):String {
    var v:Dynamic = cbkGet(key);
    return (v == null) ? def : Std.string(v);
}

// Devuelve el valor de la lista (sin importar mayusculas) o def si no esta ("disabled" cae aqui).
function mx_pick(v:String, valid:Array<String>, def:String):String {
    if (v == null) return def;
    var l:String = StringTools.trim(v).toLowerCase();
    for (o in valid) { if (o.toLowerCase() == l) return o; }
    return def;
}

function mx_hudCam():Dynamic {
    var c:Dynamic = null;
    try { c = resolveLayerCamera("hud"); } catch(e:Dynamic) {}
    return (c != null) ? c : FlxG.camera;
}

// Camara por encima de la HUD (el icono del dispositivo no se atenua con la opacidad de la HUD).
function mx_screenCam():Dynamic {
    var g:Dynamic = getGameRef();
    try { if (g != null && g.camScreen != null) return g.camScreen; } catch(e0:Dynamic) {}
    try { if (g != null && g.camOther != null) return g.camOther; } catch(e1:Dynamic) {}
    return mx_hudCam();
}

function mx_font(name:String):String {
    try { if (Paths != null && Paths.font != null) return Paths.font(name); } catch(e:Dynamic) {}
    return name;
}

// Muestra / oculta respetando "otra HUD en pantalla" (cbkHudOff): apagado = alpha 0 y sin visible.
function mx_show(obj:Dynamic, on:Bool, a:Float):Void {
    if (obj == null) return;
    try {
        obj.visible = (on && !cbkHudOff);
        obj.alpha = on ? a : 0.0;
    } catch(e:Dynamic) {}
}

function mx_track(obj:Dynamic):Void {
    if (obj != null && cbkAdded.indexOf(obj) < 0) cbkAdded.push(obj);
}

function mx_removeHud(obj:Dynamic):Void {
    if (obj == null) return;
    try { cbkAdded.remove(obj); } catch(e0:Dynamic) {}
    cbkPopups.remove(obj);
    em_hits.remove(obj);
    try { cbkState().remove(obj, true); } catch(e1:Dynamic) {}
    try { obj.destroy(); } catch(e2:Dynamic) {}
}

function mx_loadGraphic(primary:String, fallback:String):Dynamic {
    var gfx:Dynamic = null;
    try { if (primary != null && primary != "" && Paths != null && Paths.image != null) gfx = Paths.image(primary); } catch(e0:Dynamic) {}
    try { if (gfx == null && fallback != null && fallback != "" && fallback != primary && Paths != null && Paths.image != null) gfx = Paths.image(fallback); } catch(e1:Dynamic) {}
    return gfx;
}

function mx_charTint(isPlayer:Bool):Int {
    return cbkCharColor(isPlayer ? "boyfriend" : "dad", isPlayer ? 0xFF22D3EE : 0xFFF43F5E);
}

// [posicion actual, duracion] de la cancion en ms (ending = al terminar, queda llena).
var mx_metrics:Array<Float> = [0.0, 0.0];
function mx_songMetrics(ending:Bool):Array<Float> {
    var maxPos:Float = 0.0;
    var curPos:Float = 0.0;
    var g:Dynamic = getGameRef();
    try { if (g != null && g.songLength != null && (g.songLength * 1.0) > 0) maxPos = g.songLength * 1.0; } catch(e0:Dynamic) {}
    if (maxPos <= 0) {
        try {
            if (FlxG != null && FlxG.sound != null && FlxG.sound.music != null && FlxG.sound.music.length > 0) maxPos = FlxG.sound.music.length * 1.0;
        } catch(e1:Dynamic) {}
    }
    if (ending && maxPos > 0) {
        curPos = maxPos;
    } else {
        try { if (Conductor != null && Conductor.songPosition != null) curPos = Math.max(0.0, Conductor.songPosition * 1.0); } catch(e2:Dynamic) {}
        if (maxPos > 0 && curPos > maxPos) curPos = maxPos;
    }
    mx_metrics[0] = curPos; mx_metrics[1] = maxPos;
    return mx_metrics;
}

// Vuelve a leer las preferencias en todos los modulos (cambio del .sol, "Change Character"...).
function cbkModulesRefresh():Void {
    if (!assetsLoaded) return;
    try { cmb_apply(); } catch(e0:Dynamic) { cbkModuleError("combos", e0); }
    try { dt_apply(); } catch(e1:Dynamic) { cbkModuleError("date and time", e1); }
    try { dev_apply(); } catch(e2:Dynamic) { cbkModuleError("device image", e2); }
    try { disk_apply(); } catch(e3:Dynamic) { cbkModuleError("disk", e3); }
    try { edge_apply(); } catch(e4:Dynamic) { cbkModuleError("edges", e4); }
    try { em_apply(); } catch(e5:Dynamic) { cbkModuleError("error meter", e5); }
    try { ns_apply(); } catch(e6:Dynamic) { cbkModuleError("name song", e6); }
    try { pb_apply(); } catch(e7:Dynamic) { cbkModuleError("progress bar", e7); }
    try { tps_apply(); } catch(e8:Dynamic) { cbkModuleError("tps", e8); }
    try { ab_apply(); } catch(e9:Dynamic) { cbkModuleError("abot viz", e9); }
    try { sh_apply(); } catch(e11:Dynamic) { cbkModuleError("simulated run", e11); }
    try { stm_apply(); } catch(e12:Dynamic) { cbkModuleError("strums", e12); }
    cbkEnforceLayerOrder();
}

function mx_onEndSong():Void {
    disk_ending = true; ns_ending = true; pb_ending = true;
}

// ---------------- MODULO: combos ----------------
// Aviso cada 25 combos (numero + "COMBOS!"). Al romper un combo de 25 o mas, aparece letra por letra.


function cmb_apply():Void {
    cmb_on = cbkOn("userComboCounters25");
    cmb_colName = mx_str("userComboTextColor", "disabled");
    if (!cmb_on) cmb_lastMilestone = 0;
}

function cmb_onCreatePost():Void {
    cmb_lastMilestone = 0;
    cmb_apply();
}

function cmb_text(txt:String, x:Float, y:Float, w:Float, size:Int, border:Float, col:Int, alpha:Float):FlxText {
    var t:FlxText = new FlxText(x, y, w, txt, size);
    t.setFormat(mx_font("PhantomMuff.ttf"), size, col, "center", FlxTextBorderStyle.OUTLINE, 0xFF000000);
    t.borderSize = border;
    t.alpha = alpha;
    cbkPopups.push(t);
    cbkAdd(t);
    if (cbkHudOff) t.visible = false;
    return t;
}

function cmb_popup(comboNum:Int, alpha:Float):Void {
    if (!cmb_on || cbkHudOff) return;
    var mob:Bool = isMobile;
    try {
        var y:Float = FlxG.height * 0.38;
        var col:Int = cbkColor(cmb_colName, 0xFFFFFFFF, cbkNow());
        var num:FlxText = cmb_text("" + comboNum, 0, y, FlxG.width, mob ? 42 : 54, 4, col, alpha);
        var label:FlxText = cmb_text(cbkTr("core.combos"), 0, y + (mob ? 44 : 56), FlxG.width, mob ? 24 : 32, 3, col, alpha);
        new FlxTimer().start(0.75, function(_:FlxTimer) {
            mx_removeHud(num);
            mx_removeHud(label);
        });
    } catch(e:Dynamic) {}
}

function cmb_checkMilestone(combo:Int):Void {
    if (combo < 25 || !cmb_on) { cmb_lastMilestone = 0; return; }
    if (combo == cmb_lastMilestone) return;
    var rem:Int = combo % 100;
    if (rem == 25 || rem == 75) { cmb_lastMilestone = combo; cmb_popup(combo, 0.5); }
    else if (rem == 50 || rem == 0) { cmb_lastMilestone = combo; cmb_popup(combo, 1.0); }
}

// Al romper un combo grande, el numero y "COMBOS!" aparecen letra por letra.
function cmb_brokenPopup(finalCombo:Int):Void {
    if (!cmb_on || cbkHudOff) return;
    var mob:Bool = isMobile;
    try {
        var numStr:String = "" + finalCombo;
        var labelStr:String = cbkTr("core.combos");
        var spNum:Float = mob ? 28.0 : 36.0;
        var spLabel:Float = mob ? 18.0 : 22.0;
        var startY:Float = FlxG.height * 0.38;
        var numX:Float = (FlxG.width * 0.5) - ((numStr.length * spNum) * 0.5);
        var labelX:Float = (FlxG.width * 0.5) - ((labelStr.length * spLabel) * 0.5);
        var numSize:Int = mob ? 42 : 54;
        var labelSize:Int = mob ? 24 : 32;
        var col:Int = cbkColor(cmb_colName, 0xFFFFFFFF, cbkNow());
        var spawned:Array<FlxText> = [];

        for (i in 0...numStr.length) spawned.push(cmb_text(numStr.charAt(i), numX + (i * spNum), startY, spNum + 10, numSize, 4, col, 1.0));
        for (j in 0...labelStr.length) spawned.push(cmb_text(labelStr.charAt(j), labelX + (j * spLabel), startY + (mob ? 44 : 56), spLabel + 6, labelSize, 3, col, 1.0));

        new FlxTimer().start(0.65, function(_:FlxTimer) {
            for (t in spawned) mx_removeHud(t);
        });
    } catch(e:Dynamic) {}
}

function cmb_goodNoteHit(note:Dynamic):Void {
    if (!cmb_on) return;
    var isSust:Bool = false;
    try { if (note != null && note.isSustainNote == true) isSust = true; } catch(e:Dynamic) {}
    if (isSust) return;
    cmb_checkMilestone(cbkCombo() + 1);
}

function cmb_noteMiss(note:Dynamic):Void {
    if (!cmb_on) return;
    var c:Int = cbkCombo();
    if (c >= 25) cmb_brokenPopup(c);
    cmb_lastMilestone = 0;
    #if android
    if (isMobile) { try { extension.vibration.Vibration.vibrate(50); } catch(e:Dynamic) {} }
    #end
}

// ---------------- MODULO: date and time ----------------
// Fecha y/o hora del dispositivo, abajo (izquierda / centro / derecha).


function dt_ensure():Void {
    if (timezoneTxt != null) return;
    try {
        timezoneTxt = new FlxText(0, FlxG.height - 85, FlxG.width, "", 18);
        timezoneTxt.setFormat(mx_font("PhantomMuff.ttf"), 18, 0xFFFFFFFF, "center", FlxTextBorderStyle.OUTLINE, 0xFF000000);
        cbkAdd(timezoneTxt);
    } catch(e:Dynamic) { timezoneTxt = null; }
}

// Mantiene el reloj por encima del bot de la HUD (si existe).
function dt_bringFront():Void {
    if (timezoneTxt == null) return;
    try {
        var g:Dynamic = getGameRef();
        if (g == null || g.aBot == null) return;
        var parent:Dynamic = (g.members != null) ? g : cbkState();
        if (parent == null || parent.members == null) return;
        var abIdx:Int = parent.members.indexOf(g.aBot);
        var dtIdx:Int = parent.members.indexOf(timezoneTxt);
        if (abIdx != -1 && dtIdx != -1 && dtIdx < abIdx) {
            parent.remove(timezoneTxt, false);
            parent.add(timezoneTxt);
        }
    } catch(e:Dynamic) {}
}

function dt_place():Void {
    if (timezoneTxt == null) return;
    var margin:Float = 24;
    var x:Float = 0;
    var w:Float = FlxG.width;
    var align:String = "center";
    if (dt_pos == "Left") { align = "left"; x = margin; w = FlxG.width - (margin * 2); }
    else if (dt_pos == "Right") { align = "right"; x = margin; w = FlxG.width - (margin * 2); }
    timezoneTxt.alignment = align;
    timezoneTxt.fieldWidth = w;
    timezoneTxt.setPosition(x, FlxG.height - 85);
}

function dt_string():String {
    var now:Date = Date.now();
    var sec:Int = now.getSeconds();
    if (sec == dt_lastSec && dt_lastStr != "") return dt_lastStr;
    dt_lastSec = sec;

    var lines:Array<String> = [];
    if (dt_showDate) {
        var month:Int = now.getMonth() + 1;
        var day:Int = now.getDate();
        lines.push((day < 10 ? "0" : "") + day + "/" + (month < 10 ? "0" : "") + month + "/" + now.getFullYear());
    }
    if (dt_showTime) {
        var h:Int = now.getHours();
        var m:Int = now.getMinutes();
        var mm:String = (m < 10 ? "0" : "") + m;
        var ss:String = (sec < 10 ? "0" : "") + sec;
        if (dt_format == "12 Hours") lines.push(((h % 12 == 0) ? 12 : h % 12) + ":" + mm + ":" + ss + (h >= 12 ? " PM" : " AM"));
        else lines.push((h < 10 ? "0" : "") + h + ":" + mm + ":" + ss);
    }
    dt_lastStr = lines.join("\n");
    return dt_lastStr;
}

function dt_apply():Void {
    dt_showTime = cbkOn("userShowTime");
    dt_showDate = cbkOn("userShowDate");
    dt_format = mx_pick(mx_str("userTimeFormat", "disabled"), ["24 Hours", "12 Hours"], "24 Hours");
    dt_pos = mx_pick(mx_str("userTimePosition", "disabled"), ["Left", "Center", "Right"], "Center");
    dt_colName = mx_str("userTimezoneColor", "disabled");
    if (!(dt_showTime || dt_showDate)) { mx_show(timezoneTxt, false, 0.0); return; }
    dt_ensure();
    if (timezoneTxt == null) return;
    dt_lastSec = -1;
    cbkTint(timezoneTxt, dt_colName, 0xFFFFFFFF);
    dt_place();
    timezoneTxt.cameras = [mx_hudCam()];
    mx_show(timezoneTxt, true, 1.0);
    dt_bringFront();
}

function dt_onCreatePost():Void { dt_apply(); }

function dt_onUpdatePost(e:Float):Void {
    if (timezoneTxt == null || !(dt_showTime || dt_showDate)) return;
    var s:String = dt_string();
    if (timezoneTxt.text != s) timezoneTxt.text = s;
}

// ---------------- MODULO: device image ----------------
// Icono del tipo de dispositivo (PC / celular), abajo a la izquierda.


function dev_apply():Void {
    var on:Bool = cbkOn("userDeviceShowImage");
    var tint:String = mx_str("userDeviceTintStyle", "disabled");
    if (!on) { mx_show(dev_spr, false, 0.0); return; }

    if (dev_spr == null) {
        dev_spr = new FlxSprite(0, 0);
        cbkAdd(dev_spr);
    }
    var cam:Dynamic = mx_screenCam();
    if (cam != null) dev_spr.cameras = [cam];

    if (!dev_loaded) {
        var name:String = isMobile ? "device/phone" : "device/pc";
        var gfx:Dynamic = mx_loadGraphic(name, "");
        if (gfx == null) {
            return;
        }
        dev_spr.loadGraphic(gfx);
        dev_spr.setGraphicSize(52, 52);
        dev_spr.updateHitbox();
        dev_loaded = true;
    }

    cbkTint(dev_spr, tint, 0xFFFFFFFF);
    dev_spr.setPosition(20, FlxG.height - dev_spr.height - 20);
    mx_show(dev_spr, true, 1.0);
}

function dev_onCreatePost():Void { dev_apply(); }

// ---------------- MODULO: disk ----------------
// Disco / vinilo que gira durante la cancion. Sigue la posicion del nombre de la cancion.


function disk_scale():Float {
    return isMobile ? 0.15 : 0.19;
}

function disk_imagePath():String {
    if (disk_type == "disk") return "discs/disk";
    if (disk_type == "custom") return "discs/custom";
    return "discs/Vinyl";
}

function disk_makeSprite(imagePath:String):FlxSprite {
    var spr:FlxSprite = new FlxSprite(0, 0);
    var loaded:Bool = false;
    try {
        var img:Dynamic = mx_loadGraphic(imagePath, "");
        if (img != null) { spr.loadGraphic(img); loaded = true; }
    } catch(e0:Dynamic) {}
    if (!loaded) { try { spr.loadGraphic(imagePath); loaded = true; } catch(e1:Dynamic) {} }
    if (!loaded) return null;
    cbkAdd(spr);
    return spr;
}

// Crea el disco, o lo recarga si cambio el tipo (disk / vinyl / custom).
function disk_load():Void {
    var path:String = disk_imagePath();
    if (vinylExtra != null && disk_path == path) return;
    if (vinylExtra != null) { mx_removeHud(vinylExtra); vinylExtra = null; }
    var spr:FlxSprite = disk_makeSprite(path);
    if (spr == null) spr = disk_makeSprite("CBK hud/vinyl_extra");
    vinylExtra = spr;
    disk_path = path;
}

function disk_place():Void {
    if (vinylExtra == null) return;
    var mob:Bool = isMobile;

    var key:String = disk_namePos + "|" + vinylExtra.width + "|" + vinylExtra.height + "|" + FlxG.width + "|" + FlxG.height;
    if (key == disk_layoutKey) return;
    disk_layoutKey = key;

    var isBottom:Bool = disk_namePos.indexOf("Bottom") != -1;
    var isCenter:Bool = disk_namePos.indexOf("Center") != -1;
    var isRight:Bool = disk_namePos.indexOf("Right") != -1;

    var marginX:Float = 20;
    var discW:Float = vinylExtra.width;
    var discH:Float = vinylExtra.height;
    var x:Float = marginX;
    var y:Float = isBottom ? (FlxG.height - discH - (mob ? 22 : 28)) : (mob ? 25 : 35);

    if (isCenter) {
        x = (FlxG.width - discW) * 0.5;
        if (isBottom) y = (FlxG.height - (mob ? 76 : 92)) - discH - 6;
        else y = mob ? 16 : 22;
    } else if (isRight) {
        x = FlxG.width - marginX - discW;
    }
    vinylExtra.setPosition(x, y);
}

function disk_apply():Void {
    disk_on = cbkOn("userShowVinyl");
    disk_type = mx_pick(mx_str("userDiscType", "disabled"), ["disk", "vinyl", "custom"], "vinyl");
    disk_mode = mx_pick(mx_str("userDiscSpeedMode", "disabled"), ["BPM", "Standard (x1)"], "BPM");
    disk_colName = mx_str("userDiscTintColor", "disabled");
    disk_namePos = mx_pick(mx_str("userSongNamePosition", "disabled"), ["Top-Left", "Top-Center", "Top-Right", "Bottom-Left", "Bottom-Center", "Bottom-Right"], "Top-Left");
    if (!disk_on) { mx_show(vinylExtra, false, 0.0); return; }
    disk_load();
    if (vinylExtra == null) return;

    var s:Float = disk_scale();
    vinylExtra.scale.set(s, s);
    vinylExtra.updateHitbox();
    cbkTint(vinylExtra, disk_colName, 0xFFFFFFFF);
    vinylExtra.cameras = [mx_hudCam()];
    mx_show(vinylExtra, true, 1.0);

    disk_layoutKey = "";
    disk_place();
}

function disk_onCreatePost():Void { disk_ending = false; disk_apply(); }

function disk_onUpdatePost(e:Float):Void {
    if (!disk_on || vinylExtra == null || !vinylExtra.visible || vinylExtra.alpha <= 0) return;

    if (disk_mode == "BPM") {
        var speed:Float = 90.0;
        try {
            if (Conductor != null && Conductor.bpm != null && (Conductor.bpm * 1.0) > 0) speed = 90.0 * ((Conductor.bpm * 1.0) / 100.0);
        } catch(e0:Dynamic) {}
        disk_speed = speed;
    } else {
        disk_speed = 60.0;
    }

    if (disk_ending) disk_speed = FlxMath.lerp(disk_speed, 0, e * 4.0);
    vinylExtra.angle += disk_speed * e;
}

// ---------------- MODULO: edges ----------------
// Bordes izquierdo y derecho de la HUD (detras del resto de la HUD).


// [izq, der, izq (respaldo), der (respaldo)]
function edge_names(style:String):Array<String> {
    if (style == "tinted edge") return ["CBK HUD/left_edge", "CBK HUD/right_edge", "CBK HUD/left_edge", "CBK HUD/right_edge"];
    if (style == "CBK edge old") return ["CBK HUD/CBK-left_edge-old", "CBK HUD/CBK-right_edge-old", "CBK HUD/CBK-left_edge", "CBK HUD/CBK-right_edge"];
    if (style == "tinted edge old") return ["CBK HUD/left_edge-old", "CBK HUD/right_edge-old", "CBK HUD/left_edge", "CBK HUD/right_edge"];
    return ["CBK HUD/CBK-left_edge", "CBK HUD/CBK-right_edge", "CBK HUD/CBK-left_edge", "CBK HUD/CBK-right_edge"];
}

function edge_ensure():Void {
    if (leftEdge != null && rightEdge != null) return;
    var g:Dynamic = getGameRef();
    var cam:Dynamic = mx_hudCam();
    leftEdge = new FlxSprite(0, 0);
    rightEdge = new FlxSprite(0, 0);
    leftEdge.scrollFactor.set(0, 0);
    rightEdge.scrollFactor.set(0, 0);
    if (cam != null) { leftEdge.cameras = [cam]; rightEdge.cameras = [cam]; }
    mx_track(leftEdge);
    mx_track(rightEdge);
    // cbkEnforceLayerOrder() los mantiene delante de las barras negras.
    try {
        if (g != null && g.insert != null) { g.insert(0, leftEdge); g.insert(1, rightEdge); }
        else { cbkState().insert(0, leftEdge); cbkState().insert(1, rightEdge); }
    } catch(e:Dynamic) {
        try { cbkState().add(leftEdge); cbkState().add(rightEdge); } catch(e2:Dynamic) {}
    }
}

function edge_loadOne(spr:FlxSprite, primary:String, fallback:String, isRight:Bool):Void {
    var gfx:Dynamic = mx_loadGraphic(primary, fallback);
    if (gfx == null || spr == null) return;
    var size:Int = Std.int(FlxG.height);
    spr.loadGraphic(gfx);
    spr.setGraphicSize(size, size);
    spr.updateHitbox();
    spr.setPosition(isRight ? (FlxG.width - spr.width + 1) : 0, 0);
}

function edge_apply():Void {
    var style:String = mx_pick(mx_str("userEdgesStyle", "disabled"), ["CBK edge", "tinted edge", "CBK edge old", "tinted edge old"], "disabled");
    var tint:String = mx_pick(mx_str("userEdgeTint", "disabled"), ["player", "opponent", "both"], "disabled");
    if (style == "disabled") {
        mx_show(leftEdge, false, 0.0);
        mx_show(rightEdge, false, 0.0);
        return;
    }
    edge_ensure();

    var key:String = style + "|" + FlxG.width + "|" + FlxG.height;
    if (key != edge_key) {
        var n:Array<String> = edge_names(style);
        edge_loadOne(leftEdge, n[0], n[2], false);
        edge_loadOne(rightEdge, n[1], n[3], true);
        edge_key = key;
    }

    var cam:Dynamic = mx_hudCam();
    if (cam != null) { leftEdge.cameras = [cam]; rightEdge.cameras = [cam]; }
    mx_show(leftEdge, true, 1.0);
    mx_show(rightEdge, true, 1.0);

    var tinted:Bool = (style == "tinted edge" || style == "tinted edge old") && tint != "disabled";
    var leftCol:Int = 0xFFFFFFFF;
    var rightCol:Int = 0xFFFFFFFF;
    if (tinted) {
        if (tint == "player") { leftCol = mx_charTint(true); rightCol = leftCol; }
        else if (tint == "opponent") { leftCol = mx_charTint(false); rightCol = leftCol; }
        else if (tint == "both") { leftCol = mx_charTint(false); rightCol = mx_charTint(true); }
    }
    leftEdge.color = leftCol;
    rightEdge.color = rightCol;
}

function edge_onCreatePost():Void { edge_apply(); }

// ---------------- MODULO: error meter ----------------
// Medidor de error de timing: golpes antes / despues de tiempo.





function em_applyPrecision():Void {
    if (em_prec == "High") { em_maxRange = 65.0; em_keepW = 0.45; em_hitW = 0.55; em_lerpSpeed = 18.0; }
    else if (em_prec == "Low") { em_maxRange = 145.0; em_keepW = 0.85; em_hitW = 0.15; em_lerpSpeed = 7.0; }
    else { em_maxRange = 100.0; em_keepW = 0.70; em_hitW = 0.30; em_lerpSpeed = 12.0; }
}

function em_create():Void {
    if (em_bg != null) return;
    try {
        var x0:Float = (FlxG.width - em_width) * 0.5;
        var y0:Float = FlxG.height * 0.5;

        em_bg = new FlxSprite(x0 - 2, y0 - 2).makeGraphic(Std.int(em_width + 4), Std.int(em_height + 4), 0xFF000000);
        em_bg.alpha = 0;
        cbkAdd(em_bg);

        em_parts = [];
        var curX:Float = x0;
        for (i in 0...em_ratios.length) {
            var sub:Float = em_width * em_ratios[i];
            var w:Int = Math.round(curX + sub) - Math.round(curX);
            var part:FlxSprite = new FlxSprite(Math.round(curX), y0).makeGraphic(w, Std.int(em_height), em_colors[i]);
            part.alpha = 0;
            cbkAdd(part);
            em_parts.push(part);
            curX += sub;
        }

        em_center = new FlxSprite(x0 + (em_width * 0.5) - 1, y0 - 3).makeGraphic(2, Std.int(em_height + 6), 0xFFFFFFFF);
        em_center.alpha = 0;
        cbkAdd(em_center);

        var font:String = mx_font("vcr.ttf");
        var px:Float = (FlxG.width * 0.5) - 8;
        var py:Float = (FlxG.height * 0.5) - 20;

        em_pointer = new FlxText(px, py, 20, "v", 18);
        em_pointer.setFormat(font, 18, 0xFFFFFFFF, "center", FlxTextBorderStyle.OUTLINE, 0xFF000000);
        em_pointer.borderSize = 1.2;
        em_pointer.alpha = 0;

        em_ms = new FlxText(px - 40, py - 18, 100, "", 14);
        em_ms.setFormat(font, 14, 0xFFFFFFFF, "center", FlxTextBorderStyle.OUTLINE, 0xFF000000);
        em_ms.borderSize = 1.2;
        em_ms.alpha = 0;

        em_pointerX = px;
        cbkAdd(em_pointer);
        cbkAdd(em_ms);
    } catch(e:Dynamic) {}
}

function em_setVisible(on:Bool):Void {
    var a:Float = (on && em_hudAppeared) ? 0.85 : 0.0;
    var full:Float = (on && em_hudAppeared) ? 1.0 : 0.0;
    var vis:Bool = (on && !cbkHudOff);
    try {
        if (em_bg != null) { em_bg.visible = vis; em_bg.alpha = a; }
        for (part in em_parts) { if (part != null) { part.visible = vis; part.alpha = a; } }
        if (em_center != null) { em_center.visible = vis; em_center.alpha = full; }
        if (em_pointer != null) { em_pointer.visible = vis; em_pointer.alpha = full; }
        if (em_ms != null) { em_ms.visible = vis; if (!on) em_ms.alpha = 0.0; }
    } catch(e:Dynamic) {}
}

function em_hudAppear():Void {
    if (em_hudAppeared || !em_on || em_bg == null) return;
    em_hudAppeared = true;

    FlxTween.tween(em_bg, {alpha: 0.85}, 0.4, {ease: FlxEase.quadOut, startDelay: 0.1});
    for (i in 0...em_parts.length) {
        var part:FlxSprite = em_parts[i];
        if (part == null) continue;
        part.scale.y = 0;
        FlxTween.tween(part.scale, {y: 1.0}, 0.4, {ease: FlxEase.backOut, startDelay: 0.1 + (i * 0.03)});
        FlxTween.tween(part, {alpha: 0.85}, 0.4, {ease: FlxEase.quadOut, startDelay: 0.1});
    }
    if (em_center != null) FlxTween.tween(em_center, {alpha: 1.0}, 0.4, {ease: FlxEase.quadOut, startDelay: 0.15});
    if (em_pointer != null) FlxTween.tween(em_pointer, {alpha: 1.0}, 0.4, {ease: FlxEase.quadOut, startDelay: 0.15});
}

// Altura media de los strums (el medidor se coloca arriba o abajo de ellos).
function em_strumY():Float {
    var g:Dynamic = getGameRef();
    try {
        if (g != null && g.strumLineNotes != null && g.strumLineNotes.members != null) {
            var sum:Float = 0.0;
            var cnt:Int = 0;
            for (n in g.strumLineNotes.members) {
                if (n != null && n.visible) { sum += n.y; cnt++; }
            }
            if (cnt > 0) return sum / cnt;
        }
    } catch(e:Dynamic) {}
    return (em_pos == "Up") ? 56.0 : (FlxG.height - 156.0);
}

function em_position():Void {
    if (em_parts.length == 0) return;
    try {
        var strumY:Float = em_strumY();
        var y:Float = (em_pos == "Up")
            ? Math.max(40.0, strumY + 118.0)
            : Math.min(FlxG.height - em_height - 24.0, Math.max(40.0, strumY - em_height - 26.0));
        var startX:Float = (FlxG.width - em_width) * 0.5;
        var curX:Float = startX;

        if (em_bg != null) { em_bg.x = startX - 2; em_bg.y = y - 2; }
        for (i in 0...em_parts.length) {
            var part:FlxSprite = em_parts[i];
            if (part != null) { part.x = Math.round(curX); part.y = y; }
            curX += em_width * em_ratios[i];
        }
        if (em_center != null) { em_center.x = startX + (em_width * 0.5) - 1; em_center.y = y - 3; }
    } catch(e:Dynamic) {}
}

function em_spawnHitBar(diff:Float):Void {
    var g:Dynamic = getGameRef();
    if (g == null || em_parts.length == 0) return;
    try {
        var startX:Float = em_parts[0].x;
        var clamped:Float = FlxMath.bound(diff, -em_maxRange, em_maxRange);
        var relX:Float = (em_width * 0.5) + ((clamped / em_maxRange) * (em_width * 0.5));

        var hitColor:Int = 0xFF33FF33;
        var sum:Float = 0;
        for (i in 0...em_ratios.length) {
            var sub:Float = em_width * em_ratios[i];
            if (relX >= sum && relX <= sum + sub) { hitColor = em_colors[i]; break; }
            sum += sub;
        }
        if (relX > em_width) hitColor = em_colors[em_colors.length - 1];
        if (relX < 0) hitColor = em_colors[0];

        // las barras se reutilizan: nada de crear y destruir un sprite por nota
        var bar:Dynamic = em_free.length > 0 ? em_free.pop() : null;
        if (bar == null) {
            bar = new FlxSprite(0, 0).makeGraphic(6, Std.int(em_height + 8), 0xFFFFFFFF);
            bar.scrollFactor.set(0, 0);
            em_hits.push(bar);
            // Se inserta justo antes de la linea central para quedar debajo de ella.
            var idx:Int = (g.members != null && em_center != null) ? g.members.indexOf(em_center) : -1;
            if (idx != -1 && g.insert != null) { g.insert(idx, bar); mx_track(bar); }
            else cbkAdd(bar);
        } else bar.revive();
        bar.setPosition(startX + relX - 3, em_parts[0].y - 4);
        bar.color = hitColor;
        bar.alpha = 1.0;
        bar.cameras = [mx_hudCam()];
        bar.visible = !cbkHudOff;

        FlxTween.tween(bar, {alpha: 0}, 2.5, {
            ease: FlxEase.quadOut,
            startDelay: 2.5,
            onComplete: function(twn:FlxTween) { bar.kill(); em_free.push(bar); }
        });
    } catch(e:Dynamic) {}
}

function em_showMs(diff:Float):Void {
    if (em_ms == null) return;
    try {
        em_ms.text = (diff > 0 ? "+" : "") + Std.int(diff) + "ms";
        em_ms.alpha = 1.0;
        FlxTween.cancelTweensOf(em_ms);
        FlxTween.tween(em_ms, {alpha: 0}, 0.8, {ease: FlxEase.quadOut, startDelay: 0.2});
    } catch(e:Dynamic) {}
}

function em_apply():Void {
    em_on = cbkOn("userShowErrorMeter");
    em_pos = mx_pick(mx_str("userErrorMeterPosition", "disabled"), ["Up", "Down"], "Down");
    em_prec = mx_pick(mx_str("userErrorMeterPrecision", "disabled"), ["Normal", "High", "Low"], "Normal");
    em_applyPrecision();
    if (em_on) em_create();
    em_setVisible(em_on);
    em_position();
    if (em_on && em_started && !em_hudAppeared) em_hudAppear();
}

function em_onCreatePost():Void {
    em_avg = 0.0;
    em_hudAppeared = false;
    em_started = false;
    em_lastHitNote = null;
    em_apply();
}

function em_onSongStart():Void {
    em_started = true;
    em_apply();
    em_hudAppear();
}

function em_goodNoteHit(note:Dynamic):Void {
    if (!em_on || !em_started || !em_hudAppeared || em_parts.length == 0) return;
    if (note == null || note == em_lastHitNote) return;   // el motor puede llamar varios hooks por la misma nota
    em_lastHitNote = note;
    try {
        if (note.isSustainNote == true) return;
        var diff:Float = Conductor.songPosition - note.strumTime;
        em_avg = (em_avg * em_keepW) + (diff * em_hitW);
        em_spawnHitBar(diff);
        em_showMs(diff);
    } catch(e:Dynamic) {}
}

function em_onUpdatePost(elapsed:Float):Void {
    if (!em_on || !em_started || em_parts.length == 0 || em_pointer == null) return;
    try {
        // seguir a los strums 10 veces por segundo (cada frame si hay modchart)
        em_posT += elapsed;
        if (stm_mc || em_posT >= 0.1) { em_posT = 0.0; em_position(); }
        var startX:Float = em_parts[0].x;
        var avg:Float = FlxMath.bound(em_avg, -em_maxRange, em_maxRange);
        var idealX:Float = startX + (em_width * 0.5) + ((avg / em_maxRange) * (em_width * 0.5)) - 8;
        em_pointerX = FlxMath.lerp(em_pointerX, idealX, FlxMath.bound(elapsed * em_lerpSpeed, 0, 1));
        em_pointer.x = em_pointerX;

        var up:Bool = (em_pos == "Up");
        var mark:String = up ? "^" : "v";
        if (em_pointer.text != mark) em_pointer.text = mark;
        em_pointer.y = up ? (em_parts[0].y + em_height + 4) : (em_parts[0].y - 20);
        if (em_ms != null) {
            em_ms.x = em_pointer.x + (em_pointer.width * 0.5) - (em_ms.width * 0.5);
            em_ms.y = up ? (em_pointer.y + em_pointer.height + 2) : (em_pointer.y - 18);
        }
    } catch(e:Dynamic) {}
}

// ---------------- MODULO: name song ----------------
// Titulo de la cancion, tiempo restante y aviso BOTPLAY. Se corre si hay disco (misma posicion).


function ns_botplay():Bool {
    var g:Dynamic = getGameRef();
    try { if (g != null && g.cpuControlled == true) return true; } catch(e:Dynamic) {}
    return false;
}

function ns_makeText(text:String, size:Int):FlxText {
    var w:Float = (FlxG != null && FlxG.width > 0) ? FlxG.width : 1280;
    var t:FlxText = new FlxText(0, 0, w, text, size);
    t.setFormat(mx_font("PhantomMuff.ttf"), size, 0xFFFFFFFF, "left", FlxTextBorderStyle.OUTLINE, 0xFF000000);
    t.borderSize = size >= 30 ? 2.5 : 1.5;
    t.alpha = 0;
    cbkAdd(t);
    return t;
}

function ns_ensure():Void {
    if (songNameText != null && songTimeText != null && botplayIndicator != null) return;
    var mob:Bool = isMobile;
    var g:Dynamic = getGameRef();

    var raw:String = "Unknown";
    try {
        if (PlayState != null && PlayState.SONG != null && PlayState.SONG.song != null) raw = Std.string(PlayState.SONG.song);
        else if (g != null && g.songName != null && Std.string(g.songName) != "") raw = Std.string(g.songName);
    } catch(e:Dynamic) {}
    ns_fullName = StringTools.replace(raw, "-", " ");

    try {
        botplayIndicator = ns_makeText(cbkTr("core.botplay"), mob ? 12 : 14);
        botplayIndicator.color = 0xFFFF5555;
        songTimeText = ns_makeText("-0:00 / 0:00", mob ? 13 : 15);
        songNameText = ns_makeText(ns_fullName, mob ? 20 : 24);
        songNameText.wordWrap = true;
    } catch(e2:Dynamic) {}
}

function ns_place():Void {
    var mob:Bool = isMobile;
    var discW:Float = 0.0;
    var discH:Float = 0.0;
    if (ns_vinyl) {   // solo cuenta el disco si esta activado (si no, el texto no se corre)
        try {
            var v:Dynamic = cbkGetMemberSafe("vinylExtra");
            if (v != null) { discW = v.width; discH = v.height; }
        } catch(e:Dynamic) {}
    }

    var key:String = ns_pos + "|" + ns_vinyl + "|" + discW + "|" + discH + "|" + FlxG.width + "|" + FlxG.height;
    if (key == ns_layoutKey) return;
    ns_layoutKey = key;

    var isBottom:Bool = ns_pos.indexOf("Bottom") != -1;
    var isCenter:Bool = ns_pos.indexOf("Center") != -1;
    var isRight:Bool = ns_pos.indexOf("Right") != -1;

    var marginX:Float = 20;
    var gapX:Float = (discW > 0) ? 14 : 0;
    var blockW:Float = mob ? 260 : 340;
    var lineH:Float = mob ? 48 : 60;
    var boxH:Float = (discH > 0) ? discH : lineH;   // sin disco, abajo se usa la altura del texto (no se sale de la pantalla)

    var discX:Float = marginX;
    var discY:Float = isBottom ? (FlxG.height - boxH - (mob ? 22 : 28)) : (mob ? 25 : 35);
    var align:String = "left";
    var textX:Float = discX + discW + gapX;
    var textY:Float = discY + ((boxH - lineH) * 0.5);
    if (textY < discY) textY = discY;

    if (isCenter) {
        align = "center";
        textX = (FlxG.width - blockW) * 0.5;
        if (isBottom) textY = FlxG.height - (mob ? 76 : 92);
        else { discY = mob ? 16 : 22; textY = discY + ((discH > 0) ? (discH + 6) : 0); }
    } else if (isRight) {
        align = "right";
        discX = FlxG.width - marginX - discW;
        textX = discX - gapX - blockW;
        textY = discY + ((boxH - lineH) * 0.5);
        if (textY < discY) textY = discY;
    }

    if (songNameText != null) { songNameText.fieldWidth = blockW; songNameText.alignment = align; songNameText.setPosition(textX, textY); }
    if (songTimeText != null) { songTimeText.fieldWidth = blockW; songTimeText.alignment = align; songTimeText.setPosition(textX, textY + (mob ? 24 : 30)); }
    if (botplayIndicator != null) { botplayIndicator.fieldWidth = blockW; botplayIndicator.alignment = align; botplayIndicator.setPosition(textX, textY + (mob ? 42 : 50)); }
}

function ns_updateBotplay():Void {
    if (botplayIndicator == null) return;
    var bot:Bool = ns_botplay();
    ns_lastBot = bot;
    botplayIndicator.text = bot ? cbkTr("core.botplay") : "";
    mx_show(botplayIndicator, bot, 0.85);
}

function ns_apply():Void {
    ns_show = cbkOn("userShowSongName");
    ns_pos = mx_pick(mx_str("userSongNamePosition", "disabled"), ["Top-Left", "Top-Center", "Top-Right", "Bottom-Left", "Bottom-Center", "Bottom-Right"], "Top-Left");
    ns_colName = mx_str("userSongNameColor", "disabled");
    ns_vinyl = cbkOn("userShowVinyl");
    if (!ns_show) {
        mx_show(songNameText, false, 0.0);
        mx_show(songTimeText, false, 0.0);
        mx_show(botplayIndicator, false, 0.0);
        return;
    }
    ns_ensure();

    var cam:Dynamic = mx_hudCam();
    if (songNameText != null) {
        cbkTint(songNameText, ns_colName, 0xFFFFFFFF);
        if (cam != null) songNameText.cameras = [cam];
        mx_show(songNameText, true, 1.0);
    }
    if (songTimeText != null) {
        cbkTint(songTimeText, ns_colName, 0xFFFFFFFF);
        if (cam != null) songTimeText.cameras = [cam];
        mx_show(songTimeText, true, 1.0);
    }
    if (botplayIndicator != null && cam != null) botplayIndicator.cameras = [cam];
    ns_updateBotplay();

    ns_layoutKey = "";
    ns_place();
}

function ns_onCreatePost():Void { ns_ending = false; ns_apply(); }

function ns_onUpdatePost(e:Float):Void {
    if (!ns_show || songTimeText == null) return;
    ns_place();
    if (ns_botplay() != ns_lastBot) ns_updateBotplay();

    var m:Array<Float> = mx_songMetrics(ns_ending);
    var leftSecs:Int = Math.floor(Math.max(0.0, m[1] - m[0]) / 1000.0);
    var maxSecs:Int = Math.floor(m[1] / 1000.0);
    var leftSec:Int = leftSecs % 60;
    var maxSec:Int = maxSecs % 60;
    var s:String = "-" + Math.floor(leftSecs / 60) + ":" + (leftSec < 10 ? "0" : "") + leftSec + " / " + Math.floor(maxSecs / 60) + ":" + (maxSec < 10 ? "0" : "") + maxSec;
    if (s != ns_lastTime) { ns_lastTime = s; songTimeText.text = s; }
}

// ---------------- MODULO: progress bar ----------------
// Barra de progreso de la cancion en un borde de la pantalla (Top / Bottom / Left / Right).


function pb_vertical():Bool {
    return (pb_pos == "Left" || pb_pos == "Right");
}

function pb_ensure():Void {
    if (screenTimeBarBg != null && screenTimeBarFill != null) return;
    screenTimeBarBg = new FlxSprite(0, 0);
    screenTimeBarFill = new FlxSprite(0, 0);
    screenTimeBarBg.alpha = 0;
    screenTimeBarFill.alpha = 0;
    cbkAdd(screenTimeBarBg);
    cbkAdd(screenTimeBarFill);
}

// Los graficos se rehacen solo si cambia la posicion o el tamano de pantalla; el avance es solo escala.
function pb_layout():Void {
    var w:Int = Std.int(FlxG.width);
    var h:Int = Std.int(FlxG.height);
    if (pb_pos == pb_keyPos && w == pb_keyW && h == pb_keyH) return;
    pb_keyPos = pb_pos; pb_keyW = w; pb_keyH = h;

    var vert:Bool = pb_vertical();
    var bw:Int = vert ? pb_thick : w;
    var bh:Int = vert ? h : pb_thick;
    var x:Float = (pb_pos == "Right") ? (w - pb_thick) : 0;
    var y:Float = (pb_pos == "Bottom") ? (h - pb_thick) : 0;

    screenTimeBarBg.makeGraphic(bw, bh, 0xFF000000);
    screenTimeBarBg.setPosition(x, y);
    screenTimeBarFill.makeGraphic(bw, bh, 0xFFFFFFFF);
    screenTimeBarFill.origin.set(0, vert ? h : 0);   // vertical: crece desde abajo
    screenTimeBarFill.setPosition(x, y);
    pb_lastRatio = -1.0;
}

function pb_update():Void {
    if (!pb_on || screenTimeBarFill == null) return;
    pb_layout();

    var m:Array<Float> = mx_songMetrics(pb_ending);
    var ratio:Float = (m[1] > 0) ? FlxMath.bound(m[0] / m[1], 0, 1) : 0;
    if (Math.abs(ratio - pb_lastRatio) < 0.0005) return;
    pb_lastRatio = ratio;

    var r:Float = Math.max(ratio, 0.0001);
    if (pb_vertical()) screenTimeBarFill.scale.set(1, r);
    else screenTimeBarFill.scale.set(r, 1);
}

function pb_apply():Void {
    pb_on = cbkOn("userSongProgressBar");
    pb_pos = mx_pick(mx_str("userBarPosition", "disabled"), ["Top", "Bottom", "Left", "Right"], "Top");
    pb_colName = mx_str("userProgressBarColor", "disabled");
    if (!pb_on) {
        mx_show(screenTimeBarBg, false, 0.0);
        mx_show(screenTimeBarFill, false, 0.0);
        return;
    }
    pb_ensure();
    pb_layout();

    var cam:Dynamic = mx_hudCam();
    if (cam != null) { screenTimeBarBg.cameras = [cam]; screenTimeBarFill.cameras = [cam]; }
    mx_show(screenTimeBarBg, true, 0.6);
    mx_show(screenTimeBarFill, true, 1.0);
    cbkTint(screenTimeBarFill, pb_colName, 0xFFFFFFFF);

    pb_lastRatio = -1.0;
    pb_update();
}

function pb_onCreatePost():Void { pb_ending = false; pb_keyW = -1; pb_apply(); }

function pb_onUpdatePost(e:Float):Void { pb_update(); }

// ---------------- MODULO: tps ----------------
// Contador de toques por segundo (TPS actual y maximo), abajo.


function tps_ensure():Void {
    if (tpsTxt != null) return;
    try {
        tpsTxt = new FlxText(24, FlxG.height - 135, FlxG.width - 48, cbkTr("core.tps") + ": 0 (" + cbkTr("core.max") + ": 0)", 18);
        tpsTxt.setFormat(mx_font("PhantomMuff.ttf"), 18, 0xFFFFFFFF, "left", FlxTextBorderStyle.OUTLINE, 0xFF000000);
        tpsTxt.borderSize = 2;
        cbkAdd(tpsTxt);
    } catch(e:Dynamic) { tpsTxt = null; }
}

function tps_place():Void {
    if (tpsTxt == null) return;
    var margin:Float = 24;
    tpsTxt.fieldWidth = FlxG.width - (margin * 2);
    tpsTxt.alignment = (tps_pos == "Center") ? "center" : ((tps_pos == "Right") ? "right" : "left");
    tpsTxt.setPosition(margin, FlxG.height - 135);
}

function tps_apply():Void {
    tps_on = cbkOn("userShowTPS");
    tps_pos = mx_pick(mx_str("userTPSPosition", "disabled"), ["Left", "Center", "Right"], "Left");
    tps_colName = mx_str("userTPSColor", "disabled");
    if (!tps_on) { mx_show(tpsTxt, false, 0.0); return; }
    tps_ensure();
    if (tpsTxt == null) return;
    cbkTint(tpsTxt, tps_colName, 0xFFFFFFFF);
    tps_place();
    tpsTxt.cameras = [mx_hudCam()];
    mx_show(tpsTxt, true, 1.0);
}

function tps_registerTap(note:Dynamic, fromCallback:Bool):Void {
    if (note != null) {
        var isSust:Bool = false;
        var mustPress:Bool = true;
        try { if (note.isSustainNote == true) isSust = true; } catch(e0:Dynamic) {}
        try { if (note.mustPress != null) mustPress = (note.mustPress == true); } catch(e1:Dynamic) {}
        if (isSust || !mustPress) return;
    }
    var now:Float = cbkNow();
    if (fromCallback) {
        tps_callbackUsed = true;
        if (tps_lastTap > 0 && (now - tps_lastTap) < 0.004) return;   // varios hooks por el mismo toque
    }
    tps_lastTap = now;
    tps_stamps.push(now);
}

// Si el motor no avisa los toques por callback, se deducen del combo / aciertos.
function tps_syncFallback():Void {
    var g:Dynamic = getGameRef();
    if (g == null) return;
    var combo:Int = 0;
    var hits:Int = 0;
    try { if (g.combo != null) combo = Std.int(g.combo); } catch(e0:Dynamic) {}
    try { if (g.songHits != null) hits = Std.int(g.songHits); } catch(e1:Dynamic) {}

    if (!tps_callbackUsed) {
        var dHits:Int = hits - tps_lastHits;
        var dCombo:Int = combo - tps_lastCombo;
        var add:Int = (dHits > 0) ? dHits : ((dCombo > 0) ? dCombo : 0);
        if (add > 0 && add <= 8) {
            var now:Float = cbkNow();
            for (i in 0...add) tps_stamps.push(now);
        }
    }
    tps_lastCombo = combo;
    tps_lastHits = hits;
}

function tps_onCreatePost():Void {
    tps_stamps = []; tps_cur = 0; tps_max = 0; tps_lastShown = ""; tps_lastTap = -1.0;
    tps_lastCombo = 0; tps_lastHits = 0; tps_callbackUsed = false;
    tps_apply();
}

function tps_goodNoteHit(note:Dynamic):Void { tps_registerTap(note, true); }

function tps_onUpdatePost(e:Float):Void {
    if (tpsTxt == null || !tps_on) return;
    tps_syncFallback();

    var now:Float = cbkNow();
    while (tps_stamps.length > 0 && (now - tps_stamps[0]) > 1.0) tps_stamps.shift();

    tps_cur = tps_stamps.length;
    if (tps_cur > tps_max) tps_max = tps_cur;

    var s:String = cbkTr("core.tps") + ": " + tps_cur + " (" + cbkTr("core.max") + ": " + tps_max + ")";
    if (s != tps_lastShown) { tps_lastShown = s; tpsTxt.text = s; }
}


// ---------------- MODULO: health drain ----------------

// Si otro script/motor ya drena la vida, el drenaje del CBK se apaga solo.

function hd_onCreatePost() {
    hd_prev = -1.0; hd_ourFrame = 0.0; hd_oppFlag = false; hd_plyFlag = false;
    hd_lastMisses = 0.0; hd_hits = 0; hd_external = false; hd_quiet = 0;
}

function hd_goodNoteHit(note) { hd_plyFlag = true; }

// Se llama al inicio de cada frame: busca bajadas de vida con nota del oponente que no vengan de nosotros.
function hd_check() {
    if (!cbkCHd) { hd_oppFlag = false; hd_plyFlag = false; hd_ourFrame = 0.0; return; }
    var g:Dynamic = cbkState();
    if (g == null) return;
    var hp:Float = mod_getNum(g, "health");
    var misses:Float = mod_getNum(g, "songMisses");
    if (hd_prev >= 0.0 && hd_oppFlag && !hd_plyFlag && misses == hd_lastMisses) {
        var unexplained:Float = (hd_prev - hp) - hd_ourFrame;
        if (!hd_external) {
            if (unexplained > 0.004) {
                hd_hits++;
                if (hd_hits >= 1) {
                    hd_external = true;
                    hd_quiet = 0;
                    // devolver lo que el CBK ya habia quitado en este mismo golpe
                    if (hd_ourFrame > 0.0) mod_setHealth(g, hp + hd_ourFrame);
                }
            }
        } else {
            // con el drenaje del CBK apagado, cualquier bajada con nota del oponente viene del otro drenaje
            if (unexplained > 0.004) {
                hd_quiet = 0;
            } else if (hd_prev > 0.15) {   // con la vida casi en el piso no se puede saber
                hd_quiet++;
                if (hd_quiet >= 8) {
                    hd_external = false;
                    hd_hits = 0;
                    hd_quiet = 0;
                }
            }
        }
    }
    hd_oppFlag = false; hd_plyFlag = false; hd_ourFrame = 0.0; hd_lastMisses = misses;
}

function hd_snapshot() {
    if (!cbkCHd) return;
    var g:Dynamic = cbkState();
    if (g != null) hd_prev = mod_getNum(g, "health");
}

// intensityDrainage = vida quitada por nota del oponente.
// drainageLimit = vida minima (0 a 2) hasta donde llega el drenaje. 0.0 = limite de seguridad 0.1.

function hd_opponentNoteHit(note) {
    if (!cbkCHd) return;
    hd_oppFlag = true;
    if (hd_external) return;
    var amt:Float = cbkCHdAmt;
    if (amt <= 0.0) return;
    var hpFloor:Float = cbkCHdFloor;
    try { if (note != null && note.isSustainNote == true) amt = amt * 0.35; } catch(eS:Dynamic) {}
    var g:Dynamic = cbkState();
    if (g == null) return;
    var hpBefore:Float = mod_getHealth(g);
    if (hpBefore > hpFloor) mod_setHealth(g, Math.max(hpFloor, hpBefore - amt));
    var applied:Float = hpBefore - mod_getHealth(g);
    if (applied > 0.0) hd_ourFrame += applied;
}

// ---------------- MODULO: modifiers ----------------


// "Solo perfectos": umbral de precisión (0..1) segun gpPerfectsOnly; -1 = desactivado.
function mod_perfCalc():Float {
    var v:Dynamic = cbkGet("gpPerfectsOnly");
    if (cbkIsOff(v)) return -1.0;
    var p:Float = Std.parseFloat(Std.string(v));   // "95% (S)" -> 95
    if (Math.isNaN(p) || p <= 0.0) return -1.0;
    return p / 100.0;
}

function mod_getHealth(g:Dynamic):Float {
    try {
        var v:Dynamic = g.health;
        if (v != null) {
            var f:Float = v * 1.0;
            if (!Math.isNaN(f)) return f;
        }
    } catch(e:Dynamic) {}
    return mod_getNum(g, "health");
}

function mod_setHealth(g:Dynamic, v:Float):Void {
    try { g.health = v; } catch(e:Dynamic) { setProp("health", v); }
}

function mod_getNum(g:Dynamic, name:String):Float {
    try {
        var v:Dynamic = Reflect.getProperty(g, name);
        if (v == null) return 0.0;
        var f:Float = v * 1.0;   // sin convertir a texto: esto corre varias veces por cuadro
        return Math.isNaN(f) ? 0.0 : f;
    } catch(e:Dynamic) {}
    return 0.0;
}

function mod_onUpdatePost(e) {
    var th:Float = mod_perfThreshold();
    if (th < 0.0) return;
    if (!started || isSongEnding) return;   // sin esto podia matarte justo al terminar la cancion
    var g:Dynamic = cbkState();
    if (g == null) return;
    try { if (g.cpuControlled == true) return; } catch(e0:Dynamic) {}

    var played:Float = mod_getNum(g, "totalPlayed");
    if (played <= 0.0) played = mod_getNum(g, "songHits") + mod_getNum(g, "songMisses");
    if (played <= 0.0) return;

    var acc:Float = mod_getNum(g, "ratingPercent");
    var dt:Float = (e == null) ? 0.0 : e;
    if (dt > 0.1) dt = 0.1;

    if (acc >= th - 0.00005) {
        mod_perfWarned = false;
        // al recuperar precision el drenaje se calma poco a poco (no se reinicia de golpe)
        mod_perfBelowTime = Math.max(0.0, mod_perfBelowTime - dt * 2.0);
        return;
    }

    if (!mod_perfWarned) {
        mod_perfWarned = true;
        var accS:String = Std.string(Math.round(acc * 10000) / 100); var thS:String = Std.string(Math.round(th * 100));
    }

    // drenaje progresivo: cada segundo bajo el porcentaje es mas fuerte (sube hasta el tope).
    // Se resta sobre la vida actual cada frame, asi que acertar notas sigue sumando barra.
    mod_perfBelowTime += dt;
    var ramp:Float = Math.min(1.0, mod_perfBelowTime / mod_perfRampSecs);
    var rate:Float = mod_perfDrainBase + (mod_perfDrainMax - mod_perfDrainBase) * ramp;
    var hp:Float = mod_getHealth(g) - rate * dt;
    if (hp < 0.0) hp = 0.0;
    mod_setHealth(g, hp);
    if (hp <= 0.0) { try { g.doDeathCheck(true); } catch(e1:Dynamic) {} }
}

// ---- Multiplicador de puntaje (estilo Guitar Hero) ----
// Cada 100 notas seguidas sube el multiplicador (x1 -> x2 -> x3 ...) hasta el maximo elegido.
// Al fallar se rompe el combo y vuelve a x1.

function mod_multCalc():Int {
    var v:Dynamic = cbkGet("gpScoreMult");
    if (cbkIsOff(v)) return 1;
    var n:Dynamic = Std.parseInt(StringTools.replace(Std.string(v).toLowerCase(), "x", ""));
    if (n == null || n < 2) return 1;
    return (n > 8) ? 8 : n;
}

function mod_multColor(t:Int):Int {
    if (t >= 4) return 0xFFFF5A5A;
    if (t == 3) return 0xFFFFA64D;
    if (t == 2) return 0xFFFFE14D;
    return 0xFFFFFFFF;
}

function mod_fmtComma(n:Int):String {
    var s:String = Std.string(n < 0 ? -n : n);
    var out:String = "";
    var cnt:Int = 0;
    var i:Int = s.length - 1;
    while (i >= 0) {
        out = s.charAt(i) + out;
        cnt++;
        if (cnt % 3 == 0 && i > 0) out = "," + out;
        i--;
    }
    return (n < 0 ? "-" : "") + out;
}

function mod_replaceFirst(txt:String, a:String, b:String):String {
    var idx:Int = txt.indexOf(a);
    if (idx < 0) return null;
    return txt.substr(0, idx) + b + txt.substr(idx + a.length);
}

// Refresca el texto del puntaje sin llamar a funciones que quiza no existan en el motor
// (updateScore daba "Unknown function"). Primero busca una funcion de refresco; si no hay,
// cambia el numero directamente en scoreTxt.
function mod_multRefreshScore(g:Dynamic, before:Float, after:Float):Void {
    for (fn in ["updateScoreText", "updateScore", "updateScoreBar"]) {
        var f:Dynamic = null;
        try { f = Reflect.getProperty(g, fn); } catch(e0:Dynamic) {}
        if (f != null) {
            try { Reflect.callMethod(g, f, []); return; } catch(e1:Dynamic) {}
        }
    }
    var t:Dynamic = null;
    try { t = hud_scoreTxt(g); } catch(e2:Dynamic) {}
    if (t == null) return;
    try {
        var txt:String = Std.string(t.text);
        var r:String = mod_replaceFirst(txt, mod_fmtComma(Std.int(before)), mod_fmtComma(Std.int(after)));
        if (r == null) r = mod_replaceFirst(txt, Std.string(Std.int(before)), Std.string(Std.int(after)));
        if (r != null) t.text = r;
    } catch(e3:Dynamic) {}
}

// Multiplicador directo: los puntos que ganas se multiplican al instante y van derecho al puntaje.
// En Botplay / Practica funciona igual, pero sobre la jugada simulada.
function mod_multMake():Void {
    if (mod_multTxt != null) return;
    mod_multTxt = cbkText(260, 40, "right");
    mod_multTxt.setPosition(FlxG.width - 280, FlxG.height * 0.45);
    mod_multTxt.text = "x1";
    mod_multShown = 0;
    try { cbkAdded.remove(mod_multTxt); } catch(eM:Dynamic) {}   // es informacion de juego: no se oculta
}

function mod_multUpdate(e) {
    var mx:Int = mod_multMax();
    if (mx <= 1) return;
    var g:Dynamic = cbkState();
    if (g == null) return;
    if (mod_multTxt == null) mod_multMake();
    else if (!mod_multTxt.visible) mod_multTxt.visible = true;
    var shadow:Bool = sh_active;

    var combo:Int = shadow ? sh_combo : cbkCombo();
    var tier:Int = 1 + Std.int(Math.floor(combo / mod_multStep));
    if (tier > mx) tier = mx;

    if (shadow) {
        var earnedSh:Float = sh_earn;
        sh_earn = 0.0;
        if (earnedSh > 0.0) sh_score += Std.int(Math.round(earnedSh * tier));
    } else {
        var score:Float = mod_getNum(g, "songScore");
        if (!mod_multInit) { mod_multInit = true; mod_multLast = score; }
        var earned:Float = score - mod_multLast;
        if (earned > 0.0 && tier > 1) {
            // el juego ya sumo el puntaje base; aqui solo se agrega el extra para llegar a base x tier
            var after:Float = score + Math.round(earned * (tier - 1));
            setProp("songScore", Std.int(after));
            mod_multRefreshScore(g, score, after);
            score = after;
        }
        mod_multLast = score;
    }

    if (mod_multTxt != null && mod_multPop > 0.0) {
        mod_multPop = Math.max(0.0, mod_multPop - e * 4.0);
        mod_multTxt.scale.set(1.0 + mod_multPop * 0.35, 1.0 + mod_multPop * 0.35);
    }
    if (mod_multTxt != null && tier != mod_multShown) {
        if (tier > mod_multShown && mod_multShown > 0) mod_multPop = 1.0;
        mod_multShown = tier;
        mod_multTxt.text = "x" + tier;
        mod_multTxt.color = mod_multColor(tier);
    }
}

// ---------------- MODULO: mensajes en el puntaje (Botplay / Practica) ----------------
// En Botplay y en modo practica el texto del puntaje (scoreTxt) se cambia por un mensaje. Se reescribe cada frame solo si
// el juego lo volvio a pisar; al salir del modo se pide al juego que vuelva a dibujar el puntaje normal.
var st_mode:Int = 0;   // 0 = normal, 1 = botplay, 2 = practica
var st_cache:String = "";
var st_cScore:Int = 0;
var st_cMiss:Int = 0;
var st_cPlayed:Int = 0;
var st_cOn:Bool = false;

function st_update():Void {
    var g:Dynamic = cbkState();
    if (g == null) return;
    var mode:Int = fr_bot ? 1 : (fr_prac ? 2 : 0);
    if (mode == 0 && st_mode == 0) return;
    var t:Dynamic = null;
    try { t = hud_scoreTxt(g); } catch(e0:Dynamic) {}
    if (t == null) { st_mode = mode; return; }
    if (mode == 0) {
        // se salio del modo: el juego redibuja el puntaje normal
        st_mode = 0;
        // redibuja con los valores REALES (nunca se modificaron)
        try {
            g.playHUD.onUpdateScore(g.songScore, Math.floor(g.ratingPercent * 10000) / 100, g.songMisses, true);
            return;
        } catch(eR:Dynamic) {}
        for (fn in ["updateScoreText", "updateScore", "updateScoreBar"]) {
            var f:Dynamic = null;
            try { f = Reflect.getProperty(g, fn); } catch(e1:Dynamic) {}
            if (f != null) { try { Reflect.callMethod(g, f, []); return; } catch(e2:Dynamic) {} }
        }
        return;
    }
    cbkTr("core.lang_check");
    if (st_botMsg == "") {
        st_botMsg = cbkTr("core.you_re_in_botplay_zzz");
        st_pracMsg = cbkTr("core.at_least_you_re_practicing_i_think");
    }
    st_mode = mode;
    // con un estilo de HUD, la jugada simulada la dibuja hs_refresh() en el formato del estilo
    if (hs_style != "Default" && !cbkHudOff && sh_on) { st_cMode = -1; return; }
    if (mode != st_cMode || sh_score != st_cScore || sh_misses != st_cMiss || sh_played != st_cPlayed || sh_on != st_cOn) {
        st_cMode = mode; st_cScore = sh_score; st_cMiss = sh_misses; st_cPlayed = sh_played; st_cOn = sh_on;
        st_cache = (mode == 1) ? st_botMsg : st_pracMsg;
        if (sh_on) st_cache = st_fakeScore(g) + "\n" + st_cache + cbkTr("core.simulated_does_not_count");
    }
    var msg:String = st_cache;
    try { if (Std.string(t.text) != msg) t.text = msg; } catch(e3:Dynamic) {}
}

// Puntaje falso con el mismo formato del original. Solo cambia el texto: songScore/songMisses no se tocan.
function st_fakeScore(g:Dynamic):String {
    var names:Dynamic = null;
    try { names = g.playHUD.scoreNames; } catch(e0:Dynamic) {}
    if (names == null) names = ["Score", "Misses", "Accuracy", "Rank"];
    var acc:Float = (sh_played > 0) ? Math.floor((sh_mod / sh_played) * 10000.0) / 100 : 0.0;
    var rank:String = "N/A";
    if (sh_played > 0) { try { rank = g.playHUD.getLetterRank(acc, sh_misses); } catch(e1:Dynamic) {} }
    return names[0] + ": " + mod_fmtComma(sh_score)
        + " | " + names[1] + ": " + sh_misses
        + " | " + names[2] + ": " + (sh_played > 0 ? acc + "%" : "N/A")
        + " | " + names[3] + ": " + rank;
}

// ---------------- MODULO: jugada simulada (Botplay / Practica) ----------------
// En Botplay y Practica el juego no suma puntaje, fallos ni precision. Aqui se lleva la cuenta aparte, como si
// fuera una jugada normal, y se muestra en la HUD. NO toca el puntaje, los fallos ni la precision reales.

function sh_flag(g:Dynamic, name:String):Bool {
    try { return (Reflect.getProperty(g, name) == true); } catch(e:Dynamic) {}
    return false;
}

function sh_onCreatePost():Void {
    sh_active = false; sh_sicks = 0; sh_goods = 0; sh_bads = 0; sh_shits = 0; sh_score = 0; sh_misses = 0; sh_played = 0; sh_mod = 0.0; sh_combo = 0; sh_earn = 0.0;
    sh_lastHit = null; sh_lastMiss = null; sh_txt = null; sh_key = "";
    sh_apply();
}

// [puntos, peso de precision]. Botplay: siempre perfecto. Si el motor no marca la nota, se calcula por el timing.
function sh_judge(note:Dynamic, bot:Bool):Array<Float> {
    var r:String = bot ? "sick" : "";
    if (!bot) { try { if (note.rating != null) r = Std.string(note.rating).toLowerCase(); } catch(e0:Dynamic) {} }
    if (r != "sick" && r != "good" && r != "bad" && r != "shit") {
        var d:Float = 0.0;
        try { d = Math.abs(Conductor.songPosition - note.strumTime); } catch(e1:Dynamic) {}
        r = (d <= 45.0) ? "sick" : ((d <= 90.0) ? "good" : ((d <= 135.0) ? "bad" : "shit"));
    }
    if (r == "sick") return [350.0, 1.0];
    if (r == "good") return [200.0, 0.67];
    if (r == "bad") return [100.0, 0.34];
    return [50.0, 0.0];
}

function sh_goodNoteHit(note:Dynamic):Void {
    var g:Dynamic = cbkState();
    if (g == null || note == null || note == sh_lastHit) return;
    var bot:Bool = sh_flag(g, "cpuControlled");
    if (!bot && !sh_flag(g, "practiceMode")) return;
    sh_lastHit = note;   // el motor puede llamar varios hooks por la misma nota
    try { if (note.isSustainNote == true) return; } catch(e0:Dynamic) {}
    var j:Array<Float> = sh_judge(note, bot);
    sh_earn += j[0];
    sh_mod += j[1];
    if (j[0] == 350.0) sh_sicks++;
    else if (j[0] == 200.0) sh_goods++;
    else if (j[0] == 100.0) sh_bads++;
    else sh_shits++;
    sh_played++;
    sh_combo++;
}

function sh_noteMiss(note:Dynamic):Void {
    var g:Dynamic = cbkState();
    if (g == null || note == null || note == sh_lastMiss) return;
    if (!sh_flag(g, "cpuControlled") && !sh_flag(g, "practiceMode")) return;
    sh_lastMiss = note;
    try { if (note.isSustainNote == true) return; } catch(e0:Dynamic) {}
    sh_misses++;
    sh_played++;
    sh_combo = 0;
    sh_score -= 10;   // igual que una jugada normal
}




function sh_layout():Void {
    if (sh_txt == null) return;
    var sz:Int = (sh_size == "small") ? 15 : ((sh_size == "large") ? 22 : 18);
    if (isMobile) sz -= 3;
    var w:Float = 340.0;
    var right:Bool = (sh_pos.indexOf("Right") >= 0);
    var x:Float = right ? (FlxG.width - w - 14.0) : 14.0;
    var y:Float = FlxG.height * 0.38;
    if (sh_pos == "Right") y = FlxG.height * 0.60;
    else if (sh_pos.indexOf("Top") == 0) y = 110.0;
    else if (sh_pos.indexOf("Bottom") == 0) y = FlxG.height - 270.0;
    try { sh_txt.size = sz; sh_txt.fieldWidth = w; sh_txt.alignment = right ? "right" : "left"; } catch(e0:Dynamic) {}
    sh_txt.setPosition(x, y);
    cbkTint(sh_txt, sh_colName, 0xFFFFFFFF);
}

// Lee las opciones del menu (categoria "Jugada simulada").
function sh_apply():Void {
    var v:Dynamic = cbkGet("userShowSim");
    sh_on = (v == null) ? true : cbkOn("userShowSim");
    sh_pos = mx_pick(mx_str("userSimPosition", "disabled"), ["Left", "Right", "Top-Left", "Top-Right", "Bottom-Left", "Bottom-Right"], "Left");
    sh_colName = mx_str("userSimColor", "disabled");
    sh_size = mx_pick(mx_str("userSimSize", "normal"), ["small", "normal", "large"], "normal");
    sh_key = "";
    sh_layout();
}

function sh_update():Void {
    var g:Dynamic = cbkState();
    if (g == null) return;
    var on:Bool = fr_bot || fr_prac;
    sh_active = on;
    // sin multiplicador, los puntos pasan directo; con multiplicador los consume mod_multUpdate
    if (on && cbkCMultMax <= 1 && sh_earn > 0.0) { sh_score += Std.int(sh_earn); sh_earn = 0.0; }
    // lo simulado se muestra en el puntaje original (ver st_update); no hay panel aparte
}

// ---------------- MODULO: nivelador de dificultad ----------------
// Un solo ajuste (gpDifficulty) que mueve a la vez el dano por fallo, el margen de acierto y la velocidad de notas.
// Se combina (multiplica) con "Dano por fallo", "Margen de acierto" y "Velocidad de notas" si tambien estan activos.
// [dano, margen de acierto, velocidad de notas]
function mod_diffCalc():Array<Float> {
    var v:Dynamic = cbkGet("gpDifficulty");
    if (cbkIsOff(v)) return [1.0, 1.0, 1.0];
    var s:String = Std.string(v).toLowerCase();
    if (s == "very easy") return [0.5, 1.5, 0.85];
    if (s == "easy") return [0.75, 1.25, 1.0];
    if (s == "hard") return [1.5, 0.8, 1.15];
    if (s == "very hard") return [2.0, 0.65, 1.3];
    if (s == "extreme") return [3.0, 0.5, 1.5];
    return [1.0, 1.0, 1.0];
}

function mod_diffAnnounce():Void {
    var v:Dynamic = cbkGet("gpDifficulty");
    if (cbkIsOff(v)) return;
    var s:String = Std.string(v).toLowerCase();
    var es:String = ""; var en:String = ""; var pt:String = "";
    if (s == "very easy") { es = "Muy fácil"; en = "Very easy"; pt = "Muito fácil"; }
    else if (s == "easy") { es = "Fácil"; en = "Easy"; pt = "Fácil"; }
    else if (s == "hard") { es = "Difícil"; en = "Hard"; pt = "Difícil"; }
    else if (s == "very hard") { es = "Muy difícil"; en = "Very hard"; pt = "Muito difícil"; }
    else if (s == "extreme") { es = "Extremo"; en = "Extreme"; pt = "Extremo"; }
    else return;
}

// ---- Curar cada 50 notas ----

function mod_healCalc():Float {
    if (cbkCPerf >= 0.0) return 0.0;   // con "Solo perfectos" no cura
    var v:Dynamic = cbkGet("gpHealEvery50");
    if (cbkIsOff(v)) return 0.0;
    var a:Float = Std.parseFloat(Std.string(v));
    if (Math.isNaN(a) || a <= 0.0) return 0.0;
    return (a >= 0.125) ? 0.15 : 0.1;
}

function mod_goodNoteHit(note) {
    if (note.isSustainNote) return;
    var amt:Float = mod_healAmount();
    if (amt <= 0.0) return;
    mod_healCount++;
    if (mod_healCount % 50 == 0) {
        var g:Dynamic = cbkState();
        if (g == null) return;
        var hp:Float = mod_getHealth(g) + amt;
        if (hp > 2.0) hp = 2.0;
        var cap0:Float = mod_healthCap();
        if (hp > cap0) hp = cap0;
        mod_setHealth(g, hp);
    }
}

// ---- Limite de vida: 100% (normal), 75%, 50% o 25% de la barra ----
function mod_capCalc():Float {
    var v:Dynamic = cbkGet("gpHealthCap");
    if (v == null) return 2.0;
    var p:Float = Std.parseFloat(Std.string(v));
    if (Math.isNaN(p) || p >= 100.0 || p <= 0.0) return 2.0;
    return 2.0 * p / 100.0;
}

function mod_applyHealthCap() {
    var cap:Float = mod_healthCap();
    if (cap >= 2.0) return;
    var g:Dynamic = cbkState();
    if (g == null) return;
    if (mod_getHealth(g) > cap) mod_setHealth(g, cap);
}

function mod_onCreatePost() {
    mod_healCount = 0;
    if (mod_healthCap() < 2.0) { mod_applyHealthCap(); }
    mod_perfWarned = false;
    mod_perfBelowTime = 0.0;
    mod_multInit = false;
    mod_multShown = 0;
    mod_multTxt = null;
    mod_multLast = 0.0;
    if (mod_multMax() > 1) mod_multMake();
    if (cbkOn("gpPractice")) setProp("practiceMode", true);
    if (cbkOn("gpBotplay")) setProp("cpuControlled", true);
    if (cbkOn("gpInstaKill")) setProp("instakillOnMiss", true);

    if (!cbkOn("gpNoSustains")) return;
    var g = cbkState();
    if (g == null) return;
    var notes = g.unspawnNotes;
    if (notes == null) return;

    var kept = [];
    for (n in notes) {
        if (n.mustPress != true) { kept.push(n); continue; }
        if (n.isSustainNote) continue;
        try { n.tail = []; n.sustainLength = 0; } catch (e:Dynamic) {}
        kept.push(n);
    }
    g.unspawnNotes = kept;
}

// ---- Modificadores extra ----
// Faciles:  Regeneracion de vida (gpRegen), Fallos gratis (gpFreeMisses), Vida inicial alta (gpStartHealth)
// Dificiles: Vida que se agota (gpPassiveDrain), Castigo por fallo (gpMissPenalty), Notas ocultas (gpHideNotes),
//            Vida inicial baja (gpStartHealth)

function mod2_levelCalc(key:String):Int {
    var v:Dynamic = cbkGet(key);
    if (cbkIsOff(v)) return 0;
    var s:String = Std.string(v).toLowerCase();
    if (s == "low") return 1;
    if (s == "medium") return 2;
    if (s == "high") return 3;
    return 0;
}

// vida (0 a 2) por segundo
function mod2_regenRate(l:Int):Float { if (l == 1) return 0.03; if (l == 2) return 0.06; if (l == 3) return 0.12; return 0.0; }
function mod2_drainRate(l:Int):Float { if (l == 1) return 0.02; if (l == 2) return 0.04; if (l == 3) return 0.08; return 0.0; }
// vida (0 a 2) extra por fallo
function mod2_penalty(l:Int):Float { if (l == 1) return 0.05; if (l == 2) return 0.10; if (l == 3) return 0.20; return 0.0; }

function mod2_onCreatePost() {
    mod2_lastHp = -1.0;
    mod2_freeLeft = 0;
    var fm:Dynamic = cbkGet("gpFreeMisses");
    if (!cbkIsOff(fm)) {
        var n:Dynamic = Std.parseInt(Std.string(fm));
        if (n != null && n > 0) mod2_freeLeft = n;
    }
    var sh:Dynamic = cbkGet("gpStartHealth");
    if (!cbkIsOff(sh) && Std.string(sh) != "default") {
        var p:Float = Std.parseFloat(Std.string(sh));   // "25%" -> 25
        var g:Dynamic = cbkState();
        if (g != null && !Math.isNaN(p) && p > 0.0 && p <= 100.0) {
            var hp:Float = 2.0 * p / 100.0;
            var cap:Float = mod_healthCap();
            if (hp > cap) hp = cap;
            mod_setHealth(g, hp);
        }
    }
}

function mod2_update(e) {
    if (cbkCRegen <= 0 && cbkCDrain <= 0 && cbkCHide == "") return;
    var g:Dynamic = cbkState();
    if (g == null) return;
    try { if (g.paused == true) return; } catch(e0:Dynamic) {}

    mod2_hideNotes(g);

    if (!started || isSongEnding) return;
    var regen:Int = mod2_level("gpRegen");
    var drain:Int = mod2_level("gpPassiveDrain");
    if (regen <= 0 && drain <= 0) return;

    var dt:Float = (e == null) ? 0.0 : e;
    if (dt > 0.1) dt = 0.1;
    var hp:Float = mod_getHealth(g);
    var botplay:Bool = false;
    try { botplay = (g.cpuControlled == true); } catch(e1:Dynamic) {}

    if (regen > 0 && mod_perfThreshold() < 0.0) hp += mod2_regenRate(regen) * dt;
    if (drain > 0 && !botplay) hp -= mod2_drainRate(drain) * dt;
    if (hp > 2.0) hp = 2.0;
    var cap:Float = mod_healthCap();
    if (hp > cap) hp = cap;
    if (hp < 0.0) hp = 0.0;
    mod_setHealth(g, hp);
    if (hp <= 0.0 && drain > 0 && !botplay) { try { g.doDeathCheck(true); } catch(e2:Dynamic) {} }
}

// Se llama al final de cada frame: guarda la vida para poder devolverla en los "fallos gratis".
function mod2_snapshot() {
    if (mod2_freeLeft <= 0 && cbkCDmg == 1.0) return;   // solo hace falta para fallos gratis y dano por fallo
    var g:Dynamic = cbkState();
    if (g == null) return;
    mod2_lastHp = mod_getHealth(g);
}

// Se llama desde noteMiss.
function mod2_noteMiss(note) {
    var g:Dynamic = cbkState();
    if (g == null) return;
    try { if (g.cpuControlled == true) return; } catch(e0:Dynamic) {}

    if (mod2_freeLeft > 0) {
        mod2_freeLeft--;
        if (mod2_lastHp >= 0.0 && mod_getHealth(g) < mod2_lastHp) mod_setHealth(g, mod2_lastHp);
        return;
    }

    // Daño por fallo: reescala la vida que acaba de quitar el juego.
    var mult:Float = cbkCDmg;
    if (mult != 1.0 && mod2_lastHp >= 0.0) {
        var loss:Float = mod2_lastHp - mod_getHealth(g);
        if (loss > 0.0) {
            var scaled:Float = mod2_lastHp - loss * mult;
            if (scaled < 0.0) scaled = 0.0;
            if (scaled > 2.0) scaled = 2.0;
            mod_setHealth(g, scaled);
            mod2_lastHp = scaled;   // por si hay otro fallo en el mismo frame
        }
    }

    var pen:Float = mod2_penalty(mod2_level("gpMissPenalty"));
    if (pen > 0.0) {
        var hp:Float = mod_getHealth(g) - pen;
        if (hp < 0.0) hp = 0.0;
        mod_setHealth(g, hp);
    }

    if (mod_getHealth(g) <= 0.0) {
        if (mod3_tryRevive(g)) return;
        if (pen > 0.0 || mult > 1.0) { try { g.doDeathCheck(true); } catch(e1:Dynamic) {} }
    }
}

// ---- Modificadores nuevos: Segunda oportunidad, Daño por fallo, Velocidad de notas, Margen de acierto ----

function mod3_restore():Void {
    if (mod3_hwBase > 0.0) {
        var b:Float = mod3_hwBase;
        mod3_hwBase = -1.0;
        try { Conductor.safeZoneOffset = b; } catch(e:Dynamic) {}
    }
}

// "x1.5" -> 1.5 ; desactivado -> 1.0
function mod3_parseMult(key:String):Float {
    var v:Dynamic = cbkGet(key);
    if (cbkIsOff(v)) return 1.0;
    var f:Float = Std.parseFloat(StringTools.replace(Std.string(v).toLowerCase(), "x", ""));
    if (Math.isNaN(f) || f <= 0.0) return 1.0;
    if (f < 0.25) f = 0.25;
    if (f > 4.0) f = 4.0;
    return f;
}

// Revive una sola vez por canción con la barra al 50%.
function mod3_tryRevive(g:Dynamic):Bool {
    if (g == null || mod3_secondUsed || !cbkOn("gpSecondChance")) return false;
    mod3_secondUsed = true;
    var hp:Float = 1.0;
    var cap:Float = mod_healthCap();
    if (hp > cap) hp = cap;
    mod_setHealth(g, hp);
    return true;
}

function mod3_onCreatePost() {
    mod3_secondUsed = false;
    mod3_restore();   // si ya habia un margen aplicado, se deshace antes de calcular el nuevo (no se multiplica dos veces)
    try { mod_diffAnnounce(); } catch(eDf:Dynamic) {}
    var g:Dynamic = cbkState();
    if (g == null) return;

    var sp:Float = mod3_parseMult("gpNoteSpeed") * cbkCDiffSpeed;
    if (sp != 1.0) {
        var cur:Float = mod_getNum(g, "songSpeed");
        if (cur > 0.0) {
            setProp("songSpeed", cur * sp);
        }
    }

    var hw:String = Std.string(cbkGet("gpHitWindow")).toLowerCase();
    var f:Float = 1.0;
    if (hw == "wide") f = 1.5;
    else if (hw == "strict") f = 0.6;
    f = f * cbkCDiffWin;
    if (f != 1.0) {
        try {
            var base:Float = Conductor.safeZoneOffset;
            if (base > 0.0) {
                mod3_hwBase = base;
                Conductor.safeZoneOffset = base * f;
            }
        } catch(e:Dynamic) {}
    }
}

// Si el juego intenta darte Game Over y aún tienes la segunda oportunidad, lo cancela.
function onGameOver() {
    try {
        if (cbkOn("gpSecondChance") && !mod3_secondUsed) {
            var stop:Dynamic = Function_Stop;
            if (mod3_tryRevive(cbkState())) return stop;
        }
    } catch(e:Dynamic) {}
    return null;
}

// Notas ocultas: "hidden" las desvanece al acercarse a las flechas; "sudden" solo las deja ver cerca.
function mod2_hideNotes(g:Dynamic) {
    var mode:String = cbkCHide;
    if (mode == "") return;

    var members:Dynamic = null;
    try { members = g.notes.members; } catch(e0:Dynamic) {}
    if (members == null) return;

    var sy:Float = 0.0;
    var ok:Bool = false;
    try { var s0:Dynamic = g.playerStrums.members[0]; if (s0 != null) { sy = s0.y; ok = true; } } catch(e1:Dynamic) {}
    if (!ok) { try { sy = g.strumLine.y; } catch(e2:Dynamic) { return; } }

    for (n in members) {
        if (n == null) continue;
        try {
            if (n.mustPress != true) continue;
            var dist:Float = Math.abs(n.y - sy);
            var a:Float = (mode == "hidden") ? (dist - 140.0) / 160.0 : (520.0 - dist) / 160.0;
            if (a < 0.0) a = 0.0;
            if (a > 1.0) a = 1.0;
            n.alpha = a * (n.isSustainNote == true ? 0.6 : 1.0);
        } catch(e3:Dynamic) {}
    }
}

// ============================================================================
// COMPATIBILIDAD, REVISION DE PREFERENCIAS Y "OTRA HUD"
// ============================================================================

function cbkLang():String {
    var v:Dynamic = cbkGet("ed_lang");
    var s:String = (v == null) ? "" : StringTools.trim(Std.string(v)).toLowerCase();
    return (s == "") ? "en" : s;
}

function cbkLangParse(txt:String):Dynamic {
    var o:Dynamic = {};
    for (line in txt.split("\n")) {
        var l:String = StringTools.replace(line, "\r", "");
        if (l == "" || l.charAt(0) == "#") continue;
        var i:Int = l.indexOf("=");
        if (i < 1) continue;
        // el valor no se recorta: hay textos con espacios al principio o al final
        var v:String = StringTools.replace(l.substr(i + 1), "\\n", "\n");
        var k:String = StringTools.replace(StringTools.trim(l.substr(0, i)), "\uFEFF", "");
        Reflect.setField(o, k, v);
    }
    return o;
}

// Busca lang/cbk_<codigo>.lang primero con Paths (carpeta del mod) y luego directo en disco.
function cbkLangRead(code:String):Dynamic {
    var rel:String = "lang/cbk_" + code + ".lang";
    try { var a:String = Paths.getTextFromFile(rel); if (a != null && a.indexOf("=") >= 0) return cbkLangParse(a); } catch(e0:Dynamic) {}
    #if sys
    var dirs:Array<String> = cbkLangDirs();
    for (d in dirs) {
        for (sub in ["", "assets/", "content/"]) {
            try { if (FileSystem.exists(d + sub + rel)) return cbkLangParse(File.getContent(d + sub + rel)); } catch(e1:Dynamic) {}
        }
    }
    #end
    trace("[CBK] no se encontro " + rel + ", se usa la traduccion interna (o ingles)");
    return null;
}

// Traducciones internas: se usan si falta el .lang (el archivo, si existe, manda)
function cbkLangInternal(code:String):String {
    if (code == "es") return [
        "core.you_re_in_botplay_zzz=estás en botplay?, Zzz",
        "core.at_least_you_re_practicing_i_think=mínimo estás practicando, eso creo...",
        "core.simulated_does_not_count= (simulado, no cuenta)",
        "core.full_screen_element=elemento a pantalla completa",
        "core.don_t_miss=No falles...",
        "core.strums_moved_by_the_level=strums movidos por el nivel",
        "core.simulated_run_does_not_count=JUGADA SIMULADA (no cuenta)",
        "core.combos=COMBOS!",
        "core.botplay=BOTPLAY",
        "core.tps=TPS",
        "core.max=Max"
    ].join("\n");
    if (code == "pt") return [
        "core.you_re_in_botplay_zzz=você está no botplay?, Zzz",
        "core.at_least_you_re_practicing_i_think=pelo menos você está praticando, eu acho...",
        "core.simulated_does_not_count= (simulado, não conta)",
        "core.full_screen_element=elemento em tela cheia",
        "core.don_t_miss=Não erre...",
        "core.strums_moved_by_the_level=strums movidos pela fase",
        "core.simulated_run_does_not_count=JOGADA SIMULADA (não conta)",
        "core.combos=COMBOS!",
        "core.botplay=BOTPLAY",
        "core.tps=TPS",
        "core.max=Máx"
    ].join("\n");
    if (code == "en") return [
        "core.you_re_in_botplay_zzz=you're in botplay?, Zzz",
        "core.at_least_you_re_practicing_i_think=at least you're practicing, I think...",
        "core.simulated_does_not_count= (simulated, does not count)",
        "core.full_screen_element=full-screen element",
        "core.don_t_miss=Don't miss...",
        "core.strums_moved_by_the_level=strums moved by the level",
        "core.simulated_run_does_not_count=SIMULATED RUN (does not count)",
        "core.combos=COMBOS!",
        "core.botplay=BOTPLAY",
        "core.tps=TPS",
        "core.max=Max"
    ].join("\n");
    return "";
}

function cbkLangDirs():Array<String> {
    var dirs:Array<String> = [];
    #if sys
    try { var cwd:String = Sys.getCwd(); if (cwd != null && cwd != "" && cwd != "/") dirs.push(StringTools.endsWith(cwd, "/") ? cwd : cwd + "/"); } catch(e0:Dynamic) {}
    try {
        var st:String = Std.string(Type.resolveClass("lime.system.System").applicationStorageDirectory);
        dirs.push(StringTools.endsWith(st, "/") ? st : st + "/");
    } catch(e1:Dynamic) {}
    #end
    return dirs;
}

// Base en ingles -> traduccion interna del idioma -> archivo .lang (cada capa pisa la anterior)
function cbkLangLoad(code:String):Dynamic {
    var o:Dynamic = cbkLangParse(cbkLangInternal("en"));
    for (extra in [cbkLangParse(cbkLangInternal(code)), cbkLangRead(code)]) {
        if (extra == null) continue;
        for (k in Reflect.fields(extra)) Reflect.setField(o, k, Reflect.field(extra, k));
    }
    return o;
}

function cbkTr(key:String):String {
    var code:String = (cbkLangNow != "") ? cbkLangNow : cbkLang();
    if (code != cbkLangCode) {
        cbkLangCode = code;
        cbkLangTable = cbkLangLoad(code);
        st_botMsg = ""; st_cMode = -1;   // los mensajes guardados se rehacen en el idioma nuevo
    }
    var v:Dynamic = Reflect.field(cbkLangTable, key);
    return (v == null) ? key : v;
}

function cbkPrefOn(key:String):Bool {
    var v:Dynamic = cbkGet(key);
    if (v == null) return false;
    if (v == true) return true;
    if (v == false) return false;
    var s:String = StringTools.trim(Std.string(v)).toLowerCase();
    if (key == "gpStartHealth") return (s == "25%" || s == "75%" || s == "100%");
    return !(s == "" || s == "disabled" || s == "no" || s == "false" || s == "off" || s == "none" || s == "default" || s == "0" || s == "0.0" || s == "100%");
}

function cbkAnyOn(keys:Array<String>):Bool {
    for (k in keys) if (cbkPrefOn(k)) return true;
    return false;
}

function cbkFirstOn(keys:Array<String>):String {
    for (k in keys) if (cbkPrefOn(k)) return k;
    return keys[0];
}

// Mismas reglas que el menu (sin los choques de posicion, que el menu ya resuelve).
function cbkRules():Array<Dynamic> {
    var hudVisual:Array<String> = ["userEdgesStyle", "userShowSongName", "userShowVinyl", "userSongProgressBar", "userComboCounters25", "userShowErrorMeter", "userShowTime", "userShowDate", "userDeviceShowImage", "userShowTPS", "userShowABotViz"];
    return [
        {a: ["gpPractice"], b: ["gpInstaKill", "gpPerfectsOnly", "gpPassiveDrain", "gpMissPenalty", "enableHealthDrain", "gpSecondChance", "gpDamageTaken"]},
        {a: ["gpBotplay"], b: ["gpInstaKill", "gpPerfectsOnly", "gpPassiveDrain", "gpMissPenalty", "gpFreeMisses", "userShowErrorMeter", "gpSecondChance", "gpDamageTaken", "gpHitWindow", "gpDifficulty"]},
        {a: ["gpInstaKill"], b: ["gpFreeMisses", "gpMissPenalty", "gpSecondChance", "gpDamageTaken"]},
        {a: ["gpPerfectsOnly"], b: ["gpHealEvery50", "gpRegen"]},
        {a: ["gpRegen"], b: ["gpPassiveDrain"]},
        {a: ["userHideHud"], b: hudVisual}
    ];
}

function cbkResetPref(key:String):Void {
    var cur:Dynamic = cbkGet(key);
    var d:Dynamic = "disabled";
    if (cur == true || cur == false) d = false;
    else if (key == "gpStartHealth" || key == "userHideHud" || key == "userCamBump" || key == "userFlashLights") d = "default";
    else if (key == "gpHealthCap" || key == "userHudOpacity" || key == "userABotVizIntensity") d = "100%";
    else if (key == "userABotVizRate") d = "Normal";
    else if (key.indexOf("userCheer") == 0) d = "no";
    try { Reflect.setField(cbkPrefs, key, d); } catch(e:Dynamic) {}
}

// Revisa las preferencias cargadas: si el .sol trae opciones incompatibles (editado a mano o de otra version)
// apaga las del lado "b" antes de crear los modulos.
function cbkReviewPrefs():Void {
    cbkFixMsgs = []; cbkFixCount = 0;
    for (r in cbkRules()) {
        if (!cbkAnyOn(r.a)) continue;
        var off:Array<String> = [];
        for (k in r.b) if (cbkPrefOn(k)) off.push(k);
        if (off.length == 0) continue;
        var cause:String = cbkFirstOn(r.a);
        for (k in off) cbkResetPref(k);
        cbkFixCount += off.length;
    }
    if (cbkPrefOn("gpStartHealth") && cbkPrefOn("gpHealthCap")) {
        var sp:Float = Std.parseFloat(Std.string(cbkGet("gpStartHealth")));
        var cp:Float = Std.parseFloat(Std.string(cbkGet("gpHealthCap")));
        if (!Math.isNaN(sp) && !Math.isNaN(cp) && sp > cp) {
            cbkResetPref("gpStartHealth"); cbkFixCount++;
        }
    }
}

// ---- Otra HUD en pantalla: se apaga SOLO la HUD de CBK (los modificadores de juego siguen) ----
function cbkBaseName(p:String):String {
    var s:String = StringTools.replace(p, "\\", "/");
    var i:Int = s.lastIndexOf("/");
    return (i >= 0) ? s.substr(i + 1) : s;
}

function cbkNameIsHud(n:String):Bool {
    if (n == null) return false;
    var s:String = cbkBaseName(n).toLowerCase();
    if (s.indexOf("cbk") >= 0 || s.indexOf("cubicko") >= 0) return false;
    return s.indexOf("hud") >= 0;
}

// Scripts cargados en la cancion cuyo archivo se llama "...hud...".
function cbkDetectScriptHud():String {
    var g:Dynamic = cbkState();
    if (g == null) return "";
    var lists:Array<Dynamic> = [];
    for (nm in ["hscriptArray", "luaArray"]) {
        try { var a:Dynamic = Reflect.getProperty(g, nm); if (a != null) lists.push(a); } catch(e0:Dynamic) {}
    }
    try { var sp:Dynamic = g.scripts.scripts; if (sp != null) lists.push(sp); } catch(e1:Dynamic) {}
    for (arr in lists) {
        try {
            for (sc in arr) {
                if (sc == null) continue;
                for (f in ["scriptName", "origin", "fileName", "path", "name"]) {
                    var v:Dynamic = null;
                    try { v = Reflect.getProperty(sc, f); } catch(e2:Dynamic) {}
                    if (v != null && cbkNameIsHud(Std.string(v))) return cbkBaseName(Std.string(v));
                }
            }
        } catch(e3:Dynamic) {}
    }
    return "";
}

// Un elemento (que no es de CBK) casi del tamaño de la pantalla, visible, sobre la camara de la HUD.
// Revisa solo 8 elementos por frame. Devuelve 1 = encontrado, -1 = nada, 0 = sigue en el proximo frame.
var cbkScanIdx:Int = 0;
function cbkDetectOverlayHud():Int {
    var g:Dynamic = cbkState();
    var members:Dynamic = null;
    try { members = g.members; } catch(e0:Dynamic) {}
    if (members == null) { cbkScanIdx = 0; return -1; }
    var end:Int = cbkScanIdx + 8;
    while (cbkScanIdx < end && cbkScanIdx < members.length) {
        var o:Dynamic = members[cbkScanIdx];
        cbkScanIdx++;
        if (o == null) continue;
        try {
            if (o.visible != true || o.alpha < 0.2) continue;
            if (!(o.width >= FlxG.width * 0.9 && o.height >= FlxG.height * 0.9)) continue;
            if (cbkAdded.indexOf(o) >= 0 || o == legacyScoreTxt) continue;   // lo caro (indexOf) va al final
            var cams:Dynamic = o.cameras;
            if (cams == null) continue;
            for (c in cams) { if (c == g.camHUD || c == g.camOther) { cbkScanIdx = 0; return 1; } }
        } catch(e1:Dynamic) {}
    }
    if (cbkScanIdx >= members.length) { cbkScanIdx = 0; return -1; }
    return 0;
}

function cbkHudOffApply():Void {
    for (o in cbkAdded) { try { o.visible = false; } catch(e0:Dynamic) {} }
    try { if (legacyScoreTxt != null) legacyScoreTxt.visible = false; } catch(e1:Dynamic) {}
    for (n in ["leftEdge", "rightEdge", "screenTimeBarBg", "screenTimeBarFill", "vinylExtra", "vinylText", "songTimeText", "botplayIndicator", "timezoneTxt", "tpsTxt"]) {
        try { var el:Dynamic = cbkGetMemberSafe(n); if (el != null) el.visible = false; } catch(e2:Dynamic) {}
    }
}


function cbkHudSuspend(why:String, ?overlay:Bool = false):Void {
    if (cbkHudOff) return;
    cbkHudOff = true; cbkHudOffWhy = why; cbkHudOffOverlay = overlay; cbkOverlayGone = 0;
    try { var g:Dynamic = cbkState(); if (g.camHUD != null && g.camHUD.alpha < 1.0) g.camHUD.alpha = 1.0; } catch(e0:Dynamic) {}
    cbkHudOffApply();
}

// Si la HUD se apago solo por un elemento a pantalla completa y ese elemento desaparece, vuelve.
function cbkOverlayResumeCheck():Void {
    cbkScanIdx = 0;
    var found:Int = 0;
    while (found == 0) found = cbkDetectOverlayHud();   // HUD apagada: revisar todo de una vez
    if (found == 1) { cbkOverlayGone = 0; return; }
    cbkOverlayGone++;
    if (cbkOverlayGone < 4) return;
    cbkHudOff = false; cbkHudOffOverlay = false; cbkOverlayGone = 0; cbkOverlayHits = 0; cbkOtherHudT = 1.0; cbkScanIdx = 0;
    for (o in cbkAdded) { try { o.visible = true; } catch(e0:Dynamic) {} }
    try { cam_applyOpacity(); } catch(e1:Dynamic) {}
}

function cbkOtherHudCheck(e:Float):Void {
    if (cbkHudOff) return;
    if (cbkOtherPasses >= 15) return;   // solo al principio de la cancion
    if (cbkScanIdx == 0) {   // no hay revision a medias: esperar el intervalo
        cbkOtherHudT -= e;
        if (cbkOtherHudT > 0.0) return;
        cbkOtherHudT = perf_low ? 3.0 : 1.0;
    }
    if (cbkScanIdx == 0 && cbkOtherHudScans < 5) {   // los scripts se cargan al inicio: basta mirar unas pocas veces
        cbkOtherHudScans++;
        var why:String = cbkDetectScriptHud();
        if (why != "") { cbkHudSuspend(why); return; }
    }
    var found:Int = cbkDetectOverlayHud();
    if (found == 0) return;
    cbkOtherPasses++;
    if (found == 1) {
        cbkOverlayHits++;
        if (cbkOverlayHits >= 5) cbkHudSuspend(cbkTr("core.full_screen_element"), true);
    } else cbkOverlayHits = 0;
}


// ---------------- MODULO: abot viz ----------------
// Visualizador de audio A-Bot (fondo stereo + barras), abajo en el centro. Antes era el script suelto
// "CBK_ABotViz.hx" con su propio sondeo del .sol (leia y parseaba el JSON 4 veces por segundo).
// Ahora lee las preferencias del Core (cbkPrefs), sin tocar el disco, y la animacion de espera usa un
// acumulador en vez de crear un FlxTimer nuevo cada 0.05 s. Las clases se resuelven en tiempo de
// ejecucion: si el motor no tiene ABotVis, solo falla este modulo y no todo el Core.


function ab_inst():Dynamic {
    try { if (audio != null && audio.inst != null) return audio.inst; } catch(e0:Dynamic) {}
    var g:Dynamic = getGameRef();
    try { if (g != null && g.inst != null) return g.inst; } catch(e1:Dynamic) {}
    try { if (FlxG.sound != null && FlxG.sound.music != null) return FlxG.sound.music; } catch(e2:Dynamic) {}
    return null;
}

function ab_newShader(a:Int, b:Int, c:Int, d:Int):Dynamic {
    try {
        var cls:Dynamic = Type.resolveClass("funkin.game.shaders.ColorMatrixShader");
        if (cls == null) return null;
        var sh:Dynamic = Type.createInstance(cls, []);
        sh.setAdjustColor(a, b, c, d);
        return sh;
    } catch(e:Dynamic) {}
    return null;
}

function ab_create():Void {
    ab_failed = true;   // se desmarca solo si algo se crea: asi no se reintenta en cada refresco
    var cam:Dynamic = mx_hudCam();

    var bgGfx:Dynamic = mx_loadGraphic("characters/abot/stereoBG", "");
    if (bgGfx != null) {
        ab_bg = new FlxSprite(0, 0).loadGraphic(bgGfx);
        ab_bg.alpha = 0.75;
        cbkAdd(ab_bg);
        if (cam != null) ab_bg.cameras = [cam];
        var shBg:Dynamic = ab_newShader(-40, -40, -25, -20);
        if (shBg != null) { try { ab_bg.shader = shBg; } catch(e0:Dynamic) {} }
        ab_failed = false;
    }

    var inst:Dynamic = ab_inst();
    var cls:Dynamic = null;
    try { cls = Type.resolveClass("funkin.objects.stageobjects.ABotVis"); } catch(e1:Dynamic) {}
    if (cls != null && inst != null) {
        try {
            ab_vis = Type.createInstance(cls, [inst, false]);
            cbkAdd(ab_vis);
            if (cam != null) ab_vis.cameras = [cam];
            var shVis:Dynamic = ab_newShader(-12, -30, 0, -10);
            if (shVis != null && ab_vis.members != null) {
                for (m in ab_vis.members) { if (m != null) { try { m.shader = shVis; } catch(e2:Dynamic) {} } }
            }
            // si el modulo se enciende con la cancion ya empezada, el analizador real se engancha ya
            if (ab_started) ab_hook(inst);
            ab_failed = false;
        } catch(e3:Dynamic) { ab_vis = null; }
    }
}

function ab_hook(inst:Dynamic):Void {
    if (ab_vis == null || inst == null) return;
    ab_vis.snd = inst;
    ab_vis.initAnalyzer();
    if (ab_vis.analyzer != null) ab_vis.analyzer.fftN = 2048;
}

// Captura una sola vez la disposicion ORIGINAL de las barras (sus offsets propios, sin escalar).
function ab_captureNative():Void {
    if (ab_natOk || ab_vis == null || ab_vis.members == null) return;
    ab_natX = []; ab_natY = []; ab_natW = []; ab_natH = [];
    for (m in ab_vis.members) {
        if (m == null) continue;
        ab_natX.push(m.x); ab_natY.push(m.y);
        ab_natW.push(m.frameWidth); ab_natH.push(m.frameHeight);
    }
    ab_natOk = (ab_natX.length > 0);
}

// Fondo centrado abajo. Las barras conservan su espaciado original: se escalan juntas como un bloque
// y ese bloque se centra DENTRO del stereoBG. Solo al aplicar / iniciar.
function ab_layout():Void {
    var sc:Float = 0.44;
    var bw:Float = 240.0;
    var bh:Float = 240.0;
    try {
        if (ab_bg != null && ab_bg.graphic != null && ab_bg.graphic.width > 0 && ab_bg.graphic.height > 0) {
            bw = ab_bg.graphic.width; bh = ab_bg.graphic.height;
        }
    } catch(e0:Dynamic) {}
    var sw:Float = bw * sc;
    var sh:Float = bh * sc;
    var bx:Float = (FlxG.width - sw) * 0.5;
    var by:Float = FlxG.height - sh + (sh * 0.06);   // pegado al borde de abajo (un poco hundido para que no moleste)

    try {
        if (ab_bg != null) {
            ab_bg.scale.set(sc, sc);
            ab_bg.updateHitbox();
            ab_bg.setPosition(bx, by);
            sw = ab_bg.width; sh = ab_bg.height;
        }
    } catch(e1:Dynamic) {}

    if (ab_vis == null) return;
    try {
        ab_captureNative();
        if (!ab_natOk) return;
        var n:Int = ab_natX.length;

        // caja que ocupan las barras en su disposicion original
        var minX:Float = ab_natX[0]; var maxX:Float = ab_natX[0] + ab_natW[0];
        var minY:Float = ab_natY[0]; var maxY:Float = ab_natY[0] + ab_natH[0];
        for (i in 0...n) {
            if (ab_natX[i] < minX) minX = ab_natX[i];
            if (ab_natY[i] < minY) minY = ab_natY[i];
            if (ab_natX[i] + ab_natW[i] > maxX) maxX = ab_natX[i] + ab_natW[i];
            if (ab_natY[i] + ab_natH[i] > maxY) maxY = ab_natY[i] + ab_natH[i];
        }
        var natW:Float = Math.max(1, maxX - minX);
        var natH:Float = Math.max(1, maxY - minY);

        // el bloque de barras ocupa ~92% del ancho del fondo (y nunca mas del 84% del alto)
        var bs:Float = (sw * 0.92) / natW;
        var bsH:Float = (sh * 0.84) / natH;
        if (bsH < bs) bs = bsH;

        var ox:Float = bx + (sw - (natW * bs)) * 0.5;
        var oy:Float = by + (sh - (natH * bs)) * 0.5;

        var idx:Int = 0;
        for (m in ab_vis.members) {
            if (m == null) continue;
            m.scale.set(bs, bs);
            m.updateHitbox();
            m.setPosition(ox + ((ab_natX[idx] - minX) * bs), oy + ((ab_natY[idx] - minY) * bs));
            idx++;
        }
    } catch(e2:Dynamic) {}
}

// Visible/oculto: los miembros solo se recorren cuando el estado CAMBIA (antes, en cada llamada).
function ab_setState(vis:Bool):Void {
    var st:Int = vis ? 1 : 0;
    if (st == ab_shown) return;
    ab_shown = st;
    var show:Bool = (vis && !cbkHudOff);
    try {
        if (ab_bg != null) { ab_bg.visible = show; ab_bg.alpha = vis ? 0.75 : 0.0; }
    } catch(e0:Dynamic) {}
    try {
        if (ab_vis != null) {
            ab_vis.visible = show;
            if (ab_vis.members != null) {
                for (m in ab_vis.members) {
                    if (m != null) { m.visible = show; m.alpha = vis ? 1.0 : 0.0; }
                }
            }
        }
    } catch(e1:Dynamic) {}
}

function ab_apply():Void {
    ab_on = cbkOn("userShowABotViz");
    var iv:Float = Std.parseFloat(StringTools.replace(mx_str("userABotVizIntensity", "100%"), "%", "")) / 100.0;
    ab_int = (Math.isNaN(iv) || iv < 0.5 || iv > 1.5) ? 1.0 : iv;
    var rv:Float = Std.parseFloat(mx_str("userABotVizRate", "Normal"));   // "30 FPS" -> 30; "Normal" -> NaN
    ab_rate = (Math.isNaN(rv) || rv <= 0.0) ? 0.0 : (1.0 / rv);
    ab_acc = 0.0;
    try { if (ab_vis != null && ab_rate <= 0.0) ab_vis.active = true; } catch(eR:Dynamic) {}
    if (!ab_on) { try { if (ab_vis != null) ab_vis.active = true; } catch(eA:Dynamic) {} ab_setState(false); return; }

    if (ab_bg == null && ab_vis == null && !ab_failed) ab_create();
    if (ab_bg == null && ab_vis == null) return;

    var cam:Dynamic = mx_hudCam();
    if (cam != null) {
        try { if (ab_bg != null) ab_bg.cameras = [cam]; } catch(e0:Dynamic) {}
        try { if (ab_vis != null) ab_vis.cameras = [cam]; } catch(e1:Dynamic) {}
    }
    ab_layout();
    ab_setState(true);
}

function ab_onCreatePost():Void {
    ab_vis = null; ab_bg = null; ab_started = false; ab_failed = false;
    ab_shown = -1; ab_shift = 0; ab_tick = 0.0; ab_natOk = false; ab_lastSet = [];
    ab_apply();
}

// Antes de que arranque la cancion: onda falsa en las barras (cada 0.05 s, con acumulador).
function ab_onUpdatePost(e:Float):Void {
    if (ab_vis == null || cbkHudOff) return;
    ab_tick += e;
    if (ab_tick < 0.05) return;
    ab_tick = 0.0;
    var mem:Dynamic = ab_vis.members;
    if (mem == null) return;
    var n:Int = ab_frames.length;
    var idx:Int = 0;
    for (m in mem) {
        if (m != null && m.animation != null && m.animation.curAnim != null) {
            m.animation.curAnim.curFrame = ab_frames[(idx + ab_shift) % n];
        }
        idx++;
    }
    ab_shift = (ab_shift + n - 1) % n;   // misma ola que antes, sin crear ni mover arrays
}

// Con la cancion sonando: reescala la altura de cada barra segun la intensidad. El frame 0 es la barra mas
// alta y el mas bajo es el ultimo; solo se toca el frame cuando ABotVis puso uno nuevo.
function ab_onUpdateLive(e:Float):Void {
    if (ab_vis == null || ab_vis.members == null || cbkHudOff) return;
    // limitador de actualizaciones: ABotVis solo se actualiza en el fotograma siguiente a "activo = true"
    if (ab_rate > 0.0) {
        ab_acc += e;
        if (ab_acc >= ab_rate) { ab_acc = 0.0; ab_vis.active = true; }
        else ab_vis.active = false;
    }
    if (ab_int == 1.0) return;
    var idx:Int = 0;
    for (m in ab_vis.members) {
        if (m != null && m.animation != null && m.animation.curAnim != null) {
            var ca:Dynamic = m.animation.curAnim;
            var cur:Int = ca.curFrame;
            while (ab_lastSet.length <= idx) ab_lastSet.push(-1);
            if (cur != ab_lastSet[idx]) {
                var top:Int = (ca.numFrames > 1) ? (ca.numFrames - 1) : 5;
                var v:Float = (top - cur) * ab_int;
                var nv:Int = Math.round(v);
                if (nv < 0) nv = 0;
                if (nv > top) nv = top;
                var nf:Int = top - nv;
                ca.curFrame = nf;
                ab_lastSet[idx] = nf;
            }
        }
        idx++;
    }
}

function ab_onSongStart():Void {
    ab_started = true;
    if (!ab_on || ab_vis == null) return;
    try { ab_hook(ab_inst()); } catch(e:Dynamic) {}
    ab_layout();
}

function ab_onEndSong():Void {
    try { if (ab_vis != null) ab_vis.active = true; } catch(e0:Dynamic) {}
    try { if (ab_vis != null) ab_vis.dumpSound(); } catch(e:Dynamic) {}
}

function ab_onDestroy():Void {
    try { if (ab_vis != null) ab_vis.dumpSound(); } catch(e:Dynamic) {}
    ab_vis = null; ab_bg = null;
}

// ---------------- Rendimiento automatico (sin ajustes) ----------------
// Si los fotogramas van lentos, la HUD animada baja a 30 Hz y las revisiones se espacian.
// Al recuperar fluidez vuelve sola a la normalidad.
function perf_update(elapsed:Float):Void {
    perf_frame += (Math.min(elapsed, 0.1) - perf_frame) * 0.05;
    if (perf_frame > 1.0 / 50.0) perf_low = true;
    else if (perf_frame < 1.0 / 56.0) perf_low = false;
    if (perf_low) {
        perf_hudAcc += elapsed;
        perf_hudTick = (perf_hudAcc >= 0.0333);
        if (perf_hudTick) { perf_hudStep = perf_hudAcc; perf_hudAcc = 0.0; }
    } else { perf_hudStep = elapsed; perf_hudTick = true; perf_hudAcc = 0.0; }
}

// Solo el recolector de basura, fuera de la partida (no destruye imagenes precargadas).
function perf_gc():Void {
    try {
        var sysCls:Dynamic = Type.resolveClass("openfl.system.System");
        if (sysCls != null) Reflect.callMethod(sysCls, Reflect.field(sysCls, "gc"), []);
    } catch(e:Dynamic) {}
}

// ---------------- DESPACHADORES ----------------
// Cada modulo se ejecuta aislado: si uno falla, los demas siguen funcionando.

function cbkCreateModules():Void {
    try { cam_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("camera", e); }
    try { cheer_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("cheer anim", e); }
    try { cmb_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("combos", e); }
    try { dt_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("date and time", e); }
    try { dev_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("device image", e); }
    try { disk_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("disk", e); }
    try { edge_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("edges", e); }
    try { em_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("error meter", e); }
    try { hd_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("health drain", e); }
    try { sh_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("simulated run", e); }
    try { mod_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("modifiers", e); }
    try { mod2_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("modifiers", e); }
    try { mod3_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("modifiers", e); }
    try { ns_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("name song", e); }
    try { pb_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("progress bar", e); }
    try { tps_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("tps", e); }
    try { ab_onCreatePost(); } catch(e:Dynamic) { cbkModuleError("abot viz", e); }
    perf_gc();
}

// Solo se llama a los modulos que estan encendidos (config cacheada): en hscript cada try/llamada cuesta,
// y con la mayoria de opciones apagadas esto ahorra ~15 llamadas por frame.
function onUpdatePost(elapsed) {
    perf_update(elapsed);
    fr_bot = (game.cpuControlled == true);
    fr_prac = (game.practiceMode == true);
    // textos (hora, cancion, TPS): 10 veces por segundo bastan y generan mucha menos basura para el GC
    cbkSlowAcc += elapsed;
    var slowTick:Bool = (cbkSlowAcc >= 0.1);
    var slowStep:Float = cbkSlowAcc;
    if (slowTick) cbkSlowAcc = 0.0;
    // si al crear aun no habia notas, se reintenta
    if (cbkTints.length > 0) { try { cbkTintUpdate(); } catch(e:Dynamic) {} }
    if (cbkCHd) { try { hd_check(); } catch(e:Dynamic) { cbkModuleError("health drain", e); } }
    try { sh_update(); } catch(e:Dynamic) { cbkModuleError("simulated run", e); }
    try { st_update(); } catch(e:Dynamic) { cbkModuleError("score message", e); }
    try { dg_update(); } catch(e:Dynamic) { cbkModuleError("danger text", e); }
    if (cbkCMultMax > 1) { try { mod_multUpdate(elapsed); } catch(e:Dynamic) { cbkModuleError("score multiplier", e); } }
    else if (mod_multTxt != null && mod_multTxt.visible) { mod_multTxt.visible = false; }   // multiplicador apagado en vivo
    if ((dt_showTime || dt_showDate) && slowTick) { try { dt_onUpdatePost(slowStep); } catch(e:Dynamic) { cbkModuleError("date and time", e); } }
    if (disk_on && perf_hudTick) { try { disk_onUpdatePost(perf_hudStep); } catch(e:Dynamic) { cbkModuleError("disk", e); } }
    if (em_on) { try { em_onUpdatePost(elapsed); } catch(e:Dynamic) { cbkModuleError("error meter", e); } }
    if (cbkCPerf >= 0.0) { try { mod_onUpdatePost(elapsed); } catch(e:Dynamic) { cbkModuleError("modifiers", e); } }
    if (cbkCRegen > 0 || cbkCDrain > 0 || cbkCHide != "") { try { mod2_update(elapsed); } catch(e:Dynamic) { cbkModuleError("modifiers", e); } }
    if (ns_show && slowTick) { try { ns_onUpdatePost(slowStep); } catch(e:Dynamic) { cbkModuleError("name song", e); } }
    if (pb_on && perf_hudTick) { try { pb_onUpdatePost(perf_hudStep); } catch(e:Dynamic) { cbkModuleError("progress bar", e); } }
    if (tps_on && slowTick) { try { tps_onUpdatePost(slowStep); } catch(e:Dynamic) { cbkModuleError("tps", e); } }
    if (ab_on && !ab_started) { try { ab_onUpdatePost(elapsed); } catch(e:Dynamic) { cbkModuleError("abot viz", e); } }
    else if (ab_on && ab_started && (ab_int != 1.0 || ab_rate > 0.0)) { try { ab_onUpdateLive(elapsed); } catch(e:Dynamic) { cbkModuleError("abot viz", e); } }
    if ((cbkCHideHud || cam_wasHiding) && !cbkHudOff) { try { cam_onUpdatePost(elapsed); } catch(e:Dynamic) { cbkModuleError("camera", e); } }
    if (cbkCCap < 2.0) { try { mod_applyHealthCap(); } catch(e:Dynamic) { cbkModuleError("health limit", e); } }
    if (mod2_freeLeft > 0 || cbkCDmg != 1.0) { try { mod2_snapshot(); } catch(e:Dynamic) {} }
    if (cbkCHd) { try { hd_snapshot(); } catch(e:Dynamic) { cbkModuleError("health drain", e); } }
    try {
        if (cbkHudOff) {
            cbkOtherHudT -= elapsed;
            if (cbkOtherHudT <= 0.0) { cbkOtherHudT = 0.5; if (cbkHudOffOverlay) cbkOverlayResumeCheck(); if (cbkHudOff) cbkHudOffApply(); }
        } else cbkOtherHudCheck(elapsed);
    } catch(e:Dynamic) {}
    // modchart: mueve los strums (antes de la HUD, que puede seguirlos)
    if (stm_mc && started) { try { stm_modchartsUpdate(elapsed); } catch(eMc:Dynamic) { cbkModuleError("strums", eMc); } }
    try { hs_onUpdatePost(elapsed); } catch(eHs:Dynamic) { cbkModuleError("hud style", eHs); }
}

function goodNoteHit(note) {
    try { sh_goodNoteHit(note); } catch(e:Dynamic) { cbkModuleError("simulated run", e); }
    if (cmb_on) { try { cmb_goodNoteHit(note); } catch(e:Dynamic) { cbkModuleError("combos", e); } }
    if (em_on) { try { em_goodNoteHit(note); } catch(e:Dynamic) { cbkModuleError("error meter", e); } }
    if (tps_on) { try { tps_goodNoteHit(note); } catch(e:Dynamic) { cbkModuleError("tps", e); } }
    if (cbkCHd) { try { hd_goodNoteHit(note); } catch(e:Dynamic) { cbkModuleError("health drain", e); } }
    if (cbkCHeal > 0.0) { try { mod_goodNoteHit(note); } catch(e:Dynamic) { cbkModuleError("modifiers", e); } }
    if (cbkCCap < 2.0) { try { mod_applyHealthCap(); } catch(e:Dynamic) { cbkModuleError("health limit", e); } }
}

function opponentNoteHit(note) {
    if (cbkCHd) { try { hd_opponentNoteHit(note); } catch(e:Dynamic) { cbkModuleError("health drain", e); } }
}

// Cambio de personaje: se reaplican colores y posiciones de los modulos.
function onEvent(name:String, value1:Dynamic, value2:Dynamic):Void {
    if (name == "Change Character") { try { cbkModulesRefresh(); } catch(e:Dynamic) {} }
    if (stm_mc) { try { mc_onEvent(name, value1, value2); } catch(eMe:Dynamic) { cbkModuleError("strums", eMe); } }
    try { stm_onEvent(name, value1, value2); } catch(eS:Dynamic) { cbkModuleError("strums", eS); }
}

// ---- Muerte subita: "No falles..." / Solo perfectos: precision temblando y barra de BF en rojo ----
var dg_orig:String = null;     // texto del juego sin tocar
var dg_last:String = null;     // ultimo texto que escribimos
var dg_acc:FlxText = null;     // copia de "Precision" que tiembla
var dg_x:Float = 0.0;
var dg_state:Int = 0;    // 1 = muerte subita, 2 = precision baja, 3 = ambas
var dg_red:Dynamic = null;     // barra pintada de rojo
var dg_redOld:Int = 0;

function dg_restoreBar():Void {
    if (dg_red != null) { try { dg_red.color = dg_redOld; } catch(e:Dynamic) {} }
    dg_red = null;
}

function dg_update():Void {
    var g:Dynamic = cbkState();
    if (g == null) return;
    var t:Dynamic = hud_scoreTxt(g);
    var normal:Bool = !cbkHudOff && !fr_bot && !fr_prac;
    var sudden:Bool = normal && sh_flag(g, "instakillOnMiss");
    var low:Bool = false;
    if (normal && cbkCPerf >= 0.0) {
        try { low = (g.totalPlayed > 0 && g.ratingPercent < cbkCPerf); } catch(e0:Dynamic) {}
    }

    // barra de vida de BF en rojo
    if (low) {
        if (dg_red == null) {
            try {
                var hb:Dynamic = hud_find(g, hud_barNames);
                dg_red = hb.leftToRight ? hb.leftBar : hb.rightBar;
                dg_redOld = dg_red.color;
            } catch(e1:Dynamic) { dg_red = null; }
        }
        if (dg_red != null) dg_red.color = 0xFFFF0000;
    } else dg_restoreBar();

    if (t == null) return;
    if (!sudden && !low) {
        if (dg_orig != null && t.text == dg_last) t.text = dg_orig;
        dg_orig = null; dg_last = null;
        if (dg_acc != null) dg_acc.visible = false;
        return;
    }

    var fresh:Bool = (dg_last == null || t.text != dg_last);
    var state:Int = (sudden ? 1 : 0) + (low ? 2 : 0);
    if (!fresh && state == dg_state) {   // nada nuevo: solo se mueve la precision temblando
        dg_shake(t);
        return;
    }
    dg_state = state;
    if (fresh) dg_orig = t.text;   // el juego redibujo el puntaje

    var names:Dynamic = null;
    try { names = g.playHUD.scoreNames; } catch(e2:Dynamic) {}
    var missName:String = (names != null) ? names[1] : "Misses";
    var accName:String = (names != null) ? names[2] : "Accuracy";

    var parts:Array<String> = StringTools.replace(dg_orig, "\n", "").split(" | ");
    var accIdx:Int = -1;
    var missIdx:Int = -1;
    for (i in 0...parts.length) {
        if (StringTools.startsWith(parts[i], missName)) missIdx = i;
        if (StringTools.startsWith(parts[i], accName)) accIdx = i;
    }
    if (sudden) {
        var warn:String = cbkTr("core.don_t_miss");
        if (missIdx >= 0) parts[missIdx] = warn;
        else {   // en muerte subita la HUD quita "Fallos": se pone el aviso en su lugar
            parts.insert(1, warn);
            if (accIdx >= 1) accIdx++;
        }
    }

    if (!low && dg_acc != null) dg_acc.text = "";
    var full:String = parts.join(" | ") + "\n";
    var out:String = full;
    var seg:String = (low && accIdx >= 0) ? parts[accIdx] : null;

    if (seg != null) {
        if (dg_acc == null) {
            dg_acc = cbkText(0, t.size, "left");
            try { cbkAdded.remove(dg_acc); } catch(e3:Dynamic) {}
        }
        var start:Int = full.indexOf(seg);
        var blank:String = "";
        for (i in 0...seg.length) blank += " ";
        out = full.substr(0, start) + blank + full.substr(start + seg.length);
        if (fresh || dg_acc.text != seg) {
            t.text = full;   // se mide con el texto completo
            try {
                var r:Dynamic = t.textField.getCharBoundaries(start);
                dg_x = r.x - 2;
                dg_acc.setFormat(t.font, t.size, 0xFFFF3333, "left", FlxTextBorderStyle.OUTLINE, 0xFF000000);
                dg_acc.text = seg;
            } catch(e4:Dynamic) { dg_acc.text = ""; }
        }
        if (dg_acc.text == "") out = full;   // no se pudo medir: se deja el texto normal
    }

    if (t.text != out) t.text = out;
    dg_last = t.text;
    dg_shake(t);
}

function dg_shake(t:Dynamic):Void {
    if (dg_acc != null) {
        dg_acc.visible = (dg_acc.text != "" && t.visible);
        dg_acc.alpha = t.alpha;
        dg_acc.setPosition(t.x + dg_x + FlxG.random.float(-3, 3), t.y + FlxG.random.float(-3, 3));
    }
}


// ---------------- MODULO: strums (notas con el color del personaje) ----------------
// Basado en "Char-Based Note Colors" (solo VS Impostor: Legacy), pero general: sin casos por cancion. Cada nota toma el color de
// vida del personaje que la canta (note.characters), asi que los personajes extra (Opponent 2 Sing, Both Opponents Sing, Hey!,
// playfields extra) salen solos. Si la nota no dice quien la canta, se usa jugador / oponente / GF. OJO: sobrescribe la opcion Quant.
var stm_on:Bool = false;
var stm_ready:Bool = false;
var stm_bf:Array<Dynamic> = [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF];
var stm_dad:Array<Dynamic> = [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF];
var stm_gf:Array<Dynamic> = [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF];
var stm_dadOverride:Dynamic = null;                      // color del lado oponente cuando otro personaje lo sustituye (eventos)
var stm_excluded:Array<String> = ["No Animation"];       // estas notas heredan el color de la ultima nota de su lado
var stm_last:Array<Dynamic> = [null, null];
// Colores fijos para personajes sin color de vida: {"idDelPersonaje": colorEntero}. Vacio por defecto; ejemplo: {"ellie": -2799534}
var stm_charFix:Dynamic = {};
// Strums extra y receptores (se aplican con el modManager del juego; todo va protegido por si un modificador no existe)
var stm_extra:Bool = false;          // muestra los strums de atras (playfields extra) como en Monotone Attack / Voting Time
var stm_extraAlpha:Float = 0.4;      // transparencia de los strums extra (0 = visibles del todo, 1 = invisibles)
var stm_recv:String = "disabled";    // receptores: disabled / Dim / Hidden
var stm_size:String = "disabled";    // tamano de strums y notas: disabled / Small / Tiny
var stm_recvSet:Bool = false;
var stm_sizeSet:Bool = false;

function stm_noteCols(col:Dynamic):Array<Dynamic> {
    var c:Int = Std.int(col);
    var r:Int = Std.int(((c >> 16) & 0xFF) * 0.5);
    var g:Int = Std.int(((c >> 8) & 0xFF) * 0.5);
    var b:Int = Std.int((c & 0xFF) * 0.5);
    return [c, 0xFFFFFFFF, 0xFF000000 | (r << 16) | (g << 8) | b];
}

function stm_reset():Void {
    stm_ready = false;
    stm_mc = false;
    mc_hardReset();
    stm_bf = [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF];
    stm_dad = [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF];
    stm_gf = [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF];
    stm_dadOverride = null;
    stm_last = [null, null];
    stm_recvSet = false;
    stm_sizeSet = false;
}

function stm_updateColors(updateNotes:Bool):Void {
    stm_bf = stm_noteCols(boyfriend.healthColour);
    stm_dad = stm_noteCols(stm_dadOverride != null ? stm_dadOverride : dad.healthColour);
    try { if (gf != null) stm_gf = stm_noteCols(gf.healthColour); } catch(e0:Dynamic) {}
    if (updateNotes) {
        try { for (n in notes) { try { stm_changeNote(n); } catch(e1:Dynamic) {} } } catch(e2:Dynamic) {}
    }
}

// Colores del personaje que canta la nota (null si la nota no lo indica o el personaje no tiene color).
function stm_noteCharCols(note:Dynamic):Array<Dynamic> {
    var ch:Dynamic = null;
    try { var cs:Dynamic = note.characters; if (cs != null && cs.length > 0) ch = cs[0]; } catch(e0:Dynamic) {}
    if (ch == null) return null;
    try {
        var fx:Dynamic = Reflect.field(stm_charFix, Std.string(ch.curCharacter));
        if (fx != null) return stm_noteCols(fx);
    } catch(e1:Dynamic) {}
    var hc:Dynamic = null;
    try { hc = ch.healthColour; } catch(e2:Dynamic) {}
    if (hc == null) return null;
    return stm_noteCols(hc);
}

function stm_changeNote(note:Dynamic):Void {
    if (note == null) return;
    var must:Bool = (note.mustPress == true);
    var idx:Int = must ? 1 : 0;
    var type:String = note.noteType;
    if (type == null) type = "";
    if (stm_excluded.indexOf(type) >= 0 && stm_last[idx] != null) { note.setCustomColor(stm_last[idx]); return; }
    var cols:Array<Dynamic> = stm_noteCharCols(note);
    if (cols == null) cols = (note.gfNote == true) ? stm_gf : (must ? stm_bf : stm_dad);
    if (stm_excluded.indexOf(type) < 0) stm_last[idx] = cols;
    note.setCustomColor(cols);
}

function stm_setMod(name:String, val:Float, id:Int):Void {
    try { modManager.setValue(name, val, id); } catch(e:Dynamic) {}
}

// Strums extra + receptores + tamano. Los modificadores del juego son "fade": 0 = normal, 1 = al maximo.
function stm_applyMods():Void {
    var members:Dynamic = null;
    try { members = playFields.members; } catch(e0:Dynamic) {}
    if (members == null) return;
    var middle:Bool = false;
    try { middle = (ClientPrefs.middleScroll == true); } catch(e1:Dynamic) {}
    var extraOn:Bool = (stm_extra && members.length > 2 && !middle);   // solo hay "strums de atras" con mas de dos playfields
    var recvOn:Bool = (stm_recv != "disabled");
    var sizeOn:Bool = (stm_size != "disabled");
    if (!extraOn && !recvOn && !sizeOn && !stm_recvSet && !stm_sizeSet) return;
    for (i in members) {
        var id:Int = Std.int(i.ID);
        if (extraOn) {
            // global, sin reglas por cancion: los playfields extra (ID 2 en adelante) quedan visibles con la transparencia elegida
            stm_setMod("noteAlpha", 0.0, id);
            if (id > 1) stm_setMod("alpha", stm_extraAlpha, id);
            stm_setMod("stealth", 0.0, id);
            stm_setMod("stealthPastReceptors", 0.0, id);
        }
        if (recvOn) stm_setMod("dark", (stm_recv == "Hidden") ? 1.0 : 0.5, id);
        else if (stm_recvSet) stm_setMod("dark", 0.0, id);
        if (sizeOn) stm_setMod("mini", (stm_size == "Tiny") ? 0.8 : 0.4, id);
        else if (stm_sizeSet) stm_setMod("mini", 0.0, id);
    }
    stm_recvSet = recvOn;
    stm_sizeSet = sizeOn;
}

// ---------------- Modcharts personalizados ----------------
// Basado en modchart.hx (API 2.0.1), solo el motor de modcharts: sin menu de seleccion, sin pausar la cancion, sin parar el
// audio y sin tocar la HUD. Se elige desde el menu del mod (categoria Strums) o con el evento "Modchart". Mueven los strums y,
// ademas, las salpicaduras (splashes) y las notas largas (sustains) los siguen.
var mc_mods:Dynamic = {};            // nombre -> funcion(data, t, i, v)
var mc_ints:Dynamic = {};            // nombre -> intensidad actual
var mc_active:Array<String> = [];
var mc_tw:Array<Dynamic> = [];       // tweens propios: {name, from, to, dur, t, ease}
var mc_modsReady:Bool = false;
var mc_inited:Bool = false;
var mc_dirty:Bool = false;
var mc_sel:String = "disabled";
var mc_mult:Float = 1.0;
var mc_player:Bool = true;
var mc_opp:Bool = true;
var mc_clock:Float = 0.0;
var mc_pBase:Array<Dynamic> = [];    // {x, y, sx, sy, dx, dy, al, lx, ly} por strum del jugador
var mc_oBase:Array<Dynamic> = [];    // igual, para el oponente
var mc_aNow:Bool = false;
var mc_sNow:Bool = false;
var mc_alphaSet:Bool = false;
var mc_scaleSet:Bool = false;
var mc_splashGroups:Array<String> = ["grpNoteSplashes", "grpHoldSplashes", "grpNoteHoldSplashes", "noteSplashes"];

var mc_beats:Bool = false;           // false = Normal (por tiempo) | true = al ritmo (beats)
var mc_blocked:Bool = false;         // true = el nivel trae su propio modchart: el del Core queda apagado
var mc_wait:Float = 0.0;             // espera antes de capturar la posicion base (tween de entrada de los strums)
var mc_strikes:Int = 0;              // cuadros seguidos en que algo externo movio los strums

function mc_beatPos():Float {
    try { var b:Dynamic = Reflect.getProperty(cbkState(), "curDecBeat"); if (b != null) return b * 1.0; } catch(e:Dynamic) {}
    return cbkSongPos() * cbkBpm() / 60000.0;
}

// Golpe de intensidad en cada beat. "reverse" y "stealth" son fijos: no se les aplica.
function mc_punch(name:String):Float {
    if (!mc_beats || name == "reverse" || name == "stealth") return 1.0;
    return mc_beatK;
}

// Scripts cargados cuyo archivo se llama "...modchart..." (misma busqueda que la de otra HUD).
function cbkDetectScriptModchart():String {
    var g:Dynamic = cbkState();
    if (g == null) return "";
    var lists:Array<Dynamic> = [];
    for (nm in ["hscriptArray", "luaArray"]) {
        try { var a:Dynamic = Reflect.getProperty(g, nm); if (a != null) lists.push(a); } catch(e0:Dynamic) {}
    }
    try { var sp:Dynamic = g.scripts.scripts; if (sp != null) lists.push(sp); } catch(e1:Dynamic) {}
    for (arr in lists) {
        try {
            for (sc in arr) {
                if (sc == null) continue;
                for (f in ["scriptName", "origin", "fileName", "path", "name"]) {
                    var v:Dynamic = null;
                    try { v = Reflect.getProperty(sc, f); } catch(e2:Dynamic) {}
                    if (v == null) continue;
                    var s:String = cbkBaseName(Std.string(v)).toLowerCase();
                    if (s.indexOf("cbk") < 0 && s.indexOf("modchart") >= 0) return cbkBaseName(Std.string(v));
                }
            }
        } catch(e3:Dynamic) {}
    }
    return "";
}

// Un strum que no esta ni donde lo dejo el Core ni en su sitio original lo movio otro.
function mc_movedGroup(members:Dynamic, bases:Array<Dynamic>):Bool {
    if (members == null) return false;
    for (i in 0...members.length) {
        var st:Dynamic = members[i];
        if (st == null || i >= bases.length || bases[i] == null) continue;
        var b:Dynamic = bases[i];
        if (Math.abs(st.x - b.lx) > 2 && Math.abs(st.x - b.x) > 2) return true;
        if (Math.abs(st.y - b.ly) > 2 && Math.abs(st.y - b.y) > 2) return true;
        if (Math.abs(st.angle - b.la) > 2 && Math.abs(st.angle) > 2) return true;
    }
    return false;
}

function mc_externalMoved(g:Dynamic):Bool {
    try { if (mc_movedGroup(g.playerStrums.members, mc_pBase)) return true; } catch(e0:Dynamic) {}
    try { if (mc_movedGroup(g.opponentStrums.members, mc_oBase)) return true; } catch(e1:Dynamic) {}
    return false;
}

// Devuelve a su sitio SOLO lo que sigue como lo dejo el Core (lo demas ya es del modchart del nivel).
function mc_yieldGroup(members:Dynamic, bases:Array<Dynamic>):Void {
    if (members == null) return;
    for (i in 0...members.length) {
        var st:Dynamic = members[i];
        if (st == null || i >= bases.length || bases[i] == null) continue;
        var b:Dynamic = bases[i];
        if (Math.abs(st.x - b.lx) <= 2) st.x = b.x;
        if (Math.abs(st.y - b.ly) <= 2) st.y = b.y;
        if (Math.abs(st.angle - b.la) <= 2) st.angle = 0;
        if (mc_alphaSet && Math.abs(st.alpha - b.al) <= 0.02) st.alpha = 1;
        if (mc_scaleSet) { try { st.scale.set(b.sx, b.sy); } catch(e:Dynamic) {} }
    }
}

function mc_block(why:String):Void {
    if (mc_blocked) return;
    mc_blocked = true;
    var g:Dynamic = cbkState();
    if (mc_dirty && g != null) {
        try { mc_yieldGroup(g.playerStrums.members, mc_pBase); } catch(e0:Dynamic) {}
        try { mc_yieldGroup(g.opponentStrums.members, mc_oBase); } catch(e1:Dynamic) {}
    }
    mc_active = []; mc_tw = []; mc_dirty = false; mc_alphaSet = false; mc_scaleSet = false;
}

function mc_register(name:String, func:Dynamic, defInt:Float):Void {
    var n:String = name.toLowerCase();
    Reflect.setField(mc_mods, n, func);
    if (!Reflect.hasField(mc_ints, n)) Reflect.setField(mc_ints, n, defInt);
}

function mc_setupBuiltIn():Void {
    if (mc_modsReady) return;
    mc_modsReady = true;
    mc_register("drunk", function(d:Dynamic, t:Float, i:Int, v:Float) { d.x += Math.sin(t + i) * v; }, 20.0);
    mc_register("tipsy", function(d:Dynamic, t:Float, i:Int, v:Float) { d.y += Math.cos(t + (i * 0.5)) * v; }, 20.0);
    mc_register("drunkx", function(d:Dynamic, t:Float, i:Int, v:Float) { d.x += Math.cos(t * 1.5 + i) * v; }, 20.0);
    mc_register("tipsyx", function(d:Dynamic, t:Float, i:Int, v:Float) { d.y += Math.sin(t * 1.5 + (i * 0.5)) * v; }, 20.0);
    mc_register("confusion", function(d:Dynamic, t:Float, i:Int, v:Float) { d.angle += Math.sin(t + i) * v; }, 15.0);
    mc_register("reverse", function(d:Dynamic, t:Float, i:Int, v:Float) { d.y += v; }, 100.0);
    mc_register("beat", function(d:Dynamic, t:Float, i:Int, v:Float) {
        d.x += Math.sin(t * 2 + (i * 0.2)) * (v * 0.5);
        d.y += Math.abs(Math.sin(t * 4)) * v;
    }, 15.0);
    mc_register("bumpy", function(d:Dynamic, t:Float, i:Int, v:Float) { d.y += Math.sin(t * 4 + i) * v; }, 25.0);
    mc_register("stealth", function(d:Dynamic, t:Float, i:Int, v:Float) { d.alpha = Math.max(0.0, Math.min(1.0, 1.0 - (v * 0.01))); }, 50.0);
    mc_register("zigzag", function(d:Dynamic, t:Float, i:Int, v:Float) { d.x += ((i % 2 == 0) ? 1 : -1) * Math.sin(t * 3) * v; }, 30.0);
    mc_register("spiral", function(d:Dynamic, t:Float, i:Int, v:Float) {
        d.x += Math.cos(t * 2 + i) * v;
        d.y += Math.sin(t * 2 + i) * v;
    }, 25.0);
    mc_register("bounce", function(d:Dynamic, t:Float, i:Int, v:Float) { d.y -= Math.abs(Math.sin(t * 3 + (i * 0.4))) * v; }, 40.0);
    mc_register("wave", function(d:Dynamic, t:Float, i:Int, v:Float) {
        d.x += Math.sin(t * 2.5 + i) * (v * 0.7);
        d.y += Math.cos(t * 2.5 + i) * (v * 0.7);
    }, 30.0);
    mc_register("stretch", function(d:Dynamic, t:Float, i:Int, v:Float) {
        d.scaleX += Math.sin(t * 3 + i) * (v * 0.1);
        d.scaleY += Math.cos(t * 3 + i) * (v * 0.1);
    }, 1.5);
    mc_register("pulse", function(d:Dynamic, t:Float, i:Int, v:Float) {
        var p:Float = 1.0 + Math.sin(t * 5 + i) * (v * 0.05);
        d.scaleX *= p;
        d.scaleY *= p;
    }, 2.0);
    mc_register("vibrate", function(d:Dynamic, t:Float, i:Int, v:Float) {
        d.x += (Math.random() - 0.5) * v;
        d.y += (Math.random() - 0.5) * v;
    }, 5.0);
}

function mc_hasMod(name:String):Bool { return mc_active.indexOf(name.toLowerCase()) >= 0; }

function mc_ease(name:String, k:Float):Float {
    if (name == "quadin") return k * k;
    if (name == "quadout") return k * (2.0 - k);
    if (name == "quadinout") return (k < 0.5) ? (2.0 * k * k) : (-2.0 * k * k + 4.0 * k - 1.0);
    if (name == "cubein") return k * k * k;
    if (name == "cubeout") { var q:Float = k - 1.0; return q * q * q + 1.0; }
    if (name == "sinein") return 1.0 - Math.cos(k * Math.PI / 2.0);
    if (name == "sineout") return Math.sin(k * Math.PI / 2.0);
    if (name == "sineinout") return -(Math.cos(Math.PI * k) - 1.0) / 2.0;
    if (name == "bounceout") {
        if (k < 1.0 / 2.75) return 7.5625 * k * k;
        if (k < 2.0 / 2.75) { var a:Float = k - 1.5 / 2.75; return 7.5625 * a * a + 0.75; }
        if (k < 2.5 / 2.75) { var b:Float = k - 2.25 / 2.75; return 7.5625 * b * b + 0.9375; }
        var c:Float = k - 2.625 / 2.75;
        return 7.5625 * c * c + 0.984375;
    }
    if (name == "elasticout") {
        if (k <= 0.0) return 0.0;
        if (k >= 1.0) return 1.0;
        return Math.pow(2.0, -10.0 * k) * Math.sin((k * 10.0 - 0.75) * (2.0 * Math.PI / 3.0)) + 1.0;
    }
    return k;
}

function mc_killTween(name:String):Void {
    var i:Int = mc_tw.length - 1;
    while (i >= 0) { if (mc_tw[i].name == name) mc_tw.splice(i, 1); i--; }
}

function mc_setMod(modName:String, target:Float, duration:Float, ease:String):Void {
    mc_setupBuiltIn();
    var n:String = modName.toLowerCase();
    if (!Reflect.hasField(mc_mods, n)) return;
    if (!mc_hasMod(n)) mc_active.push(n);
    mc_killTween(n);
    if (duration <= 0.0) { Reflect.setField(mc_ints, n, target); return; }
    var from:Float = Reflect.hasField(mc_ints, n) ? Reflect.field(mc_ints, n) : 0.0;
    mc_tw.push({name: n, from: from, to: target, dur: duration, t: 0.0, ease: ease.toLowerCase()});
}

function mc_removeMod(modName:String):Void {
    var n:String = modName.toLowerCase();
    mc_active.remove(n);
    mc_killTween(n);
    if (mc_active.length == 0) { var g:Dynamic = cbkState(); if (g != null) mc_reset(g); }
}

function mc_updateTweens(elapsed:Float):Void {
    var i:Int = mc_tw.length - 1;
    while (i >= 0) {
        var tw:Dynamic = mc_tw[i];
        tw.t += elapsed;
        var k:Float = Math.min(1.0, tw.t / tw.dur);
        Reflect.setField(mc_ints, tw.name, tw.from + (tw.to - tw.from) * mc_ease(tw.ease, k));
        if (k >= 1.0) {
            mc_tw.splice(i, 1);
            if (tw.to == 0) mc_removeMod(tw.name);
        }
        i--;
    }
}

function mc_baseOf(members:Dynamic):Array<Dynamic> {
    var out:Array<Dynamic> = [];
    if (members == null) return out;
    for (i in 0...members.length) {
        var st:Dynamic = members[i];
        if (st == null) { out.push(null); continue; }
        var sx:Float = 0.7;
        var sy:Float = 0.7;
        try { if (st.scale != null) { sx = st.scale.x; sy = st.scale.y; } } catch(e0:Dynamic) {}
        out.push({x: st.x, y: st.y, sx: sx, sy: sy, dx: 0.0, dy: 0.0, al: 1.0, lx: st.x, ly: st.y, la: 0.0});
    }
    return out;
}

function mc_capture(g:Dynamic):Void {
    var pm:Dynamic = null;
    var om:Dynamic = null;
    try { pm = g.playerStrums.members; } catch(e0:Dynamic) {}
    try { om = g.opponentStrums.members; } catch(e1:Dynamic) {}
    if (pm == null && om == null) return;
    mc_pBase = mc_baseOf(pm);
    mc_oBase = mc_baseOf(om);
    mc_inited = (mc_pBase.length > 0 || mc_oBase.length > 0);
}

function mc_resetGroup(members:Dynamic, bases:Array<Dynamic>):Void {
    if (members == null) return;
    for (i in 0...members.length) {
        var st:Dynamic = members[i];
        if (st == null || i >= bases.length || bases[i] == null) continue;
        var b:Dynamic = bases[i];
        st.x = b.x; st.y = b.y; st.angle = 0; st.alpha = 1;
        try { if (st.scale != null) st.scale.set(b.sx, b.sy); } catch(e:Dynamic) {}
        b.dx = 0.0; b.dy = 0.0; b.al = 1.0; b.lx = b.x; b.ly = b.y; b.la = 0.0;
    }
}

function mc_reset(g:Dynamic):Void {
    if (!mc_inited) return;
    try { mc_resetGroup(g.playerStrums.members, mc_pBase); } catch(e0:Dynamic) {}
    try { mc_resetGroup(g.opponentStrums.members, mc_oBase); } catch(e1:Dynamic) {}
    mc_dirty = false; mc_alphaSet = false; mc_scaleSet = false;
}

function mc_group(members:Dynamic, bases:Array<Dynamic>, t:Float):Void {
    if (members == null) return;
    for (i in 0...members.length) {
        var st:Dynamic = members[i];
        if (st == null || i >= bases.length || bases[i] == null) continue;
        var b:Dynamic = bases[i];
        var d:Dynamic = mc_d;
        d.x = b.x; d.y = b.y; d.angle = 0.0; d.alpha = 1.0; d.scaleX = b.sx; d.scaleY = b.sy;
        for (name in mc_active) {
            var f:Dynamic = Reflect.field(mc_mods, name);
            if (f != null) f(d, t, i, Reflect.field(mc_ints, name) * mc_mult * mc_punch(name));
        }
        st.x = d.x; st.y = d.y; st.angle = d.angle;
        if (d.alpha != 1.0) mc_aNow = true;
        if (d.alpha != 1.0 || mc_alphaSet) st.alpha = d.alpha;
        var scaled:Bool = (d.scaleX != b.sx || d.scaleY != b.sy);
        if (scaled) mc_sNow = true;
        if (scaled || mc_scaleSet) { try { if (st.scale != null) st.scale.set(d.scaleX, d.scaleY); } catch(e:Dynamic) {} }
        b.dx = st.x - b.lx; b.dy = st.y - b.ly; b.lx = st.x; b.ly = st.y; b.la = d.angle; b.al = d.alpha;
    }
}

// Salpicaduras y notas largas: siguen al strum con el que estan alineadas (movimiento y transparencia).
function mc_follow(g:Dynamic):Void {
    var strums:Array<Dynamic> = [];
    var bases:Array<Dynamic> = [];
    try { if (mc_player) { var pm:Dynamic = g.playerStrums.members; for (i in 0...mc_pBase.length) { if (pm[i] != null && mc_pBase[i] != null) { strums.push(pm[i]); bases.push(mc_pBase[i]); } } } } catch(e0:Dynamic) {}
    try { if (mc_opp) { var om:Dynamic = g.opponentStrums.members; for (i in 0...mc_oBase.length) { if (om[i] != null && mc_oBase[i] != null) { strums.push(om[i]); bases.push(mc_oBase[i]); } } } } catch(e1:Dynamic) {}
    if (strums.length == 0) return;
    // salpicaduras (y brillos de notas largas): se mueven con el strum mas cercano
    for (gn in mc_splashGroups) {
        var grp:Dynamic = null;
        try { grp = Reflect.getProperty(g, gn); } catch(e2:Dynamic) {}
        if (grp == null) continue;
        var ms:Dynamic = null;
        try { ms = grp.members; } catch(e3:Dynamic) {}
        if (ms == null) continue;
        for (sp in ms) {
            if (sp == null) continue;
            try {
                if (!sp.alive || !sp.visible) continue;
                var cx:Float = sp.x + sp.width * 0.5;
                var cy:Float = sp.y + sp.height * 0.5;
                var best:Int = -1;
                var bestD:Float = 1.0e9;
                for (j in 0...strums.length) {
                    var dxx:Float = (strums[j].x + strums[j].width * 0.5) - cx;
                    var dyy:Float = (strums[j].y + strums[j].height * 0.5) - cy;
                    var dd:Float = dxx * dxx + dyy * dyy;
                    if (dd < bestD) { bestD = dd; best = j; }
                }
                if (best < 0 || bestD > 40000.0) continue;   // a mas de ~200 px no es de ningun strum
                sp.x += bases[best].dx;
                sp.y += bases[best].dy;
                if (bases[best].al < 1.0 && sp.alpha > bases[best].al) sp.alpha = bases[best].al;
            } catch(e4:Dynamic) {}
        }
    }
    // notas largas (sustains): siguen al strum como las notas normales; aqui ademas heredan su transparencia
    if (!mc_aNow) return;
    var nm:Dynamic = null;
    try { nm = g.notes.members; } catch(e5:Dynamic) {}
    if (nm == null) return;
    for (n in nm) {
        if (n == null) continue;
        try {
            if (n.isSustainNote != true || !n.alive) continue;
            var own:Dynamic = (n.mustPress == true) ? g.playerStrums.members : g.opponentStrums.members;
            if ((n.mustPress == true && !mc_player) || (n.mustPress != true && !mc_opp)) continue;
            var di:Int = Std.int(n.noteData);
            if (own[di] != null && own[di].alpha < n.alpha) n.alpha = own[di].alpha;
        } catch(e6:Dynamic) {}
    }
}

function mc_list(v:String):Array<String> {
    var out:Array<String> = [];
    if (cbkIsOff(v)) return out;
    for (p in v.split(",")) { var n:String = StringTools.trim(p).toLowerCase(); if (n != "" && !cbkIsOff(n)) out.push(n); }
    return out;
}

// Lee la eleccion del menu (modchart, intensidad y objetivo).
function mc_applyPrefs():Void {
    mc_setupBuiltIn();
    var sel:String = mx_str("userStrumsModchart", "disabled");
    var inten:String = mx_str("userStrumsModchartIntensity", "Normal");
    mc_beats = (mx_str("userStrumsModchartMode", "Normal") == "Beats");
    mc_mult = (inten == "Low") ? 0.5 : ((inten == "High") ? 2.0 : 1.0);
    var tg:String = mx_str("userStrumsModchartTarget", "Both");
    var np:Bool = (tg != "Opponent");
    var no:Bool = (tg != "Player");
    if (np != mc_player || no != mc_opp) {
        mc_player = np; mc_opp = no;
        var g0:Dynamic = cbkState();
        if (g0 != null) mc_reset(g0);   // el lado que deja de estar afectado vuelve a su sitio
    }
    if (mc_blocked) return;
    // sel puede traer varios: "drunk,tipsy"
    if (sel != mc_sel) {
        var news:Array<String> = mc_list(sel);
        var olds:Array<String> = mc_list(mc_sel);
        for (o in olds) { if (news.indexOf(o) < 0) mc_removeMod(o); }
        for (n in news) { if (olds.indexOf(n) < 0) mc_setMod(n, Reflect.hasField(mc_ints, n) ? Reflect.field(mc_ints, n) : 20.0, 0.0, "linear"); }
        mc_sel = sel;
    }
}

function mc_stop():Void {
    mc_active = [];
    mc_tw = [];
    mc_sel = "disabled";
    var g:Dynamic = cbkState();
    if (g != null) mc_reset(g);
}

// Evento "Modchart": value1 = nombre del modchart (o "clear"), value2 = "intensidad,duracion,ease" (todo opcional).
function mc_onEvent(name:String, value1:Dynamic, value2:Dynamic):Void {
    if (name != "Modchart" || mc_blocked) return;
    mc_setupBuiltIn();
    var n:String = Std.string(value1).toLowerCase();
    if (n == "clear") { mc_stop(); mc_sel = mx_str("userStrumsModchart", "disabled"); return; }
    if (!Reflect.hasField(mc_mods, n)) return;
    var parts:Array<String> = Std.string(value2).split(",");
    var inten:Float = Reflect.field(mc_ints, n);
    var dur:Float = 0.0;
    var ease:String = "linear";
    if (parts.length > 0 && parts[0] != "" && !Math.isNaN(Std.parseFloat(parts[0]))) inten = Std.parseFloat(parts[0]);
    if (parts.length > 1 && !Math.isNaN(Std.parseFloat(parts[1]))) dur = Std.parseFloat(parts[1]);
    if (parts.length > 2) ease = StringTools.trim(parts[2]);
    mc_setMod(n, inten, dur, ease);
}

function mc_hardReset():Void {
    mc_mods = {}; mc_ints = {}; mc_modsReady = false;
    mc_active = []; mc_tw = [];
    mc_inited = false; mc_dirty = false; mc_sel = "disabled";
    mc_pBase = []; mc_oBase = [];
    mc_aNow = false; mc_sNow = false; mc_alphaSet = false; mc_scaleSet = false;
    mc_clock = 0.0;
    mc_blocked = false; mc_wait = 0.0; mc_strikes = 0;
}

function stm_modchartsStart():Void {
    mc_setupBuiltIn();
    var g:Dynamic = cbkState();
    if (g == null) return;
    mc_applyPrefs();
}

function stm_modchartsUpdate(elapsed:Float):Void {
    var g:Dynamic = cbkState();
    if (g == null || mc_blocked) return;
    if (!mc_inited) {
        mc_wait += elapsed;
        if (mc_wait < 1.0) return;
        var why:String = cbkDetectScriptModchart();
        if (why != "") { mc_block(why); return; }
        mc_capture(g);
        if (!mc_inited) return;
    }
    // en modo Beats la duracion de los eventos "Modchart" se mide en beats
    mc_updateTweens(mc_beats ? elapsed * cbkBpm() / 60.0 : elapsed);
    if (mc_active.length == 0) { if (mc_dirty) mc_reset(g); return; }
    mc_strikes = mc_externalMoved(g) ? mc_strikes + 1 : 0;
    if (mc_strikes >= 5) { mc_block(cbkTr("core.strums_moved_by_the_level")); return; }
    if (mc_beats) {
        var bp:Float = mc_beatPos();
        mc_clock = bp * Math.PI;
        var k:Float = 1.0 - (bp - Math.floor(bp));
        mc_beatK = 0.35 + 1.15 * k * k;
    }
    else mc_clock += elapsed * 3.0;
    mc_aNow = false; mc_sNow = false;
    if (mc_player) { try { mc_group(g.playerStrums.members, mc_pBase, mc_clock); } catch(e0:Dynamic) {} }
    if (mc_opp) { try { mc_group(g.opponentStrums.members, mc_oBase, mc_clock); } catch(e1:Dynamic) {} }
    mc_alphaSet = mc_aNow; mc_scaleSet = mc_sNow;
    mc_dirty = true;
    mc_follow(g);
}

function stm_setup():Void {
    stm_ready = true;
    stm_updateColors(false);
}

function stm_apply():Void {
    var was:Bool = stm_on;
    stm_on = cbkOn("userStrumsCharColors");
    stm_extra = cbkOn("userStrumsExtra");
    var pct:Float = Std.parseFloat(StringTools.replace(mx_str("userStrumsExtraOpacity", "60%"), "%", ""));
    stm_extraAlpha = Math.isNaN(pct) ? 0.4 : (1.0 - pct / 100.0);
    stm_recv = mx_str("userStrumsReceptors", "disabled");
    stm_size = mx_str("userStrumsSize", "disabled");
    var wasMc:Bool = stm_mc;
    stm_mc = cbkOn("userStrumsModcharts");
    if (stm_mc && !wasMc) { try { stm_modchartsStart(); } catch(e1:Dynamic) { cbkModuleError("strums", e1); } }
    else if (stm_mc) { try { mc_applyPrefs(); } catch(e2:Dynamic) { cbkModuleError("strums", e2); } }
    else if (wasMc) { try { mc_stop(); } catch(e3:Dynamic) { cbkModuleError("strums", e3); } }
    if (stm_on) {
        if (!stm_ready) { stm_setup(); stm_updateColors(true); }
        else if (!was) stm_updateColors(true);   // se activo en plena cancion: se recolorean las notas que ya existen
    }
    try { stm_applyMods(); } catch(e:Dynamic) { cbkModuleError("strums", e); }
}

function stm_truthy(v:Dynamic):Bool {
    var f:Float = Std.parseFloat(Std.string(v));
    return (!Math.isNaN(f) && f != 0.0);
}

// Eventos que cambian quien canta: se recolorean las notas que ya estan en pantalla.
function stm_onEvent(name:String, value1:Dynamic, value2:Dynamic):Void {
    if (!stm_on || !stm_ready) return;
    if (name == "Change Character") { stm_dadOverride = null; stm_updateColors(true); }
    else if (name == "Opponent Two") {
        stm_dadOverride = null;
        try { if (stm_truthy(value1) && gf != null) stm_dadOverride = gf.healthColour; } catch(e0:Dynamic) {}
        stm_updateColors(true);
    }
    else if (name == "Legacy" && value1 == "readykill") {
        new FlxTimer().start(0.001, function(_:FlxTimer) {
            try { stm_dadOverride = gf.healthColour; stm_updateColors(true); } catch(e:Dynamic) {}
        });
    }
}

// Ganchos del juego para este modulo.
function onSpawnNotePost(note:Dynamic):Void {
    if (!stm_on || !stm_ready) return;
    try { stm_changeNote(note); } catch(e:Dynamic) { cbkModuleError("strums", e); }
}

// Los modificadores se registran despues de crear la cancion y pueden pisar lo anterior: se vuelve a aplicar.
function postModifierRegister():Void {
    try { stm_applyMods(); } catch(e:Dynamic) { cbkModuleError("strums", e); }
    if (stm_mc) { try { stm_modchartsStart(); } catch(e1:Dynamic) { cbkModuleError("strums", e1); } }
}


// ============================================================================
// MODULO: Estilo de HUD (antes CBK_HudStyle.hx)
// ============================================================================
function hs_mk(x:Float, y:Float, w:Float, size:Int, align:String) {
    var t = new FlxText(x, y, w, "", size);
    t.setFormat(Paths.font("vcr.ttf"), size, 0xFFFFFFFF, align, FlxTextBorderStyle.OUTLINE, 0xFF000000);
    t.borderSize = 1.5;
    t.cameras = [game.camHUD];
    game.add(t);
    hs_txts.push(t);
    return t;
}

// Acomoda el scoreTxt original
function hs_place(x:Float, y:Float, w:Float, size:Int, align:String) {
    hs_main.x = x;
    hs_main.y = y;
    hs_main.fieldWidth = w;
    hs_main.size = size;
    hs_main.alignment = align;
}

function hs_onCreatePost() {
    var d:Dynamic = cbkReadSlot("stable");
    if (d != null) {
        if (d.userHudStyleOn != false && d.userHudStyle != null) hs_style = d.userHudStyle;
        if (d.gpPerfectsOnly != null) {
            var p:Float = Std.parseFloat(Std.string(d.gpPerfectsOnly));
            if (!Math.isNaN(p) && p > 0) hs_perfect = p / 100;
        }
    }
    if (cbkHudOff) hs_style = "Default";
    if (hs_style == "Default") return;

    var hud = game.playHUD;
    if (hud == null || hud.scoreTxt == null) { hs_style = "Default"; return; }
    hs_main = hud.scoreTxt;
    var W:Float = FlxG.width;
    var H:Float = FlxG.height;
    var down:Bool = ClientPrefs.downScroll;
    var bx:Float = hud.healthBar.x;
    var bw:Float = hud.healthBar.width;
    var by:Float = hud.healthBar.y;

    switch (hs_style) {
        case "Vanilla": hs_place(bx + bw - 190, by + 30, 190, 18, "left");
        case "Psych":
            // pequeno y de borde fino
            hs_place(0, by + 40, W, 16, "center");
            hs_main.borderSize = 1;
        case "Codename":
            hs_place(0, down ? by - 30 : by + 30, W, 18, "center");
            hs_cols = Std.int(bw / 10.8);
        case "VNW":
            hs_place(0, by + 45, W, 16, "center");
            hs_cols = Std.int((bw + 80) / 9.6);
        case "Unofficial":
            // grande, borde grueso y pegado a la barra
            hs_place(0, by + 26, W, 26, "center");
            hs_main.borderSize = 2;
        case "Ink Street": hs_place(0, down ? H - 38 : 10, W, 22, "center");
        case "DnB V1":
            hs_place(0, by + 36, W, 22, "center");
            hs_cols = Std.int(bw / 13.2);
        case "Mario's Madness":
            hs_place(0, by + 32, W, 18, "center");
            hs_cols = Std.int((bw + 60) / 10.8);
        case "FMM":
            hs_place(0, by + 34, W, 28, "center");
            hs_main.borderSize = 2.5;
            // letra MilkyNice: el archivo va en la carpeta "fonts" del mod
            hs_main.font = Paths.DEFAULT_FONT;
            for (n in ["MilkyNice.ttf", "MilkyNice.otf"]) {
                var ttf = Paths.font(n);
                if (FunkinAssets.exists(ttf)) { hs_main.font = ttf; break; }
            }
        case "DnB DDE":
            hs_place(W - 340, down ? 165 : H - 85, 300, 28, "right");
            hs_mk(40, down ? 110 : H - 220, 300, 24, "left");
            hs_accTxt = hs_mk(W - 340, down ? 110 : H - 140, 300, 42, "right");
        case "RetroSpecter":
            hs_place(0, down ? H - 130 : 84, W, 24, "center");
            hs_mk(0, down ? H - 156 : 58, W, 24, "center");
            hs_accTxt = hs_mk(W - 330, down ? 30 : H - 80, 300, 26, "right");
        case "PaRappa":
            hs_place(40, H - 195, 520, 34, "left");
            hs_main.borderSize = 3;
            // la vida no sube ni baja con las notas: la marca el nivel
            game.healthGain = 0;
            game.healthLoss = 0;
            // medidor: 0 Cool, 1 Good, 2 Bad, 3 Awful, 4 U Rappin'
            var names = ["Cool", "Good", "Bad", "Awful"];
            for (i in 0...4) hs_mk(W - 190, H - 290 + i * 42, 150, 32, "center").text = names[i];
            hs_mk(W - 380, H - 248, 190, 26, "right").text = "U Rappin'";
            // 5 = Defeat: solo se ve en canciones con limite de fallos
            hs_mk(W - 200, H - 122, 170, 32, "center").text = "Defeat";
            hs_txts[5].visible = false;
        case "StF":
            hs_place(0, 120, W, 30, "center");
            var a = hs_mk(0, 86, W, 22, "center");
            a.text = "SCORE:";
            var b = hs_mk(0, H - 127, W, 22, "center");
            b.text = "MISSES:";
            hs_mk(0, H - 90, W, 30, "center");
            hs_accTxt = hs_mk(0, H - 50, W, 22, "center");
            // sin barra de vida: iconos en las esquinas y la vida al lado
            var vy = down ? 55 : H - 95;
            var o = hs_mk(190, vy, 110, 32, "left");
            var j = hs_mk(W - 100, vy, 100, 32, "left");
            hud.updateIconPos = false;
    }
    if (hs_accTxt != null) { hs_accX = hs_accTxt.x; hs_accY = hs_accTxt.y; }
    hs_refresh();
}

// 0 Cool (95-100), 1 Good (90-95), 2 Bad (70-90), 3 Awful (50-70), 4 fin de la partida (0-50)
function hs_nivelParappa(?sim:Bool = false):Int {
    var played:Float = sim ? sh_played : game.totalPlayed;
    if (played == 0) return 1;
    var r:Float = sim ? sh_mod / sh_played : game.ratingPercent;
    var n:Int = r >= 0.95 ? 0 : (r >= 0.9 ? 1 : (r >= 0.7 ? 2 : (r >= 0.5 ? 3 : 4)));
    // sin este margen, fallar la primera nota deja la precision en 0% y termina la partida
    if (n == 4 && played < hs_notasDeGracia) n = 3;
    return n;
}

// Fallos que quedan en canciones con limite; -1 si son ilimitados
function hs_fallosRestantes(sim:Bool):Int {
    if (!PlayState.missLimit) return -1;
    var usados:Int = sim ? sh_misses : game.songMisses;
    return Std.int(Math.max(0, PlayState.totalMisses - usados));
}

// Fila a marcar: con limite, segun los fallos que quedan; sin limite, segun la precision
function hs_nivelMostrado(sim:Bool):Int {
    var quedan:Int = hs_fallosRestantes(sim);
    if (quedan < 0) return Std.int(Math.min(3, hs_nivelParappa(sim)));
    if (quedan >= 5) return 0;
    return Std.int(Math.min(4, 5 - quedan));   // 4 Good, 3 Bad, 2 Awful, 1 y 0 Defeat
}

function hs_vidaParappa() {
    if (hs_style != "PaRappa" || game.cpuControlled) return;
    var vidas = [1.0, 0.75, 0.5, 0.25, -0.01];
    var min:Float = game.healthBounds.min;
    var v:Float = min + (game.healthBounds.max - min) * vidas[hs_nivelParappa()];
    if (game.health != v) game.health = v;
}

// PaRappa: sin barra de vida, cada icono en el centro de sus flechas receptoras
var hs_iconsFront:Bool = false;

// PaRappa: pasa los iconos encima de los strums (una sola vez)
function hs_iconosAlFrente() {
    if (hs_iconsFront) return;
    var hud = game.playHUD;
    if (hud.iconP1 == null || hud.iconP2 == null) return;
    var cam:Dynamic = game.camHUD;
    try {
        var c:Dynamic = game.playFields.cameras;
        if (c != null && c.length > 0 && c[0] != FlxG.camera) cam = c[0];
    } catch(e:Dynamic) {}
    for (icon in [hud.iconP2, hud.iconP1]) {
        hud.remove(icon, true);
        game.add(icon);
        icon.cameras = [cam];
    }
    hs_iconsFront = true;
}

function hs_iconosParappa() {
    var hud = game.playHUD;
    hud.healthBar.visible = false;
    hud.updateIconPos = false;
    hs_iconosAlFrente();
    // con middlescroll no se muestra el icono del enemigo
    hud.iconP2.visible = !ClientPrefs.middleScroll && !ClientPrefs.hideHud;
    hs_seguirStrums(hud.iconP1, game.playerStrums);
    hs_seguirStrums(hud.iconP2, game.opponentStrums);
    // en "Awful" el icono del jugador pone su cara de perdiendo
    try {
        var anim = hud.iconP1.animation.curAnim;
        if (anim != null && anim.numFrames > 1) anim.curFrame = (hs_nivelMostrado(hs_sim) >= 3) ? 1 : 0;
    } catch(e:Dynamic) {}
}

function hs_seguirStrums(icon:Dynamic, campo:Dynamic) {
    if (campo == null || campo.members.length == 0) return;
    var a = campo.members[0];
    var b = campo.members[campo.members.length - 1];
    if (a == null || b == null) return;
    icon.x = (a.x + b.x + b.width) / 2 - icon.width / 2;
    icon.y = a.y + a.height / 2 - icon.height / 2;
}

function hs_onUpdate(elapsed:Float) {
    hs_vidaParappa();
}

// RetroSpecter: pasa el puntaje encima de las flechas receptoras (una sola vez, con los strums ya creados)
var hs_textFront:Bool = false;
function hs_textosAlFrente() {
    if (hs_textFront || hs_main == null) return;
    var hud = game.playHUD;
    var cam:Dynamic = game.camHUD;
    try {
        var c:Dynamic = game.playFields.cameras;
        if (c != null && c.length > 0 && c[0] != FlxG.camera) cam = c[0];
    } catch(e:Dynamic) {}
    hud.remove(hs_main, true);
    var list:Array<Dynamic> = [hs_main, hs_accTxt];
    for (t in hs_txts) if (t != hs_accTxt) list.push(t);
    list.push(hs_simTxt);
    for (t in list) {
        if (t == null) continue;
        game.remove(t, true);
        game.add(t);
        t.cameras = [cam];
    }
    hs_textFront = true;
}

function hs_onUpdatePost(elapsed:Float) {
    if (cbkHudOff) {
        for (t in hs_txts) t.visible = false;
        if (hs_simTxt != null) hs_simTxt.visible = false;
        return;
    }
    if (hs_style == "RetroSpecter" && started) hs_textosAlFrente();
    if (hs_style == "Default") return;
    hs_vidaParappa();
    if (hs_style == "PaRappa") hs_iconosParappa();
    hs_clock += elapsed;
    hs_refresh();
}

// El juego acaba de redibujar scoreTxt: se vuelve a escribir (el Core aplica sus efectos encima)
function hs_onUpdateScorePost(miss:Bool) {
    if (hs_style == "Default" || cbkHudOff) return;
    hs_redraw = 1;
    hs_vidaParappa();
    hs_refresh();
    if (miss || game.cpuControlled || !ClientPrefs.scoreZoom) return;
    for (t in hs_txts) {
        FlxTween.cancelTweensOf(t.scale);
        t.scale.set(1.075, 1.075);
        FlxTween.tween(t.scale, {x: 1, y: 1}, 0.2);
    }
}

// Aviso de jugada simulada: debajo del puntaje, o encima si no cabe en pantalla
function hs_simLabel(on:Bool) {
    if (hs_simTxt == null) {
        if (!on) return;
        hs_simTxt = new FlxText(0, 0, FlxG.width, "", 14);
        hs_simTxt.setFormat(Paths.font("vcr.ttf"), 14, 0xFFFFFFFF, "center", FlxTextBorderStyle.OUTLINE, 0xFF000000);
        hs_simTxt.cameras = hs_main.cameras != null && hs_textFront ? hs_main.cameras : [game.camHUD];
        game.add(hs_simTxt);
    }
    hs_simTxt.visible = on;
    if (!on) return;
    var msg:String = cbkTr("core.simulated_run_does_not_count");
    if (hs_simTxt.text != msg) hs_simTxt.text = msg;
    // asignarlos redibuja el texto: solo si cambian
    if (hs_simTxt.fieldWidth != hs_main.fieldWidth) hs_simTxt.fieldWidth = hs_main.fieldWidth;
    if (hs_simTxt.alignment != hs_main.alignment) hs_simTxt.alignment = hs_main.alignment;
    hs_simTxt.x = hs_main.x;
    var y:Float = hs_main.y + hs_main.size + 8;
    if (y > FlxG.height - 20) y = hs_main.y - 20;
    hs_simTxt.y = y;
}

function hs_refresh() {
    if (hs_main == null) return;

    // Botplay / Practica con jugada simulada: el estilo se dibuja con los datos simulados
    var special:Bool = game.cpuControlled || game.practiceMode;
    var sim:Bool = special && sh_on;
    if (sim != hs_sim) { hs_sim = sim; hs_redraw = 3; hs_last = ""; }
    var vScore:Int = sim ? sh_score : game.songScore;
    var vMiss:Int = sim ? sh_misses : game.songMisses;
    var vPlayed:Float = sim ? sh_played : game.totalPlayed;
    var vCombo:Int = sim ? sh_combo : game.combo;
    var vEpics:Int = sim ? 0 : game.epics;
    var vSicks:Int = sim ? sh_sicks : game.sicks;
    var vGoods:Int = sim ? sh_goods : game.goods;
    var vBads:Int = sim ? sh_bads : game.bads;
    var vShits:Int = sim ? sh_shits : game.shits;
    var vRating:Float = game.ratingPercent;
    if (sim) vRating = sh_played > 0 ? sh_mod / sh_played : 0.0;

    // Golpes nuevos (NPS y ultimo juicio)
    var n:Int = 0;
    if (vEpics > hs_lastEpic) { hs_lastRating = "EPIC!!"; n += vEpics - hs_lastEpic; }
    if (vSicks > hs_lastSick) { hs_lastRating = "SICK!!"; n += vSicks - hs_lastSick; }
    if (vGoods > hs_lastGood) { hs_lastRating = "GOOD!"; n += vGoods - hs_lastGood; }
    if (vBads > hs_lastBad) { hs_lastRating = "BAD"; n += vBads - hs_lastBad; }
    if (vShits > hs_lastShit) { hs_lastRating = "SHIT"; n += vShits - hs_lastShit; }
    hs_lastEpic = vEpics; hs_lastSick = vSicks; hs_lastGood = vGoods; hs_lastBad = vBads; hs_lastShit = vShits;
    for (i in 0...n) hs_hits.push(hs_clock);
    while (hs_hits.length > 0 && hs_clock - hs_hits[0] > 1.0) hs_hits.shift();
    if (hs_hits.length > hs_maxNps) hs_maxNps = hs_hits.length;

    var show:Bool = !ClientPrefs.hideHud;
    // todos los estilos usan el mismo tinte que el juego le pone al scoreTxt original
    var tinte:Int = hs_main.color;
    // Botplay / Practica sin simulacion: el Core pone su mensaje en scoreTxt, no se toca
    for (t in hs_txts) t.visible = show && (!special || sim);
    hs_simLabel(sim && show);
    for (t in hs_txts) if (t != hs_accTxt) t.color = tinte;
    if (hs_simTxt != null) hs_simTxt.color = tinte;
    if (hs_style == "StF") hs_esquinas(show);
    if (special && !sim) {
        if (hs_red) { hs_main.clearFormats(); hs_red = false; }
        hs_redraw = 3;
        return;
    }

    // Solo perfectos en los textos extra (en scoreTxt lo hace el Core)
    if (hs_accTxt != null) {
        var low:Bool = !sim && hs_perfect >= 0 && vPlayed != 0 && vRating < hs_perfect;
        hs_accTxt.color = low ? 0xFFFF3333 : tinte;
        hs_accTxt.x = hs_accX + (low ? FlxG.random.float(-3, 3) : 0);
        hs_accTxt.y = hs_accY + (low ? FlxG.random.float(-3, 3) : 0);
    }

    // Defeat tiembla cuando no queda ningun fallo (va antes del return: se mueve cada fotograma)
    if (hs_style == "PaRappa" && hs_txts.length > 5) {
        var quedan:Int = hs_fallosRestantes(sim);
        var fila:Dynamic = hs_txts[5];
        if (quedan < 0) fila.visible = false;
        var tiembla:Bool = (quedan == 0);
        fila.x = FlxG.width - 200 + (tiembla ? FlxG.random.float(-3, 3) : 0);
        fila.y = FlxG.height - 122 + (tiembla ? FlxG.random.float(-3, 3) : 0);
    }

    if (hs_redraw <= 0 && vScore == hs_kScore && vMiss == hs_kMiss && vPlayed == hs_kPlayed
        && vCombo == hs_kCombo && hs_hits.length == hs_kNps) return;
    hs_kScore = vScore; hs_kMiss = vMiss; hs_kPlayed = vPlayed; hs_kCombo = vCombo; hs_kNps = hs_hits.length;

    var vFC:String = "" + game.ratingFC;
    if (sim) vFC = sh_misses >= 10 ? "Clear" : (sh_misses > 0 ? "SDCB" : (sh_bads + sh_shits > 0 ? "FC" : (sh_goods > 0 ? "GFC" : "SFC")));

    // Mismo codigo que PsychHUD.onUpdateScore
    var played:Bool = vPlayed != 0;
    var pct:Float = Math.floor(vRating * 10000) / 100;
    var score:String = FlxStringUtil.formatMoney(vScore, false);
    var miss:String = "" + vMiss + (PlayState.missLimit ? "/" + PlayState.totalMisses : "");
    var accF:String = hs_field(Lang.str("accuracy"), played ? pct + "%" : "N/A");
    var rankF:String = hs_field(Lang.str("rank"), played ? Highscore.getLetterRank(pct, vMiss) : "N/A");
    var endF:String = accF + " | " + rankF;
    if (ClientPrefs.hudRankDisplay == "Accuracy") endF = hs_field(Lang.str("accuracy"), played ? pct + "% - " + vFC : "N/A");
    if (ClientPrefs.hudRankDisplay == "Rank") endF = rankF;
    var scoreF:String = hs_field(Lang.str("score"), score);
    var missF:String = hs_field(Lang.str("misses"), miss);
    var showMiss:Bool = !game.instakillOnMiss;
    var full:String = scoreF + (showMiss ? " | " + missF : "") + " | " + endF;
    var num:String = played ? pct + "%" : "0%";
    var grade:String = played ? Highscore.getLetterRank(pct, vMiss) : "N/A";

    var text:String = full;
    hs_redPart = "";
    switch (hs_style) {
        case "Vanilla": text = scoreF;
        case "Psych":
            text = "NPS: " + hs_hits.length + " (Max: " + hs_maxNps + ") | " + scoreF + (showMiss ? " | " + missF : "")
                + " | " + hs_field(Lang.str("accuracy"), num) + " | " + grade;
        case "Codename":
            hs_redPart = hs_field(Lang.str("accuracy"), played ? pct + "%" : "-%") + " - [" + grade + "]";
            // el espacio inicial evita que el Core pinte de rojo toda la linea
            text = " " + hs_spread(showMiss ? [hs_redPart, missF, scoreF] : [hs_redPart, scoreF]);
        case "VNW":
            hs_redPart = hs_field(Lang.str("accuracy"), num);
            text = hs_spread([scoreF + (showMiss ? " | " + missF : ""), hs_redPart + " | " + hs_field(Lang.str("rank"), grade)]);
        case "Unofficial": text = scoreF + (showMiss ? " | " + missF : "");
        case "Ink Street":
            hs_redPart = "Rating: " + (played ? hs_ratingName(pct) + " " + pct + "  " + vFC : "?");
            text = scoreF + (showMiss ? " | " + missF : "") + " | " + hs_redPart;
        case "DnB V1":
            hs_redPart = "! " + num;
            text = hs_spread(showMiss ? [hs_redPart, "X " + miss, "# " + score] : [hs_redPart, "# " + score]);
        case "Mario's Madness":
            var sc:String = hs_field(Lang.str("score").toUpperCase(), score);
            var mi:String = hs_field(Lang.str("misses").toUpperCase(), miss);
            hs_redPart = "RATING: " + (played ? grade + " (" + Math.floor(pct) + "%)" : "?");
            text = hs_spread(showMiss ? [sc, mi, hs_redPart] : [sc, hs_redPart]);
        case "FMM": text = scoreF + (showMiss ? " | " + missF : "") + " | " + hs_field(Lang.str("accuracy"), num);
        case "PaRappa":
            // puntaje con los circulos de los digitos que faltan (7 en total)
            var ceros:String = "";
            for (i in score.length...7) ceros += "°";
            text = hs_field(Lang.str("score"), score + ceros);
            var nivel:Int = hs_nivelMostrado(sim);
            var names = ["Cool", "Good", "Bad", "Awful", "Defeat"];
            var filas:Array<Int> = [0, 1, 2, 3, 5];   // hs_txts[4] es "U Rappin'"
            for (i in 0...5) {
                var fila:Dynamic = hs_txts[filas[i]];
                fila.text = i == nivel ? names[i] + " !" : names[i];
                fila.alpha = i == nivel ? 1.0 : 0.55;
            }
            hs_txts[4].y = (nivel == 4 ? FlxG.height - 122 : hs_txts[nivel].y) + 3;
        case "StF":
            text = score;
            hs_txts[2].text = miss;
            hs_accTxt.text = num;
        case "DnB DDE":
            text = score;
            var list:String = ClientPrefs.useEpicRankings ? "EPIC: " + hs_pad(vEpics) + "\n" : "";
            list += "SICK: " + hs_pad(vSicks) + "\nGOOD: " + hs_pad(vGoods) + "\nBAD: " + hs_pad(vBads) + "\nSHIT: " + hs_pad(vShits);
            if (showMiss) list += "\nMISS: " + hs_pad(vMiss);
            hs_txts[0].text = list;
            hs_accTxt.text = num;
        case "RetroSpecter":
            text = score;
            hs_txts[0].text = hs_lastRating != "" ? hs_lastRating + " " + vCombo : "";
            hs_accTxt.text = "ACC: " + num + (showMiss ? "\nMISSES: " + miss : "");
    }

    // Solo se reescribe si cambio, para no pisar los efectos del Core
    if (text != hs_last || hs_redraw > 0 || (sim && hs_main.text != text + "\n")) {
        hs_last = text;
        if (hs_redraw > 0) hs_redraw--;
        hs_main.text = text + "\n";
    }

    // Columnas propias: la precision en rojo (en las demas lineas lo hace el Core)
    var low:Bool = !sim && hs_redPart != "" && hs_perfect >= 0 && played && vRating < hs_perfect;
    if (hs_red) { hs_main.clearFormats(); hs_red = false; }
    if (low) {
        var at:Int = hs_main.text.indexOf(hs_redPart);
        if (at >= 0) { hs_main.addFormat(new FlxTextFormat(0xFFFF3333), at, at + hs_redPart.length); hs_red = true; }
    }
}

// Reparte las columnas a lo ancho rellenando con espacios
function hs_spread(parts:Array<String>):String {
    var used:Int = 0;
    for (p in parts) used += p.length;
    var gap:Int = parts.length > 1 ? Std.int((hs_cols - used) / (parts.length - 1)) : 0;
    if (gap < 3) gap = 3;
    var sp:String = "";
    for (i in 0...gap) sp += " ";
    return parts.join(sp);
}

// Nombres de rating al estilo Psych, para Ink Street
function hs_ratingName(p:Float):String {
    if (p >= 100) return "Perfect!!";
    if (p >= 90) return "Sick";
    if (p >= 80) return "Great";
    if (p >= 70) return "Good";
    if (p >= 69) return "Nice";
    if (p >= 60) return "Meh";
    if (p >= 50) return "Bruh";
    if (p >= 40) return "Bad";
    if (p >= 20) return "Shit";
    return "You Suck!";
}

function hs_field(label:String, value:String):String {
    return Lang.hasSpecial("rightToLeft") ? value + " :" + label : label + ": " + value;
}

function hs_pad(v:Int):String {
    var s:String = "" + v;
    while (s.length < 3) s = "0" + s;
    return s;
}

// StF: oculta la barra y deja los iconos en los bordes; la vida sigue visible en Botplay / Practica
function hs_esquinas(show:Bool) {
    var hud = game.playHUD;
    hud.healthBar.visible = false;
    var y:Float = ClientPrefs.downScroll ? 0 : FlxG.height - 150;
    hud.iconP2.x = 30;
    hud.iconP1.x = FlxG.width - 250;
    hud.iconP1.y = hud.iconP2.y = y;

    var min:Float = game.healthBounds.min;
    var max:Float = game.healthBounds.max;
    var vida:Int = Math.round(Math.max(0, Math.min(1, (game.health - min) / (max - min))) * 100);
    if (vida != hs_kVida) {
        hs_kVida = vida;
        hs_txts[4].text = (100 - vida) + "%";
        hs_txts[5].text = vida + "%";
    }
    hs_txts[4].visible = hs_txts[5].visible = show;
}

function onUpdateScorePost(miss:Bool):Void {
    try { hs_onUpdateScorePost(miss); } catch(eHs:Dynamic) { cbkModuleError("hud style", eHs); }
}
