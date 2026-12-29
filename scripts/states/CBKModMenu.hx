// CBKModMenu.hx — CBK HUD Editor v5.5.0 (SOL Sync + Scripts + Fit)
//
// GUARDADO (dentro de la data de la app): saves/stable.sol, saves/backup.sol y saves/.songs.sol (oculto)
// Toda la HUD vive en CBK_Core.hx.

import StringTools;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.math.FlxMath;
import flixel.util.FlxSave;
import haxe.Json;
import Date;
import Reflect;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

// ============================================================================
// 1. CONFIGURACION Y COLORES
// ============================================================================
var cbkModVersion:String = "v5.5.0";

// Modchart: unica opcion con seleccion multiple (se guarda como "drunk,tipsy")
var mcKey:String = "userStrumsModchart";
var mcCursor:Int = -1;   // chip marcado con el teclado
var mcNames:Array<String> = ["drunk", "tipsy", "drunkx", "tipsyx", "confusion", "reverse", "beat", "bumpy", "stealth", "zigzag", "spiral", "bounce", "wave", "stretch", "pulse", "vibrate"];
var mcOnCol:Int = 0xFF22C55E;    // verde: activado
var mcOffCol:Int = 0xFFEF4444;   // rojo: desactivado
var cbkSaveStable:String = "stable";   // guardado principal (.sol)
var cbkSaveBackup:String = "backup";   // respaldo (.sol)
var lastSavePath:String = "";
var lastSaveNote:String = "";
var cbkSaveNamespace:String = "saves";
var cbkSchema:Int = 7;
var cbkReturnFlagName:String = "CBK_ReturnToHud";

// Detección de scripts "CBK {categoria}.hx" en la carpeta "scripts"

// Limites de texto (se calculan en layoutUI)
var optBodyMaxH:Float = 200.0;
var descBodyMaxH:Float = 200.0;
var descBodyW:Float = 200.0;

var fitCache:Array<String> = [];
var txtIdSeq:Int = 0;

var cbkAutoSaveSolOnChange:Bool = true;
var cbkVerifySolOnSave:Bool = true;
var cachedBaseDirs:Array<String> = null;
var frameClockCache:String = "";
var frameClockTick:Int = -1;

// Rendimiento (objetivo: minimo 60 FPS)
var cbkMinFps:Int = 60;
var fpsRaised:Bool = false;
var prevDrawFps:Int = 60;
var prevUpdateFps:Int = 60;
var introDoneAge:Float = 1.2;
var busySettle:Int = 0;
var motionSettle:Int = 0;
var rowsForceFull:Int = 3;
var rowsSettle:Int = 0;
var allPanelsCache:Array<Dynamic> = null;
var cbkSavePending:Bool = false;
var cbkSaveDebounce:Float = 0.0;
var cbkSaveDebounceDelay:Float = 0.8;

var cbkFontName:String = "PhantomMuff.ttf";
var cbkMenuMusicName:String = "offsetSong";   // la de NoteOffsetState
var cbkMenuMusicBpm:Float = 100.0;
var cbkPrevBpm:Float = 0.0;
var cbkMenuMusicVol:Float = 0.85;
var cbkDefaultMusicName:String = "freakyMenu";

var mobileButtonsSheetKey:String = "MobileMod/BUTTONS";

var C_PANEL_ACTIVE_FILL:Int = 0xFF5D6644;
var C_ROW:Int = 0xFF18120D;
var C_ROW_SEL:Int = 0xFF3E3125;
var C_TEXT:Int = 0xFFF8FAFC;
var C_MUTED:Int = 0xFFCBD5E1;
var C_DARK:Int = 0xFF090605;

// Colores fijos del menu
var C_BG:Int = 0xFF0D283A;
var C_PANEL:Int = 0xFF153852;

// Animaciones
var panelIntroAge:Float = 0.0;
var panelIntroDuration:Float = 0.45;
var panelStaggerStep:Float = 0.045;
var textIntroEntries:Array<Dynamic> = [];
var uiPulseTimer:Float = 0.0;
var animPopTimer:Float = 0.0;
var animPopDuration:Float = 0.14;

var catTransTimer:Float = 0.0;
var catTransDuration:Float = 0.18;
var catTransDir:Int = 1;

var optTransTimer:Float = 0.0;
var optTransDuration:Float = 0.12;

var valTransTimer:Float = 0.0;
var valTransDuration:Float = 0.14;

var stateTransTimer:Float = 0.0;
var stateTransDuration:Float = 0.22;

var activeBtnPressId:String = "";
var btnPressTimer:Float = 0.0;
var btnPressDuration:Float = 0.14;


var L_BG:Int = 0;
var L_UI:Int = 1;
var layers:Array<Dynamic> = [];

var cbkMusicStarted:Bool = false;
var lastPlayedSong:String = "";
var songPollTimer:Float = 0.0;
var cachedFont:String = "";
var cachedMobileFrames:Dynamic = null;
var mobileFramesLoaded:Bool = false;

var lastLayoutW:Int = -1;
var lastLayoutH:Int = -1;
var ui:Float = 1.0;
var savedFlashTimer:Float = 0.0;
var clockTimer:Float = 0.0;
var lastClockStr:String = "";
var lastStateKey:String = "";
var lastSaveError:String = "";

// declaradas arriba porque se usan antes de la seccion de guardado
var guardaT:Float = -1.0;       // -1 = sin ventana de guardado
var guardaHecho:Bool = false;
var guardaOk:Bool = false;
var songsT:Float = -1.0;        // -1 = no se estan cargando canciones
var songsList:Array<Dynamic> = null;
var fpsObj:Dynamic = null;      // contador de FPS del engine
var fpsOldY:Float = 0.0;

var cbkOpenedOptionsFromHud:Bool = false;
var cbkWasInOptionsState:Bool = false;
var cbkReturningToHud:Bool = false;

// ============================================================================
// 2. IDIOMAS (0 = es, 1 = en, 2 = pt)
// ============================================================================
var langIdx:Int = 1;   // ingles por defecto
var menuLangIdx:Int = -1;
var menuLangTable:Dynamic = {};

// Cada texto es [clave, ingles de respaldo]. Las traducciones estan en lang/cbk_es|en|pt.lang
function A(key:String, en:String):Array<String> {
    return [key, en];
}

function T(a:Array<String>):String {
    if (a == null) return "";
    if (menuLangIdx != langIdx) {
        menuLangIdx = langIdx;
        menuLangTable = menuLangRead(["es", "en", "pt"][langIdx]);
    }
    var v:Dynamic = Reflect.field(menuLangTable, a[0]);
    return (v == null) ? a[1] : v;
}

function menuLangParse(txt:String):Dynamic {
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
function menuLangRead(code:String):Dynamic {
    var rel:String = "lang/cbk_" + code + ".lang";
    try { var a:String = Paths.getTextFromFile(rel); if (a != null && a.indexOf("=") >= 0) return menuLangParse(a); } catch(e0:Dynamic) {}
    #if sys
    var dirs:Array<String> = getBaseCandidateDirs();
    for (d in dirs) {
        for (sub in ["", "assets/", "content/"]) {
            try { if (FileSystem.exists(d + sub + rel)) return menuLangParse(File.getContent(d + sub + rel)); } catch(e1:Dynamic) {}
        }
    }
    #end
    trace("[CBK] no se encontro " + rel);
    return {};
}

function valText(raw:String):String {
    switch (raw) {
        case "disabled": return T(A("menu.disabled", "Disabled"));
        case "yes": return T(A("menu.yes", "Yes"));
        case "no": return T(A("menu.no", "No"));
        case "es": return "Español";
        case "en": return "English";
        case "pt": return "Português";
        case "normal": return "Normal";
        case "bottom": return T(A("menu.bottom", "Bottom"));
        case "top": return T(A("menu.top", "Top"));
        case "small": return T(A("menu.small", "Small"));
        case "large": return T(A("menu.large", "Large"));
        case "low": return T(A("menu.low", "Low"));
        case "medium": return T(A("menu.medium", "Medium"));
        case "high": return T(A("menu.high", "High"));
        case "swap": return T(A("menu.swapped", "Swapped"));
        case "saveFirst": return T(A("menu.save_reset", "Save | Reset"));
        case "importFirst": return T(A("menu.reset_save", "Reset | Save"));
        case "full": return T(A("menu.full", "Full"));
        case "little": return T(A("menu.little", "Little"));
        
        case "wide": return T(A("menu.wide", "Wide"));
        case "compact": return T(A("menu.compact", "Compact"));
        case "hidden": return T(A("menu.hidden", "Hidden"));
        case "split": return T(A("menu.split", "Split"));
        case "save": return T(A("menu.save", "Save"));
        case "import": return T(A("menu.reset", "Reset"));
        case "none": return T(A("menu.nothing", "Nothing"));
        case "Left": return T(A("menu.left", "Left"));
        case "Center": return T(A("menu.center", "Center"));
        case "Right": return T(A("menu.right", "Right"));
        case "Top": return T(A("menu.top", "Top"));
        case "Bottom": return T(A("menu.bottom", "Bottom"));
        case "Up": return T(A("menu.up", "Top"));
        case "Down": return T(A("menu.down", "Bottom"));
        case "Top-Left": return T(A("menu.top_left", "Top-Left"));
        case "Top-Center": return T(A("menu.top_center", "Top-Center"));
        case "Top-Right": return T(A("menu.top_right", "Top-Right"));
        case "Bottom-Left": return T(A("menu.bottom_left", "Bottom-Left"));
        case "Bottom-Center": return T(A("menu.bottom_center", "Bottom-Center"));
        case "Bottom-Right": return T(A("menu.bottom_right", "Bottom-Right"));
        case "player": return T(A("menu.player", "Player"));
        case "opponent": return T(A("menu.opponent", "Opponent"));
        case "both": return T(A("menu.both", "Both"));
        case "Player": return T(A("menu.player", "Player"));
        case "Opponent": return T(A("menu.opponent", "Opponent"));
        case "CBK": return T(A("menu.cbk", "CBK"));
        case "White": return T(A("menu.white", "White"));
        case "Black": return T(A("menu.black", "Black"));
        case "Crimson Pulse": return T(A("menu.crimson_pulse", "Crimson pulse"));
        case "Amber Glow": return T(A("menu.amber_glow", "Amber glow"));
        case "Emerald Wave": return T(A("menu.emerald_wave", "Emerald wave"));
        case "Sky Flare": return T(A("menu.sky_flare", "Sky flash"));
        case "Violet Aura": return T(A("menu.violet_aura", "Violet aura"));
        case "Rose Prism": return T(A("menu.rose_prism", "Pink prism"));
        case "High": return T(A("menu.high", "High"));
        case "Low": return T(A("menu.low", "Low"));
        case "disk": return T(A("menu.disc", "Disc"));
        case "vinyl": return T(A("menu.vinyl", "Vinyl"));
        case "custom": return T(A("menu.custom", "Custom"));
        case "Standard (x1)": return T(A("menu.standard_x1", "Standard (x1)"));
        case "24 Hours": return T(A("menu.24_hours", "24 hours"));
        case "12 Hours": return T(A("menu.12_hours", "12 hours"));
        case "24h": return "24 h";
        case "12h": return "12 h";
        case "default": return T(A("menu.default", "Normal"));
        case "strict": return T(A("menu.strict", "Strict"));
        case "wide": return T(A("menu.wide_2", "Wide"));
        case "fast": return T(A("menu.fast", "Fast"));
        case "skip": return T(A("menu.skip", "Skip"));
        case "show": return T(A("menu.show", "Show"));
        case "hide": return T(A("menu.hide", "Hide"));
        case "click": return T(A("menu.click", "Click"));
        case "tick": return T(A("menu.tick", "Tick"));
        case "pop": return "Pop";
        case "shuffle": return T(A("menu.shuffle", "Shuffled"));
        case "random": return T(A("menu.random", "Random"));
        case "soft": return T(A("menu.soft", "Soft"));
        case "strong": return T(A("menu.strong", "Strong"));
        case "still": return T(A("menu.still", "Still"));
        case "reduced": return T(A("menu.reduced", "Reduced"));
        case "sudden": return T(A("menu.sudden", "Sudden"));
        case "very easy": return T(A("menu.very_easy", "Very easy"));
        case "easy": return T(A("menu.easy", "Easy"));
        case "hard": return T(A("menu.hard", "Hard"));
        case "very hard": return T(A("menu.very_hard", "Very hard"));
        case "extreme": return T(A("menu.extreme", "Extreme"));
        default: return raw;
    }
}

// ============================================================================
// 3. PREFERENCIAS Y ESTADO DEL MENU
// ============================================================================
var prefEdgesStyle:String = "disabled";
var prefEdgeTint:String = "disabled";
var prefShowSongName:Bool = false;
var prefSongNamePosition:String = "disabled";
var prefSongNameColor:String = "disabled";
var prefShowVinyl:Bool = false;
var prefDiscType:String = "disabled";
var prefDiscSpeedMode:String = "disabled";
var prefDiscTintColor:String = "disabled";
var prefSongProgressBar:Bool = false;
var prefBarPosition:String = "disabled";
var prefProgressBarColor:String = "disabled";
var prefComboCounters25:Bool = false;
var prefComboTextColor:String = "disabled";
var prefShowErrorMeter:Bool = false;
var prefErrorMeterPosition:String = "disabled";
var prefErrorMeterPrecision:String = "disabled";
var prefCheerCountdown:String = "no";
var prefCheerAnimBF:String = "no";
var prefCheerAnimGF:String = "no";
var prefCheerAnimDad:String = "no";
var prefShowTime:Bool = false;
var prefShowDate:Bool = false;
var prefTimeFormat:String = "disabled";
var prefTimePosition:String = "disabled";
var prefTimezoneColor:String = "disabled";
var prefDeviceShowImage:Bool = false;
var prefDeviceTintStyle:String = "disabled";
var prefShowTPS:Bool = false;
var prefStrumsCharColors:Bool = false;
var prefStrumsExtra:Bool = false;
var prefStrumsExtraOpacity:String = "60%";
var prefStrumsReceptors:String = "disabled";
var prefStrumsSize:String = "disabled";
var prefStrumsModcharts:Bool = false;
var prefStrumsModchart:String = "disabled";
var prefStrumsModchartIntensity:String = "Normal";
var prefStrumsModchartTarget:String = "Both";
var prefStrumsModchartMode:String = "Normal";
var prefShowABotViz:Bool = false;
var prefABotVizIntensity:String = "100%";
var prefABotVizRate:String = "Normal";
var prefTPSPosition:String = "disabled";
var prefTPSColor:String = "disabled";
var prefEnableHealthDrain:Bool = false;
var prefIntensityDrainage:Float = 0.0;
var prefDrainageLimit:Float = 0.0;

var prefGpPractice:Bool = false;
var prefGpInstaKill:Bool = false;
var prefGpBotplay:Bool = false;
var prefGpSecondChance:Bool = false;
var prefGpDamageTaken:String = "disabled";
var prefGpDifficulty:String = "disabled";
var prefHudStyleOn:Bool = true;
var prefHudStyle:String = "Default";
var prefShowSim:Bool = true;
var prefSimPosition:String = "Left";
var prefSimColor:String = "disabled";
var prefSimSize:String = "normal";
var prefGpNoteSpeed:String = "disabled";
var prefGpHitWindow:String = "disabled";
var prefGpNoSustains:Bool = false;
var prefGpPerfectsOnly:String = "disabled";
var prefGpScoreMult:String = "disabled";
var prefGpHealEvery50:String = "disabled";
var prefGpHealthCap:String = "100%";
var prefGpRegen:String = "disabled";
var prefGpFreeMisses:String = "disabled";
var prefGpStartHealth:String = "default";
var prefGpPassiveDrain:String = "disabled";
var prefGpMissPenalty:String = "disabled";
var prefGpHideNotes:String = "disabled";
var prefUserCamBump:String = "default";
var prefUserFlashLights:String = "default";
var prefUserHudOpacity:String = "100%";
var prefUserHideHud:String = "default";

var prefLang:String = "en";
var prefBtnPos:String = "bottom";
var prefShowHints:Bool = true;
var prefTextSize:String = "normal";
var prefPanelAlpha:String = "medium";
var prefClock:String = "24h";
var prefClockSecs:Bool = true;
var prefMusic:Bool = true;
var prefSfx:Bool = true;
var prefAnim:Bool = true;
var prefPvAnim:Bool = true;

var prefActPos:String = "bottom";
var prefActOrder:String = "saveFirst";
var prefActSize:String = "normal";
var prefStateView:String = "full";
var prefStateCount:Bool = true;
var prefStatePos:String = "normal";
var prefStateTap:String = "split";
var prefImportSave:Bool = true;

var fontMul:Float = 1.0;
var accent:Int = 0xFF38BDF8;
var panelAlpha:Float = 0.92;

var activeSection:String = "cats";
var catIdx:Int = 0;
var optIdx:Int = 0;
var hasUnsavedChanges:Bool = false;
var exiting:Bool = false;
var salidaMenuT:Float = -1.0;
var salidaMenuDur:Float = 0.35;
var isMobile:Bool = false;

var firstHud:Int = 3;
var hudCats:Int = 17;

var intensityDrainageOptions:Array<String> = [
    "0.0", "0.01", "0.015", "0.02", "0.025", "0.03", "0.035", "0.04", "0.045",
    "0.05", "0.055", "0.06", "0.065", "0.07", "0.075", "0.08", "0.085",
    "0.09", "0.095", "0.1"
];
var drainageLimitOptions:Array<String> = [
    "0.0", "1.0", "0.9", "0.8", "0.7", "0.6", "0.5", "0.4", "0.3", "0.2", "0.1"
];
var colorsList:Array<String> = [
    "disabled", "White", "Black", "Player", "Opponent", "CBK",
    "Crimson Pulse", "Amber Glow", "Emerald Wave",
    "Sky Flare", "Violet Aura", "Rose Prism"
];

var hudStyles:Array<String> = ["Default", "Vanilla", "Psych", "Codename", "VNW", "DnB DDE", "Unofficial", "RetroSpecter", "FMM", "Ink Street", "StF", "DnB V1", "Mario's Madness", "PaRappa"];

var catKeys:Array<String> = [
    "status", "editor", "state panel",
    "edges", "name song", "disk", "progress bar", "combos", "error meter", "cheer anim",
    "date and time", "device image", "tps", "abot viz", "hud style", "simulated run", "health drain",
    "modifiers", "strums", "camera"
];
var catLabels:Array<Dynamic> = [
    A("menu.status", "Status"),
    A("menu.interface", "Interface"),
    A("menu.state_panel", "Status panel"),
    A("menu.edges", "Edges"),
    A("menu.song", "Song"),
    A("menu.disc", "Disc"),
    A("menu.bar", "Bar"),
    A("menu.combos", "Combos"),
    A("menu.error_meter", "Error meter"),
    A("menu.cheer", "Cheer"),
    A("menu.date_time", "Date/Time"),
    A("menu.device", "Device"),
    A("core.tps", "TPS"),
    A("menu.a_bot", "A-Bot"),
    A("menu.hud_style", "HUD style"),
    A("menu.simulated_run", "Simulated run"),
    A("menu.health_drain", "Health drain"),
    A("menu.modifiers", "Modifiers"),
    A("menu.strums", "Strums"),
    A("menu.camera", "Camera")
];
var catFull:Array<Dynamic> = [
    A("menu.hud_status", "HUD status"),
    A("menu.interface_customization", "Interface customization"),
    A("menu.state_customization", "Status customization"),
    A("menu.screen_edges", "Screen edges"),
    A("menu.song_name", "Song name"),
    A("menu.disc_vinyl", "Disc / vinyl"),
    A("menu.progress_bar", "Progress bar"),
    A("menu.combo_popups", "Combo alerts"),
    A("menu.error_meter", "Error meter"),
    A("menu.cheer_animations", "Cheer animations"),
    A("menu.date_and_time", "Date and time"),
    A("menu.device_image", "Device image"),
    A("menu.tps_taps_per_second", "TPS (taps per second)"),
    A("menu.a_bot_visualizer", "A-Bot visualizer"),
    A("menu.hud_style", "HUD style"),
    A("menu.simulated_run_botplay_practice", "Simulated run (Botplay / Practice)"),
    A("menu.health_drain", "Health drain"),
    A("menu.game_modifiers", "Game modifiers"),
    A("menu.strums_character_note_colors", "Strums: notes per character"),
    A("menu.camera_and_effects", "Camera and effects")
];
var catDescs:Array<Dynamic> = [
    A("",""),
    A("menu.language_positions_and_sound_of_this_edi", "Language, positions and sound of this editor."),
    A("menu.position_order_size_and_tap_of_save_rese", "The Save and Reset buttons and the status panel."),
    A("menu.style_and_tint_of_the_left_and_right_scr", "The screen edges."),
    A("menu.text_with_the_song_title_time_and_status", "Song name, time and status."),
    A("menu.a_disc_or_vinyl_that_spins_during_the_so", "The spinning disc."),
    A("menu.a_bar_that_fills_as_the_song_progresses", "The song progress bar."),
    A("menu.popups_shown_every_25_combo", "Alerts every 25 combo."),
    A("menu.meter_showing_whether_you_hit_early_or_l", "See whether you hit early or late."),
    A("menu.song_level_and_a_bar_with_the_intensity", "Song level and how intense the notes are."),
    A("menu.cheer_animations_for_the_characters_and", "Character animations."),
    A("menu.your_device_s_clock_and_date_inside_the", "Time and date on the HUD."),
    A("menu.icon_of_the_device_type_in_a_corner", "Your device's icon."),
    A("menu.taps_per_second_counter", "Taps per second."),
    A("menu.a_bot_speaker_with_bars_that_react_to_th", "The speaker with bars at the bottom center."),
    A("menu.choose_how_the_score_text_looks", "How the score looks."),
    A("menu.score_misses_and_accuracy_of_a_simulated", "Fake score in Botplay and Practice."),
    A("menu.removes_health_when_the_opponent_hits_it", "The opponent drains your health."),
    A("menu.practice_sudden_death_botplay_and_other", "Practice, sudden death, botplay and more rules."),
    A("menu.camera_bump_flashes_and_hud_opacity", "Camera bump, flashes and opacity.")
];
var catAffects:Array<Dynamic> = [
    A("",""),
    A("menu.only_this_menu_the_game_is_unchanged", "Only this menu."),
    A("menu.only_this_menu_the_game_is_unchanged", "Only this menu."),
    A("menu.only_visuals_does_not_touch_notes_or_sco", "Visuals."),
    A("menu.only_the_in_game_hud", "The HUD."),
    A("menu.only_hud_decoration", "Decoration only."),
    A("menu.only_the_hud_shows_how_much_is_left", "The HUD."),
    A("menu.only_the_visual_popup_combo_and_score_ar", "The alert, not the combo."),
    A("menu.informational_only_note_judgement_is_unc", "Nothing in gameplay, just to look at."),
    A("menu.informational_only_notes_are_unchanged", "Nothing in gameplay, just to look at."),
    A("menu.only_changes_how_the_characters_move", "How the characters move."),
    A("menu.only_the_hud_uses_the_device_clock", "The HUD."),
    A("menu.only_changes_what_you_see_in_the_hud", "The HUD."),
    A("menu.informational_only", "Nothing in gameplay."),
    A("menu.visual_only_notes_and_score_are_unchange", "Visuals only."),
    A("menu.only_the_score_text", "The score text."),
    A("menu.visual_only_does_not_touch_your_real_sco", "Visuals only, not your real score."),
    A("menu.affects_gameplay_your_health_bar_drops_w", "Gameplay, it lowers your health."),
    A("menu.affects_gameplay_extra_rules_that_can_ma", "Gameplay."),
    A("menu.visual_only_notes_and_score_are_unchange", "Visuals only."),
    A("menu.performance_only_notes_and_score_are_unc", "Performance only; notes and score don't change.")
];

var allItems:Array<Dynamic> = [];
var items:Array<Dynamic> = [];

// ============================================================================
// 4. ELEMENTOS DE UI
// ============================================================================
// Mini vista previa: deben declararse ANTES de layoutUI (si no, hscript usa dos copias distintas)
var pvX:Float = 0.0; var pvY:Float = 0.0; var pvW:Float = 160.0; var pvH:Float = 90.0;
var pvBoxG:Dynamic = null; var pvImgG:Dynamic = null; var pvTxtG:Dynamic = null;
var pvBoxes:Array<Dynamic> = [];
var pvTexts:Array<Dynamic> = [];
var pvImgKeys:Array<String> = [];
var pvImgs:Array<Dynamic> = [];
var pvCapTxt:FlxText = null;
var pvBf:Dynamic = null;            // BF del juego (bf.json), solo en Cheer
var pvBfBeat:Int = -1;
var pvBfH:Float = 0.0;
var pvBfFailed:Bool = false;
var pvBfDX:Float = 0.0; var pvBfDY:Float = 0.0;   // donde dibuja BF respecto a su x/y
var pvBfW:Float = 0.0; var pvBfDrawH:Float = 0.0;
var pvGf:Dynamic = null;            // GF del juego (gf.json), solo en Cheer
var pvGfBeat:Int = -1;
var pvGfH:Float = 0.0;
var pvGfFailed:Bool = false;
var pvGfDX:Float = 0.0; var pvGfDY:Float = 0.0;   // donde dibuja GF respecto a su x/y (GF)
var pvGfW:Float = 0.0; var pvGfDrawH:Float = 0.0;
var pvDad:Dynamic = null;            // Yellow (realyellow.json), puesto de Dad, solo en Cheer
var pvDadBeat:Int = -1;
var pvDadH:Float = 0.0;
var pvDadFailed:Bool = false;
var pvDadDX:Float = 0.0; var pvDadDY:Float = 0.0;   // donde dibuja Yellow respecto a su x/y
var pvDadW:Float = 0.0; var pvDadDrawH:Float = 0.0;
var pvGf:Dynamic = null;            // GF del juego (gf.json), solo en Cheer
var pvGfBeat:Int = -1;
var pvGfH:Float = 0.0;
var pvGfFailed:Bool = false;
var pvGfDX:Float = 0.0; var pvGfDY:Float = 0.0;   // donde dibuja GF respecto a su x/y (GF)
var pvGfW:Float = 0.0; var pvGfDrawH:Float = 0.0;
var pvBeatOffsetMs:Float = 0.0;    // ms de silencio antes del primer golpe de la cancion
var pvSolo:Bool = false;           // Cheer: solo se ve un personaje (centrado y grande)
var pvAbot:Dynamic = null;          // A-Bot real del juego (ABotVis)
var pvAbotSnd:Dynamic = null;       // musica con la que esta sincronizado
var pvAbotBase:Array<Dynamic> = []; // posiciones originales de las barras
var pvBoxN:Int = 0;
var pvTxtN:Int = 0;

var compatSaved:Array<Dynamic> = [];   // {key, val, cause}
var C_ROW_LOCKED:Int = 0xFF141318;
var C_CHIP_LOCKED:Int = 0xFF111015;
var C_TEXT_LOCKED:Int = 0xFF64748B;
var bgBase:FlxSprite;
var lineaAcento:FlxSprite;   // linea de color bajo la cabecera


// Boton "Stage Editor", tambien al lado de la hora
var cbkStageLabel:String = "Stage Editor";
var cbkStageState:String = "CBKStageList";   // scripts/states/CBKStageList.hx
var pStage:Dynamic; var stageTxt:FlxText;

var pTitle:Dynamic; var pDate:Dynamic; var pConfig:Dynamic; var pState:Dynamic; var pLast:Dynamic;
var pCats:Dynamic; var pList:Dynamic; var pOpts:Dynamic; var pDesc:Dynamic; var pBtns:Dynamic; var pPrev:Dynamic; var pBot:Dynamic;

var titleTxt:FlxText; var dateTxt:FlxText; var configTxt:FlxText; var stateTxt:FlxText; var lastTxt:FlxText;
var catsTitleTxt:FlxText; var listTitleTxt:FlxText;
var optsTitleTxt:FlxText; var optsSubTxt:FlxText; var optsBodyTxt:FlxText;
var descTitleTxt:FlxText; var descHeadTxt:FlxText; var descBodyTxt:FlxText;
var btnsTitleTxt:FlxText;
var botTxt:FlxText; var verTxt:FlxText;

var catRows:Array<Dynamic> = [];
var listRows:Array<Dynamic> = [];
var chips:Array<Dynamic> = [];
var chipOpts:Array<Dynamic> = [];
var btns:Array<Dynamic> = [];
var actBtns:Array<Dynamic> = [];

var optAreaX:Float = 0.0;
var optAreaY:Float = 0.0;
var optAreaW:Float = 100.0;
var optAreaH:Float = 100.0;

var ptrDown:Bool = false;
var ptrStartX:Float = 0.0;
var ptrStartY:Float = 0.0;
var ptrMoved:Bool = false;

var catScroll:Float = 0.0;
var catScrollTarget:Float = 0.0;
var listScroll:Float = 0.0;
var listScrollTarget:Float = 0.0;
var catAreaY:Float = 0.0; var catAreaH:Float = 100.0; var catStep:Float = 40.0; var catVis:Int = 8;
var listAreaY:Float = 0.0; var listAreaH:Float = 100.0; var listStep:Float = 40.0; var listVis:Int = 8;
var catBarX:Float = 0.0; var catBarW:Float = 4.0;
var listBarX:Float = 0.0; var listBarW:Float = 4.0;
var scrollSpeed:Float = 16.0;
var catBarTrack:FlxSprite; var catBarThumb:FlxSprite;
var listBarTrack:FlxSprite; var listBarThumb:FlxSprite;
var dragTarget:String = "";
var dragStartScroll:Float = 0.0;

// ============================================================================
// 5. SPRITESHEETS XML
// ============================================================================
function resolveImageAsset(relKey:String):Dynamic {
    if (relKey == null || relKey == "") return null;
    var candidates:Array<String> = [relKey, "assets/" + relKey, "content/" + relKey];
    try {
        if (Paths != null) {
            if (Paths.image != null) {
                for (c in candidates) {
                    try { var im:Dynamic = Paths.image(c); if (im != null) return im; } catch(e1:Dynamic) {}
                }
            }
            if (Paths.getPath != null) {
                for (c in candidates) {
                    try { var gp:Dynamic = Paths.getPath("images/" + c + ".png", "IMAGE"); if (gp != null) return gp; } catch(e2:Dynamic) {}
                }
            }
        }
    } catch(e:Dynamic) {}

    #if sys
    var baseDirs:Array<String> = getBaseCandidateDirs();
    for (dir in baseDirs) {
        if (dir == "") continue;
        for (c in candidates) {
            var full:String = dir + "images/" + c + ".png";
            try {
                if (FileSystem.exists(full)) {
                    var bmpCls:Dynamic = Type.resolveClass("openfl.display.BitmapData");
                    if (bmpCls != null && bmpCls.fromFile != null) {
                        var bd:Dynamic = bmpCls.fromFile(full);
                        if (bd != null) return bd;
                    }
                }
            } catch(e3:Dynamic) {}
        }
    }
    #end
    return null;
}

function resolveXmlAsset(relKey:String):Dynamic {
    if (relKey == null || relKey == "") return null;
    var xmlRel:String = "images/" + relKey + ".xml";
    var candidates:Array<String> = [xmlRel, "assets/" + xmlRel, "content/" + xmlRel];
    try {
        if (Paths != null) {
            if (Paths.file != null) {
                for (c in candidates) {
                    try { var txt:String = Paths.file(c); if (txt != null && txt != "") return txt; } catch(e1:Dynamic) {}
                }
            }
            if (Paths.getTextFromFile != null) {
                for (c in candidates) {
                    try { var txt2:String = Paths.getTextFromFile(c); if (txt2 != null && txt2 != "") return txt2; } catch(e2:Dynamic) {}
                }
            }
        }
    } catch(e:Dynamic) {}

    #if sys
    var baseDirs:Array<String> = getBaseCandidateDirs();
    for (dir in baseDirs) {
        if (dir == "") continue;
        for (c in candidates) {
            var full:String = dir + c;
            try { if (FileSystem.exists(full)) return File.getContent(full); } catch(e3:Dynamic) {}
        }
    }
    #end
    return null;
}

function loadAtlasFrames(relKey:String):Dynamic {
    try {
        if (Paths != null && Paths.getSparrowAtlas != null) {
            for (c in [relKey, "assets/" + relKey, "content/" + relKey]) {
                try { var sp:Dynamic = Paths.getSparrowAtlas(c); if (sp != null) return sp; } catch(e0:Dynamic) {}
            }
        }
    } catch(eSp:Dynamic) {}

    try {
        var img:Dynamic = resolveImageAsset(relKey);
        var xml:Dynamic = resolveXmlAsset(relKey);
        if (img != null && xml != null) return FlxAtlasFrames.fromSparrow(img, xml);
    } catch(e:Dynamic) {}
    return null;
}

function ensureSpriteSheetsLoaded():Void {
    if (!mobileFramesLoaded) {
        mobileFramesLoaded = true;
        cachedMobileFrames = loadAtlasFrames(mobileButtonsSheetKey);
    }
}

function getButtonSubTexture(btnId:String):String {
    switch (btnId) {
        case "save": return "confirm0000";
        case "import": return "reboot0000";
        case "exit": return "cancel0000";
        default: return "unknown0000";
    }
}

function applyAtlasSubTexture(spr:FlxSprite, frames:Dynamic, subName:String, targetW:Float, targetH:Float, col:Int, a:Float):Bool {
    if (spr == null || frames == null || subName == null || subName == "") return false;
    try {
        if (spr.frames != frames) spr.frames = frames;
        if (spr.animation.getByName(subName) == null) spr.animation.addByPrefix(subName, subName, 12, false);
        spr.animation.play(subName, true);
        if (spr.frame == null) return false;
        var fw:Float = Math.max(1.0, spr.frame.frame.width);
        var fh:Float = Math.max(1.0, spr.frame.frame.height);
        var sc:Float = Math.min(targetW / fw, targetH / fh);
        spr.scale.set(sc, sc);
        spr.updateHitbox();
        spr.color = col;
        spr.alpha = a;
        spr.visible = true;
        return true;
    } catch(e:Dynamic) {}
    return false;
}

function triggerButtonPressAnim(id:String):Void {
    activeBtnPressId = id;
    btnPressTimer = btnPressDuration;
}

// ============================================================================
// 6. UTILIDADES, ANIMACIONES Y CICLO EN TIEMPO REAL
// ============================================================================
// ---- Archivos de CBK: saves/stable.sol, saves/backup.sol y saves/.songs.sol (oculto), dentro de la data de la app ----
function cbkSaveDir():String {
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
    } catch(e:Dynamic) { trace("[CBK] guardar " + slot + ": " + Std.string(e)); }
    #end
    return false;
}

// .songs.sol: ultimas canciones y tiempo total jugado
function cbkSongsData():Dynamic {
    var d:Dynamic = cbkReadFile(".songs");
    if (d == null) d = {songs: [], playMs: 0.0, sessionStart: 0.0, sessionMs: 0.0};
    return d;
}

function cbkIsMobile():Bool {
    #if android
    return true;
    #elseif desktop
    return false;
    #else
    if (FlxG != null) {
        if (FlxG.onMobile == true) return true;
        if (FlxG.touches != null) return true;
    }
    return false;
    #end
}

// Suavizado de entrada y salida (smoothstep): sin arranques ni frenazos bruscos, solo para opacidades.
function easeSmooth(t:Float):Float {
    var k:Float = FlxMath.bound(t, 0.0, 1.0);
    return k * k * (3.0 - 2.0 * k);
}

function triggerPulseAnim():Void { optTransTimer = optTransDuration; }
function triggerCategoryTransition(dir:Int):Void { catTransDir = (dir >= 0) ? 1 : -1; catTransTimer = catTransDuration; optTransTimer = optTransDuration; }
function triggerValueTransition():Void { }   // sin escalado: el cambio de valor ya no anima nada
function triggerStateTransition():Void { }
function resetPanelIntroAnim():Void { panelIntroAge = 0.0; }

function registerTextIntro(txt:FlxText, orderSlot:Int, dirX:Float, dirY:Float, targetAlpha:Float):Void {
    if (txt == null) return;
    clampTxtToScreen(txt);
    var entry:Dynamic = null;
    for (e in textIntroEntries) {
        if (e != null && e.txt == txt) { entry = e; break; }
    }
    if (entry == null) {
        entry = {txt: txt, orderSlot: orderSlot, baseX: txt.x, baseY: txt.y, dirX: dirX, dirY: dirY, targetAlpha: targetAlpha};
        textIntroEntries.push(entry);
    } else {
        entry.orderSlot = orderSlot; entry.baseX = txt.x; entry.baseY = txt.y;
        entry.dirX = dirX; entry.dirY = dirY; entry.targetAlpha = targetAlpha;
    }
    applySingleTextIntro(entry);
}

function getTextIntroProgress(orderSlot:Int):Float {
    if (panelIntroAge >= introDoneAge) return 1.0;
    var dur:Float = Math.max(0.12, panelIntroDuration * 0.85);
    var delay:Float = Math.max(0, orderSlot) * (panelStaggerStep * 0.65);
    return easeSmooth((panelIntroAge - delay) / dur);
}

function applySingleTextIntro(entry:Dynamic):Void {
    if (entry == null || entry.txt == null || !entry.txt.visible) return;
    var a:Float = entry.targetAlpha * getTextIntroProgress(entry.orderSlot);
    if (entry.txt.alpha != a) entry.txt.alpha = a;   // solo opacidad; el texto nunca se mueve ni se escala
}

function applyAllTextIntros():Void {
    for (entry in textIntroEntries) applySingleTextIntro(entry);
}

function panelList():Array<Dynamic> {
    if (allPanelsCache == null) allPanelsCache = [pTitle, pDate, pStage, pConfig, pState, pLast, pCats, pList, pOpts, pDesc, pPrev, pBtns, pBot];
    return allPanelsCache;
}

function getPanelOrderIndex(p:Dynamic):Int {
    if (p == pTitle) return 0; if (p == pDate || p == pStage) return 1; if (p == pConfig) return 2;
    if (p == pState) return 3; if (p == pLast) return 4; if (p == pCats) return 5;
    if (p == pList) return 6; if (p == pOpts) return 7; if (p == pDesc) return 8;
    if (p == pPrev) return 9; if (p == pBtns) return 9; if (p == pBot) return 10;
    return 0;
}

function getPanelIntroProgress(p:Dynamic):Float {
    if (panelIntroAge >= introDoneAge) return 1.0;
    if (panelIntroDuration <= 0.0) return 1.0;
    return easeSmooth((panelIntroAge - getPanelOrderIndex(p) * panelStaggerStep) / panelIntroDuration);
}

function applyPanelIntroMotion(p:Dynamic):Void {
    if (p == null || !p.vis) return;
    var prog:Float = getPanelIntroProgress(p);
    var bw:Float = Math.max(2.0, Math.round(3.0 * ui));
    if (p.border.x != p.x || p.border.y != p.y) p.border.setPosition(p.x, p.y);
    if (p.fill.x != p.x + bw || p.fill.y != p.y + bw) p.fill.setPosition(p.x + bw, p.y + bw);
    p.border.alpha = prog;
    p.fill.alpha = panelAlpha * prog;
}

function easeOutBack(x:Float):Float {
    var k:Float = FlxMath.bound(x, 0.0, 1.0);
    var c1:Float = 1.70158; var c3:Float = c1 + 1.0; var q:Float = k - 1.0;
    return 1.0 + c3 * q * q * q + c1 * q * q;
}

var lastBtnDipId:String = "";

function updateBasicAnimations(dt:Float):Void {
    uiPulseTimer += dt;
    if (!prefAnim) { panelIntroAge = Math.max(panelIntroAge, introDoneAge); catTransTimer = 0.0; optTransTimer = 0.0; }
    var maxIntro:Float = panelIntroDuration + panelStaggerStep * 12.0 + 0.25;
    if (panelIntroAge < maxIntro) panelIntroAge += dt;
    if (catTransTimer > 0.0) catTransTimer = Math.max(0.0, catTransTimer - dt);
    if (optTransTimer > 0.0) optTransTimer = Math.max(0.0, optTransTimer - dt);
    if (btnPressTimer > 0.0) {
        btnPressTimer = Math.max(0.0, btnPressTimer - dt);
        if (btnPressTimer <= 0.0) activeBtnPressId = "";
    }

    // Entrada ordenada: cada panel y cada texto aparece uno tras otro, solo con opacidad.
    var motionBusy:Bool = (panelIntroAge < introDoneAge);
    if (motionBusy) motionSettle = 3;
    else if (motionSettle > 0) { motionSettle--; motionBusy = true; }
    if (motionBusy) {
        for (p in panelList()) applyPanelIntroMotion(p);
        applyAllTextIntros();
    }

    var uiBusy:Bool = motionBusy || optTransTimer > 0.0 || btnPressTimer > 0.0 || lastBtnDipId != "";
    if (uiBusy) busySettle = 3;
    else if (busySettle > 0) { busySettle--; uiBusy = true; }

    // Cambio de categoria: las filas solo cambian de opacidad (0.55 -> 1), nada se desplaza.
    var catAlpha:Float = 1.0;
    if (catTransTimer > 0.0) catAlpha = 0.55 + 0.45 * easeSmooth(1.0 - (catTransTimer / catTransDuration));

    updateScrollRowsAll(dt, 1.0, 1.0, 0.0, catAlpha);

    if (!uiBusy) return;

    var optAlpha:Float = 1.0;
    if (optTransTimer > 0.0) optAlpha = 0.65 + 0.35 * easeSmooth(1.0 - (optTransTimer / optTransDuration));

    if (optsTitleTxt != null && optsTitleTxt.visible) {
        var ty:Float = (pOpts != null ? pOpts.y : 0.0) + Math.round(14.0 * ui) * 0.8;
        if (optsTitleTxt.y != ty) optsTitleTxt.y = ty;
        var ta:Float = optAlpha * getTextIntroProgress(16);
        if (optsTitleTxt.alpha != ta) optsTitleTxt.alpha = ta;
    }
    if (optsSubTxt != null && optsSubTxt.visible) {
        var sa2:Float = optAlpha * getTextIntroProgress(17);
        if (optsSubTxt.alpha != sa2) optsSubTxt.alpha = sa2;
    }

    var chipIntroP:Float = getTextIntroProgress(18);
    var chipA:Float = optAlpha * chipIntroP;
    for (c in chips) {
        if (c == null || !c.bg.visible || c.txt == null) continue;
        if (c.txt.alpha != chipA) c.txt.alpha = chipA;
    }

    // Pulsar un boton: el icono baja un poco de opacidad y vuelve (sin cambiar de tamano).
    if (btnPressTimer > 0.0 && activeBtnPressId != "") {
        var dip:Float = 1.0 - 0.4 * Math.sin((1.0 - btnPressTimer / btnPressDuration) * Math.PI);
        for (b in btns) {
            if (b != null && b.id == activeBtnPressId && b.icon != null && b.icon.visible) { b.icon.alpha = dip; lastBtnDipId = b.id; }
        }
    } else if (lastBtnDipId != "") {
        for (b in btns) {
            if (b != null && b.id == lastBtnDipId && b.icon != null) b.icon.alpha = 1.0;
        }
        lastBtnDipId = "";
    }
}

function lerpColorARGB(c1:Int, c2:Int, t:Float):Int {
    var k:Float = FlxMath.bound(t, 0.0, 1.0);
    var a1:Int = (c1 >> 24) & 0xFF; var r1:Int = (c1 >> 16) & 0xFF; var g1:Int = (c1 >> 8) & 0xFF; var b1:Int = c1 & 0xFF;
    var a2:Int = (c2 >> 24) & 0xFF; var r2:Int = (c2 >> 16) & 0xFF; var g2:Int = (c2 >> 8) & 0xFF; var b2:Int = c2 & 0xFF;
    return (Std.int(a1 + (a2 - a1) * k) << 24) | (Std.int(r1 + (r2 - r1) * k) << 16) | (Std.int(g1 + (g2 - g1) * k) << 8) | Std.int(b1 + (b2 - b1) * k);
}

function getPanelBaseTint(p:Dynamic):Int { return C_PANEL; }

function isPanelFocused(p:Dynamic):Bool {
    return (p == pCats && activeSection == "cats") || (p == pList && activeSection == "list")
        || (p == pOpts && activeSection == "opts") || (p == pDesc && activeSection == "desc");
}

function applyPanelFillAndBorder(p:Dynamic, fillCol:Int, focused:Bool):Void {
    if (p == null || !p.vis) return;
    if (p.fill.color != fillCol) p.fill.color = fillCol;
    var bc:Int = focused ? accent : C_DARK;
    if (p.border.color != bc) p.border.color = bc;
}

function applyStaticPanelColors():Void {
    if (lineaAcento != null) lineaAcento.color = accent;
    for (p in panelList()) {
        if (p == null) continue;
        var focused:Bool = isPanelFocused(p);
        applyPanelFillAndBorder(p, lerpColorARGB(C_PANEL, accent, focused ? 0.22 : 0.08), focused);
    }
}

function recolorMobileButtons():Void {
    for (b in btns) {
        if (b == null || !b.bg.visible) continue;
        var base:Int = (b.id == "save") ? (hasUnsavedChanges ? lerpColorARGB(C_PANEL, accent, 0.35) : C_BG)
            : ((b.id == "import") ? lerpColorARGB(C_PANEL, C_BG, 0.25) : lerpColorARGB(C_BG, C_PANEL, 0.2));
        b.bg.color = base;
        var bcol:Int = (b.id == "exit") ? C_MUTED : accent;
        if (b.icon != null && b.icon.visible && !b.pad) b.icon.color = bcol;
        if (b.txt != null && b.txt.visible) b.txt.color = bcol;
    }
}

// Version ligera de refreshView: solo estado "Guardado / Sin guardar" y color del boton Guardar.
function refreshSaveVisuals():Void {
    lastStateKey = "";
    refreshStateCells();
    var sc:Int = hasUnsavedChanges ? lerpColorARGB(C_PANEL, accent, 0.35) : C_BG;
    for (a in actBtns) if (a != null && a.id == "save") a.bg.color = sc;
    recolorMobileButtons();
}

function isOffOrDisabled(v:Dynamic):Bool {
    if (v == null) return true;
    var s:String = StringTools.trim(Std.string(v)).toLowerCase();
    return (s == "" || s == "disabled" || s == "off" || s == "none" || s == "no" || s == "false" || s == "0" || s == "0.0");
}

function pad2(n:Int):String { return (n < 10) ? ("0" + Std.string(n)) : Std.string(n); }

function clockString():String {
    if (frameClockTick == lastFrameCounter()) return frameClockCache;
    var d:Date = Date.now();
    var h:Int = d.getHours(); var suf:String = "";
    if (prefClock == "12h") { suf = (h >= 12) ? " PM" : " AM"; h = h % 12; if (h == 0) h = 12; }
    var t:String = pad2(h) + ":" + pad2(d.getMinutes());
    if (prefClockSecs) t += ":" + pad2(d.getSeconds());
    frameClockCache = t + suf;
    frameClockTick = lastFrameCounter();
    return frameClockCache;
}

var _frameCounter:Int = 0;
function lastFrameCounter():Int { return _frameCounter; }

function fsz(n:Float):Int { return Std.int(Math.max(8.0, Math.round(n * ui * fontMul))); }
function hit(px:Float, py:Float, x:Float, y:Float, w:Float, h:Float, pad:Float):Bool { return px >= x - pad && px <= x + w + pad && py >= y - pad && py <= y + h + pad; }
function hitP(px:Float, py:Float, p:Dynamic):Bool { return p != null && p.vis && hit(px, py, p.x, p.y, p.w, p.h, 0.0); }

function safeFont():String {
    if (cachedFont != "") return cachedFont;
    var f:String = "vcr.ttf";
    try { if (Paths != null && Paths.font != null) { var p:String = Paths.font(cbkFontName); if (p != null && p != "") f = p; } } catch(e:Dynamic) {}
    cachedFont = f;
    return f;
}

function initLayers():Void {
    layers = [];
    for (i in 0...4) {   // la capa 3 es la de carga y guardado, encima de todo
        var grp:Dynamic = null;
        try { grp = new FlxTypedGroup(); } catch(e:Dynamic) { try { grp = new FlxSpriteGroup(); } catch(e2:Dynamic) {} }
        layers.push(grp);
        if (grp != null) add(grp);
    }
}

function addObj(layer:Int, item:Dynamic):Dynamic {
    if (item == null) return null;
    try { if (item.scrollFactor != null) item.scrollFactor.set(0, 0); } catch(e:Dynamic) {}
    try { if (FlxG != null && FlxG.camera != null) item.cameras = [FlxG.camera]; } catch(e:Dynamic) {}
    var idx:Int = Std.int(FlxMath.bound(layer, 0, layers.length - 1));
    if (layers[idx] != null) layers[idx].add(item); else add(item);
    return item;
}

// ---- Tema navideño: 24, 25 y 26 de diciembre ----
var esNavidad:Bool = false;
var probarNavidad:Bool = false;   // ponlo en true para verlo cualquier día
var nieve:Array<Dynamic> = [];

function activarNavidad():Void {
    var hoy:Date = Date.now();
    var d:Int = hoy.getDate();
    esNavidad = probarNavidad || (hoy.getMonth() == 11 && d >= 24 && d <= 26);   // 11 = diciembre
    nieve = [];
    if (!esNavidad) return;
    cbkMenuMusicName = "MerryChristmas";   // music/MerryChristmas.ogg
    cbkMenuMusicBpm = 138.0;
    accent = 0xFFFFD166;                  // dorado
    C_BG = 0xFF0F2E1F;                    // verde pino
    C_PANEL = 0xFF5A1620;                 // rojo oscuro
    C_PANEL_ACTIVE_FILL = 0xFF7A2430;
    C_ROW = 0xFF1C0D0F;
    C_ROW_SEL = 0xFF1F5137;
}

function crearNieve():Void {
    if (!esNavidad) return;
    for (i in 0...35) {
        var p:FlxSprite = addStatic(L_UI, new FlxSprite(0, 0));
        var t:Int = 2 + (i % 3);
        boxAt(p, FlxG.random.float(0, FlxG.width), FlxG.random.float(0, FlxG.height), t, t, 0xFFFFFFFF, 0.6);
        nieve.push({s: p, vel: 18.0 + t * 8.0, fase: i * 0.7});
    }
}

function moverNieve(dt:Float):Void {
    for (n in nieve) {
        var p:FlxSprite = n.s;
        if (p.visible != prefAnim) p.visible = prefAnim;
        if (!prefAnim) continue;
        n.fase += dt;
        p.y += n.vel * dt;
        p.x += Math.sin(n.fase) * 10.0 * dt;
        if (p.y > FlxG.height) { p.y = -5.0; p.x = FlxG.random.float(0, FlxG.width); }
    }
}

function addStatic(layer:Int, item:Dynamic):Dynamic {
    var o:Dynamic = addObj(layer, item);
    try { if (o != null) o.active = false; } catch(e:Dynamic) {}
    return o;
}

function styleTxt(t:FlxText, font:String, sz:Int, col:Int, align:FlxTextAlign):Void {
    if (t == null) return;
    try {
        if (t.size == sz && t.color == col && t.alignment == align && t.borderStyle == FlxTextBorderStyle.OUTLINE && t.borderSize == 1.4) return;
        t.setFormat(font, sz, col, align, FlxTextBorderStyle.OUTLINE, C_DARK); t.borderSize = 1.4;
    } catch(e:Dynamic) {}
}

function setTxtIf(t:FlxText, s:String):Void {
    if (t != null && t.text != s) t.text = s;
}

function mkTxt(w:Float, size:Int):FlxText {
    var t:FlxText = addStatic(L_UI, new FlxText(0, 0, w, "", size));
    txtIdSeq++;
    t.ID = txtIdSeq;
    while (fitCache.length <= txtIdSeq) fitCache.push("");
    return t;
}

function placeTxt(t:FlxText, x:Float, y:Float, w:Float, sz:Int, col:Int, align:FlxTextAlign):Void {
    if (t == null) return;
    var nw:Float = Math.max(10.0, w);
    if (t.ID >= 0 && t.ID < fitCache.length) fitCache[t.ID] = "";
    if (Math.abs(t.fieldWidth - nw) > 0.5) t.fieldWidth = nw;
    styleTxt(t, safeFont(), sz, col, align);
    t.setPosition(x, y);
}

function scrW():Float { return Math.max(320.0, FlxG.width); }
function scrH():Float { return Math.max(240.0, FlxG.height); }

function txtMeasureW(t:FlxText):Float {
    try { return t.textField.textWidth; } catch(e:Dynamic) {}
    return t.text.length * t.size * 0.56;
}

function txtMeasureH(t:FlxText):Float {
    try { return t.textField.textHeight; } catch(e:Dynamic) {}
    return t.size * 1.25 * (t.text.split("\n").length);
}

function longestLine(str:String):Int {
    var best:Int = 0;
    for (ln in str.split("\n")) if (ln.length > best) best = ln.length;
    return best;
}

function clampTxtToScreen(t:FlxText):Void {
    if (t == null || !t.visible) return;
    var W:Float = scrW(); var H:Float = scrH(); var m:Float = Math.max(2.0, Math.round(3.0 * ui));
    if (!t.wordWrap) {
        var est:Float = t.size * 1.3 * (t.text.split("\n").length);
        if (t.x >= m && t.y >= m && t.x + t.fieldWidth <= W - m && t.y + est <= H - m) return;
    }
    try {
        if (t.fieldWidth > W - m * 2.0) t.fieldWidth = W - m * 2.0;
        var tw:Float = t.fieldWidth;
        var th:Float = Math.max(t.height, txtMeasureH(t));
        if (t.x + tw > W - m) t.x = W - m - tw;
        if (t.x < m) t.x = m;
        if (t.y + th > H - m) t.y = H - m - th;
        if (t.y < m) t.y = m;
    } catch(e:Dynamic) {}
}

function fitTxt(t:FlxText, str:String, sz:Int, col:Int, align:FlxTextAlign, maxW:Float, maxH:Float):Void {
    if (t == null) return;
    var fk:String = "f|" + str + "|" + sz + "|" + Std.int(maxW) + "|" + Std.int(maxH) + "|" + Std.string(align);
    var fid:Int = t.ID;
    if (fid >= 0 && fid < fitCache.length && fitCache[fid] == fk && t.text == str) {
        if (t.color != col) t.color = col;
        return;
    }
    var limW:Float = Math.max(8.0, maxW);
    var useSz:Int = sz;
    var ll:Int = longestLine(str);
    if (ll > 0 && ll * sz * 0.56 > limW) useSz = Std.int(Math.max(8.0, Math.floor(limW / (ll * 0.56))));
    try { t.wordWrap = false; } catch(e0:Dynamic) {}
    if (t.text != str) t.text = str;
    styleTxt(t, safeFont(), useSz, col, align);
    var guard:Int = 0;
    while (useSz > 8 && guard < 16) {
        var tooWide:Bool = (txtMeasureW(t) > limW);
        var tooTall:Bool = (maxH > 0.0 && txtMeasureH(t) > maxH);
        if (!tooWide && !tooTall) break;
        useSz--; guard++;
        styleTxt(t, safeFont(), useSz, col, align);
    }
    if (fid >= 0 && fid < fitCache.length) fitCache[fid] = fk;
}

function fitWrapTxt(t:FlxText, str:String, sz:Int, col:Int, align:FlxTextAlign, maxW:Float, maxH:Float):Void {
    if (t == null) return;
    var wk:String = "w|" + str + "|" + sz + "|" + Std.int(maxW) + "|" + Std.int(maxH) + "|" + Std.string(align);
    var wid:Int = t.ID;
    if (wid >= 0 && wid < fitCache.length && fitCache[wid] == wk && t.text == str) {
        if (t.color != col) t.color = col;
        return;
    }
    try { t.wordWrap = true; } catch(e0:Dynamic) {}
    if (Math.abs(t.fieldWidth - maxW) > 0.5) t.fieldWidth = Math.max(10.0, maxW);
    if (t.text != str) t.text = str;
    var useSz:Int = sz;
    styleTxt(t, safeFont(), useSz, col, align);
    var guard:Int = 0;
    while (useSz > 8 && guard < 24 && txtMeasureH(t) > maxH) {
        useSz--; guard++;
        styleTxt(t, safeFont(), useSz, col, align);
    }
    if (wid >= 0 && wid < fitCache.length) fitCache[wid] = wk;
}

function placeFit(t:FlxText, x:Float, y:Float, w:Float, sz:Int, col:Int, align:FlxTextAlign, maxH:Float):Void {
    placeTxt(t, x, y, w, sz, col, align);
    if (t != null) fitTxt(t, t.text, sz, col, align, Math.max(10.0, w) - 2.0, maxH);
}

function boxAt(spr:FlxSprite, x:Float, y:Float, w:Float, h:Float, col:Int, a:Float):Void {
    if (spr == null) return;
    var sw:Float = Math.max(1.0, Math.round(w)); var sh:Float = Math.max(1.0, Math.round(h));
    if (spr.frameWidth != 1 || spr.frameHeight != 1) { spr.makeGraphic(1, 1, 0xFFFFFFFF, false, "cbk_px1"); spr.antialiasing = false; }
    if (spr.scale.x != sw || spr.scale.y != sh) { spr.scale.set(sw, sh); spr.updateHitbox(); }
    spr.color = col; spr.alpha = a; spr.setPosition(x, y);
}

function mkPanel():Dynamic {
    var b:FlxSprite = addStatic(L_UI, new FlxSprite(0, 0));
    var f:FlxSprite = addStatic(L_UI, new FlxSprite(0, 0));
    return {border: b, fill: f, x: 0.0, y: 0.0, w: 10.0, h: 10.0, vis: true};
}

function placePanel(p:Dynamic, x:Float, y:Float, w:Float, h:Float):Void {
    if (p == null) return;
    p.x = x; p.y = y; p.w = w; p.h = h;
    var bw:Float = Math.max(2.0, Math.round(3.0 * ui));
    boxAt(p.border, x, y, w, h, C_DARK, 1.0);
    boxAt(p.fill, x + bw, y + bw, Math.max(4.0, w - bw * 2.0), Math.max(4.0, h - bw * 2.0), getPanelBaseTint(p), panelAlpha);
    applyPanelIntroMotion(p);
}

function setPanelFocus(p:Dynamic, on:Bool):Void { if (p != null && p.vis) p.border.color = on ? accent : C_DARK; }
function setPanelVisible(p:Dynamic, v:Bool):Void { if (p != null) { p.vis = v; p.border.visible = v; p.fill.visible = v; } }

function mkRows(n:Int):Array<Dynamic> {
    var arr:Array<Dynamic> = [];
    for (i in 0...n) arr.push({bg: addStatic(L_UI, new FlxSprite(0, 0)), dot: addStatic(L_UI, new FlxSprite(0, 0)), txt: mkTxt(120, 14), x: 0.0, y: 0.0, w: 10.0, h: 10.0, sz: 14, tx: 0.0});
    return arr;
}

function clampScroll(v:Float, count:Int, vis:Int):Float { return FlxMath.bound(v, 0.0, Math.max(0.0, count - vis)); }
function followScroll(sel:Int, cur:Float, count:Int, vis:Int):Float {
    var t:Float = cur;
    if (sel < t) t = sel; else if (sel > t + vis - 1) t = sel - vis + 1;
    return clampScroll(t, count, vis);
}
function followCatScroll():Void { catScrollTarget = followScroll(catIdx, catScrollTarget, catKeys.length, catVis); }
function followListScroll():Void { listScrollTarget = followScroll(optIdx, listScrollTarget, items.length, listVis); }

function layoutScrollRows(rows:Array<Dynamic>, x:Float, y:Float, w:Float, availH:Float, maxH:Float, size:Float, isCats:Bool):Void {
    var count:Int = rows.length; if (count == 0) return;
    var rh:Float = Math.max(14.0, maxH - Math.max(2.0, 3.0 * ui));
    var dotS:Float = Math.max(6.0, rh * 0.30); var sz:Int = fsz(size);
    var barW:Float = Math.max(3.0, Math.round(4.0 * ui)); var rowW:Float = w - barW - 5.0 * ui;
    for (i in 0...count) {
        var r:Dynamic = rows[i]; r.x = x; r.y = y + i * maxH; r.w = rowW; r.h = rh; r.sz = sz;
        boxAt(r.bg, r.x, r.y, r.w, r.h, C_ROW, 0.9);
        boxAt(r.dot, x + 8.0 * ui, r.y + (rh - dotS) * 0.5, dotS, dotS, C_PANEL, 1.0);
        var tx:Float = x + 8.0 * ui + dotS + 8.0 * ui; r.tx = tx;
        placeTxt(r.txt, tx, r.y + (rh - sz * 1.25) * 0.5, x + rowW - tx - 4.0 * ui, sz, C_TEXT, FlxTextAlign.LEFT);
    }
    var vis:Int = Std.int(Math.max(1, Math.floor(availH / maxH)));
    if (isCats) { catAreaY = y; catAreaH = availH; catStep = maxH; catVis = vis; catBarX = x + w - barW; catBarW = barW; }
    else { listAreaY = y; listAreaH = availH; listStep = maxH; listVis = vis; listBarX = x + w - barW; listBarW = barW; }
}

function stepScroll(cur:Float, target:Float, k:Float):Float {
    // Único movimiento que queda en el menú: el deslizamiento al navegar por las opciones y categorías.
    var d:Float = target - cur;
    return (Math.abs(d) < 0.003) ? target : (cur + d * k);
}

function updateScrollRows(rows:Array<Dynamic>, count:Int, scroll:Float, areaY:Float, areaH:Float, step:Float, sel:Int, selScale:Float, introBase:Int, dirX:Float, sweepX:Float, sweepA:Float):Void {
    for (i in 0...rows.length) {
        var r:Dynamic = rows[i]; if (r == null) continue;
        if (i >= count) { r.bg.visible = false; r.dot.visible = false; r.txt.visible = false; continue; }
        var y:Float = Math.round(areaY + (i - scroll) * step); r.y = y;
        var seen:Float = 1.0 - Math.max(0.0, Math.max(areaY - y, (y + r.h) - (areaY + areaH))) / Math.max(1.0, r.h);
        if (seen <= 0.04) { r.bg.visible = false; r.dot.visible = false; r.txt.visible = false; continue; }
        var fade:Float = FlxMath.bound(seen, 0.0, 1.0);
        r.bg.visible = true; r.dot.visible = true; r.txt.visible = true;
        r.bg.y = y; r.bg.alpha = 0.9 * fade;
        r.dot.y = y + (r.h - r.dot.height) * 0.5; r.dot.alpha = fade;
        var ip:Float = getTextIntroProgress(introBase + (i % 8));
        r.txt.x = r.tx;
        r.txt.y = Math.round(y + (r.h - r.sz * 1.25) * 0.5);
        r.txt.alpha = fade * ip * sweepA;
        if (r.txt.scale.x != 1.0) r.txt.scale.set(1.0, 1.0);
    }
}

function updateScrollBar(track:FlxSprite, thumb:FlxSprite, x:Float, y:Float, w:Float, h:Float, count:Int, vis:Int, scroll:Float):Void {
    if (track == null || thumb == null) return;
    if (count <= vis || h < 10.0) { track.visible = false; thumb.visible = false; return; }
    track.visible = true; thumb.visible = true;
    boxAt(track, x, y, w, h, C_PANEL, 0.55);
    var th:Float = Math.max(16.0 * ui, h * (vis / count));
    boxAt(thumb, x, y + (h - th) * FlxMath.bound(scroll / (count - vis), 0.0, 1.0), w, th, accent, 0.9);
}

function setRowScale(rows:Array<Dynamic>, count:Int, sel:Int, sc:Float):Void {
    // sin escalado: la fila seleccionada ya no cambia de tamano (se mantiene en 1.0)
    if (sel < 0 || sel >= count || sel >= rows.length) return;
    var r:Dynamic = rows[sel];
    if (r != null && r.txt != null && r.txt.visible && r.txt.scale.x != 1.0) r.txt.scale.set(1.0, 1.0);
}

function updateScrollRowsAll(dt:Float, popScale:Float, breathScale:Float, sweepX:Float, sweepA:Float):Void {
    var k:Float = (dt > 0.0) ? (1.0 - Math.exp(-dt * scrollSpeed)) : 0.0;
    catScroll = stepScroll(catScroll, catScrollTarget, k);
    listScroll = stepScroll(listScroll, listScrollTarget, k);
    var catSel:Float = breathScale * (activeSection == "cats" ? popScale : 1.0);
    var listSel:Float = breathScale * (activeSection == "list" ? popScale : 1.0);

    var animating:Bool = (catScroll != catScrollTarget) || (listScroll != listScrollTarget) || panelIntroAge < introDoneAge
        || catTransTimer > 0.0 || rowsForceFull > 0;
    if (animating) rowsSettle = 3;
    else if (rowsSettle > 0) { rowsSettle--; animating = true; }
    if (rowsForceFull > 0) rowsForceFull--;

    if (animating) {
        updateScrollRows(catRows, catKeys.length, catScroll, catAreaY, catAreaH, catStep, catIdx, catSel, 4, -8.0, 0.0, 1.0);
        updateScrollRows(listRows, items.length, listScroll, listAreaY, listAreaH, listStep, optIdx, listSel, 12, 8.0, sweepX, sweepA);
        updateScrollBar(catBarTrack, catBarThumb, catBarX, catAreaY, catBarW, catAreaH, catKeys.length, catVis, catScroll);
        updateScrollBar(listBarTrack, listBarThumb, listBarX, listAreaY, listBarW, listAreaH, items.length, listVis, listScroll);
    } else {
        setRowScale(catRows, catKeys.length, catIdx, catSel);
        setRowScale(listRows, items.length, optIdx, listSel);
    }
}

// ============================================================================
// 7. AUDIO Y SFX
// ============================================================================
function stopMenuModMusic():Void {
    pvAbotDrop();   // soltar el A-Bot antes de destruir la musica
    cbkMusicStarted = false;
    try {
        if (FlxG.sound != null && FlxG.sound.music != null) {
            try { FlxG.sound.music.pause(); } catch(e:Dynamic) {}
            try { FlxG.sound.music.stop(); } catch(e:Dynamic) {}
            try { FlxG.sound.music.destroy(); } catch(e:Dynamic) {}
            FlxG.sound.music = null;
        }
    } catch(e:Dynamic) {}
}

function resolveMusicAsset(trackName:String):Dynamic {
    if (trackName == null || trackName == "") return null;
    try {
        if (Paths != null && Paths.music != null) {
            var asset:Dynamic = Paths.music(trackName);
            if (asset != null) return asset;
            for (ext in ["ogg", "mp3", "wav"]) {
                try { asset = Paths.music(trackName + "." + ext); if (asset != null) return asset; } catch(e:Dynamic) {}
            }
        }
    } catch(e:Dynamic) {}
    return null;
}

function startMenuMusic():Void {
    if (!prefMusic) return;
    if (cbkMusicStarted && FlxG.sound != null && FlxG.sound.music != null && FlxG.sound.music.playing) return;
    stopMenuModMusic();
    var track:Dynamic = resolveMusicAsset(cbkMenuMusicName);
    if (track != null && FlxG.sound != null) {
        try { FlxG.sound.playMusic(track, cbkMenuMusicVol, true); cbkMusicStarted = true; } catch(e:Dynamic) {}
        try {
            if (cbkPrevBpm <= 0.0) cbkPrevBpm = Conductor.bpm;
            Conductor.bpm = cbkMenuMusicBpm;
            Conductor.bpmChangeMap.resize(0);
        } catch(e2:Dynamic) { trace("[CBKModMenu] BPM: " + Std.string(e2)); }
    }
}

function restoreFreakyMenuMusic():Void {
    var targetVol:Float = 0.85;
    try { if (FlxG.sound != null && FlxG.sound.defaultMusicVolume != null && FlxG.sound.defaultMusicVolume > 0) targetVol = FlxG.sound.defaultMusicVolume; } catch(e:Dynamic) {}
    stopMenuModMusic();
    try { if (cbkPrevBpm > 0.0) Conductor.bpm = cbkPrevBpm; } catch(e1:Dynamic) {}
    var freakyTrack:Dynamic = resolveMusicAsset(cbkDefaultMusicName);
    if (freakyTrack != null && FlxG.sound != null) {
        try { FlxG.sound.playMusic(freakyTrack, targetVol, true); } catch(e:Dynamic) {}
    }
}

function playSfx(name:String):Void {
    if (!prefSfx || name == null || name == "") return;
    try {
        if (Paths != null && Paths.sound != null && FlxG.sound != null) {
            var snd:Dynamic = null;
            for (k in ["CBK/" + name, name]) {
                try { snd = Paths.sound(k); } catch(e:Dynamic) {}
                if (snd != null) break;
            }
            if (snd != null) FlxG.sound.play(snd);
        }
    } catch(e:Dynamic) {}
}

// ============================================================================
// 8. GUARDADO .SOL OPTIMIZADO, VERIFICADO Y SINCRONIZADO
// ============================================================================
function normalizeSongTitle(raw:Dynamic):String {
    if (raw == null) return "";
    var s:String = StringTools.trim(Std.string(raw));
    if (s == "" || s == "null" || s == "undefined") return "";
    var low:String = s.toLowerCase();
    if (low == "none" || low == "ninguna" || low == "nenhuma" || low == "freakymenu" || low == "menumod") return "";
    return s;
}



function detectActiveGameSong():String {
    try { if (PlayState != null && PlayState.SONG != null && PlayState.SONG.song != null) { var s:String = normalizeSongTitle(PlayState.SONG.song); if (s != "") return s; } } catch(e1:Dynamic) {}
    try { var cls:Dynamic = Type.resolveClass("PlayState"); if (cls != null && cls.SONG != null && cls.SONG.song != null) { var s2:String = normalizeSongTitle(cls.SONG.song); if (s2 != "") return s2; } } catch(e2:Dynamic) {}
    return "";
}

function syncLastPlayedSong(forceRefresh:Bool):Bool {
    var prev:String = lastPlayedSong;
    var found:String = normalizeSongTitle(lastPlayedSong);
    if (found == "" || forceRefresh) {
        try { found = normalizeSongTitle(cbkSongsData().songs[0].song); } catch(e:Dynamic) {}
    }
    var activeSong:String = detectActiveGameSong();
    if (activeSong != "") found = activeSong;
    if (found != "") lastPlayedSong = found;
    return (lastPlayedSong != prev);
}

function sanBool(v:Dynamic, fb:Bool):Bool {
    if (v == null) return fb;
    if (v == true || v == false) return v;
    var s:String = StringTools.trim(Std.string(v)).toLowerCase();
    if (s == "true" || s == "1" || s == "yes" || s == "on") return true;
    if (s == "false" || s == "0" || s == "no" || s == "off") return false;
    return fb;
}

function sanFloatOpt(v:Dynamic, opts:Array<String>, fb:Float):Float {
    if (v == null) return fb;
    var parsed:Float = Std.parseFloat(Std.string(v));
    if (Math.isNaN(parsed)) return fb;
    var bounded:Float = FlxMath.bound(parsed, 0.0, 2.0);
    if (opts != null && opts.length > 0) {
        var best:Float = bounded; var bestDiff:Float = 999999.0;
        for (o in opts) {
            var ov:Float = Std.parseFloat(o);
            if (!Math.isNaN(ov)) { var diff:Float = Math.abs(ov - bounded); if (diff < bestDiff) { bestDiff = diff; best = ov; } }
        }
        return best;
    }
    return bounded;
}

function fmtFloatOpt(val:Float, opts:Array<String>):String {
    var bounded:Float = FlxMath.bound(val, 0.0, 2.0);
    if (opts != null) {
        for (o in opts) {
            var ov:Float = Std.parseFloat(o);
            if (!Math.isNaN(ov) && Math.abs(ov - bounded) <= 0.0001) return o;
        }
    }
    return Std.string(Math.round(bounded * 1000.0) / 1000.0);
}

function sanYesNo(v:Dynamic):String {
    if (v == null) return "no";
    var s:String = StringTools.trim(Std.string(v)).toLowerCase();
    return (s == "yes" || s == "true" || s == "1" || s == "on") ? "yes" : "no";
}

function sanHealAmt(v:Dynamic):String {
    if (v == null) return "disabled";
    var s:String = StringTools.trim(Std.string(v));
    if (s == "0.1" || s == "0.10") return "0.1";
    if (s == "0.15") return "0.15";
    return "disabled";
}

function sanLevel(v:Dynamic):String {
    if (v == null) return "disabled";
    var s:String = StringTools.trim(Std.string(v)).toLowerCase();
    return (s == "low" || s == "medium" || s == "high") ? s : "disabled";
}

function sanFreeMisses(v:Dynamic):String {
    if (v == null) return "disabled";
    var s:String = StringTools.trim(Std.string(v));
    return (s == "3" || s == "5" || s == "10") ? s : "disabled";
}

function sanStartHealth(v:Dynamic):String {
    if (v == null) return "default";
    var s:String = StringTools.trim(Std.string(v));
    return (s == "25%" || s == "75%" || s == "100%") ? s : "default";
}

function sanHideNotes(v:Dynamic):String {
    if (v == null) return "disabled";
    var s:String = StringTools.trim(Std.string(v)).toLowerCase();
    return (s == "hidden" || s == "sudden") ? s : "disabled";
}

function sanOneOf(v:Dynamic, ok:Array<String>, fb:String):String {
    if (v == null) return fb;
    var s:String = StringTools.trim(Std.string(v));
    return (ok.indexOf(s) >= 0) ? s : fb;
}

function sanHPos(v:String, fb:String):String { return (v == "disabled" || v == "Left" || v == "Center" || v == "Right") ? v : fb; }

function sanErrorMeterPos(v:Dynamic, fb:String):String {
    if (v == null) return fb;
    var s:String = StringTools.trim(Std.string(v)).toLowerCase();
    if (s == "disabled" || s == "off" || s == "none") return "disabled";
    if (s == "up" || s == "arriba" || s == "top") return "Up";
    if (s == "down" || s == "abajo" || s == "bottom") return "Down";
    return fb;
}

function sanErrorMeterPrec(v:Dynamic, fb:String):String {
    if (v == null) return fb;
    var s:String = StringTools.trim(Std.string(v)).toLowerCase();
    if (s == "disabled" || s == "off" || s == "none") return "disabled";
    if (s == "high" || s == "alto") return "High";
    if (s == "low" || s == "bajo") return "Low";
    if (s == "normal") return "Normal";
    return fb;
}

var cbkLegacyKeys:Array<String> = ["gpOpponentPlay", "gpMirror", "gpRandomNotes"];
var cbkReflectCls:Dynamic = null;
function rf():Dynamic {
    if (cbkReflectCls == null) { try { cbkReflectCls = Type.resolveClass("Reflect"); } catch(e:Dynamic) {} }
    return cbkReflectCls;
}

function setFieldSafe(obj:Dynamic, field:String, val:Dynamic):Void {
    if (obj == null || field == null) return;
    try { rf().setField(obj, field, val); } catch(e:Dynamic) {}
}

function getFieldSafe(obj:Dynamic, field:String):Dynamic {
    if (obj == null || field == null) return null;
    try {
        if (rf().hasField(obj, field)) return rf().field(obj, field);
    } catch(e:Dynamic) {}
    return null;
}


function isMenuCat(c:String):Bool { return (c == "editor" || c == "state panel"); }

function matchOpt(opts:Array<String>, v:String):String {
    if (opts.indexOf(v) >= 0) return v;
    var low:String = v.toLowerCase();
    for (o in opts) { if (o.toLowerCase() == low) return o; }
    return null;
}


function applyFlat(pkt:Dynamic):Void {
    if (pkt == null) return;
    for (it in allItems) {
        var k:String = Std.string(it.key);
        var v:Dynamic = getFieldSafe(pkt, k);
        if (v == null) continue;
        if (it.type == "bool") setVal(k, sanBool(v, getVal(k) == true), false);
        else if (k == "intensityDrainage") prefIntensityDrainage = sanFloatOpt(v, intensityDrainageOptions, prefIntensityDrainage);
        else if (k == "drainageLimit") prefDrainageLimit = sanFloatOpt(v, drainageLimitOptions, prefDrainageLimit);
        else if (k == mcKey) setVal(k, v, false);
        else if (it.options != null) { var m:String = matchOpt(it.options, Std.string(v)); if (m != null) setVal(k, m, false); }
    }
}

function copyFields(data:Dynamic):Dynamic {
    var pkt:Dynamic = {};
    if (data == null) return pkt;
    pkt.cbkSchema = getFieldSafe(data, "cbkSchema");
    pkt.cbkVersion = getFieldSafe(data, "cbkVersion");
    pkt.lastSongPlayed = getFieldSafe(data, "lastSongPlayed");
    for (it in allItems) {
        var k:String = Std.string(it.key);
        var val:Dynamic = getFieldSafe(data, k);
        if (val != null) setFieldSafe(pkt, k, val);
    }
    return pkt;
}

function hasDataFields(data:Dynamic):Bool {
    if (data == null) return false;
    return getFieldSafe(data, "cbkSchema") != null || getFieldSafe(data, "userEdgesStyle") != null
        || getFieldSafe(data, "ed_lang") != null || getFieldSafe(data, "lastSongPlayed") != null;
}

function applyPacket(pkt:Dynamic):Void {
    applyFlat(pkt);
    var lsp:Dynamic = getFieldSafe(pkt, "lastSongPlayed");
    if (lsp != null) { var s:String = normalizeSongTitle(lsp); if (s != "") lastPlayedSong = s; }
}

// ============================================================================
// SCRIPTS "CBK {categoria}.hx" EN LA CARPETA "scripts"
// ============================================================================









function catDotColor(i:Int):Int {
    if (i == 0) return accent;
    if (i < firstHud) return lerpColorARGB(accent, C_PANEL, 0.4);
    return catIsOn(catKeys[i]) ? accent : C_PANEL;
}


function buildCoreDocument():Dynamic {
    return {
        meta: {
            format: "CBK_MODMENU_SOL_V7",
            schemaVersion: cbkSchema,
            lastSongPlayed: (lastPlayedSong != "") ? lastPlayedSong : "NONE",
            savedAt: Std.string(Date.now())
        },
        sections: {
            edges: { userEdgesStyle: prefEdgesStyle, userEdgeTint: prefEdgeTint },
            nameSong: { userShowSongName: prefShowSongName, userSongNamePosition: prefSongNamePosition, userSongNameColor: prefSongNameColor },
            disk: { userShowVinyl: prefShowVinyl, userDiscType: prefDiscType, userDiscSpeedMode: prefDiscSpeedMode, userDiscTintColor: prefDiscTintColor },
            progressBar: { userSongProgressBar: prefSongProgressBar, userBarPosition: prefBarPosition, userProgressBarColor: prefProgressBarColor },
            combos: { userComboCounters25: prefComboCounters25, userComboTextColor: prefComboTextColor },
            errorMeter: { userShowErrorMeter: prefShowErrorMeter, userErrorMeterPosition: prefErrorMeterPosition, userErrorMeterPrecision: prefErrorMeterPrecision },
            cheerAnim: { userCheerCountdown: prefCheerCountdown, userCheerAnimBF: prefCheerAnimBF, userCheerAnimGF: prefCheerAnimGF, userCheerAnimDad: prefCheerAnimDad, userCountdownCheers: catIsOn("cheer anim") },
            dateTime: { userShowTime: prefShowTime, userShowDate: prefShowDate, userTimeFormat: prefTimeFormat, userTimePosition: prefTimePosition, userTimezoneColor: prefTimezoneColor },
            deviceImage: { userDeviceShowImage: prefDeviceShowImage, userDeviceTintStyle: prefDeviceTintStyle },
            strums: { userStrumsCharColors: prefStrumsCharColors, userStrumsExtra: prefStrumsExtra, userStrumsExtraOpacity: prefStrumsExtraOpacity, userStrumsReceptors: prefStrumsReceptors, userStrumsSize: prefStrumsSize, userStrumsModcharts: prefStrumsModcharts, userStrumsModchart: prefStrumsModchart, userStrumsModchartIntensity: prefStrumsModchartIntensity, userStrumsModchartTarget: prefStrumsModchartTarget, userStrumsModchartMode: prefStrumsModchartMode },
            tps: { userShowTPS: prefShowTPS, userTPSPosition: prefTPSPosition, userTPSColor: prefTPSColor },
            abotViz: { userShowABotViz: prefShowABotViz, userABotVizIntensity: prefABotVizIntensity, userABotVizRate: prefABotVizRate },
            simRun: { userShowSim: prefShowSim, userSimPosition: prefSimPosition, userSimColor: prefSimColor, userSimSize: prefSimSize },
            hudStyle: { userHudStyleOn: prefHudStyleOn, userHudStyle: prefHudStyle },
            healthDrain: { enableHealthDrain: prefEnableHealthDrain, intensityDrainage: prefIntensityDrainage, drainageLimit: prefDrainageLimit },
            modifiers: { gpPractice: prefGpPractice, gpInstaKill: prefGpInstaKill, gpBotplay: prefGpBotplay, gpSecondChance: prefGpSecondChance, gpDamageTaken: prefGpDamageTaken, gpDifficulty: prefGpDifficulty, gpNoteSpeed: prefGpNoteSpeed, gpHitWindow: prefGpHitWindow, gpNoSustains: prefGpNoSustains, gpPerfectsOnly: prefGpPerfectsOnly, gpScoreMult: prefGpScoreMult, gpHealEvery50: prefGpHealEvery50, gpHealthCap: prefGpHealthCap, gpRegen: prefGpRegen, gpFreeMisses: prefGpFreeMisses, gpStartHealth: prefGpStartHealth, gpPassiveDrain: prefGpPassiveDrain, gpMissPenalty: prefGpMissPenalty, gpHideNotes: prefGpHideNotes },
            camera: { userCamBump: prefUserCamBump, userFlashLights: prefUserFlashLights, userHudOpacity: prefUserHudOpacity, userHideHud: prefUserHideHud }
        }
    };
}

function writeSaveData(d:Dynamic):Void {
    if (d == null) return;
    syncLastPlayedSong(false);
    d.cbkSchema = cbkSchema;
    d.cbkVersion = cbkModVersion;
    d.lastSongPlayed = (lastPlayedSong != "") ? lastPlayedSong : "NONE";
    d.userCountdownCheers = catIsOn("cheer anim");

    for (it in allItems) {
        var k:String = Std.string(it.key);
        if (k == "intensityDrainage") setFieldSafe(d, k, Math.round(prefIntensityDrainage * 1000.0) / 1000.0);
        else if (k == "drainageLimit") setFieldSafe(d, k, Math.round(prefDrainageLimit * 1000.0) / 1000.0);
        else setFieldSafe(d, k, getVal(k));
    }
}

function normDir(p:String):String {
    if (p == null || p == "") return "";
    var s:String = StringTools.replace(StringTools.trim(p), "\\", "/");
    if (!StringTools.endsWith(s, "/")) s += "/";
    return s;
}

function getAppStorageDir():String {
    #if sys
    try {
        var sysCls:Dynamic = Type.resolveClass("lime.system.System");
        if (sysCls != null && sysCls.applicationStorageDirectory != null) return normDir(Std.string(sysCls.applicationStorageDirectory));
    } catch(e:Dynamic) {}
    #end
    return "";
}

function getBaseCandidateDirs():Array<String> {
    if (cachedBaseDirs != null) return cachedBaseDirs;
    var dirs:Array<String> = [];
    #if sys
    var appStorage:String = getAppStorageDir();
    if (appStorage != "") dirs.push(appStorage);
    try { var cwd:String = Sys.getCwd(); if (cwd != null && cwd != "" && cwd != "/") dirs.push(normDir(cwd)); } catch(e:Dynamic) {}
    #if android
    dirs.push("/storage/emulated/0/Android/data/com.mariomaster.impostorlegacy/files/");
    dirs.push("/storage/emulated/0/Android/data/com.mariomaster.nightmarevision/files/");
    dirs.push("/storage/emulated/0/Android/data/com.shadowmario.psychengine/files/");
    dirs.push("/storage/emulated/0/PsychEngine/");
    dirs.push("/sdcard/Android/data/com.mariomaster.impostorlegacy/files/");
    #else
    try { var ad:String = Sys.getEnv("APPDATA"); if (ad != null && ad != "") dirs.push(normDir(ad) + "MotorFrog/ImpostorLegacy/"); } catch(e:Dynamic) {}
    #end
    #end
    cachedBaseDirs = dirs;
    return dirs;
}





function verifySolReadback():Bool {
    if (!cbkVerifySolOnSave) return true;
    var chk:Dynamic = cbkReadFile(cbkSaveStable);
    return chk != null && Std.string(getFieldSafe(chk, "userEdgesStyle")) == prefEdgesStyle;
}

function writeSolSlot(slot:String, d:Dynamic, verify:Bool):Bool {
    var ok:Bool = cbkWriteFile(slot, d);
    if (!ok) lastSaveNote = slot + ": " + T(A("menu.could_not_write", "could not write"));
    return ok;
}

function readSolSlot(slot:String):Dynamic {
    var pkt:Dynamic = cbkReadFile(slot);
    return (pkt != null && hasDataFields(pkt)) ? copyFields(pkt) : null;
}

function resolveSavedPath(slot:String):String {
    return cbkSaveDir();
}

function savePrefs(silent:Bool):Bool {
    lastSaveError = ""; lastSaveNote = ""; lastSavePath = "";

    var d:Dynamic = {};
    try { writeSaveData(d); d.hasRunBefore = true; } catch(e0:Dynamic) { lastSaveError = Std.string(e0); }

    var stableOk:Bool = writeSolSlot(cbkSaveStable, d, !silent);
    if (stableOk && !silent && !verifySolReadback()) { stableOk = false; lastSaveNote = T(A("menu.sol_verification_failed", ".sol verification failed")); }
    var backupOk:Bool = (silent && stableOk) ? true : writeSolSlot(cbkSaveBackup, d, false);

    var ok:Bool = stableOk || backupOk;
    if (!ok) lastSaveError = (lastSaveNote != "") ? lastSaveNote : "Check storage path";
    else {
        lastSavePath = resolveSavedPath(stableOk ? cbkSaveStable : cbkSaveBackup);
        if (lastSavePath == "") lastSavePath = "(" + cbkSaveNamespace + ")";
    }

    try {
        var doc:Dynamic = buildCoreDocument();
        try { if (cbkCoreSyncFromSave != null) cbkCoreSyncFromSave(doc); } catch(e1:Dynamic) {}
        try { if (loadSavedPreferences != null) loadSavedPreferences(); } catch(e2:Dynamic) {}
        try { if (cbkRefreshAllModules != null) cbkRefreshAllModules(); } catch(e3:Dynamic) {}
    } catch(e:Dynamic) {}

    if (ok) {
        hasUnsavedChanges = false; cbkSavePending = false;
        if (!silent) savedFlashTimer = 1.6;
    }
    return ok;
}

function loadPrefs():Void {
    var hasSchema:Bool = false;
    var needResync:Bool = false;

    var pkt:Dynamic = readSolSlot(cbkSaveStable);
    if (pkt == null) {
        pkt = readSolSlot(cbkSaveBackup);
        if (pkt != null) needResync = true;
    }
    if (pkt == null) {   // una sola vez: recupera la configuracion del nombre anterior
        try {
            var old:FlxSave = new FlxSave();
            if (old.bind("CBK_Saves_stable", cbkSaveNamespace) && old.data != null && hasDataFields(old.data)) { pkt = copyFields(old.data); needResync = true; }
            old.close();
        } catch(e1:Dynamic) {}
    }
    if (pkt != null) { hasSchema = (pkt.cbkSchema != null); applyPacket(pkt); }

    syncLastPlayedSong(true);
    applyEditorPrefs();

    if (needResync) { cbkSavePending = true; cbkSaveDebounce = cbkSaveDebounceDelay; }
}

function pushAllToCore():Void {
    for (it in allItems) {
        if (isMenuCat(it.cat)) continue;
        try { if (cbkSetPreference != null) cbkSetPreference(Std.string(it.key), getVal(Std.string(it.key)), false); } catch(e1:Dynamic) {}
    }
    try { if (cbkRefreshAllModules != null) cbkRefreshAllModules(); } catch(e2:Dynamic) {}
}

function resetAllHudDefaults():Void {
    compatSaved = [];
    prefEdgesStyle = "disabled"; prefEdgeTint = "disabled";
    prefShowSongName = false; prefSongNamePosition = "disabled"; prefSongNameColor = "disabled";
    prefShowVinyl = false; prefDiscType = "disabled"; prefDiscSpeedMode = "disabled"; prefDiscTintColor = "disabled";
    prefSongProgressBar = false; prefBarPosition = "disabled"; prefProgressBarColor = "disabled";
    prefComboCounters25 = false; prefComboTextColor = "disabled";
    prefShowErrorMeter = false; prefErrorMeterPosition = "disabled"; prefErrorMeterPrecision = "disabled";
    prefCheerCountdown = "no"; prefCheerAnimBF = "no"; prefCheerAnimGF = "no"; prefCheerAnimDad = "no";
    prefShowTime = false; prefShowDate = false; prefTimeFormat = "disabled"; prefTimePosition = "disabled"; prefTimezoneColor = "disabled";
    prefDeviceShowImage = false; prefDeviceTintStyle = "disabled";
    prefStrumsCharColors = false; prefStrumsExtra = false; prefStrumsExtraOpacity = "60%"; prefStrumsReceptors = "disabled"; prefStrumsSize = "disabled"; prefStrumsModcharts = false; prefStrumsModchart = "disabled"; prefStrumsModchartIntensity = "Normal"; prefStrumsModchartTarget = "Both"; prefStrumsModchartMode = "Normal";
    prefShowTPS = false; prefTPSPosition = "disabled"; prefTPSColor = "disabled";
    prefShowABotViz = false; prefABotVizIntensity = "100%"; prefABotVizRate = "Normal";
   
    prefEnableHealthDrain = false; prefIntensityDrainage = 0.0; prefDrainageLimit = 0.0;
    prefGpPractice = false; prefGpInstaKill = false; prefGpBotplay = false; prefGpSecondChance = false;
    prefGpDamageTaken = "disabled"; prefGpDifficulty = "disabled"; prefHudStyleOn = true; prefHudStyle = "Default"; prefShowSim = true; prefSimPosition = "Left"; prefSimColor = "disabled"; prefSimSize = "normal"; prefGpNoteSpeed = "disabled"; prefGpHitWindow = "disabled"; prefGpNoSustains = false; prefGpPerfectsOnly = "disabled"; prefGpScoreMult = "disabled"; prefGpHealEvery50 = "disabled"; prefGpHealthCap = "100%";
    prefGpRegen = "disabled"; prefGpFreeMisses = "disabled"; prefGpStartHealth = "default"; prefGpPassiveDrain = "disabled"; prefGpMissPenalty = "disabled"; prefGpHideNotes = "disabled";
    prefUserCamBump = "default"; prefUserFlashLights = "default"; prefUserHudOpacity = "100%"; prefUserHideHud = "default";
}

function resetConfig():Void {
    if (exiting) return;
    resetAllHudDefaults();
    pushAllToCore();
    if (prefImportSave) {
        hasUnsavedChanges = true;
        guardaAbrir();
    } else {
        hasUnsavedChanges = true;
        savedFlashTimer = 0.0;
    }
    triggerStateTransition(); triggerValueTransition(); playSfx("confirm");
    applyEditorPrefs(); layoutUI(true);
}

function setReturnToHudFlag(active:Bool):Void {
    cbkOpenedOptionsFromHud = active;
}

function consumeReturnToHudFlag():Bool {
    var was:Bool = cbkOpenedOptionsFromHud;
    cbkOpenedOptionsFromHud = false;
    return was;
}

function isCurrentStateOptions():Bool {
    try {
        if (FlxG == null || FlxG.state == null) return false;
        var cls:Dynamic = Type.getClass(FlxG.state);
        if (cls == null) return false;
        var clsName:String = Type.getClassName(cls);
        return (clsName != null && StringTools.contains(clsName, "OptionsState"));
    } catch(e:Dynamic) {}
    return false;
}

function switchToHudMenuState():Void {
    if (cbkReturningToHud) return;
    cbkReturningToHud = true; cbkWasInOptionsState = false; startMenuMusic();
    try { FlxG.resetState(); return; } catch(e1:Dynamic) {}
    try { FlxG.switchState(() -> new funkin.states.PlayState()); } catch(e2:Dynamic) {}
}


function openStageList():Void {
    if (exiting) return;
    exiting = true; setReturnToHudFlag(false);
    if (hasUnsavedChanges) savePrefs(true);
    playSfx("confirm"); stopMenuModMusic(); restoreFreakyMenuMusic();
    try { FlxG.switchState(() -> new ScriptedState(cbkStageState)); }
    catch(e:Dynamic) { exiting = false; startMenuMusic(); trace("[CBK] no se pudo abrir " + cbkStageState + ": " + Std.string(e)); }
}

function openSystemSettings():Void {
    if (exiting) return;
    if (hasUnsavedChanges) savePrefs(true);
    setReturnToHudFlag(true); cbkWasInOptionsState = false; cbkReturningToHud = false;
    playSfx("confirm"); stopMenuModMusic();
    try { FlxG.switchState(() -> new funkin.states.options.OptionsState()); return; } catch(e1:Dynamic) {}
    try { FlxG.switchState(() -> new OptionsState()); return; } catch(e2:Dynamic) {}
    setReturnToHudFlag(false);
}

// ============================================================================
// 9. CATALOGO, VALORES Y ESTADO
// ============================================================================
function mcList(v:Dynamic):Array<String> {
    var out:Array<String> = [];
    if (v == null) return out;
    var parts:Array<String> = Std.string(v).split(",");
    for (n in mcNames) { for (p in parts) { if (StringTools.trim(p) == n) { out.push(n); break; } } }
    return out;
}
function mcJoin(l:Array<String>):String { return (l.length == 0) ? "disabled" : l.join(","); }
function mcToggle(choice:String):String {
    if (choice == "disabled") return "disabled";
    var l:Array<String> = mcList(getVal(mcKey));
    if (l.indexOf(choice) >= 0) l.remove(choice); else l.push(choice);
    return mcJoin(mcList(l.join(",")));
}

// Detalles extra por opcion ("" = no se muestra el apartado)
// Cuánto pesa, del 1 (nada) al 10 (mucho). Estimado a mano, no se mide en vivo
function perfOf(k:String, cat:String):Int {
    switch (k) {
        case "userShowABotViz": return 7;
        case "userABotVizRate", "userABotVizIntensity": return 5;
        case "userStrumsExtra": return 6;
        case "userStrumsModcharts", "userStrumsModchart": return 5;
        case "userShowVinyl", "userStrumsCharColors", "userCheerAnimBF", "userCheerAnimGF", "userCheerAnimDad": return 3;
    }
    if (cat == "abot viz") return 6;
    if (cat == "editor" || cat == "state panel" || cat == "modifiers" || cat == "health drain") return 1;
    return 2;
}

function descText(it:Dynamic):String {
    var k:String = Std.string(it.key);
    var cat:String = (it.type == "cat") ? Std.string(catKeys[it.target]) : Std.string(it.cat);
    return T(A("menu.what_it_does", "What it does:")) + "\n" + T(it.desc)
        + "\n" + T(A("menu.what_it_affects", "What it affects:")) + "\n" + T(it.affects)
        + "\n" + T(A("menu.performance_meter", "Performance meter: ")) + perfOf(k, cat) + "/10";
}

function mkItem(key:String, cat:String, label:Array<String>, type:String, options:Array<String>, desc:Array<String>, affects:Array<String>):Dynamic {
    return {key: key, cat: cat, label: label, type: type, options: options, desc: desc, affects: affects, target: -1, def: null};
}

function mkItemD(key:String, cat:String, label:Array<String>, type:String, options:Array<String>, desc:Array<String>, affects:Array<String>, def:Dynamic):Dynamic {
    var it:Dynamic = mkItem(key, cat, label, type, options, desc, affects);
    it.def = def;
    return it;
}

function initCatalog():Void {
    var c:Array<String> = colorsList;
    var onlyMenu:Array<String> = A("menu.only_this_menu_the_game_is_unchanged", "Only this menu.");
    allItems = [
        mkItem("userEdgesStyle", "edges", A("menu.edge_style", "Edge style"), "list", ["disabled", "CBK edge", "tinted edge", "CBK edge old", "tinted edge old"],
            A("menu.changes_the_design_of_the_left_and_right", "Changes the design of the screen edges."),
            A("menu.only_the_hud_frame_does_not_touch_notes", "The HUD frame, nothing else.")),
        mkItem("userEdgeTint", "edges", A("menu.edge_tint", "Edge tint"), "list", ["disabled", "player", "opponent", "both"],
            A("menu.chooses_whose_color_the_edge_uses_player", "Paints the edges with the player's color, the opponent's or both."),
            A("menu.only_the_edge_color_needs_an_edge_style", "The edge color. Enable a style first.")),
        mkItem("userShowSongName", "name song", A("menu.show_name", "Show name"), "bool", null,
            A("menu.shows_the_song_title_time_and_status_on", "Shows the song name, time and status."),
            A("menu.hud_text_in_game_when_off_its_position_a", "The HUD. If off, its position and color do nothing.")),
        mkItem("userSongNamePosition", "name song", A("menu.text_position", "Text position"), "list", ["disabled", "Top-Left", "Top-Center", "Top-Right", "Bottom-Left", "Bottom-Center", "Bottom-Right"],
            A("menu.sets_which_corner_or_edge_of_the_screen", "Choose where the song name goes."),
            A("menu.only_the_placement_nothing_shows_if_show", "Only where it appears.")),
        mkItem("userSongNameColor", "name song", A("menu.text_color", "Text color"), "list", c,
            A("menu.color_used_to_draw_the_song_text", "Changes the color of that text."),
            A("menu.only_that_text_s_color", "Only that text.")),
        mkItem("userShowVinyl", "disk", A("menu.show_disc", "Show disc"), "bool", null,
            A("menu.shows_a_spinning_disc_or_vinyl_while_the", "A disc that spins while the song plays."),
            A("menu.hud_decoration_when_off_type_spin_and_ti", "Decoration. If off, the other disc options do nothing.")),
        mkItem("userDiscType", "disk", A("menu.disc_type", "Disc type"), "list", ["disabled", "disk", "vinyl", "custom"],
            A("menu.picks_the_disc_graphic_disc_vinyl_or_a_c", "Disc, vinyl or one of your own."),
            A("menu.only_the_disc_image", "The disc image.")),
        mkItem("userDiscSpeedMode", "disk", A("menu.spin_mode", "Spin mode"), "list", ["disabled", "BPM", "Standard (x1)"],
            A("menu.bpm_spins_the_disc_to_the_song_s_beat_st", "BPM spins to the beat. Standard always spins the same."),
            A("menu.only_the_disc_animation", "How the disc spins.")),
        mkItem("userDiscTintColor", "disk", A("menu.disc_tint", "Disc tint"), "list", c,
            A("menu.color_applied_over_the_spinning_disc", "Adds a color over the disc."),
            A("menu.only_the_disc_color", "The disc color.")),
        mkItem("userSongProgressBar", "progress bar", A("menu.show_bar", "Show bar"), "bool", null,
            A("menu.shows_a_bar_that_fills_as_the_song_progr", "A bar that fills up with the song."),
            A("menu.hud_element_tells_you_how_much_is_left", "The HUD. Shows how much is left.")),
        mkItem("userBarPosition", "progress bar", A("menu.bar_edge", "Bar edge"), "list", ["disabled", "Top", "Bottom", "Left", "Right"],
            A("menu.chooses_which_screen_edge_holds_the_bar", "Which side of the screen the bar goes on."),
            A("menu.only_the_bar_placement", "Where the bar appears.")),
        mkItem("userProgressBarColor", "progress bar", A("menu.bar_color", "Bar color"), "list", c,
            A("menu.fill_color_of_the_progress_bar", "The color of the bar."),
            A("menu.only_the_bar_color", "The bar.")),
        mkItem("userComboCounters25", "combos", A("menu.every_25_popups", "Alerts every 25"), "bool", null,
            A("menu.shows_a_popup_each_time_your_combo_hits", "Alerts you every 25 combo."),
            A("menu.only_the_visual_popup_combo_and_score_wo", "The alert. Combo and points stay the same.")),
        mkItem("userComboTextColor", "combos", A("menu.popup_color", "Alert color"), "list", c,
            A("menu.text_color_of_the_combo_popups", "Color of the combo alert."),
            A("menu.only_the_popup_color", "The alert.")),
        mkItem("userShowErrorMeter", "error meter", A("menu.show_meter", "Show meter"), "bool", null,
            A("menu.shows_a_bar_telling_whether_your_hits_la", "Shows whether you hit early or late."),
            A("menu.informational_only_does_not_change_note", "Nothing in gameplay, just to look at.")),
        mkItem("userErrorMeterPosition", "error meter", A("menu.meter_position", "Meter position"), "list", ["disabled", "Down", "Up"],
            A("menu.places_the_meter_at_the_bottom_or_top_of", "Meter at the top or bottom."),
            A("menu.only_the_meter_placement", "Where the meter appears.")),
        mkItem("userErrorMeterPrecision", "error meter", A("menu.meter_precision", "Meter precision"), "list", ["disabled", "Normal", "High", "Low"],
            A("menu.adjusts_how_sensitively_the_meter_shows", "How sensitive the meter looks."),
            A("menu.only_what_the_meter_shows_not_the_real_t", "What the meter shows, not your hits.")),
        mkItem("userStrumsCharColors", "strums", A("menu.character_note_colors", "Notes per character"), "bool", null,
            A("menu.paints_each_note_with_the_singer_s_healt", "Each note uses the color of whoever sings it. VS Impostor: Legacy only; to revert, turn off and restart."),
            A("menu.note_color_overrides_the_game_s_quant_op", "Note colors. Overrides the Quant option.")),
        mkItem("userStrumsExtra", "strums", A("menu.extra_strums", "Extra strums"), "bool", null,
            A("menu.lets_you_see_the_back_characters_strums", "Shows the strums of the characters in the back."),
            A("menu.only_what_s_on_screen", "What you see. Does nothing with middlescroll or 2 playfields.")),
        mkItem("userStrumsExtraOpacity", "strums", A("menu.extra_strums_opacity", "Extra strum opacity"), "list", ["60%", "80%", "40%", "20%"],
            A("menu.sets_how_see_through_those_strums_are", "How transparent those strums are."),
            A("menu.only_the_extra_strums", "The extra strums.")),
        mkItem("userStrumsReceptors", "strums", A("menu.receptors", "Receptors"), "list", ["disabled", "Dim", "Hidden"],
            A("menu.dims_or_hides_the_fixed_arrows", "Dims or hides the static arrows."),
            A("menu.visuals_notes_still_fall_and_count_the_s", "The view. Notes count the same.")),
        mkItem("userStrumsSize", "strums", A("menu.strums_size", "Strum size"), "list", ["disabled", "Small", "Tiny"],
            A("menu.shrinks_the_strums_so_you_see_more_stage", "Shrinks the strums to see more of the stage."),
            A("menu.size_timing_stays_the_same", "The size. Timing doesn't change.")),
        mkItem("userStrumsModcharts", "strums", A("menu.custom_modcharts", "Custom modcharts"), "bool", null,
            A("menu.the_on_off_switch_for_modcharts_while_of", "Turns modcharts on or off."),
            A("menu.how_strums_and_notes_move", "How strums and notes move. If off, the list does nothing.")),
        mkItem("userStrumsModchart", "strums", A("menu.modchart", "Modchart"), "list", ["disabled", "drunk", "tipsy", "drunkx", "tipsyx", "confusion", "reverse", "beat", "bumpy", "stealth", "zigzag", "spiral", "bounce", "wave", "stretch", "pulse", "vibrate"],
            A("menu.pick_one_or_more_and_they_mix_disabled_c", "Pick one or more and they mix. Tap a chip to add or remove it."),
            A("menu.gameplay_since_the_strums_really_move", "Gameplay, the strums really move.")),
        mkItem("userStrumsModchartMode", "strums", A("menu.modchart_timing", "Modchart rhythm"), "list", ["Normal", "Beats"],
            A("menu.normal_keeps_moving_beats_follows_the_so", "Normal moves nonstop. Beats follows the beat."),
            A("menu.the_movement_s_timing", "The rhythm. If the level has a modchart, CBK's are turned off.")),
        mkItem("userStrumsModchartIntensity", "strums", A("menu.modchart_intensity", "Modchart intensity"), "list", ["Normal", "Low", "High"],
            A("menu.turns_the_movement_up_or_down_low_is_hal", "Low is half, High is double."),
            A("menu.whatever_modchart_you_have_on", "The modchart strength.")),
        mkItem("userStrumsModchartTarget", "strums", A("menu.modchart_target", "Modchart target"), "list", ["Both", "Player", "Opponent"],
            A("menu.picks_which_side_moves_yours_theirs_or_b", "Moves your side, the opponent's or both."),
            A("menu.those_strums_with_their_sustains_and_spl", "The chosen strums, with their notes.")),
        mkItem("userCheerCountdown", "cheer anim", A("menu.countdown", "Countdown"), "list", ["no", "yes"],
            A("menu.the_characters_cheer_during_the_countdow", "Characters animate during the countdown."),
            A("menu.only_animations_at_song_start", "The intro animations.")),
        mkItem("userCheerAnimBF", "cheer anim", A("menu.bf_animation", "BF anim."), "list", ["no", "yes"],
            A("menu.bf_celebrates_with_his_hey_gesture_at_ch", "BF does his Hey!"),
            A("menu.bf_only_when_set_to_no_he_keeps_his_norm", "BF only.")),
        mkItem("userCheerAnimGF", "cheer anim", A("menu.gf_animation", "GF anim."), "list", ["no", "yes"],
            A("menu.gf_cheers_at_cheer_moments", "GF animates when it's time."),
            A("menu.gf_only_when_set_to_no_she_keeps_dancing", "GF only.")),
        mkItem("userCheerAnimDad", "cheer anim", A("menu.dad_animation", "Dad anim."), "list", ["no", "yes"],
            A("menu.the_opponent_dad_also_celebrates_at_chee", "The opponent celebrates too."),
            A("menu.opponent_only_when_set_to_no_it_keeps_it", "Opponent only.")),
        mkItem("userShowTime", "date and time", A("menu.show_time", "Show time"), "bool", null,
            A("menu.shows_your_device_s_current_time_in_the", "Your phone or PC time on the HUD."),
            A("menu.hud_element_uses_the_device_clock", "The HUD.")),
        mkItem("userShowDate", "date and time", A("menu.show_date", "Show date"), "bool", null,
            A("menu.shows_your_device_s_current_date_in_the", "The date on the HUD."),
            A("menu.hud_element_uses_the_device_clock", "The HUD.")),
        mkItem("userTimeFormat", "date and time", A("menu.time_format", "Time format"), "list", ["disabled", "24 Hours", "12 Hours"],
            A("menu.chooses_between_24_hour_and_12_hour_form", "24-hour or 12-hour time."),
            A("menu.only_how_the_time_is_written", "How the time is written.")),
        mkItem("userTimePosition", "date and time", A("menu.clock_position", "Clock position"), "list", ["disabled", "Center", "Left", "Right"],
            A("menu.horizontal_alignment_of_the_clock_and_da", "Left, center or right."),
            A("menu.only_the_on_screen_placement", "Where the time and date appear.")),
        mkItem("userTimezoneColor", "date and time", A("menu.clock_color", "Clock color"), "list", c,
            A("menu.text_color_of_the_time_and_date", "Color of the time and date."),
            A("menu.only_that_text_s_color_2", "That text.")),
        mkItem("userDeviceShowImage", "device image", A("menu.show_icon", "Show icon"), "bool", null,
            A("menu.shows_an_icon_of_the_device_type_you_use", "An icon in the corner based on your device."),
            A("menu.only_the_hud_when_off_the_tint_is_ignore", "The HUD. If off, the tint does nothing.")),
        mkItem("userDeviceTintStyle", "device image", A("menu.icon_tint", "Icon tint"), "list", c,
            A("menu.color_applied_to_the_device_icon", "Icon color."),
            A("menu.only_the_icon_color", "The icon.")),
        mkItem("userShowTPS", "tps", A("menu.show_tps", "Show TPS"), "bool", null,
            A("menu.shows_your_taps_per_second_while_you_pla", "How many taps you make per second."),
            A("menu.informational_only_the_game_is_unchanged", "Nothing in gameplay, just to look at.")),
        mkItem("userTPSPosition", "tps", A("menu.tps_position", "TPS position"), "list", ["disabled", "Left", "Center", "Right"],
            A("menu.horizontal_alignment_of_the_tps_counter", "Left, center or right."),
            A("menu.only_the_counter_placement", "Where the counter appears.")),
        mkItem("userTPSColor", "tps", A("menu.tps_color", "TPS color"), "list", c,
            A("menu.text_color_of_the_tps_counter", "Color of the counter."),
            A("menu.only_the_counter_color", "The counter.")),
        mkItem("userShowABotViz", "abot viz", A("menu.show_a_bot", "Show A-Bot"), "bool", null,
            A("menu.shows_the_a_bot_speaker_with_bars_that_r", "The A-Bot speaker with bars that move to the music."),
            A("menu.visual_only_notes_and_score_are_unchange_2", "Visuals only. Needs images/characters/abot/stereoBG.png.")),
        mkItemD("userABotVizIntensity", "abot viz", A("menu.visualizer_intensity", "Visualizer intensity"), "list", ["50%", "75%", "100%", "125%", "150%"],
            A("menu.how_much_the_bars_move_with_the_music_fr", "How high the bars jump. 100% is normal."),
            A("menu.visual_only_notes_and_score_are_unchange_3", "The bars only."), "100%"),
        mkItemD("userABotVizRate", "abot viz", A("menu.visualizer_updates", "Visualizer updates"), "list", ["Normal", "30 FPS", "20 FPS", "15 FPS", "10 FPS"],
            A("menu.how_many_times_per_second_the_bars_updat", "How often the bars update."),
            A("menu.visual_only_notes_and_score_are_unchange_4", "Performance. If it lags, use 20 or 15 FPS."), "Normal"),
        mkItem("userHudStyleOn", "hud style", A("menu.enable_style", "Enable style"), "bool", null,
            A("menu.uses_the_score_text_of_the_chosen_style", "Uses the score text of the style you pick."),
            A("menu.only_the_score_text_2", "The score text.")),
        mkItemD("userHudStyle", "hud style", A("menu.style", "Style"), "list", hudStyles,
            A("menu.default_vanilla_psych_codename_vnw_dnb_d", "Choose the score style."),
            A("menu.applies_when_the_song_starts", "Visible when the song starts."), "Default"),
        mkItem("userShowSim", "simulated run", A("menu.show_simulated_run", "Show simulated run"), "bool", null,
            A("menu.in_botplay_and_practice_it_shows_score_m", "In Botplay and Practice, shows score and accuracy as if you were playing."),
            A("menu.visual_only_it_does_not_touch_your_real", "Visuals only, your real score is untouched.")),
        mkItem("enableHealthDrain", "health drain", A("menu.enable_drain", "Enable drain"), "bool", null,
            A("menu.makes_you_lose_health_when_the_opponent", "You lose health when the opponent sings."),
            A("menu.affects_gameplay_your_health_bar_drops_w_2", "Gameplay. Turns itself off if something else already drains health.")),
        mkItem("intensityDrainage", "health drain", A("menu.intensity", "Intensity"), "list", intensityDrainageOptions,
            A("menu.how_much_health_the_drain_removes_0_0_to", "How much health it takes (0.0 to 0.1)."),
            A("menu.gameplay_higher_intensity_drains_health", "The higher it is, the faster you drop.")),
        mkItem("drainageLimit", "health drain", A("menu.drain_limit", "Drain limit"), "list", drainageLimitOptions,
            A("menu.cap_on_the_health_drain_0_0_to_1_0", "The drain cap (0.0 to 1.0)."),
            A("menu.gameplay_sets_how_far_the_effect_goes", "How low it can take you.")),
        mkItemD("gpPractice", "modifiers", A("menu.practice_mode", "Practice mode"), "bool", null,
            A("menu.you_cannot_lose_health_never_runs_out_an", "You can't die."),
            A("menu.affects_gameplay_meant_for_practicing_th", "Gameplay. The score may not be saved."), false),
        mkItemD("gpInstaKill", "modifiers", A("menu.sudden_death", "Sudden death"), "bool", null,
            A("menu.a_single_miss_ends_the_run_instantly", "One miss and it's over."),
            A("menu.affects_gameplay_you_need_a_perfect_comb", "Gameplay."), false),
        mkItemD("gpBotplay", "modifiers", A("menu.botplay", "Botplay"), "bool", null,
            A("menu.the_game_plays_the_notes_for_you", "The game plays for you."),
            A("menu.affects_gameplay_your_key_presses_are_no", "Gameplay. The score may not count."), false),
        mkItemD("gpSecondChance", "modifiers", A("menu.second_chance", "Second chance"), "bool", null,
            A("menu.the_first_time_you_would_run_out_of_heal", "If you run out of health, you revive at 50% once."),
            A("menu.affects_gameplay_easy_works_only_once_pe", "Makes it easier. Not with Practice, Botplay or Sudden death."), false),
        mkItemD("gpDamageTaken", "modifiers", A("menu.miss_damage", "Miss damage"), "list", ["disabled", "x0.5", "x1.5", "x2", "x3"],
            A("menu.multiplies_the_health_you_lose_when_you", "Changes how much health you lose on a miss."),
            A("menu.affects_gameplay_easy_or_hard_only_count", "Misses. Not with Practice, Botplay or Sudden death."), "disabled"),
        mkItemD("gpDifficulty", "modifiers", A("menu.difficulty_leveler", "Difficulty leveler"), "list", ["disabled", "very easy", "easy", "hard", "very hard", "extreme"],
            A("menu.raises_or_lowers_the_difficulty_with_a_s", "Changes damage, hit window and speed all at once."),
            A("menu.affects_gameplay_easy_or_hard_it_stacks", "Difficulty. Stacks with those settings. Not with Botplay."), "disabled"),
        mkItemD("gpNoteSpeed", "modifiers", A("menu.note_speed", "Note speed"), "list", ["disabled", "x0.75", "x1.25", "x1.5", "x2"],
            A("menu.changes_how_fast_notes_scroll_x0_75_is_s", "Slower or faster notes."),
            A("menu.affects_gameplay_easy_or_hard_the_music", "How long you have to see them. The music doesn't change."), "disabled"),
        mkItemD("gpHitWindow", "modifiers", A("menu.hit_window", "Hit window"), "list", ["disabled", "wide", "strict"],
            A("menu.widens_easy_or_narrows_hard_the_time_mar", "Wider or stricter window."),
            A("menu.affects_gameplay_wide_makes_hitting_easi", "How easy it is to hit. Not with Botplay."), "disabled"),
        mkItemD("gpNoSustains", "modifiers", A("menu.no_hold_notes", "No sustains"), "bool", null,
            A("menu.removes_hold_notes_you_only_need_to_tap", "Removes hold notes."),
            A("menu.affects_gameplay_the_song_is_easier_to_p", "The song is easier and the score may change."), false),
        mkItemD("gpPerfectsOnly", "modifiers", A("menu.perfects_only", "Perfects only"), "list", ["disabled", "100% (S+)", "95% (S)", "90% (A)"],
            A("menu.if_your_accuracy_drops_below_the_chosen", "If your accuracy drops below the chosen value, you lose health faster and faster until you raise it."),
            A("menu.affects_gameplay_with_100_s_any_note_tha", "Gameplay. At 100% you can't miss a single perfect."), "disabled"),
        mkItemD("gpScoreMult", "modifiers", A("menu.score_multiplier", "Score multiplier"), "list", ["disabled", "x2", "x4", "x8"],
            A("menu.guitar_hero_style_every_100_notes_in_a_r", "Every 100 notes in a row raises the multiplier; a miss resets it to x1. Points are added after 3 seconds."),
            A("menu.affects_gameplay_your_final_score_will_b", "The final score, which isn't comparable to a normal one."), "disabled"),
        mkItemD("gpHealEvery50", "modifiers", A("menu.heal_every_50_notes", "Heal every 50 notes"), "list", ["disabled", "0.1", "0.15"],
            A("menu.every_50_notes_you_hit_you_recover_that", "Every 50 hits you recover health."),
            A("menu.affects_gameplay_gives_you_extra_health", "Makes it easier. Not with Perfects only."), "disabled"),
        mkItemD("gpHealthCap", "modifiers", A("menu.health_limit", "Health limit"), "list", ["100%", "75%", "50%", "25%"],
            A("menu.limits_the_most_health_you_can_have_100", "Sets a maximum for your health bar."),
            A("menu.affects_gameplay_the_bar_never_fills_com", "It's easier to lose."), "100%"),
        mkItemD("gpRegen", "modifiers", A("menu.health_regeneration", "Health regeneration"), "list", ["disabled", "low", "medium", "high"],
            A("menu.your_health_slowly_recovers_on_its_own_w", "Health slowly comes back on its own."),
            A("menu.affects_gameplay_it_is_an_aid_losing_get", "Makes it easier. Not with Perfects only."), "disabled"),
        mkItemD("gpFreeMisses", "modifiers", A("menu.free_misses", "Free misses"), "list", ["disabled", "3", "5", "10"],
            A("menu.the_first_misses_of_the_song_do_not_cost", "The first misses don't take health."),
            A("menu.affects_gameplay_it_is_an_aid_the_combo", "The combo still breaks. Not with Sudden death."), "disabled"),
        mkItemD("gpStartHealth", "modifiers", A("menu.starting_health", "Starting health"), "list", ["default", "25%", "75%", "100%"],
            A("menu.how_much_health_you_start_the_song_with", "How much health you start with."),
            A("menu.affects_gameplay_with_25_you_start_with", "How hard the beginning is."), "default"),
        mkItemD("gpPassiveDrain", "modifiers", A("menu.fading_health", "Draining health"), "list", ["disabled", "low", "medium", "high"],
            A("menu.your_health_drops_by_itself_over_time_ev", "Health goes down on its own. Hitting notes restores it."),
            A("menu.affects_gameplay_you_cannot_stop_hitting", "Gameplay. Does nothing with Botplay."), "disabled"),
        mkItemD("gpMissPenalty", "modifiers", A("menu.miss_penalty", "Miss penalty"), "list", ["disabled", "low", "medium", "high"],
            A("menu.every_miss_takes_extra_health_on_top_of", "Each miss takes extra health."),
            A("menu.affects_gameplay_misses_cost_a_lot_more", "Misses hurt more."), "disabled"),
        mkItemD("gpHideNotes", "modifiers", A("menu.hidden_notes", "Hidden notes"), "list", ["disabled", "hidden", "sudden"],
            A("menu.hidden_notes_vanish_as_they_get_close_to", "Hidden erases them near the arrows. Sudden shows them late."),
            A("menu.affects_gameplay_you_have_to_play_from_m", "Gameplay, you have less time to read."), "disabled"),
        mkItemD("userCamBump", "camera", A("menu.camera_bump", "Camera bump"), "list", ["default", "soft", "strong", "still"],
            A("menu.controls_how_much_the_camera_zoom_pulses", "How much the camera bumps with the music."),
            A("menu.only_the_visual_effect_the_notes_are_unc", "Visuals only."), "default"),
        mkItemD("userFlashLights", "camera", A("menu.flashing_lights", "Lights and flashes"), "list", ["default", "reduced", "hide"],
            A("menu.reduces_or_removes_the_screen_flashes_fr", "Reduces or removes flashes."),
            A("menu.visual_only_useful_if_flashes_bother_you", "Visuals only."), "default"),
        mkItemD("userHideHud", "camera", A("menu.hide_hud", "Hide HUD"), "list", ["default", "health only"],
            A("menu.with_health_only_the_whole_hud_is_hidden", "health only leaves just the health bar, icons and notes."),
            A("menu.only_the_visual_effect_the_notes_and_sco", "The HUD."), "default"),
        mkItemD("userHudOpacity", "camera", A("menu.hud_opacity", "HUD opacity"), "list", ["100%", "75%", "50%", "25%"],
            A("menu.makes_the_in_game_hud_more_transparent_s", "Makes the HUD more transparent."),
            A("menu.only_the_hud_the_notes_are_unchanged", "The HUD, not the notes."), "100%"),
        mkItem("ed_lang", "editor", A("menu.language", "Language"), "list", ["en", "es", "pt"], A("menu.language_of_all_editor_texts", "The menu language."), onlyMenu),
        mkItem("ed_hints", "editor", A("menu.bottom_help", "Bottom help"), "bool", null, A("menu.shows_or_hides_the_key_hints_in_the_bott", "The key hints at the bottom."), onlyMenu),
        mkItem("ed_textsize", "editor", A("menu.text_size", "Text size"), "list", ["small", "normal", "large"], A("menu.makes_the_editor_text_smaller_or_larger", "Size of the menu text."), onlyMenu),
        mkItem("ed_panelalpha", "editor", A("menu.panel_opacity", "Panel opacity"), "list", ["low", "medium", "high"], A("menu.how_much_of_the_background_shows_through", "How much of the background shows through the panels."), onlyMenu),
        mkItem("ed_clock", "editor", A("menu.clock_format", "Clock format"), "list", ["24h", "12h"], A("menu.top_bar_time_in_24_or_12_hours", "Top clock in 24 or 12 hours."), A("menu.only_this_menu_s_clock_not_the_hud_one", "The menu clock, not the HUD one.")),
        mkItem("ed_secs", "editor", A("menu.show_seconds", "Show seconds"), "bool", null, A("menu.adds_seconds_to_the_top_bar_clock", "Adds seconds to the top clock."), A("menu.only_this_menu_s_clock_not_the_hud_one_2", "The menu clock.")),
        mkItem("ed_music", "editor", A("menu.menu_music", "Menu music"), "bool", null, A("menu.turns_the_music_on_or_off_while_you_are", "Menu music on or off."), onlyMenu),
        mkItem("ed_anim", "editor", A("menu.menu_animations", "Menu animations"), "bool", null, A("menu.transitions_and_snow_turn_off_if_it_lags", "Transitions and snow. Turn them off if it lags."), onlyMenu),
        mkItem("ed_pvanim", "editor", A("menu.preview_animations", "Preview animations"), "bool", null, A("menu.watch_the_characters_countdown_and_a_bot", "See the characters, countdown and A-Bot move, or keep them still."), onlyMenu),
        mkItem("ed_sfx", "editor", A("menu.sounds", "Sounds"), "bool", null, A("menu.turns_the_sounds_on_or_off_when_moving_a", "Sounds when moving and saving."), onlyMenu),
        mkItem("ed_actpos", "state panel", A("menu.state_buttons", "Status buttons"), "list", ["bottom", "top"], A("menu.put_save_and_reset_at_the_bottom_or_top", "Save and Reset at the top or bottom."), onlyMenu),
        mkItem("ed_actorder", "state panel", A("menu.button_order", "Button order"), "list", ["saveFirst", "importFirst"], A("menu.choose_whether_save_or_reset_comes_first", "Which button goes first."), onlyMenu),
        mkItem("ed_actsize", "state panel", A("menu.button_size", "Button size"), "list", ["small", "normal", "large"], A("menu.height_of_the_save_and_reset_buttons", "Height of Save and Reset."), onlyMenu),
        mkItem("ed_stateview", "state panel", A("menu.status_panel", "Status panel"), "list", ["full", "compact", "hidden"], A("menu.shows_the_top_status_on_two_lines_one_li", "The status in two lines, one, or hidden."), A("menu.only_the_top_panel", "The top panel.")),
        mkItem("ed_statecount", "state panel", A("menu.module_counter", "Module counter"), "bool", null, A("menu.shows_how_many_hud_modules_are_on", "How many HUD modules you have active."), onlyMenu),
        mkItem("ed_statepos", "state panel", A("menu.status_position", "Status position"), "list", ["normal", "swap"], A("menu.swaps_the_status_panel_with_the_last_son", "Moves the status and last song."), A("menu.only_the_position_of_those_two_panels", "Those two panels.")),
        mkItem("ed_statetap", "state panel", A("menu.status_tap", "Tap on status"), "list", ["split", "save", "import", "none"], A("menu.what_tapping_the_status_panel_does", "What happens when you tap the status panel."), A("menu.only_this_menu", "Only this menu.")),
        mkItem("ed_importsave", "state panel", A("menu.save_on_reset", "Save on reset"), "bool", null, A("menu.when_resetting_automatically_saves_the_r", "Saves only when you reset, in CBK_Saves_stable.sol."), A("menu.only_resets_hud_options", "The HUD options."))
    ];
}

function getVal(key:String):Dynamic {
    switch (key) {
        case "userEdgesStyle": return prefEdgesStyle; case "userEdgeTint": return prefEdgeTint;
        case "userShowSongName": return prefShowSongName; case "userSongNamePosition": return prefSongNamePosition; case "userSongNameColor": return prefSongNameColor;
        case "userShowVinyl": return prefShowVinyl; case "userDiscType": return prefDiscType; case "userDiscSpeedMode": return prefDiscSpeedMode; case "userDiscTintColor": return prefDiscTintColor;
        case "userSongProgressBar": return prefSongProgressBar; case "userBarPosition": return prefBarPosition; case "userProgressBarColor": return prefProgressBarColor;
        case "userComboCounters25": return prefComboCounters25; case "userComboTextColor": return prefComboTextColor;
        case "userShowErrorMeter": return prefShowErrorMeter; case "userErrorMeterPosition": return prefErrorMeterPosition; case "userErrorMeterPrecision": return prefErrorMeterPrecision;
        case "userCheerCountdown": return prefCheerCountdown; case "userCheerAnimBF": return prefCheerAnimBF; case "userCheerAnimGF": return prefCheerAnimGF; case "userCheerAnimDad": return prefCheerAnimDad;
        case "userShowTime": return prefShowTime; case "userShowDate": return prefShowDate; case "userTimeFormat": return prefTimeFormat; case "userTimePosition": return prefTimePosition; case "userTimezoneColor": return prefTimezoneColor;
        case "userDeviceShowImage": return prefDeviceShowImage; case "userDeviceTintStyle": return prefDeviceTintStyle;
        case "userStrumsCharColors": return prefStrumsCharColors; case "userStrumsExtra": return prefStrumsExtra; case "userStrumsExtraOpacity": return prefStrumsExtraOpacity; case "userStrumsReceptors": return prefStrumsReceptors; case "userStrumsSize": return prefStrumsSize; case "userStrumsModcharts": return prefStrumsModcharts; case "userStrumsModchart": return prefStrumsModchart; case "userStrumsModchartIntensity": return prefStrumsModchartIntensity; case "userStrumsModchartTarget": return prefStrumsModchartTarget; case "userStrumsModchartMode": return prefStrumsModchartMode;
        case "userShowTPS": return prefShowTPS; case "userTPSPosition": return prefTPSPosition; case "userTPSColor": return prefTPSColor;
        case "userShowABotViz": return prefShowABotViz; case "userABotVizIntensity": return prefABotVizIntensity; case "userABotVizRate": return prefABotVizRate; case "userOptShaders": return prefOptShaders; case "userOptHideDad": return prefOptHideDad; case "userOptSlow": return prefOptSlow; case "userOptCleanMemory": return prefOptCleanMemory; case "userOptCleanExit": return prefOptCleanExit; case "userOptLightHud": return prefOptLightHud; case "userOptHideGF": return prefOptHideGF; case "userOptQuiet": return prefOptQuiet; case "userOptTraceCards": return prefOptTraceCards;
        case "enableHealthDrain": return prefEnableHealthDrain; case "intensityDrainage": return fmtFloatOpt(prefIntensityDrainage, intensityDrainageOptions); case "drainageLimit": return fmtFloatOpt(prefDrainageLimit, drainageLimitOptions);
        case "gpPractice": return prefGpPractice; case "gpInstaKill": return prefGpInstaKill; case "gpBotplay": return prefGpBotplay; case "gpSecondChance": return prefGpSecondChance; case "gpDamageTaken": return prefGpDamageTaken; case "gpDifficulty": return prefGpDifficulty; case "userHudStyleOn": return prefHudStyleOn; case "userHudStyle": return prefHudStyle; case "userShowSim": return prefShowSim; case "userSimPosition": return prefSimPosition; case "userSimColor": return prefSimColor; case "userSimSize": return prefSimSize; case "gpNoteSpeed": return prefGpNoteSpeed; case "gpHitWindow": return prefGpHitWindow; case "gpNoSustains": return prefGpNoSustains; case "gpPerfectsOnly": return prefGpPerfectsOnly; case "gpScoreMult": return prefGpScoreMult; case "gpHealEvery50": return prefGpHealEvery50; case "gpHealthCap": return prefGpHealthCap; case "gpRegen": return prefGpRegen; case "gpFreeMisses": return prefGpFreeMisses; case "gpStartHealth": return prefGpStartHealth; case "gpPassiveDrain": return prefGpPassiveDrain; case "gpMissPenalty": return prefGpMissPenalty; case "gpHideNotes": return prefGpHideNotes;
        case "userCamBump": return prefUserCamBump; case "userFlashLights": return prefUserFlashLights; case "userHudOpacity": return prefUserHudOpacity; case "userHideHud": return prefUserHideHud;
        case "ed_lang": return prefLang; case "ed_btnpos": return prefBtnPos; case "ed_hints": return prefShowHints; case "ed_textsize": return prefTextSize; case "ed_panelalpha": return prefPanelAlpha; case "ed_clock": return prefClock; case "ed_secs": return prefClockSecs; case "ed_music": return prefMusic; case "ed_sfx": return prefSfx; case "ed_anim": return prefAnim; case "ed_pvanim": return prefPvAnim;
        case "ed_actpos": return prefActPos; case "ed_actorder": return prefActOrder; case "ed_actsize": return prefActSize; case "ed_stateview": return prefStateView; case "ed_statecount": return prefStateCount; case "ed_statepos": return prefStatePos; case "ed_statetap": return prefStateTap; case "ed_importsave": return prefImportSave;
        default: return null;
    }
}

function setVal(key:String, val:Dynamic, syncCore:Bool):Void {
    var norm:Dynamic = val;
    switch (key) {
        case "userEdgesStyle": prefEdgesStyle = Std.string(val); norm = prefEdgesStyle;
        case "userEdgeTint": prefEdgeTint = Std.string(val); norm = prefEdgeTint;
        case "userShowSongName": prefShowSongName = (val == true); norm = prefShowSongName;
        case "userSongNamePosition": prefSongNamePosition = Std.string(val); norm = prefSongNamePosition;
        case "userSongNameColor": prefSongNameColor = Std.string(val); norm = prefSongNameColor;
        case "userShowVinyl": prefShowVinyl = (val == true); norm = prefShowVinyl;
        case "userDiscType": prefDiscType = Std.string(val); norm = prefDiscType;
        case "userDiscSpeedMode": prefDiscSpeedMode = Std.string(val); norm = prefDiscSpeedMode;
        case "userDiscTintColor": prefDiscTintColor = Std.string(val); norm = prefDiscTintColor;
        case "userSongProgressBar": prefSongProgressBar = (val == true); norm = prefSongProgressBar;
        case "userBarPosition": prefBarPosition = Std.string(val); norm = prefBarPosition;
        case "userProgressBarColor": prefProgressBarColor = Std.string(val); norm = prefProgressBarColor;
        case "userComboCounters25": prefComboCounters25 = (val == true); norm = prefComboCounters25;
        case "userComboTextColor": prefComboTextColor = Std.string(val); norm = prefComboTextColor;
        case "userShowErrorMeter": prefShowErrorMeter = (val == true); norm = prefShowErrorMeter;
        case "userErrorMeterPosition": prefErrorMeterPosition = sanErrorMeterPos(val, "disabled"); norm = prefErrorMeterPosition;
        case "userErrorMeterPrecision": prefErrorMeterPrecision = sanErrorMeterPrec(val, "disabled"); norm = prefErrorMeterPrecision;
        case "userCheerCountdown": prefCheerCountdown = sanYesNo(val); norm = prefCheerCountdown;
        case "userCheerAnimBF": prefCheerAnimBF = sanYesNo(val); norm = prefCheerAnimBF;
        case "userCheerAnimGF": prefCheerAnimGF = sanYesNo(val); norm = prefCheerAnimGF;
        case "userCheerAnimDad": prefCheerAnimDad = sanYesNo(val); norm = prefCheerAnimDad;
        case "userShowTime": prefShowTime = (val == true); norm = prefShowTime;
        case "userShowDate": prefShowDate = (val == true); norm = prefShowDate;
        case "userTimeFormat": prefTimeFormat = Std.string(val); norm = prefTimeFormat;
        case "userTimePosition": prefTimePosition = sanHPos(Std.string(val), "disabled"); norm = prefTimePosition;
        case "userTimezoneColor": prefTimezoneColor = Std.string(val); norm = prefTimezoneColor;
        case "userDeviceShowImage": prefDeviceShowImage = (val == true); norm = prefDeviceShowImage;
        case "userDeviceTintStyle": prefDeviceTintStyle = Std.string(val); norm = prefDeviceTintStyle;
        case "userStrumsCharColors": prefStrumsCharColors = (val == true); norm = prefStrumsCharColors;
        case "userStrumsExtra": prefStrumsExtra = (val == true); norm = prefStrumsExtra;
        case "userStrumsExtraOpacity": prefStrumsExtraOpacity = sanOneOf(val, ["60%", "80%", "40%", "20%"], "60%"); norm = prefStrumsExtraOpacity;
        case "userStrumsReceptors": prefStrumsReceptors = sanOneOf(val, ["disabled", "Dim", "Hidden"], "disabled"); norm = prefStrumsReceptors;
        case "userStrumsSize": prefStrumsSize = sanOneOf(val, ["disabled", "Small", "Tiny"], "disabled"); norm = prefStrumsSize;
        case "userStrumsModcharts": prefStrumsModcharts = (val == true); norm = prefStrumsModcharts;
        case "userStrumsModchart": prefStrumsModchart = mcJoin(mcList(val)); norm = prefStrumsModchart;
        case "userStrumsModchartIntensity": prefStrumsModchartIntensity = sanOneOf(val, ["Normal", "Low", "High"], "Normal"); norm = prefStrumsModchartIntensity;
        case "userStrumsModchartMode": prefStrumsModchartMode = sanOneOf(val, ["Normal", "Beats"], "Normal"); norm = prefStrumsModchartMode;
        case "userStrumsModchartTarget": prefStrumsModchartTarget = sanOneOf(val, ["Both", "Player", "Opponent"], "Both"); norm = prefStrumsModchartTarget;
        case "userShowTPS": prefShowTPS = (val == true); norm = prefShowTPS;
        case "userShowABotViz": prefShowABotViz = (val == true); norm = prefShowABotViz;
        case "userABotVizRate": prefABotVizRate = (val == "30 FPS" || val == "20 FPS" || val == "15 FPS" || val == "10 FPS") ? Std.string(val) : "Normal"; norm = prefABotVizRate;
        case "userABotVizIntensity": prefABotVizIntensity = (val == "50%" || val == "75%" || val == "125%" || val == "150%") ? Std.string(val) : "100%"; norm = prefABotVizIntensity;
        case "userTPSPosition": prefTPSPosition = sanHPos(Std.string(val), "disabled"); norm = prefTPSPosition;
        case "userTPSColor": prefTPSColor = Std.string(val); norm = prefTPSColor;
        case "enableHealthDrain": prefEnableHealthDrain = (val == true); norm = prefEnableHealthDrain;
        case "intensityDrainage": prefIntensityDrainage = sanFloatOpt(val, intensityDrainageOptions, 0.0); norm = fmtFloatOpt(prefIntensityDrainage, intensityDrainageOptions);
        case "drainageLimit": prefDrainageLimit = sanFloatOpt(val, drainageLimitOptions, 0.0); norm = fmtFloatOpt(prefDrainageLimit, drainageLimitOptions);
        case "gpPractice": prefGpPractice = (val == true); norm = prefGpPractice;
        case "gpInstaKill": prefGpInstaKill = (val == true); norm = prefGpInstaKill;
        case "gpBotplay": prefGpBotplay = (val == true); norm = prefGpBotplay;
        case "gpSecondChance": prefGpSecondChance = (val == true); norm = prefGpSecondChance;
        case "gpDamageTaken": prefGpDamageTaken = sanOneOf(val, ["x0.5", "x1.5", "x2", "x3"], "disabled"); norm = prefGpDamageTaken;
        case "userHudStyleOn": prefHudStyleOn = (val == true); norm = prefHudStyleOn;
        case "userHudStyle": prefHudStyle = sanOneOf(val, hudStyles, "Default"); norm = prefHudStyle;
        case "userShowSim": prefShowSim = (val == true); norm = prefShowSim;
        case "userSimPosition": prefSimPosition = sanOneOf(val, ["Left", "Right", "Top-Left", "Top-Right", "Bottom-Left", "Bottom-Right"], "Left"); norm = prefSimPosition;
        case "userSimColor": prefSimColor = Std.string(val); norm = prefSimColor;
        case "userSimSize": prefSimSize = sanOneOf(val, ["small", "large"], "normal"); norm = prefSimSize;
        case "gpDifficulty": prefGpDifficulty = sanOneOf(val, ["very easy", "easy", "hard", "very hard", "extreme"], "disabled"); norm = prefGpDifficulty;
        case "gpNoteSpeed": prefGpNoteSpeed = sanOneOf(val, ["x0.75", "x1.25", "x1.5", "x2"], "disabled"); norm = prefGpNoteSpeed;
        case "gpHitWindow": prefGpHitWindow = sanOneOf(val, ["wide", "strict"], "disabled"); norm = prefGpHitWindow;
        case "gpNoSustains": prefGpNoSustains = (val == true); norm = prefGpNoSustains;
        case "gpPerfectsOnly": prefGpPerfectsOnly = Std.string(val); norm = prefGpPerfectsOnly;
        case "gpScoreMult": prefGpScoreMult = Std.string(val); norm = prefGpScoreMult;
        case "gpHealEvery50": prefGpHealEvery50 = sanHealAmt(val); norm = prefGpHealEvery50;
        case "gpHealthCap": prefGpHealthCap = (val == "75%" || val == "50%" || val == "25%") ? Std.string(val) : "100%"; norm = prefGpHealthCap;
        case "gpRegen": prefGpRegen = sanLevel(val); norm = prefGpRegen;
        case "gpFreeMisses": prefGpFreeMisses = sanFreeMisses(val); norm = prefGpFreeMisses;
        case "gpStartHealth": prefGpStartHealth = sanStartHealth(val); norm = prefGpStartHealth;
        case "gpPassiveDrain": prefGpPassiveDrain = sanLevel(val); norm = prefGpPassiveDrain;
        case "gpMissPenalty": prefGpMissPenalty = sanLevel(val); norm = prefGpMissPenalty;
        case "gpHideNotes": prefGpHideNotes = sanHideNotes(val); norm = prefGpHideNotes;
        case "userCamBump": prefUserCamBump = Std.string(val); norm = prefUserCamBump;
        case "userFlashLights": prefUserFlashLights = Std.string(val); norm = prefUserFlashLights;
        case "userHudOpacity": prefUserHudOpacity = Std.string(val); norm = prefUserHudOpacity;
        case "userHideHud": prefUserHideHud = Std.string(val); norm = prefUserHideHud;
        case "ed_lang": prefLang = Std.string(val); syncCore = false;
        case "ed_btnpos": prefBtnPos = Std.string(val); syncCore = false;
        case "ed_hints": prefShowHints = (val == true); syncCore = false;
        case "ed_textsize": prefTextSize = Std.string(val); syncCore = false;
        case "ed_panelalpha": prefPanelAlpha = Std.string(val); syncCore = false;
        case "ed_clock": prefClock = Std.string(val); syncCore = false;
        case "ed_secs": prefClockSecs = (val == true); syncCore = false;
        case "ed_music": prefMusic = (val == true); syncCore = false;
        case "ed_sfx": prefSfx = (val == true); syncCore = false;
        case "ed_anim": prefAnim = (val == true); syncCore = false;
        case "ed_pvanim": prefPvAnim = (val == true); syncCore = false;
        case "ed_actpos": prefActPos = Std.string(val); syncCore = false;
        case "ed_actorder": prefActOrder = Std.string(val); syncCore = false;
        case "ed_actsize": prefActSize = Std.string(val); syncCore = false;
        case "ed_stateview": prefStateView = Std.string(val); syncCore = false;
        case "ed_statecount": prefStateCount = (val == true); syncCore = false;
        case "ed_statepos": prefStatePos = Std.string(val); syncCore = false;
        case "ed_statetap": prefStateTap = Std.string(val); syncCore = false;
        case "ed_importsave": prefImportSave = (val == true); syncCore = false;
    }
    if (syncCore && key != null && key != "") {
        try { if (cbkSetPreference != null) cbkSetPreference(key, norm, false); } catch(e1:Dynamic) {}
        try { if (cbkRefreshAllModules != null) cbkRefreshAllModules(); } catch(e2:Dynamic) {}
    }
}

function applyEditorPrefs():Void {
    langIdx = (prefLang == "en") ? 1 : ((prefLang == "pt") ? 2 : 0);
    fontMul = (prefTextSize == "small") ? 0.88 : ((prefTextSize == "large") ? 1.15 : 1.0);
    panelAlpha = (prefPanelAlpha == "low") ? 0.6 : ((prefPanelAlpha == "high") ? 1.0 : 0.92);
    lastClockStr = "";
}

function onEditorPrefChanged(key:String):Void {
    applyEditorPrefs();
    if (key == "ed_music") { if (prefMusic) startMenuMusic(); else stopMenuModMusic(); }
    layoutUI(true);
}

function lblVal(it:Dynamic, raw:Dynamic):String {
    if (it == null) return "";
    if (it.type == "bool") return (raw == true || Std.string(raw).toLowerCase() == "true") ? "ON" : "OFF";
    if (raw != null && Std.string(it.key) == mcKey) {
        var l:Array<String> = mcList(raw);
        if (l.length > 2) return l.length + T(A("menu.active", " active"));
        if (l.length == 2) return l.join(" + ");
    }
    return (raw != null) ? valText(Std.string(raw)) : "";
}

function catIsOn(cname:String):Bool {
    switch (cname) {
        case "edges": return !isOffOrDisabled(prefEdgesStyle);
        case "name song": return prefShowSongName; case "disk": return prefShowVinyl; case "progress bar": return prefSongProgressBar;
        case "combos": return prefComboCounters25; case "error meter": return prefShowErrorMeter;
        case "cheer anim": return (prefCheerCountdown == "yes" || prefCheerAnimBF == "yes" || prefCheerAnimGF == "yes" || prefCheerAnimDad == "yes");
        case "date and time": return (prefShowTime || prefShowDate); case "device image": return prefDeviceShowImage;
        case "strums": return (prefStrumsCharColors || prefStrumsExtra || prefStrumsReceptors != "disabled" || prefStrumsSize != "disabled" || prefStrumsModcharts || prefStrumsModchart != "disabled" || prefStrumsModchartIntensity != "Normal" || prefStrumsModchartTarget != "Both" || prefStrumsModchartMode != "Normal"); case "tps": return prefShowTPS; case "abot viz": return prefShowABotViz; case "hud style": return prefHudStyleOn; case "simulated run": return prefShowSim; case "health drain": return prefEnableHealthDrain;
        case "modifiers": return catHasChanges(cname); case "camera": return catHasChanges(cname);
        default: return false;
    }
}

function countActive():Int {
    var n:Int = 0;
    for (i in firstHud...(firstHud + hudCats)) if (catIsOn(catKeys[i])) n++;
    return n;
}

function itemIsDefault(it:Dynamic):Bool {
    if (it == null || it.def == null) return true;
    var v:Dynamic = getVal(Std.string(it.key));
    return (it.type == "bool") ? ((v == true) == (it.def == true)) : (Std.string(v) == Std.string(it.def));
}

function catHasChanges(cname:String):Bool {
    for (x in allItems) if (x.cat == cname && !itemIsDefault(x)) return true;
    return false;
}


// ============================================================================
// COMPATIBILIDAD ENTRE OPCIONES (todas las categorias)
// Regla: la opcion que acabas de cambiar GANA; las incompatibles se apagan solas.
// Lo apagado se recuerda y vuelve cuando desaparece el conflicto (solo durante la sesion del menu).
// ============================================================================
var compatRules:Array<Dynamic> = [];

function initCompat():Void {
    var hudVisual:Array<String> = ["userEdgesStyle", "userShowSongName", "userShowVinyl", "userSongProgressBar", "userComboCounters25", "userShowErrorMeter", "userShowTime", "userShowDate", "userDeviceShowImage", "userShowTPS", "userShowABotViz"];
    compatRules = [
        {a: ["gpPractice"], b: ["gpInstaKill", "gpPerfectsOnly", "gpPassiveDrain", "gpMissPenalty", "enableHealthDrain", "gpSecondChance", "gpDamageTaken"], lock: true},
        {a: ["gpBotplay"], b: ["gpInstaKill", "gpPerfectsOnly", "gpPassiveDrain", "gpMissPenalty", "gpFreeMisses", "userShowErrorMeter", "gpSecondChance", "gpDamageTaken", "gpHitWindow", "gpDifficulty"], lock: true},
        {a: ["gpInstaKill"], b: ["gpFreeMisses", "gpMissPenalty", "gpSecondChance", "gpDamageTaken"], lock: true},
        {a: ["gpPerfectsOnly"], b: ["gpHealEvery50", "gpRegen"], lock: true},
        {a: ["gpRegen"], b: ["gpPassiveDrain"], lock: true},
        // Ocultar HUD NO bloquea: al activarlo se apagan solos los elementos visibles y vuelven al desactivarlo.
        {a: ["userHideHud"], b: hudVisual, lock: false}
    ];
}

function compatItem(key:String):Dynamic {
    for (it in allItems) if (Std.string(it.key) == key) return it;
    return null;
}

function compatOn(key:String):Bool {
    var it:Dynamic = compatItem(key);
    return (it != null && isItemOn(it));
}

function compatAnyOn(keys:Array<String>):Bool {
    for (k in keys) if (compatOn(k)) return true;
    return false;
}

function compatHasAny(keys:Array<String>, cs:Array<String>):Bool {
    if (cs == null) return false;
    for (k in cs) if (keys.indexOf(k) >= 0) return true;
    return false;
}

function compatLabel(key:String):String {
    var it:Dynamic = compatItem(key);
    return (it != null) ? T(it.label) : key;
}

function compatLabels(keys:Array<String>):String {
    var names:Array<String> = [];
    for (k in keys) { var n:String = compatLabel(k); if (names.indexOf(n) < 0) names.push(n); }
    var extra:Int = names.length - 3;
    var out:String = names.slice(0, 3).join(", ");
    if (extra > 0) out += " +" + extra;
    return out;
}

function compatDefaultFor(it:Dynamic):Dynamic {
    if (it == null) return null;
    if (it.def != null) return it.def;
    if (it.type == "bool") return false;
    if (it.options != null && it.options.length > 0) return it.options[0];
    return null;
}

function compatChangedSet(k:String):Array<String> {
    switch (k) {
        case "userSongNamePosition": return ["userShowSongName", "userShowVinyl"];
        case "userTimePosition": return ["userShowTime", "userShowDate"];
        case "userTPSPosition": return ["userShowTPS"];
        default: return [k];
    }
}

// Elementos de la HUD que ocupan un hueco de la pantalla (para detectar choques de posicion).
// Posiciones reales de los modulos: nombre de cancion + disco (arriba o abajo, comparten sitio),
// hora/fecha y TPS (abajo; el TPS va 50 px mas arriba que la hora) e icono del dispositivo (abajo a la izquierda).
// La barra de progreso va pegada al borde y no choca con nada.
function compatSlots():Array<Dynamic> {
    var out:Array<Dynamic> = [];
    var sk:Array<String> = [];
    if (prefShowSongName) sk.push("userShowSongName");
    if (prefShowVinyl) sk.push("userShowVinyl");
    if (sk.length > 0) {
        var sp:String = isOffOrDisabled(prefSongNamePosition) ? "Top-Left" : Std.string(prefSongNamePosition);
        out.push({id: "song", keys: sk, slot: sp, disk: prefShowVinyl});
    }
    if (prefShowTime || prefShowDate) {
        var tp:String = isOffOrDisabled(prefTimePosition) ? "Center" : Std.string(prefTimePosition);
        var tk:Array<String> = [];
        if (prefShowTime) tk.push("userShowTime");
        if (prefShowDate) tk.push("userShowDate");
        out.push({id: "time", keys: tk, slot: "Bottom-" + tp});
    }
    if (prefShowTPS) {
        var pp:String = isOffOrDisabled(prefTPSPosition) ? "Left" : Std.string(prefTPSPosition);
        out.push({id: "tps", keys: ["userShowTPS"], slot: "Bottom-" + pp});
    }
    if (prefDeviceShowImage) out.push({id: "device", keys: ["userDeviceShowImage"], slot: "Bottom-Left"});
    if (prefShowABotViz) out.push({id: "abot", keys: ["userShowABotViz"], slot: "Bottom-Center"});
    return out;
}

// Pares de elementos que comparten fila pero no se pisan.
function compatSlotsCoexist(x:Dynamic, y:Dynamic):Bool {
    var a:String = Std.string(x.id);
    var b:String = Std.string(y.id);
    if ((a == "time" && b == "tps") || (a == "tps" && b == "time")) return true;       // el TPS va una linea mas arriba
    if ((a == "device" && b == "tps") || (a == "tps" && b == "device")) return true;   // el TPS queda sobre el icono
    if ((a == "abot" && b == "tps") || (a == "tps" && b == "abot")) return true;       // el TPS queda justo encima del A-Bot
    if (a == "tps" && b == "song" && y.disk != true) return true;                      // el TPS solo choca con el disco
    if (a == "song" && b == "tps" && x.disk != true) return true;
    return false;
}

function compatPairs():Array<Dynamic> {
    var out:Array<Dynamic> = [];
    for (r in compatRules) out.push(r);
    var s:Array<Dynamic> = compatSlots();
    for (i in 0...s.length) {
        for (j in (i + 1)...s.length) {
            if (s[i].slot != s[j].slot) continue;
            if (compatSlotsCoexist(s[i], s[j])) continue;
            out.push({a: s[i].keys, b: s[j].keys});
        }
    }
    // vida inicial mayor que el limite de vida
    if (prefGpStartHealth != "default" && prefGpHealthCap != "100%") {
        var sp:Float = Std.parseFloat(prefGpStartHealth);
        var cp:Float = Std.parseFloat(prefGpHealthCap);
        if (!Math.isNaN(sp) && !Math.isNaN(cp) && sp > cp) out.push({a: ["gpHealthCap"], b: ["gpStartHealth"]});
    }
    return out;
}

function compatFirstOn(keys:Array<String>, cs:Array<String>):String {
    if (cs != null) for (k in cs) if (keys.indexOf(k) >= 0 && compatOn(k)) return k;
    for (k in keys) if (compatOn(k)) return k;
    return keys[0];
}

function compatSaveOff(key:String, cause:String):Void {
    for (s in compatSaved) {
        if (s.key == key) { s.val = getVal(key); s.cause = cause; return; }
    }
    compatSaved.push({key: key, val: getVal(key), cause: cause});
}

// Apaga lo incompatible. cs = opciones que acaba de cambiar el usuario (null al cargar/importar).
function compatEnforce(cs:Array<String>):Array<Dynamic> {
    var offs:Array<Dynamic> = [];
    var guard:Int = 0;
    var again:Bool = true;
    while (again && guard < 16) {
        again = false; guard++;
        for (p in compatPairs()) {
            if (!compatAnyOn(p.a) || !compatAnyOn(p.b)) continue;
            var inA:Bool = compatHasAny(p.a, cs);
            var inB:Bool = compatHasAny(p.b, cs);
            var loseA:Bool = (inB && !inA);
            var victims:Array<String> = loseA ? p.a : p.b;
            var cause:String = compatFirstOn(loseA ? p.b : p.a, cs);
            for (v in victims) {
                if (!compatOn(v)) continue;
                compatSaveOff(v, cause);
                setVal(v, compatDefaultFor(compatItem(v)), true);
                offs.push({key: v, cause: cause});
                again = true;
            }
            if (again) break;
        }
    }
    return offs;
}

function compatKeyHasConflict(k:String):Bool {
    for (p in compatPairs()) {
        if (!compatAnyOn(p.a) || !compatAnyOn(p.b)) continue;
        if (p.a.indexOf(k) >= 0 || p.b.indexOf(k) >= 0) return true;
    }
    return false;
}


function compatToggleForKey(key:String):String {
    switch (key) {
        case "userEdgeTint": return "userEdgesStyle";
        case "userSongNamePosition", "userSongNameColor": return "userShowSongName";
        case "userDiscType", "userDiscSpeedMode", "userDiscTintColor": return "userShowVinyl";
        case "userBarPosition", "userProgressBarColor": return "userSongProgressBar";
        case "userComboTextColor": return "userComboCounters25";
        case "userErrorMeterPosition", "userErrorMeterPrecision": return "userShowErrorMeter";
        case "userStrumsExtraOpacity": return "userStrumsExtra"; case "userStrumsModchart": return "userStrumsModcharts"; case "userStrumsModchartIntensity": return "userStrumsModcharts"; case "userStrumsModchartTarget": return "userStrumsModcharts"; case "userStrumsModchartMode": return "userStrumsModcharts";
        case "userTimeFormat", "userTimePosition", "userTimezoneColor": return "userShowTime";
        case "userDeviceTintStyle": return "userDeviceShowImage";
        case "userTPSPosition", "userTPSColor": return "userShowTPS";
        case "userABotVizIntensity", "userABotVizRate": return "userShowABotViz";
        case "userHudStyle": return "userHudStyleOn";
        case "intensityDrainage", "drainageLimit": return "enableHealthDrain";
        default: return "";
    }
}

// Devuelve la clave de la opcion que bloquea a "key" ("" si esta libre).
// Bloqueo = la opcion esta apagada y hay una incompatible ENCENDIDA (reglas con lock:true),
// o depende de un interruptor padre apagado. Para usarla hay que apagar primero la que la bloquea.
function compatBlockedBy(key:String):String {
    if (key == null || key == "") return "";
    var parentToggle:String = compatToggleForKey(key);
    if (parentToggle != "" && !compatOn(parentToggle)) {
        if (!(key == "userTimeFormat" || key == "userTimePosition" || key == "userTimezoneColor") || !prefShowDate) {
            return parentToggle;
        }
    }
    if (compatOn(key)) return "";
    for (r in compatRules) {
        if (r.lock != true) continue;
        if (r.a.indexOf(key) >= 0 && compatAnyOn(r.b)) return compatFirstOn(r.b, null);
        if (r.b.indexOf(key) >= 0 && compatAnyOn(r.a)) return compatFirstOn(r.a, null);
    }
    return "";
}

// Opciones apagadas que "key" (encendida) esta bloqueando ahora mismo.
function compatBlocksList(key:String):String {
    if (!compatOn(key)) return "";
    var keys:Array<String> = [];
    for (r in compatRules) {
        if (r.lock != true) continue;
        var side:Array<String> = null;
        if (r.a.indexOf(key) >= 0) side = r.b;
        else if (r.b.indexOf(key) >= 0) side = r.a;
        if (side == null) continue;
        for (k in side) if (!compatOn(k) && keys.indexOf(k) < 0) keys.push(k);
    }
    return (keys.length > 0) ? compatLabels(keys) : "";
}

// Bloqueo por valor: vida inicial y limite de vida no pueden contradecirse.
// Devuelve la clave que impide elegir "val" para "key" ("" si se puede).
function compatValueBlock(key:String, val:Dynamic):String {
    var v:String = Std.string(val);
    if (key == "gpStartHealth" && v != "default" && prefGpHealthCap != "100%") {
        var sp:Float = Std.parseFloat(v); var cp:Float = Std.parseFloat(Std.string(prefGpHealthCap));
        if (!Math.isNaN(sp) && !Math.isNaN(cp) && sp > cp) return "gpHealthCap";
    }
    if (key == "gpHealthCap" && v != "100%" && prefGpStartHealth != "default") {
        var sp2:Float = Std.parseFloat(Std.string(prefGpStartHealth)); var cp2:Float = Std.parseFloat(v);
        if (!Math.isNaN(sp2) && !Math.isNaN(cp2) && sp2 > cp2) return "gpStartHealth";
    }
    return "";
}

function isItemLocked(it:Dynamic):Bool {
    if (it == null || it.type == "cat") return false;
    return compatBlockedBy(Std.string(it.key)) != "";
}

// Devuelve lo apagado cuando ya no hay conflicto.
function compatRestore():Array<String> {
    var back:Array<String> = [];
    var i:Int = compatSaved.length - 1;
    while (i >= 0) {
        var s:Dynamic = compatSaved[i];
        var k:String = Std.string(s.key);
        var prev:Dynamic = getVal(k);
        setVal(k, s.val, false);
        if (compatKeyHasConflict(k)) setVal(k, prev, false);
        else { compatSaved.splice(i, 1); back.push(k); setVal(k, s.val, true); }
        i--;
    }
    return back;
}

// El usuario tocó una opcion: olvida lo que se habia apagado de ella (o la devuelve si cambió su posicion).
function compatForget(k:String, cs:Array<String>):Void {
    var i:Int = compatSaved.length - 1;
    while (i >= 0) {
        var s:Dynamic = compatSaved[i];
        if (s.key == k) compatSaved.splice(i, 1);
        else if (cs.indexOf(Std.string(s.key)) >= 0) { setVal(Std.string(s.key), s.val, true); compatSaved.splice(i, 1); }
        i--;
    }
}

// Se llama tras cada cambio del usuario.
function compatAfterChange(k:String):Void {
    var cs:Array<String> = compatChangedSet(k);
    compatForget(k, cs);
    compatEnforce(cs);
    compatRestore();
}

// Revision de TODAS las preferencias: valores validos + incompatibilidades.
function reviewAllPrefs():Dynamic {
    var total:Int = 0;
    var fixed:Int = 0;
    for (it in allItems) {
        if (it.type == "cat") continue;
        total++;
        var k:String = Std.string(it.key);
        if (it.type == "bool" || it.options == null || k == "intensityDrainage" || k == "drainageLimit" || k == mcKey) continue;
        if (it.options.indexOf(Std.string(getVal(k))) < 0) { setVal(k, compatDefaultFor(it), false); fixed++; }
    }
    var offs:Array<Dynamic> = compatEnforce(null);
    return {total: total, fixed: fixed, offs: offs};
}

function isItemOn(it:Dynamic):Bool {
    if (it == null) return false;
    if (it.type == "cat") return catIsOn(catKeys[it.target]);
    if (it.def != null) return !itemIsDefault(it);
    var v:Dynamic = getVal(Std.string(it.key));
    return (it.type == "bool") ? (v == true) : !isOffOrDisabled(v);
}

function buildCatLines(cname:String):String {
    var out:Array<String> = [];
    for (x in allItems) if (x.cat == cname) out.push(T(x.label) + ": " + lblVal(x, getVal(Std.string(x.key))));
    return out.join("\n");
}

function curItem():Dynamic { return (optIdx >= 0 && optIdx < items.length) ? items[optIdx] : null; }

function loadCategoryItems(idx:Int):Void {
    items = [];
    if (idx == 0) {
        for (i in firstHud...(firstHud + hudCats)) items.push({key: "", cat: "status", label: catLabels[i], type: "cat", options: null, desc: catDescs[i], affects: catAffects[i], target: i, def: null});
    } else {
        var cname:String = catKeys[idx];
        for (it in allItems) if (it.cat == cname) items.push(it);
    }
    optIdx = 0; listScrollTarget = 0.0; listScroll = 0.0;
}

function selectCategory(idx:Int):Void {
    if (catKeys.length == 0) return;
    if ((idx + catKeys.length) % catKeys.length == catIdx) { refreshView(); return; }
    var dir:Int = (idx < catIdx) ? -1 : 1;
    catIdx = (idx + catKeys.length) % catKeys.length;
    loadCategoryItems(catIdx); followCatScroll(); triggerCategoryTransition(dir); playSfx("scroll"); refreshView();
}

function moveOption(d:Int):Void {
    if (items.length == 0) return;
    optIdx = (optIdx + d + items.length) % items.length;
    followListScroll(); triggerPulseAnim(); playSfx("scroll"); refreshView();
}

function applyOptionChoice(rawChoice:Dynamic):Void {
    var it:Dynamic = curItem();
    if (it == null || it.type == "cat") return;
    if (isItemLocked(it)) return;
    var k:String = Std.string(it.key);
    if (k == mcKey) rawChoice = mcToggle(Std.string(rawChoice));
    var vb:String = compatValueBlock(k, rawChoice);
    if (vb != "") return;
    if (k != mcKey && Std.string(getVal(k)) == Std.string(rawChoice)) return;   // ya estaba elegido
    var wasDefault:Bool = itemIsDefault(it);
    setVal(k, rawChoice, true);
    hasUnsavedChanges = true;
    compatAfterChange(k);
    triggerValueTransition(); triggerStateTransition(); playSfx("scroll");

    if (cbkAutoSaveSolOnChange) { cbkSavePending = true; cbkSaveDebounce = cbkSaveDebounceDelay; }

    if (isMenuCat(it.cat)) onEditorPrefChanged(k);
    else refreshView();
}

function stepOption(dir:Int):Void {
    var it:Dynamic = curItem();
    if (it == null) return;
    if (it.type == "cat") { if (dir > 0) selectCategory(it.target); return; }
    if (isItemLocked(it)) return;
    var current:Dynamic = getVal(Std.string(it.key));
    if (Std.string(it.key) == mcKey) {   // flechas: mover el cursor (ESPACIO marca o quita)
        var total:Int = it.options.length;
        mcCursor = (mcCursor < 0) ? 0 : (mcCursor + dir + total) % total;
        playSfx("scroll"); refreshView(); return;
    }
    if (it.type == "bool") applyOptionChoice(!(current == true));
    else if (it.options != null && it.options.length > 0) {
        var idx:Int = it.options.indexOf(Std.string(current));
        if (idx < 0) idx = 0;
        var nOpt:Int = it.options.length;
        var stepK:String = Std.string(it.key);
        var j:Int = idx; var tries:Int = 0; var pick:Dynamic = null; var firstCause:String = "";
        while (tries < nOpt) {
            j = (j + dir + nOpt) % nOpt; tries++;
            var cz:String = compatValueBlock(stepK, it.options[j]);
            if (cz == "") { pick = it.options[j]; break; }
            if (firstCause == "") firstCause = cz;
        }
        if (pick == null) return;
        applyOptionChoice(pick);
    }
}

function flushPendingSave():Void {
    if (!cbkSavePending) return;
    cbkSavePending = false;
    var ok:Bool = savePrefs(true);
    if (!ok && lastSaveError != "") trace("[CBKModMenu] .sol: " + lastSaveError);
    refreshSaveVisuals();
}

function triggerSave():Void {
    if (exiting) return;
    if (guardaT < 0.0) guardaAbrir();
}

function exitMenu():Void {
    if (exiting) return;
    exiting = true; setReturnToHudFlag(false);
    if (hasUnsavedChanges) savePrefs(true);
    playSfx("cancel"); stopMenuModMusic(); restoreFreakyMenuMusic();
    salidaMenuT = prefAnim ? salidaMenuDur : 0.0;   // se desvanece igual que entro
}

function salidaMenuUpdate(dt:Float):Void {
    salidaMenuT -= dt;
    var a:Float = easeSmooth(salidaMenuT / salidaMenuDur);
    for (c in FlxG.cameras.list) c.alpha = a;
    if (salidaMenuT > 0.0) return;
    salidaMenuT = -1.0;
    try { FlxG.switchState(() -> new funkin.states.MainMenuState()); }
    catch(e:Dynamic) { try { FlxG.resetState(); } catch(e2:Dynamic) {} }
}

function doAction(id:String):Void {
    triggerButtonPressAnim(id);
    switch (id) {
        case "save": triggerSave(); case "import": resetConfig(); case "exit": exitMenu();
    }
}

// ============================================================================
// 10. VISTA
// ============================================================================
function defaultHint():String {
    if (!prefShowHints) return "";
    if (isMobile) return T(A("menu.tap_a_category_option_and_value_swipe_li", "Tap a category, an option and a value. Swipe the lists. The .sol updates on every change."));
    return T(A("menu.a_d_category_w_s_option_left_right_value", "A/D category  |  W/S option  |  Left/Right value  |  Wheel: scroll  |  R reset  |  ENTER save  |  ESC exit"));
}


function refreshLastSongPanel():Void {
    if (lastTxt == null || pLast == null) return;
    var ls:String = (lastPlayedSong != "") ? lastPlayedSong : T(A("menu.none", "none"));
    var maxCh:Int = Std.int(Math.max(6.0, (pLast.w - 10.0 * ui) / (fsz(14) * 0.56)));
    if (ls.length > maxCh) ls = ls.substr(0, maxCh - 3) + "...";
    fitTxt(lastTxt, T(A("menu.last_song", "LAST SONG")) + "\n" + ls, fsz(14), C_TEXT, FlxTextAlign.CENTER, pLast.w - 8.0 * ui, pLast.h - 6.0 * ui);
    registerTextIntro(lastTxt, 5, 0.0, 8.0, 1.0);
}

function refreshBottom():Void {
    if (botTxt == null || pBot == null) return;
    fitTxt(botTxt, defaultHint(), fsz(13), C_MUTED, FlxTextAlign.LEFT, Math.max(20.0, botTxt.fieldWidth), pBot.h - 4.0);
    botTxt.x = pBot.x + 10.0 * ui;
    registerTextIntro(botTxt, 24, 0.0, 8.0, 1.0);
}

function refreshStateCells():Void {
    if (stateTxt == null || pState == null) return;
    var st:String = T(A("menu.synced", "Synced")); var col:Int = accent;
    if (savedFlashTimer > 0.0) { st = T(A("menu.saved", "Saved")); col = accent; }
    else if (hasUnsavedChanges) { st = T(A("menu.unsaved", "Unsaved")); col = lerpColorARGB(accent, C_PANEL, 0.35); }
    var cnt:String = prefStateCount ? ("  " + Std.string(countActive()) + "/" + Std.string(hudCats)) : "";
    var s:String = (prefStateView == "compact") ? (st + cnt) : ((prefStateView != "hidden") ? (T(A("menu.mod_status", "MOD STATUS")) + "\n" + st + cnt) : "");
    var key:String = s + Std.string(col);
    if (key == lastStateKey) return;
    lastStateKey = key;
    fitTxt(stateTxt, s, fsz(14), col, FlxTextAlign.CENTER, Math.max(20.0, pState.w - 10.0 * ui), pState.h - 6.0 * ui);
    stateTxt.x = pState.x + 4.0 * ui;
    registerTextIntro(stateTxt, 4, 0.0, 8.0, 1.0);
}

function layoutChips(it:Dynamic):Void {
    chipOpts = [];
    if (it != null && it.type != "cat") chipOpts = (it.type == "bool") ? [true, false] : ((it.options != null) ? it.options : []);
    var n:Int = Std.int(Math.min(chipOpts.length, chips.length));
    var maxLen:Int = 1;
    for (i in 0...n) { var l:Int = lblVal(it, chipOpts[i]).length; if (l > maxLen) maxLen = l; }
    var cols:Int = (maxLen <= 6) ? 4 : ((maxLen <= 14) ? 3 : 2);
    if (n < cols) cols = Std.int(Math.max(1, n));
    var rows:Int = (n > 0) ? Std.int(Math.ceil(n / cols)) : 1;
    var gap:Float = Math.max(4.0, 6.0 * ui);
    var cw:Float = (optAreaW - gap * (cols - 1)) / cols;
    var ch:Float = Math.min(54.0 * ui, (optAreaH - gap * (rows - 1)) / rows);
    var curStr:String = (it != null && it.type != "cat") ? Std.string(getVal(Std.string(it.key))) : "";
    var locked:Bool = isItemLocked(it);
    for (i in 0...chips.length) {
        var c:Dynamic = chips[i];
        if (i >= n) { c.bg.visible = false; c.txt.visible = false; continue; }
        var cx:Float = optAreaX + (i % cols) * (cw + gap); var cy:Float = optAreaY + Std.int(Math.floor(i / cols)) * (ch + gap);
        c.x = cx; c.y = cy; c.w = cw; c.h = ch; c.val = chipOpts[i];
        var isSel:Bool = (Std.string(chipOpts[i]) == curStr);
        var chipLocked:Bool = locked || (it != null && it.type != "cat" && compatValueBlock(Std.string(it.key), chipOpts[i]) != "");
        var bgCol:Int = chipLocked ? C_CHIP_LOCKED : (isSel ? C_PANEL_ACTIVE_FILL : C_ROW);
        var txtCol:Int = chipLocked ? C_TEXT_LOCKED : (isSel ? accent : C_TEXT);
        var label:String = lblVal(it, chipOpts[i]);
        if (it != null && Std.string(it.key) == mcKey) {
            var mi:Int = mcNames.indexOf(Std.string(chipOpts[i]));
            if (mi >= 0) isSel = (mcList(curStr).indexOf(mcNames[mi]) >= 0);
            if (!chipLocked) {   // "disabled" (mi < 0) siempre en rojo
                bgCol = (mi >= 0 && isSel) ? mcOnCol : mcOffCol;
                txtCol = 0xFFFFFFFF;
            }
            if (i == mcCursor && activeSection == "opts") label = "> " + label + " <";
        }
        boxAt(c.bg, cx, cy, cw, ch, bgCol, chipLocked ? 0.55 : 0.95); c.bg.visible = true;
        var sz:Int = fsz(17); if (Math.abs(c.txt.fieldWidth - (cw - 8.0)) > 0.5) c.txt.fieldWidth = cw - 8.0;
        fitTxt(c.txt, label, sz, txtCol, FlxTextAlign.CENTER, cw - 10.0, ch - 4.0);
        c.txt.setPosition(cx + 4.0, cy + (ch - sz * 1.25) * 0.5); c.txt.visible = true;
        registerTextIntro(c.txt, 18 + (i % 6), 0.0, 8.0, 1.0);
    }
}

// images/mobile controls/virtualpad/<nombre>.png (2 cuadros: normal | presionado)
function applyPad(b:Dynamic):Bool {
    var name:String = (b.id == "save") ? "a" : ((b.id == "exit") ? "b" : "r");
    var g:Dynamic = resolveImageAsset("mobile controls/virtualpad/" + name);
    if (g == null || b.icon == null) return false;
    b.icon.loadGraphic(g, true, Std.int(g.width / 2), Std.int(g.height));
    var k:Float = Math.min((b.w - 8.0 * ui) / b.icon.frameWidth, (b.h - 8.0 * ui) / b.icon.frameHeight);
    b.icon.scale.set(k, k);
    b.icon.updateHitbox();
    b.icon.color = 0xFFFFFFFF;
    b.icon.visible = true;
    return true;
}

function layoutButtons(rightX:Float, y:Float, rightW:Float, h:Float, pad:Float, g:Float):Void {
    ensureSpriteSheetsLoaded();
    placePanel(pBtns, rightX, y, rightW, h);
    var gx:Float = rightX + pad; var gw:Float = rightW - pad * 2.0;
    var bw:Float = (gw - g * 2.0) / 3.0; var bhh:Float = h - pad * 2.0;
    for (i in 0...btns.length) {
        var b:Dynamic = btns[i];
        b.x = gx + i * (bw + g); b.y = y + pad; b.w = bw; b.h = bhh;
        boxAt(b.bg, b.x, b.y, b.w, b.h, C_BG, 0.95); b.bg.visible = true;
        var bcol:Int = (b.id == "exit") ? C_MUTED : accent;
        b.pad = applyPad(b);
        var hasSpr:Bool = b.pad || (b.icon != null) && applyAtlasSubTexture(b.icon, cachedMobileFrames, getButtonSubTexture(b.id), b.w - 8.0 * ui, b.h - 8.0 * ui, bcol, 1.0);
        if (hasSpr) { b.baseScale = b.icon.scale.x; b.icon.setPosition(b.x + (b.w - b.icon.width) * 0.5, b.y + (b.h - b.icon.height) * 0.5); }
        else if (b.icon != null) b.icon.visible = false;
        if (b.pad) b.bg.alpha = 0.0;   // sigue "visible" para recibir el toque
        b.txt.visible = !hasSpr;
        if (!hasSpr) {
            var bsz:Int = fsz(15); b.txt.fieldWidth = b.w - 6.0;
            fitTxt(b.txt, T(b.label), bsz, bcol, FlxTextAlign.CENTER, b.w - 10.0, b.h - 4.0);
            b.txt.setPosition(b.x + 3.0, b.y + (bhh - bsz * 1.25) * 0.5);
            registerTextIntro(b.txt, 21 + i, 8.0, 6.0, 1.0);
        }
    }
    recolorMobileButtons();
}

function refreshView():Void {
    rowsForceFull = 3; busySettle = 3; motionSettle = 3;
    try {
        if (pCats == null || pList == null) return;
        var it:Dynamic = curItem(); var statusMode:Bool = (catIdx == 0);
        setPanelFocus(pCats, activeSection == "cats"); setPanelFocus(pList, activeSection == "list");
        setPanelFocus(pOpts, activeSection == "opts"); setPanelFocus(pDesc, activeSection == "desc");

        for (i in 0...catRows.length) {
            var r:Dynamic = catRows[i]; var isCur:Bool = (i == catIdx);
            r.bg.color = isCur ? C_ROW_SEL : C_ROW;
            r.dot.color = catDotColor(i);
            fitTxt(r.txt, T(catLabels[i]), r.sz, isCur ? accent : C_TEXT, FlxTextAlign.LEFT, r.txt.fieldWidth, 0.0);
        }
        for (i in 0...listRows.length) {
            var lr:Dynamic = listRows[i];
            if (i >= items.length) { lr.bg.visible = false; lr.dot.visible = false; lr.txt.visible = false; continue; }
            var li:Dynamic = items[i]; var isSel:Bool = (i == optIdx); var locked:Bool = isItemLocked(li);
            lr.bg.visible = true; lr.dot.visible = true; lr.txt.visible = true;
            lr.bg.color = locked ? C_ROW_LOCKED : (isSel ? C_ROW_SEL : C_ROW);
            lr.dot.color = locked ? 0xFF334155 : (isItemOn(li) ? accent : C_PANEL);
            fitTxt(lr.txt, T(li.label), lr.sz, locked ? C_TEXT_LOCKED : (isSel ? accent : C_TEXT), FlxTextAlign.LEFT, lr.txt.fieldWidth, 0.0);
        }

        if (it == null) { optsTitleTxt.text = ""; optsSubTxt.text = ""; optsBodyTxt.visible = false; layoutChips(null); }
        else if (statusMode) {
            var onTxt:String = isItemOn(it) ? T(A("menu.module_on", "Module ON")) : T(A("menu.module_off", "Module OFF"));
            fitTxt(optsTitleTxt, T(catFull[it.target]), fsz(26), accent, FlxTextAlign.LEFT, optAreaW, 0.0);
            fitTxt(optsSubTxt, onTxt + "   |   " + T(A("menu.modules", "Modules: ")) + Std.string(countActive()) + "/" + Std.string(hudCats) + " " + T(A("menu.active_2", "active")), fsz(16), isItemOn(it) ? accent : C_MUTED, FlxTextAlign.LEFT, optAreaW, 0.0);
            setTxtIf(optsBodyTxt, buildCatLines(catKeys[it.target]) + "\n\n" + T(A("menu.tap_the_row_again_or_space_right_to_edit", "Tap the row again (or SPACE / Right) to edit this module.")));
            fitWrapTxt(optsBodyTxt, optsBodyTxt.text, fsz(18), C_TEXT, FlxTextAlign.LEFT, optAreaW, optBodyMaxH); optsBodyTxt.visible = true;
            registerTextIntro(optsTitleTxt, 16, 0.0, 10.0, 1.0); registerTextIntro(optsSubTxt, 17, 0.0, 8.0, 1.0); registerTextIntro(optsBodyTxt, 18, 0.0, 10.0, 1.0);
            layoutChips(null);
        } else {
            var lockedCur:Bool = isItemLocked(it);
            var subStr:String = T(A("menu.current_value", "Current value: ")) + lblVal(it, getVal(Std.string(it.key)));
            if (lockedCur) {
                var cause:String = compatLabel(compatBlockedBy(Std.string(it.key)));
                subStr += "  [" + T(A("menu.locked", "Blocked: ")) + cause + "]";
            } else if (it.type != "cat") {
                var blocks:String = compatBlocksList(Std.string(it.key));
                if (blocks != "") subStr += "  [" + T(A("menu.blocks", "Blocks: ")) + blocks + "]";
            }
            fitTxt(optsTitleTxt, T(it.label), fsz(26), lockedCur ? C_TEXT_LOCKED : accent, FlxTextAlign.LEFT, optAreaW, 0.0);
            fitTxt(optsSubTxt, subStr, fsz(16), lockedCur ? C_TEXT_LOCKED : accent, FlxTextAlign.LEFT, optAreaW, 0.0);
            optsBodyTxt.visible = false;
            registerTextIntro(optsTitleTxt, 16, 0.0, 10.0, 1.0); registerTextIntro(optsSubTxt, 17, 0.0, 8.0, 1.0);
            layoutChips(it);
        }

        for (a in actBtns) {
            a.bg.visible = statusMode; a.txt.visible = statusMode;
            a.bg.color = (a.id == "save") ? (hasUnsavedChanges ? lerpColorARGB(C_PANEL, accent, 0.35) : C_BG) : lerpColorARGB(C_PANEL, C_BG, 0.25);
            registerTextIntro(a.txt, 20, 0.0, 8.0, 1.0);
        }

        if (it != null) {
            fitTxt(descHeadTxt, (it.type == "cat") ? T(catFull[it.target]) : T(it.label), fsz(21), accent, FlxTextAlign.LEFT, descHeadTxt.fieldWidth, 0.0);
            setTxtIf(descBodyTxt, descText(it));
        } else { descHeadTxt.text = ""; descBodyTxt.text = ""; }
        fitWrapTxt(descBodyTxt, descBodyTxt.text, fsz(isMobile ? 14 : 15), C_MUTED, FlxTextAlign.LEFT, descBodyW, descBodyMaxH);
        registerTextIntro(descHeadTxt, 19, 8.0, 8.0, 1.0); registerTextIntro(descBodyTxt, 20, 8.0, 10.0, 1.0);

        recolorMobileButtons();

        refreshLastSongPanel();
        applyStaticPanelColors();
        lastStateKey = ""; refreshStateCells(); refreshBottom();
        updateScrollRowsAll(0.0, 1.0, 1.0, 0.0, 1.0); applyAllTextIntros();
    } catch(e:Dynamic) {}
}

// ---- Paneles que se estiran para llenar los huecos ----
var wideK:Float = 0.0;   // opciones hacia la derecha
var tallK:Float = 0.0;   // descripción hacia abajo
var popCat:Int = -1;

function metaAncha():Float { return (catIdx < firstHud) ? 1.0 : 0.0; }
function metaAlta():Float {
    var c:String = catKeys[catIdx];
    return (c == "modifiers" || c == "camera" || c == "strums" || c == "simulated run") ? 1.0 : 0.0;
}

var animT:Float = 1.0;                 // 1 = sin animación en curso
var animLista:Array<Dynamic> = [];      // paneles que se están estirando

// El menú se acomoda UNA sola vez; después solo se estiran los fondos (barato)
function animarPaneles(dt:Float):Void {
    var mw:Float = metaAncha(); var mt:Float = metaAlta();
    var cambioCat:Bool = (popCat != catIdx);
    if (cambioCat || wideK != mw || tallK != mt) {
        var paneles:Array<Dynamic> = [pOpts, pDesc, pBtns];
        var antes:Array<Dynamic> = [];
        for (p in paneles) antes.push({x: p.x, y: p.y, w: p.w, h: p.h});
        var cambioForma:Bool = (wideK != mw || tallK != mt);
        popCat = catIdx; wideK = mw; tallK = mt;
        if (cambioForma) layoutUI(true);
        animLista = [];
        if (prefAnim) {
            var m:Float = 9.0 * ui;
            for (i in 0...paneles.length) {
                var p:Dynamic = paneles[i]; var o:Dynamic = antes[i];
                if (cambioForma) animLista.push({p: p, x: o.x, y: o.y, w: o.w, h: o.h});
                else if (i == 0) animLista.push({p: p, x: p.x + m, y: p.y + m, w: p.w - m * 2.0, h: p.h - m * 2.0});
            }
            animT = 0.0;
        }
    }
    if (animT >= 1.0) return;
    animT = prefAnim ? Math.min(1.0, animT + dt / 0.28) : 1.0;
    var u:Float = animT - 1.0;
    var e:Float = 1.0 + u * u * (2.2 * u + 1.2);   // se pasa un poquito y vuelve
    var bw:Float = Math.max(2.0, Math.round(3.0 * ui));
    for (a in animLista) {
        var p:Dynamic = a.p;
        var x:Float = a.x + (p.x - a.x) * e; var y:Float = a.y + (p.y - a.y) * e;
        var w:Float = a.w + (p.w - a.w) * e; var h:Float = a.h + (p.h - a.h) * e;
        moverCaja(p.border, x, y, w, h);
        moverCaja(p.fill, x + bw, y + bw, w - bw * 2.0, h - bw * 2.0);
    }
}

function moverCaja(spr:FlxSprite, x:Float, y:Float, w:Float, h:Float):Void {
    spr.scale.set(Math.max(1.0, w), Math.max(1.0, h)); spr.updateHitbox(); spr.setPosition(x, y);
}

function layoutUI(force:Bool):Void {
    var curW:Int = Std.int(Math.max(320, FlxG.width)); var curH:Int = Std.int(Math.max(240, FlxG.height));
    if (!force && curW == lastLayoutW && curH == lastLayoutH) return;
    lastLayoutW = curW; lastLayoutH = curH;
    // franja libre abajo para el contador de FPS
    var fpsGap:Float = (fpsObj != null) ? Math.round(curH * 0.075) : 0.0;
    var W:Float = curW; var H:Float = curH - fpsGap; ui = H / 720.0;
    var g:Float = Math.max(3.0, Math.round(5.0 * ui)); var pad:Float = Math.round(10.0 * ui);
    boxAt(bgBase, 0, 0, W, curH, C_BG, 1.0);

    var hdrH:Float = Math.round(H * 0.085); var botH:Float = Math.round(H * 0.07); var botY:Float = H - botH;
    var catsW:Float = Math.round(W * 0.145); var xMain:Float = catsW + g; var midY:Float = hdrH + g; var midH:Float = botY - g - midY;
    var listW:Float = Math.round(W * 0.205); var optsX:Float = xMain + listW + g; var rightX:Float = Math.round(W * 0.7415);
    var optsW:Float = rightX - g - optsX; var rightW:Float = W - rightX;

    placePanel(pTitle, 0, 0, catsW, hdrH);
    if (lineaAcento != null) boxAt(lineaAcento, 0, hdrH + 1.0, W, Math.max(2.0, Math.round(2.0 * ui)), accent, 0.9);
    var fX:Float = xMain; var fW:Float = Math.round(W * 0.495) - fX;
    var aX:Float = Math.round(W * 0.50); var aW:Float = Math.round(W * 0.685) - aX;
    var sX:Float = Math.round(W * 0.69); var sW:Float = Math.round(W * 0.805) - sX;
    var lX:Float = Math.round(W * 0.81); var lW:Float = W - lX;
    // la franja de la fecha se divide: fecha a la izquierda, boton a la derecha
    var stW:Float = Math.round(fW * 0.34); var stX:Float = fX + fW - stW;
    fW = fW - stW - g;
    placePanel(pStage, stX, 0, stW, hdrH);
    placeTxt(stageTxt, stX + 4.0, (hdrH - fsz(16) * 1.25) * 0.5, stW - 8.0, fsz(16), accent, FlxTextAlign.CENTER); fitTxt(stageTxt, cbkStageLabel, fsz(16), accent, FlxTextAlign.CENTER, stW - 8.0, 0.0); registerTextIntro(stageTxt, 2, 0.0, 8.0, 1.0);
    placePanel(pDate, fX, 0, fW, hdrH); placePanel(pConfig, aX, 0, aW, hdrH);
    var swapSt:Bool = (prefStatePos == "swap");
    placePanel(pState, swapSt ? lX : sX, 0, swapSt ? lW : sW, hdrH);
    placePanel(pLast, swapSt ? sX : lX, 0, swapSt ? sW : lW, hdrH);
    setPanelVisible(pState, prefStateView != "hidden");

    titleTxt.text = esNavidad ? T(A("menu.merry_christmas", "Merry Christmas!")) : "CBK HUD"; placeFit(titleTxt, 0, (hdrH - fsz(34) * 1.25) * 0.5, catsW, fsz(34), accent, FlxTextAlign.CENTER, 0.0); registerTextIntro(titleTxt, 0, 0.0, 10.0, 1.0);
    dateTxt.text = clockString(); placeFit(dateTxt, fX, (hdrH - fsz(24) * 1.25) * 0.5, fW, fsz(24), C_TEXT, FlxTextAlign.CENTER, 0.0); registerTextIntro(dateTxt, 1, 0.0, 8.0, 1.0);
    placeTxt(configTxt, aX + 4.0, (hdrH - fsz(16) * 1.25) * 0.5, aW - 8.0, fsz(16), accent, FlxTextAlign.CENTER); fitTxt(configTxt, T(A("menu.open_settings", "Open settings")), fsz(16), accent, FlxTextAlign.CENTER, aW - 8.0, 0.0); registerTextIntro(configTxt, 2, 0.0, 8.0, 1.0);
    placeTxt(stateTxt, (swapSt ? lX : sX) + 4.0, (hdrH - fsz(14) * ((prefStateView == "compact") ? 1.25 : 2.5)) * 0.5, (swapSt ? lW : sW) - 8.0, fsz(14), accent, FlxTextAlign.CENTER); registerTextIntro(stateTxt, 4, 0.0, 8.0, 1.0);
    placeTxt(lastTxt, (swapSt ? sX : lX) + 4.0, (hdrH - fsz(14) * 2.5) * 0.5, (swapSt ? sW : lW) - 8.0, fsz(14), C_TEXT, FlxTextAlign.CENTER); registerTextIntro(lastTxt, 5, 0.0, 8.0, 1.0);

    var titleH:Float = Math.round(28.0 * ui);
    placePanel(pCats, 0, midY, catsW, H - midY); catsTitleTxt.text = T(A("menu.categories", "Categories"));
    placeFit(catsTitleTxt, pad, midY + 6.0 * ui, catsW - pad * 2.0, fsz(14), C_MUTED, FlxTextAlign.LEFT, 0.0); registerTextIntro(catsTitleTxt, 3, -8.0, 6.0, 1.0);
    layoutScrollRows(catRows, pad, midY + titleH + 4.0 * ui, catsW - pad * 2.0, H - midY - titleH - pad * 1.5, 52.0 * ui, 16, true);

    placePanel(pList, xMain, midY, listW, midH); listTitleTxt.text = T(A("menu.list", "List"));
    placeFit(listTitleTxt, xMain + pad, midY + 6.0 * ui, listW - pad * 2.0, fsz(14), C_MUTED, FlxTextAlign.LEFT, 0.0); registerTextIntro(listTitleTxt, 11, 8.0, 6.0, 1.0);
    layoutScrollRows(listRows, xMain + pad, midY + titleH + 4.0 * ui, listW - pad * 2.0, midH - titleH - pad * 1.5, 52.0 * ui, 15, false);
    catScrollTarget = followScroll(catIdx, catScrollTarget, catKeys.length, catVis); listScrollTarget = followScroll(optIdx, listScrollTarget, items.length, listVis);
    catScroll = catScrollTarget; listScroll = listScrollTarget;

    var btnsH:Float = Math.round(84.0 * ui);
    var optsFullW:Float = optsW + (W - optsX - optsW) * wideK;
    var optsH:Float = midH - (btnsH + g) * wideK;
    placePanel(pOpts, optsX, midY, optsFullW, optsH);
    var oPad:Float = Math.round(14.0 * ui); optAreaX = optsX + oPad; optAreaW = optsFullW - oPad * 2.0;
    placeFit(optsTitleTxt, optAreaX, midY + oPad * 0.8, optAreaW, fsz(26), accent, FlxTextAlign.LEFT, 0.0);
    placeFit(optsSubTxt, optAreaX, midY + oPad * 0.8 + fsz(26) * 1.35, optAreaW, fsz(16), accent, FlxTextAlign.LEFT, 0.0);
    optAreaY = midY + oPad * 0.8 + fsz(26) * 1.35 + fsz(16) * 1.6 + oPad * 0.6; optAreaH = (midY + optsH) - optAreaY - oPad;
    var abH:Float = Math.round((prefActSize == "small" ? 40.0 : (prefActSize == "large" ? 66.0 : 52.0)) * ui);
    placeTxt(optsBodyTxt, optAreaX, optAreaY + ((prefActPos == "top") ? (abH + g) : 0.0), optAreaW, fsz(18), C_TEXT, FlxTextAlign.LEFT);
    var bodyTop:Float = optAreaY + ((prefActPos == "top") ? (abH + g) : 0.0);
    var bodyBottom:Float = (prefActPos == "top") ? ((midY + optsH) - oPad) : (((midY + optsH) - oPad - abH) - g);
    optBodyMaxH = Math.max(24.0, Math.min(bodyBottom, scrH() - 4.0) - bodyTop);
    registerTextIntro(optsTitleTxt, 16, 0.0, 10.0, 1.0); registerTextIntro(optsSubTxt, 17, 0.0, 8.0, 1.0); registerTextIntro(optsBodyTxt, 18, 0.0, 10.0, 1.0);

    var abW:Float = (optAreaW - g) * 0.5; var abY:Float = (prefActPos == "top") ? optAreaY : ((midY + optsH) - oPad - abH);
    for (i in 0...actBtns.length) {
        var a:Dynamic = actBtns[i]; var slot:Int = (prefActOrder == "importFirst") ? (1 - i) : i;
        a.x = optAreaX + slot * (abW + g); a.y = abY; a.w = abW; a.h = abH;
        boxAt(a.bg, a.x, a.y, abW, abH, C_PANEL, 0.95); var asz:Int = fsz(18); a.txt.fieldWidth = abW - 6.0;
        fitTxt(a.txt, T(a.label), asz, accent, FlxTextAlign.CENTER, abW - 10.0, abH - 4.0); a.txt.setPosition(a.x + 3.0, abY + (abH - asz * 1.25) * 0.5);
        registerTextIntro(a.txt, 20, 0.0, 8.0, 1.0);
    }

    // columna derecha: descripcion, mini vista previa y los 3 botones
    var scW:Float = rightW - pad * 2.0;
    var scH:Float = Math.min(scW * 9.0 / 16.0, midH * 0.34);
    scW = scH * 16.0 / 9.0;
    var capH:Float = Math.round(24.0 * ui);
    var prevH:Float = titleH + scH + capH + pad;
    var descH:Float = midH - prevH - btnsH - g * 2.0;
    descH += (prevH + g) * tallK;
    var descY:Float = midY;
    var prevY:Float = midY + midH - btnsH - g - prevH;
    placePanel(pPrev, rightX, prevY, rightW, prevH);
    btnsTitleTxt.text = T(A("menu.preview", "Preview"));
    placeFit(btnsTitleTxt, rightX + pad, prevY + 6.0 * ui, rightW - pad * 2.0, fsz(14), C_MUTED, FlxTextAlign.LEFT, 0.0);
    registerTextIntro(btnsTitleTxt, 11, 8.0, 6.0, 1.0);
    pvX = rightX + (rightW - scW) * 0.5; pvY = prevY + titleH; pvW = scW; pvH = scH;
    layoutButtons(rightX + (optsX - rightX) * wideK, midY + midH - btnsH, rightW + (W - optsX - rightW) * wideK, btnsH, pad, g);
    placePanel(pDesc, rightX, descY, rightW, descH); descTitleTxt.text = T(A("menu.description", "Description"));
    placeFit(descTitleTxt, rightX + pad, descY + 6.0 * ui, rightW - pad * 2.0, fsz(14), C_MUTED, FlxTextAlign.LEFT, 0.0);
    placeFit(descHeadTxt, rightX + pad, descY + titleH + 2.0 * ui, rightW - pad * 2.0, fsz(21), accent, FlxTextAlign.LEFT, 0.0);
    placeTxt(descBodyTxt, rightX + pad, descY + titleH + fsz(21) * 1.6, rightW - pad * 2.0, fsz(isMobile ? 14 : 15), C_MUTED, FlxTextAlign.LEFT);
    descBodyW = rightW - pad * 2.0;
    descBodyMaxH = Math.max(24.0, Math.min(descY + descH - pad, scrH() - 4.0) - (descY + titleH + fsz(21) * 1.6));
    registerTextIntro(descTitleTxt, 10, 8.0, 6.0, 1.0); registerTextIntro(descHeadTxt, 19, 8.0, 8.0, 1.0); registerTextIntro(descBodyTxt, 20, 8.0, 10.0, 1.0);

    pvUpdate(0.0);
    placePanel(pBot, xMain, botY, W - xMain, botH); var botW:Float = W - xMain;
    placeTxt(botTxt, xMain + pad, botY + (botH - fsz(13) * 1.25) * 0.5, botW * 0.66 - pad, fsz(13), C_MUTED, FlxTextAlign.LEFT);
    registerTextIntro(botTxt, 24, 0.0, 8.0, 1.0);
    verTxt.text = "CBK HUD Editor  " + cbkModVersion;
    placeFit(verTxt, xMain + botW * 0.68, botY + (botH - fsz(14) * 1.25) * 0.5, botW * 0.32 - pad, fsz(14), accent, FlxTextAlign.RIGHT, 0.0);
    registerTextIntro(verTxt, 25, 0.0, 8.0, 1.0);
    refreshView();
}

// ============================================================================
// MINI VISTA PREVIA: muestra solo lo de la opcion marcada (sin avance automatico)
// ============================================================================
function pvAddTo(g:Dynamic, o:Dynamic):Dynamic {
    o.scrollFactor.set(0, 0);
    o.cameras = [FlxG.camera];
    g.add(o);
    return o;
}

function pvInit():Void {
    pvBoxG = new FlxTypedGroup(); pvImgG = new FlxTypedGroup(); pvTxtG = new FlxTypedGroup();
    addObj(L_UI, pvBoxG); addObj(L_UI, pvImgG); addObj(L_UI, pvTxtG);
    pvBoxes = []; pvTexts = []; pvImgKeys = []; pvImgs = [];
    pvCapTxt = mkTxt(200, 13);
    pvGf = null; pvGfBeat = -1; pvGfH = 0.0; pvGfFailed = false;
    pvDad = null; pvDadBeat = -1; pvDadH = 0.0; pvDadFailed = false;
    pvBf = null; pvBfBeat = -1; pvBfH = 0.0; pvBfFailed = false;
    pvAbot = null; pvAbotSnd = null; pvAbotBase = [];
}

function pvColor(name:String):Int {
    switch (name) {
        case "Black": return 0xFF000000;
        case "CBK": return 0xFF00FFA0;
        case "Crimson Pulse": return 0xFFDC143C;
        case "Amber Glow": return 0xFFFFBF00;
        case "Emerald Wave": return 0xFF50C878;
        case "Sky Flare": return 0xFF38BDF8;
        case "Violet Aura": return 0xFF8B5CF6;
        case "Rose Prism": return 0xFFF472B6;
        default: return 0xFFFFFFFF;
    }
}

function pvHide():Void {
    pvBoxN = 0; pvTxtN = 0;
    for (b in pvBoxes) b.visible = false;
    for (t in pvTexts) t.visible = false;
    for (i in pvImgs) if (i != null) i.visible = false;
    if (pvAbot != null) pvAbot.visible = false;
    if (pvGf != null) pvGf.visible = false;
    if (pvDad != null) pvDad.visible = false;
    if (pvBf != null) pvBf.visible = false;
}

function pvBox(x:Float, y:Float, w:Float, h:Float, col:Int, a:Float):Void {
    if (pvBoxN >= pvBoxes.length) pvBoxes.push(pvAddTo(pvBoxG, new FlxSprite(0, 0)));
    var sp:FlxSprite = pvBoxes[pvBoxN]; pvBoxN++;
    boxAt(sp, x, y, w, h, col, a);
    sp.visible = true;
}

// x, y, w en pixeles reales, siempre dentro de la mini pantalla
function pvText(x:Float, y:Float, w:Float, size:Float, str:String, align:String, col:Int):Void {
    if (pvTxtN >= pvTexts.length) pvTexts.push(pvAddTo(pvTxtG, new FlxText(0, 0, 100, "", 12)));
    var t:FlxText = pvTexts[pvTxtN]; pvTxtN++;
    var tw:Float = Math.min(Math.max(20.0, w), pvW);
    var lines:Int = str.split("\n").length;
    var fitW:Float = (tw - 4.0) / Math.max(1.0, longestLine(str) * 0.6);   // que la linea quepa a lo ancho
    var fitH:Float = (pvH - 4.0) / (lines * 1.3);                         // y todas las lineas a lo alto
    var sz:Int = Std.int(Math.max(8.0, Math.min(size, Math.min(fitW, fitH))));
    if (Math.abs(t.fieldWidth - tw) > 0.5) t.fieldWidth = tw;
    styleTxt(t, safeFont(), sz, col, align);
    setTxtIf(t, str);
    t.setPosition(FlxMath.bound(x, pvX, pvX + pvW - tw), FlxMath.bound(y, pvY, pvY + pvH - sz * 1.3 * lines - 4.0));
    t.visible = true;
}

// Imagen real de la HUD (se carga una sola vez). Devuelve null si no existe.
function pvImage(slot:String, key:String):FlxSprite {
    var id:String = slot + "|" + key;
    var idx:Int = pvImgKeys.indexOf(id);
    if (idx < 0) {
        var sp:FlxSprite = null;
        var gfx:Dynamic = null;
        try { gfx = Paths.image(key); } catch(e:Dynamic) {}
        if (gfx == null) gfx = resolveImageAsset(key);
        if (gfx != null) {
            try { sp = new FlxSprite(0, 0); sp.loadGraphic(gfx); pvAddTo(pvImgG, sp); } catch(e2:Dynamic) { sp = null; }
        }
        pvImgKeys.push(id); pvImgs.push(sp);
        idx = pvImgs.length - 1;
    }
    return pvImgs[idx];
}

function pvAbotDrop():Void {
    if (pvAbot != null) {
        try { pvAbot.dumpSound(); } catch(e:Dynamic) {}
        try { pvImgG.remove(pvAbot, true); pvAbot.destroy(); } catch(e2:Dynamic) {}
    }
    pvAbot = null; pvAbotSnd = null; pvAbotBase = [];
}

// Crea el visualizador sobre la musica que suena y lo ajusta dentro del altavoz.
function pvAbotShow(bg:FlxSprite):Void {
    var snd:Dynamic = FlxG.sound.music;
    if (snd == null || !snd.playing) return;
    if (pvAbot == null || pvAbotSnd != snd) {
        pvAbotDrop();
        try {
            var cls:Dynamic = Type.resolveClass("funkin.objects.stageobjects.ABotVis");
            pvAbot = Type.createInstance(cls, [snd, false]);
            pvAddTo(pvImgG, pvAbot);
            for (m in pvAbot.members) pvAbotBase.push({x: m.x, y: m.y});
            pvAbotSnd = snd;
            pvAbot.initAnalyzer();
        } catch(e:Dynamic) { trace("[CBKModMenu] A-Bot: " + Std.string(e)); }
    }
    if (pvAbot == null || pvAbotBase.length == 0) return;
    var mnx:Float = 99999.0; var mny:Float = 99999.0; var mxx:Float = -99999.0; var mxy:Float = -99999.0;
    for (i in 0...pvAbotBase.length) {
        var m:Dynamic = pvAbot.members[i]; var o:Dynamic = pvAbotBase[i];
        mnx = Math.min(mnx, o.x); mny = Math.min(mny, o.y);
        mxx = Math.max(mxx, o.x + m.frameWidth); mxy = Math.max(mxy, o.y + m.frameHeight);
    }
    var k:Float = Math.min(bg.width * 0.92 / Math.max(1.0, mxx - mnx), bg.height * 0.84 / Math.max(1.0, mxy - mny));
    var ox:Float = bg.x + (bg.width - (mxx - mnx) * k) * 0.5;
    var oy:Float = bg.y + (bg.height - (mxy - mny) * k) * 0.5;
    for (i in 0...pvAbotBase.length) {
        var m2:Dynamic = pvAbot.members[i]; var o2:Dynamic = pvAbotBase[i];
        m2.scale.set(k, k); m2.updateHitbox();
        m2.setPosition(ox + (o2.x - mnx) * k, oy + (o2.y - mny) * k);
    }
    pvAbot.active = prefPvAnim;
    pvAbot.visible = true;   // cada barra la enciende o apaga el propio ABotVis
}

// GF, ciclo de 8 beats: izq, der, izq, cheer, izq, der, izq, der.
function pvGfShow():Void {
    if (pvGfFailed) return;
    try {
        if (pvGf == null) {
            var cls:Dynamic = Type.resolveClass("funkin.objects.Character");
            pvGf = Type.createInstance(cls, [0, 0, "gf", false]);
            pvGf.baseScale.set(pvGf.scale.x, pvGf.scale.y);   // para que los offsets se achiquen igual que BF
            pvGf.scalableOffsets = true;
            pvAddTo(pvImgG, pvGf);
            pvGfH = 0.0; pvGfBeat = -1;
        }
        var tag:Float = pvSolo ? -pvH : pvH;   // recalibra al cambiar de modo
        if (pvGfH != tag) {   // calibrar tamano y posicion (siempre en idle)
            pvGfH = tag;
            pvGf.specialAnim = false;
            pvGf.dance(true);
            pvGf.updateHitbox();
            pvGf.setPosition(0, 0);
            // se mide lo que realmente dibuja, no la hitbox
            var r:Dynamic = pvGf.getScreenBounds(null, FlxG.camera);
            var f:Float = Math.min((pvH * (pvSolo ? 0.9 : 0.9)) / Math.max(1.0, r.height), (pvW * (pvSolo ? 0.9 : 0.42)) / Math.max(1.0, r.width));
            pvGf.scale.set(pvGf.scale.x * f, pvGf.scale.y * f);
            pvGf.updateHitbox();
            pvGf.setPosition(0, 0);
            r = pvGf.getScreenBounds(null, FlxG.camera);
            pvGfDX = r.x; pvGfDY = r.y; pvGfW = r.width; pvGfDrawH = r.height;
            pvGfBeat = -1;
        }
        pvGf.setPosition(pvX + pvW * (pvSolo ? 0.5 : 0.5) - pvGfW * 0.5 - pvGfDX, pvY + pvH - pvGfDrawH - 2.0 - pvGfDY);
        pvGf.visible = true;
        pvGf.active = prefPvAnim;
        if (!prefPvAnim) {   // quieto en su pose de reposo
            if (pvGfBeat != -2) { pvGfBeat = -2; pvGf.specialAnim = false; pvGf.dance(true); }
            return;
        }

        var beat:Int = Std.int(pvMusicMs() / (60000.0 / cbkMenuMusicBpm));
        if (beat != pvGfBeat) {
            pvGfBeat = beat;
            pvGf.specialAnim = false;
            if (beat % 8 == 3 && prefCheerAnimGF == "yes") pvGf.playAnim("cheer", true);   // beat 4 de 8; si no, cae en danceRight
            else pvGf.playAnim((beat % 2 == 0) ? "danceLeft" : "danceRight", true);
        }
    } catch(e:Dynamic) { pvGfFailed = true; trace("[CBKModMenu] GF: " + Std.string(e)); }
}

// Yellow (puesto de Dad), mismo ciclo que BF: "hey" (o "cheer") en el beat 4; los demas, idle.
function pvDadShow():Void {
    if (pvDadFailed) return;
    try {
        if (pvDad == null) {
            var cls:Dynamic = Type.resolveClass("funkin.objects.Character");
            pvDad = Type.createInstance(cls, [0, 0, "realyellow", false]);
            pvDad.baseScale.set(pvDad.scale.x, pvDad.scale.y);   // para que los offsets se achiquen igual que BF
            pvDad.scalableOffsets = true;
            pvAddTo(pvImgG, pvDad);
            pvDadH = 0.0; pvDadBeat = -1;
        }
        var tag:Float = pvSolo ? -pvH : pvH;   // recalibra al cambiar de modo
        if (pvDadH != tag) {   // calibrar tamano y posicion (siempre en idle)
            pvDadH = tag;
            pvDad.specialAnim = false;
            pvDad.dance(true);
            pvDad.updateHitbox();
            pvDad.setPosition(0, 0);
            // se mide lo que realmente dibuja, no la hitbox
            var r:Dynamic = pvDad.getScreenBounds(null, FlxG.camera);
            var f:Float = Math.min((pvH * (pvSolo ? 0.9 : 1.08)) / Math.max(1.0, r.height), (pvW * (pvSolo ? 0.9 : 0.43)) / Math.max(1.0, r.width));
            pvDad.scale.set(pvDad.scale.x * f, pvDad.scale.y * f);
            pvDad.updateHitbox();
            pvDad.setPosition(0, 0);
            r = pvDad.getScreenBounds(null, FlxG.camera);
            pvDadDX = r.x; pvDadDY = r.y; pvDadW = r.width; pvDadDrawH = r.height;
            pvDadBeat = -1;
        }
        pvDad.setPosition(pvX + pvW * (pvSolo ? 0.5 : 0.19) - pvDadW * 0.5 - pvDadDX, pvY + pvH - pvDadDrawH - 2.0 - pvDadDY);
        pvDad.visible = true;
        pvDad.active = prefPvAnim;
        if (!prefPvAnim) {   // quieto en su pose de reposo
            if (pvDadBeat != -2) { pvDadBeat = -2; pvDad.specialAnim = false; pvDad.dance(true); }
            return;
        }

        var beat:Int = Std.int(pvMusicMs() / (60000.0 / cbkMenuMusicBpm));
        if (beat != pvDadBeat) {
            pvDadBeat = beat;
            pvDad.specialAnim = false;
            // Yellow celebra con una de sus animaciones v1..v5 al azar; si el personaje no las tiene, usa "hey" o "cheer"
            var vs:Array<String> = [];
            for (n in 1...6) { if (pvDad.animOffsets.exists("v" + n)) vs.push("v" + n); }
            var anim:String = "";
            if (vs.length > 0) anim = vs[FlxG.random.int(0, vs.length - 1)];
            else anim = pvDad.animOffsets.exists("hey") ? "hey" : (pvDad.animOffsets.exists("cheer") ? "cheer" : "");
            if (beat % 8 == 3 && prefCheerAnimDad == "yes" && anim != "") pvDad.playAnim(anim, true);   // beat 4 de 8; si no, idle
            else pvDad.dance(true);
        }
    } catch(e:Dynamic) { pvDadFailed = true; trace("[CBKModMenu] Yellow: " + Std.string(e)); }
}

// Ciclo de 8 beats: "hey" solo en el beat 4; los demas, idle.
function pvBfShow():Void {
    if (pvBfFailed) return;
    try {
        if (pvBf == null) {
            var cls:Dynamic = Type.resolveClass("funkin.objects.Character");
            pvBf = Type.createInstance(cls, [0, 0, "bf", true]);
            pvBf.baseScale.set(pvBf.scale.x, pvBf.scale.y);   // para que los offsets se achiquen igual que BF
            pvBf.scalableOffsets = true;
            pvAddTo(pvImgG, pvBf);
            pvBfH = 0.0; pvBfBeat = -1;
        }
        var tag:Float = pvSolo ? -pvH : pvH;   // recalibra al cambiar de modo
        if (pvBfH != tag) {   // calibrar tamano y posicion (siempre en idle)
            pvBfH = tag;
            pvBf.specialAnim = false;
            pvBf.dance(true);
            pvBf.updateHitbox();
            pvBf.setPosition(0, 0);
            // se mide lo que realmente dibuja, no la hitbox
            var r:Dynamic = pvBf.getScreenBounds(null, FlxG.camera);
            var f:Float = Math.min((pvH * (pvSolo ? 0.9 : 0.7)) / Math.max(1.0, r.height), (pvW * (pvSolo ? 0.9 : 0.3)) / Math.max(1.0, r.width));
            pvBf.scale.set(pvBf.scale.x * f, pvBf.scale.y * f);
            pvBf.updateHitbox();
            pvBf.setPosition(0, 0);
            r = pvBf.getScreenBounds(null, FlxG.camera);
            pvBfDX = r.x; pvBfDY = r.y; pvBfW = r.width; pvBfDrawH = r.height;
            pvBfBeat = -1;
        }
        pvBf.setPosition(pvX + pvW * (pvSolo ? 0.5 : 0.83) - pvBfW * 0.5 - pvBfDX, pvY + pvH - pvBfDrawH - 2.0 - pvBfDY);
        pvBf.visible = true;
        pvBf.active = prefPvAnim;
        if (!prefPvAnim) {   // quieto en su pose de reposo
            if (pvBfBeat != -2) { pvBfBeat = -2; pvBf.specialAnim = false; pvBf.dance(true); }
            return;
        }

        var beat:Int = Std.int(pvMusicMs() / (60000.0 / cbkMenuMusicBpm));
        if (beat != pvBfBeat) {
            pvBfBeat = beat;
            pvBf.specialAnim = false;
            if (beat % 8 == 3 && prefCheerAnimBF == "yes") pvBf.playAnim("hey", true);   // beat 4 de 8; si no, idle
            else pvBf.dance(true);
        }
    } catch(e:Dynamic) { pvBfFailed = true; trace("[CBKModMenu] BF: " + Std.string(e)); }
}

// Tiempo desde que empezo la cancion: el beat 1 cae en su inicio (y en cada repeticion).
function pvMusicMs():Float {
    var snd:Dynamic = FlxG.sound.music;
    if (snd == null || !snd.playing) return FlxG.game.ticks;   // sin musica, el ciclo sigue solo
    return Math.max(0.0, snd.time - pvBeatOffsetMs);
}

// Cuenta regresiva en 8 beats: nada, ready, set, go y cuatro beats sin imagen.
function pvCountdownShow():Void {
    var beatPos:Float = pvMusicMs() / (60000.0 / cbkMenuMusicBpm);
    var step:Int = Std.int(beatPos) % 8;
    var t:Float = beatPos - Std.int(beatPos);   // avance dentro del beat (0 a 1)
    if (!prefPvAnim) { step = 3; t = 0.5; }   // quieto: solo "go"
    if (step < 1 || step > 3) return;
    var name:String = ["ready", "set", "go"][step - 1];
    var sp:FlxSprite = pvImage("count", name);   // images/ready.png, set.png, go.png
    if (sp == null) { pvText(pvX, pvY + pvH * 0.15, pvW, 18, name + ".png?", "center", C_MUTED); return; }
    var k:Float = Math.min((pvW * 0.8) / Math.max(1.0, sp.frameWidth), (pvH * 0.8) / Math.max(1.0, sp.frameHeight));
    // entra creciendo con un pequeno rebote y se desvanece antes del siguiente beat
    var zoom:Float = 0.5 + 0.5 * easeOutBack(Math.min(1.0, t / 0.35));
    sp.scale.set(k * zoom, k * zoom);
    sp.updateHitbox();
    sp.setPosition(pvX + (pvW - sp.width) * 0.5, pvY + (pvH - sp.height) * 0.5);
    sp.alpha = FlxMath.bound(Math.min(t / 0.15, (1.0 - t) / 0.3), 0.0, 1.0);
    sp.visible = true;
}

// Modulo que se esta viendo: en "Estado" es la fila marcada.
function pvTarget():Int {
    if (catIdx != 0) return catIdx;
    var it:Dynamic = curItem();
    return (it != null) ? it.target : -1;
}

function pvDraw(cname:String, key:String):Void {
    var s:Float = pvW / 1280.0;
    var fs:Float = s * 2.0;   // texto agrandado para que se lea en pequeño
    var cx:Float = pvX + pvW * 0.5;
    switch (cname) {
        case "edges":
            var n:Array<String> = ["CBK HUD/CBK-left_edge", "CBK HUD/CBK-right_edge"];
            if (prefEdgesStyle == "tinted edge") n = ["CBK HUD/left_edge", "CBK HUD/right_edge"];
            else if (prefEdgesStyle == "CBK edge old") n = ["CBK HUD/CBK-left_edge-old", "CBK HUD/CBK-right_edge-old"];
            else if (prefEdgesStyle == "tinted edge old") n = ["CBK HUD/left_edge-old", "CBK HUD/right_edge-old"];
            for (i in 0...2) {
                var tint:Int = 0xFFFFFFFF;
                if (prefEdgeTint == "player") tint = 0xFF31B0D1;
                else if (prefEdgeTint == "opponent") tint = 0xFFAF66CE;
                else if (prefEdgeTint == "both") tint = (i == 0) ? 0xFFAF66CE : 0xFF31B0D1;
                var ex:Float = (i == 0) ? pvX : (pvX + pvW - pvH);
                var sp:FlxSprite = pvImage("edge", n[i]);
                if (sp != null) { sp.setGraphicSize(Std.int(pvH), Std.int(pvH)); sp.updateHitbox(); sp.setPosition(ex, pvY); sp.color = tint; sp.visible = true; }
                else pvBox((i == 0) ? pvX : (pvX + pvW - pvW * 0.06), pvY, pvW * 0.06, pvH, tint, 0.8);
            }
        case "name song", "disk":
            var pos:String = isOffOrDisabled(prefSongNamePosition) ? "Top-Left" : prefSongNamePosition;
            var bottom:Bool = pos.indexOf("Bottom") >= 0; var center:Bool = pos.indexOf("Center") >= 0; var right:Bool = pos.indexOf("Right") >= 0;
            if (cname == "disk") {
                var key:String = (prefDiscType == "disk") ? "discs/disk" : ((prefDiscType == "custom") ? "discs/custom" : "discs/Vinyl");
                var d:Float = pvH * 0.38;
                var dx:Float = center ? (cx - d * 0.5) : (right ? (pvX + pvW - d - 6) : (pvX + 6));
                var dy:Float = bottom ? (pvY + pvH - d - 6) : (pvY + 6);
                var disc:FlxSprite = pvImage("disc", key);
                if (disc != null) {
                    disc.setGraphicSize(Std.int(d), Std.int(d)); disc.updateHitbox(); disc.setPosition(dx, dy);
                    disc.color = pvColor(prefDiscTintColor); disc.visible = true;
                } else pvText(dx, dy, d, 26 * fs, "◉", "center", pvColor(prefDiscTintColor));
            } else {
                var al:String = center ? "center" : (right ? "right" : "left");
                var w:Float = pvW * 0.5;
                var tx:Float = center ? (cx - w * 0.5) : (right ? (pvX + pvW - w - 6) : (pvX + 6));
                var ty:Float = bottom ? (pvY + pvH - 24) : (pvY + 8);
                pvText(tx, ty, w, 24 * fs, T(A("menu.test_song", "Test song")), al, pvColor(prefSongNameColor));
            }
        case "progress bar":
            var side:String = isOffOrDisabled(prefBarPosition) ? "Top" : prefBarPosition;
            var fill:Float = 0.6;
            var th:Float = Math.max(5.0, 18.0 * s);
            if (side == "Left" || side == "Right") {
                var bx:Float = (side == "Right") ? (pvX + pvW - th) : pvX;
                pvBox(bx, pvY, th, pvH, 0xFF000000, 0.6);
                pvBox(bx, pvY + pvH * (1.0 - fill), th, pvH * fill, pvColor(prefProgressBarColor), 1.0);
            } else {
                var by:Float = (side == "Bottom") ? (pvY + pvH - th) : pvY;
                pvBox(pvX, by, pvW, th, 0xFF000000, 0.6);
                pvBox(pvX, by, pvW * fill, th, pvColor(prefProgressBarColor), 1.0);
            }
        case "combos":
            var cc:Int = pvColor(prefComboTextColor);
            pvText(pvX, pvY + pvH * 0.25, pvW, 54 * fs, "25", "center", cc);
            pvText(pvX, pvY + pvH * 0.58, pvW, 32 * fs, T(A("core.combos", "COMBOS!")), "center", cc);
        case "error meter":
            var ey:Float = (prefErrorMeterPosition == "Up") ? (pvY + pvH * 0.2) : (pvY + pvH * 0.75);
            var mw:Float = pvW * 0.7; var ex2:Float = cx - mw * 0.5;
            var ratios:Array<Float> = [0.22, 0.20, 0.16, 0.20, 0.22];
            var cols:Array<Int> = [0xFFFF0000, 0xFFFFFF33, 0xFF33FF33, 0xFFFFFF33, 0xFFFF0000];
            for (i in 0...5) { pvBox(ex2, ey, mw * ratios[i], 8, cols[i], 1.0); ex2 += mw * ratios[i]; }
            pvBox(cx - 2, ey - 5, 4, 18, 0xFFFFFFFF, 1.0);
        case "cheer anim":
            // en "Cuenta regresiva" solo van las imagenes, sin personajes
            if (key == "userCheerCountdown") { pvCountdownShow(); return; }
            // la fila marcada decide quien aparece; en las demas filas salen los tres
            var bfOn:Bool = (key == "userCheerAnimBF");
            var gfOn:Bool = (key == "userCheerAnimGF");
            var dadOn:Bool = (key == "userCheerAnimDad");
            pvSolo = bfOn || gfOn || dadOn;
            if (!pvSolo || gfOn) {
                pvGfShow();   // primero GF para que quede detras
                if (pvGf == null) pvText(pvX, pvY + pvH * 0.2, pvW, 13, "GF?", "center", C_MUTED);
            }
            if (!pvSolo || dadOn) {
                pvDadShow();
                if (pvDad == null) pvText(pvX, pvY + pvH * 0.4, pvW, 13, "Yellow?", "center", C_MUTED);
            }
            if (!pvSolo || bfOn) {
                pvBfShow();
                if (pvBf == null) pvText(pvX, pvY + pvH * 0.6, pvW, 13, "BF?", "center", C_MUTED);
            }
        case "date and time":
            var al2:String = (prefTimePosition == "Left") ? "left" : ((prefTimePosition == "Right") ? "right" : "center");
            var now:Date = Date.now();
            var h:Int = now.getHours(); var suf:String = "";
            if (prefTimeFormat == "12 Hours") { suf = (h >= 12) ? " PM" : " AM"; h = h % 12; if (h == 0) h = 12; }
            var txt:String = pad2(h) + ":" + pad2(now.getMinutes()) + suf;
            if (key == "userShowDate") txt = pad2(now.getDate()) + "/" + pad2(now.getMonth() + 1) + "/" + Std.string(now.getFullYear());
            pvText(pvX + 4, pvY + pvH * 0.75, pvW - 8, 22 * fs, txt, al2, pvColor(prefTimezoneColor));
        case "device image":
            var d2:Float = pvH * 0.3;
            var dev:FlxSprite = pvImage("dev", isMobile ? "device/phone" : "device/pc");
            if (dev != null) { dev.setGraphicSize(Std.int(d2), Std.int(d2)); dev.updateHitbox(); dev.setPosition(pvX + 6, pvY + pvH - dev.height - 6); dev.color = (prefDeviceTintStyle == "disabled" ? 0xFFFFFFFF : pvColor(prefDeviceTintStyle)); dev.visible = true; }
            else pvBox(pvX + 6, pvY + pvH - d2 - 6, d2 * 0.6, d2, (prefDeviceTintStyle == "disabled" ? 0xFFFFFFFF : pvColor(prefDeviceTintStyle)), 1.0);
        case "tps":
            var al3:String = (prefTPSPosition == "Center") ? "center" : ((prefTPSPosition == "Right") ? "right" : "left");
            pvText(pvX + 4, pvY + pvH * 0.7, pvW - 8, 22 * fs, "TPS: 9", al3, pvColor(prefTPSColor));
        case "abot viz":
            var bg:FlxSprite = pvImage("abot", "characters/abot/stereoBG");
            if (bg == null) return;
            var sc:Float = Math.min(pvW * 0.75 / bg.frameWidth, pvH * 0.9 / bg.frameHeight);
            bg.scale.set(sc, sc); bg.updateHitbox();
            bg.setPosition(cx - bg.width * 0.5, pvY + pvH - bg.height);
            bg.alpha = 0.75; bg.visible = true;
            pvAbotShow(bg);
        case "hud style":
            var sample:String = "Score: 12500 | Misses: 0";
            switch (prefHudStyleOn ? prefHudStyle : "Default") {
                case "Psych": sample = "NPS: 0 (Max: 0) | Score: 0 | Misses: 0";
                case "Codename": sample = "Accuracy:-%   Misses:0   Score:0";
                case "VNW": sample = "Score:0 | Misses:0    Accuracy:-% | Rank:N/A";
                case "DnB DDE": sample = (ClientPrefs.useEpicRankings ? "EPIC: 000\n" : "") + "SICK: 000\nMISS: 000";
                case "RetroSpecter": sample = "ACC: 100%\nMISSES: 0";
                case "FMM": sample = "Score: 0 | Misses: 0 | Accuracy: 0%";
                case "Ink Street": sample = "Score: 0 | Misses: 0 | Rating: ?";
                case "StF": sample = "SCORE: 0\nMISSES: 0";
                case "DnB V1": sample = "! 0%   X 0   # 0";
                case "Mario's Madness": sample = "SCORE: 0  MISSES: 0  RATING: ?";
                case "PaRappa": sample = "Score: 0°°°°°°\nCool  Good !  Bad  Awful";
                case "Vanilla": sample = "Score: 0";
                case "Default": sample = "Score | Misses | Accuracy | Rank";
            }
            pvText(pvX, pvY + pvH * 0.4, pvW, 14, sample, "center", 0xFFFFFFFF);
        case "health drain":
            var hp:Float = 1.0 - FlxMath.bound(prefIntensityDrainage * 5.0, 0.0, 0.5);
            var hw:Float = pvW * 0.6; var hy:Float = pvY + pvH * 0.75;
            pvBox(cx - hw * 0.5 - 2, hy - 2, hw + 4, 14, 0xFF000000, 1.0);
            pvBox(cx - hw * 0.5, hy, hw, 10, 0xFFEF4444, 1.0);
            pvBox(cx + hw * 0.5 - hw * hp, hy, hw * hp, 10, 0xFF4ADE80, 1.0);
        case "modifiers", "camera":
            var it:Dynamic = curItem();
            if (catIdx != 0 && it != null) {
                pvText(pvX, pvY + pvH * 0.25, pvW, 13, T(it.label), "center", C_TEXT);
                pvText(pvX, pvY + pvH * 0.52, pvW, 20, lblVal(it, getVal(key)), "center", accent);
            } else {
                pvText(pvX, pvY + pvH * 0.4, pvW, 13, buildActiveCount(cname), "center", C_TEXT);
            }
    }
}

function buildActiveCount(cname:String):String {
    var n:Int = 0;
    for (x in allItems) if (x.cat == cname && !itemIsDefault(x)) n++;
    return T(A("menu.active_settings", "Active settings: ")) + Std.string(n);
}

// Se redibuja cada fotograma, pero solo cambia cuando cambias de opcion o de valor.
function pvUpdate(dt:Float):Void {
    if (pvBoxG == null || pvCapTxt == null) return;
    try {
        pvHide();
        var i:Int = pvTarget();
        // Estado, Interfaz, Panel de estados (antes de firstHud), Modificaciones, Camara y Optimizacion van sin vista previa
        var noScreen:Bool = (catIdx < firstHud);
        if (i >= firstHud && i < firstHud + hudCats) {
            var cn:String = catKeys[i];
            noScreen = noScreen || (cn == "modifiers" || cn == "camera" || cn == "strums" || cn == "simulated run");
        }
        // Estado, Interfaz y Panel de estado van sin descripción
        var noDesc:Bool = (catIdx < firstHud) || wideK > 0.15;
        setPanelVisible(pDesc, !noDesc);
        descTitleTxt.visible = !noDesc; descHeadTxt.visible = !noDesc; descBodyTxt.visible = !noDesc;
        noScreen = noScreen || wideK > 0.15 || tallK > 0.15;
        setPanelVisible(pPrev, !noScreen);
        pvCapTxt.visible = !noScreen;
        if (btnsTitleTxt != null) btnsTitleTxt.visible = !noScreen;
        if (noScreen) return;
        pvBox(pvX, pvY, pvW, pvH, C_DARK, 1.0);
        var it:Dynamic = curItem();
        var cap:String = T(A("menu.no_preview", "No preview"));
        var col:Int = C_MUTED;
        if (i >= firstHud && i < firstHud + hudCats) {
            var cname:String = catKeys[i];
            var key:String = (catIdx != 0 && it != null) ? Std.string(it.key) : "";
            pvDraw(cname, key);
            cap = (key != "") ? (T(it.label) + ": " + lblVal(it, getVal(key))) : T(catFull[i]);
            if (cname == "abot viz" && (FlxG.sound.music == null || !FlxG.sound.music.playing)) cap += "  - " + T(A("menu.no_music", "no music"));
            var tweak:Bool = (cname == "modifiers" || cname == "camera");
            if (!tweak && !catIsOn(cname)) cap += "  (" + T(A("menu.off", "off")) + ")";
            else col = C_TEXT;
        }
        // el nombre va DEBAJO de la mini pantalla para no tapar nada
        var sz:Int = fsz(13);
        pvCapTxt.setPosition(pvX, pvY + pvH + 3.0 * ui);
        if (Math.abs(pvCapTxt.fieldWidth - pvW) > 0.5) pvCapTxt.fieldWidth = pvW;
        fitTxt(pvCapTxt, cap, sz, col, FlxTextAlign.CENTER, pvW - 4.0, sz * 1.6);
    } catch(e:Dynamic) { trace("[CBKModMenu] preview: " + Std.string(e)); }
}

// ============================================================================
// 11. ENTRADAS
// ============================================================================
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

function stateTap(px:Float):Void {
    var m:String = prefStateTap;
    if (m == "split") {
        var first:String = (prefActOrder == "importFirst") ? "import" : "save";
        m = (px < pState.x + pState.w * 0.5) ? first : ((first == "save") ? "import" : "save");
    }
    if (m == "save") triggerSave(); else if (m == "import") resetConfig();
}

// ============================================================================
// VENTANA DE ULTIMAS CANCIONES (se abre al tocar "ULTIMA CANCION"; lee saves/.songs.sol)
// ============================================================================
var winMode:Int = 0;            // 0 cerrada, 1 lista, 2 detalle
var winSongs:Array<Dynamic> = [];
var winSel:Int = 0;
var winDim:Dynamic = null; var winBorder:Dynamic = null; var winFill:Dynamic = null;
var winTitle:FlxText = null; var winBody:FlxText = null;
var winClose:Dynamic = null; var winBack:Dynamic = null;
var winRows:Array<Dynamic> = [];

function winBox():Dynamic { return {bg: addStatic(2, new FlxSprite(0, 0)), txt: null, x: 0.0, y: 0.0, w: 1.0, h: 1.0, vis: false}; }

function winText():FlxText {
    var t:FlxText = addStatic(2, new FlxText(0, 0, 200, "", 16));
    txtIdSeq++;
    t.ID = txtIdSeq;
    while (fitCache.length <= txtIdSeq) fitCache.push("");
    return t;
}

function winBuild():Void {
    if (winDim != null) return;
    winDim = addStatic(2, new FlxSprite(0, 0));
    winBorder = addStatic(2, new FlxSprite(0, 0));
    winFill = addStatic(2, new FlxSprite(0, 0));
    winTitle = winText(); winBody = winText();
    winClose = winBox(); winClose.txt = winText();
    winBack = winBox(); winBack.txt = winText();
    winRows = [];
    for (i in 0...5) { var r:Dynamic = winBox(); r.txt = winText(); winRows.push(r); }
}

function winHide():Void {
    if (winDim == null) return;
    for (o in [winDim, winBorder, winFill, winTitle, winBody]) o.visible = false;
    for (b in winRows.concat([winClose, winBack])) { b.vis = false; b.bg.visible = false; b.txt.visible = false; }
}

// coloca un texto centrado dentro de un rectangulo
function winPut(t:FlxText, str:String, x:Float, y:Float, w:Float, h:Float, size:Int, col:Int):Void {
    t.visible = true;
    if (t.fieldWidth != w) t.fieldWidth = w;
    fitTxt(t, str, size, col, FlxTextAlign.CENTER, w - 8.0, h);
    t.setPosition(x, y + Math.max(0.0, (h - txtMeasureH(t)) * 0.5));
}

function winButton(b:Dynamic, str:String, x:Float, y:Float, w:Float, h:Float, size:Int):Void {
    b.x = x; b.y = y; b.w = w; b.h = h; b.vis = true;
    boxAt(b.bg, x, y, w, h, C_ROW_SEL, 1.0); b.bg.visible = true;
    winPut(b.txt, str, x, y, w, h, size, C_TEXT);
}

function winDate(ms:Dynamic):String {
    if (ms == null) return T(A("menu.no_date", "no date"));
    var d:Date = Date.fromTime(ms);
    var h:Int = d.getHours(); var suf:String = "";
    if (prefClock == "12h") { suf = (h >= 12) ? " PM" : " AM"; h = h % 12; if (h == 0) h = 12; }
    return pad2(d.getDate()) + "/" + pad2(d.getMonth() + 1) + "/" + d.getFullYear() + "  " + pad2(h) + ":" + pad2(d.getMinutes()) + suf;
}

function winVal(v:Dynamic):String { return (v == null) ? "-" : Std.string(v); }

// etiqueta del modo en que se jugo
function winModeName(v:Dynamic):String {
    if (v == "bot") return T(A("core.botplay", "BOTPLAY"));
    if (v == "practice") return T(A("menu.practice_mode_2", "PRACTICE MODE"));
    return "NORMAL";
}

// ---- Transicion de la ventana: aparece subiendo y se va bajando ----
var winT:Float = 1.0;               // 0 invisible, 1 completa
var winClosing:Bool = false;
var winFade:Array<Dynamic> = [];    // lo visible, con su posicion y opacidad finales

function winApply():Void {
    var e:Float = easeSmooth(winT);
    var off:Float = (1.0 - e) * 36.0 * ui;
    for (f in winFade) {
        f.o.alpha = f.a * e;
        if (f.o != winDim) f.o.y = f.y + off;
    }
}

function winDraw():Void {
    winPaint();
    winFade = [];
    if (winDim == null || winMode == 0) return;
    var all:Array<Dynamic> = [winDim, winBorder, winFill, winTitle, winBody];
    for (b in winRows.concat([winClose, winBack])) { all.push(b.bg); all.push(b.txt); }
    for (o in all) if (o.visible) winFade.push({o: o, y: o.y, a: (o == winDim) ? 0.7 : 1.0});
    winApply();
}

// cambia de pantalla dentro de la ventana (el fondo oscuro se queda)
function winSwap():Void {
    winT = prefAnim ? 0.0 : 1.0;
    winDraw();
    if (winDim != null) winDim.alpha = 0.7;
    var keep:Array<Dynamic> = [];
    for (f in winFade) if (f.o != winDim) keep.push(f);
    winFade = keep;
}

function winShut():Void {
    if (!prefAnim) { winMode = 0; winClosing = false; winDraw(); return; }
    winDraw();   // vuelve a tomar todo, incluido el fondo
    winClosing = true;
}

function winUpdate(dt:Float):Void {
    if (winMode == 0) return;
    if (winClosing) {
        winT = Math.max(0.0, winT - dt / 0.16);
        winApply();
        if (winT <= 0.0) { winClosing = false; winMode = 0; winDraw(); }
    } else if (winT < 1.0) {
        winT = Math.min(1.0, winT + dt / 0.22);
        winApply();
    }
}

function winPaint():Void {
    winBuild(); winHide();
    if (winMode == 0) return;
    var W:Float = Math.max(320.0, FlxG.width); var H:Float = Math.max(240.0, FlxG.height);
    var w:Float = Math.round(W * 0.56); var h:Float = Math.round(H * 0.86);
    var x:Float = Math.round((W - w) * 0.5); var y:Float = Math.round((H - h) * 0.5);
    var pad:Float = Math.round(12.0 * ui); var headH:Float = Math.round(70.0 * ui);
    boxAt(winDim, 0, 0, W, H, 0xFF000000, 0.7); winDim.visible = true;
    boxAt(winBorder, x - 3, y - 3, w + 6, h + 6, accent, 1.0); winBorder.visible = true;
    boxAt(winFill, x, y, w, h, C_PANEL, 1.0); winFill.visible = true;
    var title:String = (winMode == 1) ? T(A("menu.recent_songs", "RECENT SONGS")) : Std.string(winSongs[winSel].song).toUpperCase();
    winPut(winTitle, title, x + headH, y, w - headH * 2.0, headH, fsz(26), accent);
    winButton(winClose, "X", x + w - headH, y + pad * 0.5, headH - pad, headH - pad, fsz(24));

    var top:Float = y + headH;
    if (winMode == 1) {
        if (winSongs.length == 0) {
            winPut(winBody, T(A("menu.no_songs_yet_finish_one_to_see_it_here", "No songs yet.\nFinish one to see it here.")), x, top, w, h - headH, fsz(20), C_MUTED);
            return;
        }
        var rowH:Float = Math.floor((h - headH - pad) / 5.0);
        for (i in 0...winRows.length) {
            if (i >= winSongs.length) break;
            var s:Dynamic = winSongs[i];
            winButton(winRows[i], Std.string(s.song).toUpperCase() + "  [" + winModeName(s.mode) + "]\n" + winDate(s.date), x + pad, top + i * rowH, w - pad * 2.0, rowH - pad * 0.6, fsz(20));
        }
        return;
    }
    var d:Dynamic = winSongs[winSel];
    var txt:String = winDate(d.date) + "   [" + winModeName(d.mode) + "]\n\n"
        + T(A("menu.misses", "Misses: ")) + winVal(d.misses) + "\n"
        + T(A("menu.accuracy", "Accuracy: ")) + winVal(d.accuracy) + "%\n"
        + T(A("menu.score", "Score: ")) + winVal(d.score) + "\n\n"
        + T(A("menu.rank", "Rank: ")) + winVal(d.rank) + "   FC: " + winVal(d.fc) + "\n"
        + "Epic: " + winVal(d.epics) + "   Sick: " + winVal(d.sicks) + "   Good: " + winVal(d.goods) + "\n"
        + "Bad: " + winVal(d.bads) + "   Shit: " + winVal(d.shits) + "\n"
        + T(A("menu.times_played", "Times played: ")) + winVal(d.plays) + "   "
        + T(A("menu.best", "Best: ")) + winVal(d.best);
    var backH:Float = Math.round(60.0 * ui);
    winPut(winBody, txt, x, top, w, h - headH - backH - pad * 2.0, fsz(22), C_TEXT);
    winButton(winBack, T(A("menu.back", "Back")), x + w * 0.3, y + h - backH - pad, w * 0.4, backH, fsz(20));
}

function winOpen():Void {
    if (songsT >= 0.0) return;
    songsT = 0.0; songsList = null; ptrDown = false; dragTarget = "";
    playSfx("confirm");
}

function songsUpdate(dt:Float):Void {
    songsT += dt;
    // se lee despues de dibujar la ventana al menos una vez
    if (songsList == null && songsT > 0.15) {
        try { songsList = cbkSongsData().songs; } catch(e:Dynamic) { trace("[CBK] canciones: " + Std.string(e)); }
        if (songsList == null) songsList = [];
    }
    ovDibujar(T(A("menu.played_songs", "Songs played")), T(A("menu.loading_songs", "Loading songs...")), songsT / 0.6, true, 0.7);
    if (songsT < 0.6) return;
    songsT = -1.0; ovOcultar();
    winSongs = songsList; winMode = 1;
    winClosing = false; winT = prefAnim ? 0.0 : 1.0;
    winDraw();
}

function winGoBack():Void {
    if (winClosing) return;
    playSfx("scroll");
    if (winMode == 2) { winMode = 1; winSwap(); } else winShut();
}

function winTap(px:Float, py:Float):Void {
    if (winClosing) return;
    if (hitP(px, py, winClose)) { playSfx("scroll"); winShut(); return; }
    if (winMode == 2) { if (hitP(px, py, winBack)) winGoBack(); return; }
    for (i in 0...winRows.length) if (hitP(px, py, winRows[i])) { winSel = i; winMode = 2; playSfx("confirm"); winSwap(); return; }
}

function handleTapAt(px:Float, py:Float):Void {
    if (winMode != 0) { winTap(px, py); return; }
    if (hitP(px, py, pLast)) { winOpen(); return; }
    if (hitP(px, py, pStage)) { openStageList(); return; }
    if (hitP(px, py, pConfig)) { playSfx("scroll"); openSystemSettings(); return; }
    if (hitP(px, py, pState)) { stateTap(px); return; }
    for (b in btns) if (b.bg.visible && hit(px, py, b.x, b.y, b.w, b.h, 2.0)) { doAction(b.id); return; }
    if (hitP(px, py, pCats)) {
        activeSection = "cats";
        for (i in 0...catRows.length) if (catRows[i].bg.visible && hit(px, py, catRows[i].x, catRows[i].y, catRows[i].w, catRows[i].h, 2.0)) { selectCategory(i); return; }
        refreshView(); return;
    }
    if (hitP(px, py, pList)) {
        activeSection = "list";
        for (i in 0...listRows.length) {
            var lr:Dynamic = listRows[i];
            if (lr.bg.visible && i < items.length && hit(px, py, lr.x, lr.y, lr.w, lr.h, 2.0)) {
                if (i == optIdx && items[i].type == "cat") { selectCategory(items[i].target); return; }
                if (i == optIdx) { refreshView(); return; }
                optIdx = i; followListScroll(); triggerPulseAnim(); playSfx("scroll"); refreshView(); return;
            }
        }
        refreshView(); return;
    }
    if (hitP(px, py, pOpts)) {
        activeSection = "opts";
        for (a in actBtns) if (a.bg.visible && hit(px, py, a.x, a.y, a.w, a.h, 2.0)) { doAction(a.id); return; }
        for (c in chips) if (c.bg.visible && hit(px, py, c.x, c.y, c.w, c.h, 2.0)) {
            var cur:Dynamic = curItem();
            if (isItemLocked(cur)) return;
            applyOptionChoice(c.val); return;
        }
        refreshView(); return;
    }
    if (hitP(px, py, pDesc)) { activeSection = "desc"; refreshView(); }
}

function handleWheel():Void {
    try {
        if (FlxG.mouse == null || FlxG.mouse.wheel == 0.0) return;
        if (hitP(FlxG.mouse.x, FlxG.mouse.y, pCats)) catScrollTarget = clampScroll(Math.round(catScrollTarget) - FlxG.mouse.wheel, catKeys.length, catVis);
        else if (hitP(FlxG.mouse.x, FlxG.mouse.y, pList)) listScrollTarget = clampScroll(Math.round(listScrollTarget) - FlxG.mouse.wheel, items.length, listVis);
    } catch(e:Dynamic) {}
}

function handlePointer():Void {
    if (exiting) return;
    if (winMode == 0) handleWheel();
    var p:Dynamic = getPointerPos(); if (p == null) return;
    if (p.jp) {
        ptrDown = true; ptrStartX = p.x; ptrStartY = p.y; ptrMoved = false; dragTarget = "";
        if (winMode != 0) {}
        else if (hitP(p.x, p.y, pCats)) { dragTarget = "cats"; dragStartScroll = catScrollTarget; }
        else if (hitP(p.x, p.y, pList)) { dragTarget = "list"; dragStartScroll = listScrollTarget; }
    }
    if (ptrDown && p.pr) {
        if (Math.sqrt(Math.pow(p.x - ptrStartX, 2) + Math.pow(p.y - ptrStartY, 2)) > 12.0) ptrMoved = true;
        if (ptrMoved && dragTarget == "cats") catScrollTarget = clampScroll(dragStartScroll - (p.y - ptrStartY) / Math.max(1.0, catStep), catKeys.length, catVis);
        else if (ptrMoved && dragTarget == "list") listScrollTarget = clampScroll(dragStartScroll - (p.y - ptrStartY) / Math.max(1.0, listStep), items.length, listVis);
    }
    if (ptrDown && p.jr) {
        var wasMoved:Bool = ptrMoved; ptrDown = false; ptrMoved = false; dragTarget = "";
        if (!wasMoved) handleTapAt(p.x, p.y);
    }
}

function justKey(k:String):Bool {
    try {
        if (FlxG.keys == null) return false;
        switch (k) {
            case "A": return FlxG.keys.justPressed.A; case "D": return FlxG.keys.justPressed.D;
            case "W": return FlxG.keys.justPressed.W; case "S": return FlxG.keys.justPressed.S;
            case "R": return FlxG.keys.justPressed.R; case "UP": return FlxG.keys.justPressed.UP;
            case "DOWN": return FlxG.keys.justPressed.DOWN; case "LEFT": return FlxG.keys.justPressed.LEFT;
            case "RIGHT": return FlxG.keys.justPressed.RIGHT; case "ENTER": return FlxG.keys.justPressed.ENTER;
            case "SPACE": return FlxG.keys.justPressed.SPACE; case "ESC": return FlxG.keys.justPressed.ESCAPE;
        }
    } catch(e:Dynamic) {}
    return false;
}

// ============================================================================
// PANTALLA DE CARGA, SINCRONIZACION Y GUARDADO DEL .SOL
// ============================================================================
var cargaPaso:Int = 0;          // paso actual; -1 = menu listo
var cargaT:Float = 0.0;         // tiempo dentro del paso
var cargaHecho:Bool = false;    // el trabajo del paso ya corrio
var cargaError:Bool = false;
var ovFondo:FlxSprite = null;
var ovBorde:FlxSprite = null;
var ovCaja:FlxSprite = null;
var ovRiel:FlxSprite = null;
var ovBarra:FlxSprite = null;
var ovTitulo:FlxText = null;
var ovTexto:FlxText = null;

function cargaCrear():Void {
    ovFondo = addStatic(3, new FlxSprite(0, 0));
    ovBorde = addStatic(3, new FlxSprite(0, 0));
    ovCaja = addStatic(3, new FlxSprite(0, 0));
    ovRiel = addStatic(3, new FlxSprite(0, 0));
    ovBarra = addStatic(3, new FlxSprite(0, 0));
    ovTitulo = cargaTexto(); ovTexto = cargaTexto();
    cargaPaso = 0; cargaT = 0.0; cargaHecho = false; cargaError = false; guardaT = -1.0;
    ovDibujar("CBK HUD", T(A("menu.loading", "Loading...")), 0.0, false, 1.0);
}

function cargaTexto():FlxText {
    var t:FlxText = addStatic(3, new FlxText(0, 0, 200, "", 16));
    txtIdSeq++;
    t.ID = txtIdSeq;
    while (fitCache.length <= txtIdSeq) fitCache.push("");
    return t;
}

// ventana = true: caja sobre el fondo oscurecido; false: pantalla completa
function ovDibujar(titulo:String, texto:String, avance:Float, ventana:Bool, fondoA:Float):Void {
    var W:Float = Math.max(320.0, FlxG.width); var H:Float = Math.max(240.0, FlxG.height);
    var w:Float = Math.round(W * 0.46); var h:Float = Math.round(H * 0.32);
    var x:Float = Math.round((W - w) * 0.5); var y:Float = Math.round((H - h) * 0.5);
    boxAt(ovFondo, 0, 0, W, H, ventana ? 0xFF000000 : C_BG, fondoA); ovFondo.visible = true;
    ovBorde.visible = ventana; ovCaja.visible = ventana;
    if (ventana) {
        boxAt(ovBorde, x - 3, y - 3, w + 6, h + 6, accent, 1.0);
        boxAt(ovCaja, x, y, w, h, C_PANEL, 1.0);
    }
    winPut(ovTitulo, titulo, x, y + h * 0.08, w, h * 0.3, fsz(ventana ? 26 : 40), accent);
    winPut(ovTexto, texto, x, y + h * 0.42, w, h * 0.25, fsz(18), C_TEXT);
    var bw:Float = w * 0.8; var bh:Float = Math.max(8.0, 14.0 * ui);
    boxAt(ovRiel, x + w * 0.1, y + h * 0.76, bw, bh, C_DARK, 1.0); ovRiel.visible = true;
    boxAt(ovBarra, x + w * 0.1, y + h * 0.76, Math.max(1.0, bw * FlxMath.bound(avance, 0.0, 1.0)), bh, accent, 1.0);
    ovBarra.visible = avance > 0.0;
}

function ovOcultar():Void {
    for (o in [ovFondo, ovBorde, ovCaja, ovRiel, ovBarra, ovTitulo, ovTexto]) if (o != null) o.visible = false;
}

// un paso por vez, asi la pantalla se dibuja antes de cada trabajo pesado
function cargaTrabajo(paso:Int):Void {
    switch (paso) {
        case 0: cargaArmar();
        case 1: initCatalog(); initCompat();
        case 2: loadPrefs(); reviewAllPrefs();
        case 3: loadCategoryItems(catIdx); layoutUI(true); crearNieve();
    }
}

function cargaUpdate(dt:Float):Void {
    cargaT += dt;
    var sync:Bool = (cargaPaso == 2);
    if (!cargaHecho && cargaT > 0.05) {
        cargaHecho = true;
        try { cargaTrabajo(cargaPaso); }
        catch(e:Dynamic) { cargaError = true; trace("[CBKModMenu] carga, paso " + cargaPaso + ": " + Std.string(e)); }
    }
    var dur:Float = sync ? 0.6 : 0.15;   // tiempo minimo para que se alcance a ver
    var avance:Float = (cargaPaso + FlxMath.bound(cargaT / dur, 0.0, 1.0)) / 4.0;
    var aviso:String = cargaError ? T(A("menu.something_failed_check_the_log", "There was an error, check the log")) : "";
    if (sync) ovDibujar(T(A("menu.syncing", "Syncing")), (aviso != "") ? aviso : T(A("menu.reading_your_sol_settings", "Reading your .sol settings...")), cargaT / dur, true, 1.0);
    else ovDibujar("CBK HUD", (aviso != "") ? aviso : T(A("menu.loading", "Loading...")), avance, false, 1.0);
    if (!cargaHecho || cargaT < dur) return;
    cargaPaso++; cargaT = 0.0; cargaHecho = false;
    if (cargaPaso < 4) return;
    cargaPaso = -1;
    ovOcultar();
    resetPanelIntroAnim(); motionSettle = 3;
    startMenuMusic(); playSfx("open");
}

function guardaAbrir():Void {
    guardaT = 0.0; guardaHecho = false; guardaOk = false; ptrDown = false; dragTarget = "";
}

function guardaUpdate(dt:Float):Void {
    guardaT += dt;
    if (!guardaHecho && guardaT > 0.2) {
        guardaHecho = true;
        try { guardaOk = savePrefs(false); } catch(e:Dynamic) { guardaOk = false; trace("[CBKModMenu] .sol: " + Std.string(e)); }
        if (guardaOk) { triggerStateTransition(); playSfx("confirm"); }
        refreshView();
    }
    var texto:String = !guardaHecho ? T(A("menu.writing_the_sol", "Writing the .sol..."))
        : (guardaOk ? T(A("menu.saved_2", "Saved!")) : T(A("menu.could_not_save", "Could not save")));
    ovDibujar(T(A("menu.saving", "Saving")), texto, guardaT / 0.5, true, 0.7);
    if (guardaT >= (guardaOk ? 0.9 : 1.8)) { guardaT = -1.0; ovOcultar(); }
}

function cargaArmar():Void {
    var w:Float = Math.max(320.0, FlxG.width); var h:Float = Math.max(240.0, FlxG.height);
        bgBase = addStatic(L_BG, new FlxSprite(0, 0)); boxAt(bgBase, 0, 0, w, h, C_BG, 1.0);

        pTitle = mkPanel(); pDate = mkPanel(); pStage = mkPanel(); pConfig = mkPanel(); pState = mkPanel(); pLast = mkPanel();
        pCats = mkPanel(); pList = mkPanel(); pOpts = mkPanel(); pDesc = mkPanel(); pBtns = mkPanel(); pPrev = mkPanel(); pBot = mkPanel();
        lineaAcento = addStatic(L_UI, new FlxSprite(0, 0));

        titleTxt = mkTxt(200, 34); dateTxt = mkTxt(300, 24); stageTxt = mkTxt(150, 16); configTxt = mkTxt(200, 16);
        stateTxt = mkTxt(150, 14); lastTxt = mkTxt(200, 14);
        catsTitleTxt = mkTxt(150, 14); catRows = mkRows(catKeys.length);
        listTitleTxt = mkTxt(200, 14); listRows = mkRows(20);
        catBarTrack = addStatic(L_UI, new FlxSprite(0, 0)); catBarThumb = addStatic(L_UI, new FlxSprite(0, 0));
        listBarTrack = addStatic(L_UI, new FlxSprite(0, 0)); listBarThumb = addStatic(L_UI, new FlxSprite(0, 0));
        catBarTrack.visible = false; catBarThumb.visible = false; listBarTrack.visible = false; listBarThumb.visible = false;

        optsTitleTxt = mkTxt(400, 26); optsSubTxt = mkTxt(400, 16); optsBodyTxt = mkTxt(400, 18); optsBodyTxt.wordWrap = true;
        chips = []; for (i in 0...20) chips.push({bg: addStatic(L_UI, new FlxSprite(0, 0)), txt: mkTxt(100, 17), x: 0.0, y: 0.0, w: 10.0, h: 10.0, val: null});
        actBtns = []; for (d in [{id: "save", label: A("menu.save", "Save")}, {id: "import", label: A("menu.reset", "Reset")}]) {
            actBtns.push({id: d.id, label: d.label, bg: addStatic(L_UI, new FlxSprite(0, 0)), txt: mkTxt(100, 18), x: 0.0, y: 0.0, w: 10.0, h: 10.0});
        }

        descTitleTxt = mkTxt(200, 14); descHeadTxt = mkTxt(260, 21); descBodyTxt = mkTxt(260, 15); descBodyTxt.wordWrap = true;
        btnsTitleTxt = mkTxt(200, 13);
        var defs:Array<Dynamic> = [
            {id: "import", label: A("menu.reset_2", "Restart")},
            {id: "save", label: A("menu.confirm", "Confirm")},
            {id: "exit", label: A("menu.cancel", "Cancel")}
        ];
        btns = [];
        for (d in defs) btns.push({id: d.id, label: d.label, bg: addStatic(L_UI, new FlxSprite(0, 0)), icon: addObj(L_UI, new FlxSprite(0, 0)), txt: mkTxt(100, 15), pad: false, x: 0.0, y: 0.0, w: 10.0, h: 10.0, baseScale: 1.0});

        botTxt = mkTxt(400, 13); verTxt = mkTxt(200, 14);
        pvInit();
}

// ============================================================================
// 12. CICLO DE VIDA
// ============================================================================
function onCreate():Void {
    try {
        var returnedFromHudOptions:Bool = consumeReturnToHudFlag();
        cachedBaseDirs = null; _frameCounter = 0; frameClockTick = -1;
        busySettle = 3; motionSettle = 3; rowsForceFull = 3; rowsSettle = 0;
        allPanelsCache = null; cbkSavePending = false; cbkSaveDebounce = 0.0;
        ensureMinFps();
        cbkWasInOptionsState = false; cbkReturningToHud = false;
        menuLangIdx = -1;
        uiPulseTimer = 0.0; animPopTimer = 0.0;
        catTransTimer = 0.0; optTransTimer = 0.0; valTransTimer = 0.0; stateTransTimer = 0.0;
        activeBtnPressId = ""; btnPressTimer = 0.0; songPollTimer = 0.0;
        textIntroEntries = []; mobileFramesLoaded = false;
        cachedMobileFrames = null;
        resetPanelIntroAnim();

        winMode = 0; winDim = null; winClosing = false; winFade = []; winT = 1.0;
        initLayers(); isMobile = cbkIsMobile();
        var w:Float = Math.max(320.0, FlxG.width); var h:Float = Math.max(240.0, FlxG.height);
        activarNavidad();
        ui = h / 720.0;
        cargaCrear();   // el resto se arma por pasos en cargaUpdate()
    } catch(e:Dynamic) { trace("[CBKModMenu] onCreate error: " + Std.string(e)); }
}

function ensureMinFps():Void {
    try {
        prevDrawFps = FlxG.drawFramerate; prevUpdateFps = FlxG.updateFramerate; fpsRaised = false;
        if (FlxG.updateFramerate < cbkMinFps) { FlxG.updateFramerate = cbkMinFps; fpsRaised = true; }
        if (FlxG.drawFramerate < cbkMinFps) { FlxG.drawFramerate = cbkMinFps; fpsRaised = true; }
    } catch(e:Dynamic) {}
}

function restoreFps():Void {
    if (!fpsRaised) return;
    fpsRaised = false;
    try { FlxG.drawFramerate = prevDrawFps; FlxG.updateFramerate = prevUpdateFps; } catch(e:Dynamic) {}
}

function handleKeys():Void {
    var anyKey:Bool = true;
    try { if (FlxG.keys != null) anyKey = FlxG.keys.justPressed.ANY; } catch(e:Dynamic) { anyKey = true; }
    if (!anyKey) return;
    if (winMode != 0) { if (justKey("ESC")) winGoBack(); return; }

    if (justKey("ENTER")) { triggerSave(); return; }
    if (justKey("R")) { resetConfig(); return; }
    if (justKey("ESC")) { exitMenu(); return; }

    if (justKey("A")) { activeSection = "cats"; selectCategory(catIdx - 1); }
    else if (justKey("D")) { activeSection = "cats"; selectCategory(catIdx + 1); }

    if (items.length > 0) {
        if (justKey("UP") || justKey("W")) { activeSection = "list"; moveOption(-1); }
        else if (justKey("DOWN") || justKey("S")) { activeSection = "list"; moveOption(1); }
        else if (justKey("LEFT")) { activeSection = "opts"; stepOption(-1); }
        else if (justKey("SPACE") && curItem() != null && Std.string(curItem().key) == mcKey) {
            activeSection = "opts";
            if (mcCursor < 0) mcCursor = 0;
            if (!isItemLocked(curItem())) applyOptionChoice(curItem().options[mcCursor]);
        }
        else if (justKey("RIGHT") || justKey("SPACE")) { activeSection = "opts"; stepOption(1); }
    }
}

function onUpdate(elapsed:Float):Void {
    _frameCounter++;
    if (cbkOpenedOptionsFromHud) {
        var inOpts:Bool = isCurrentStateOptions();
        if (inOpts) cbkWasInOptionsState = true;
        else if (cbkWasInOptionsState) { consumeReturnToHudFlag(); switchToHudMenuState(); return; }
    }

    var dt:Float = FlxMath.bound(elapsed, 0.0, 0.05);
    moverFps();
    if (salidaMenuT >= 0.0) { salidaMenuUpdate(dt); return; }
    if (cargaPaso >= 0) { cargaUpdate(dt); return; }
    if (guardaT >= 0.0) { guardaUpdate(dt); return; }
    if (songsT >= 0.0) { songsUpdate(dt); return; }
    updateBasicAnimations(dt);
    for (b in btns) if (b.pad) b.icon.animation.frameIndex = (activeBtnPressId == b.id) ? 1 : 0;
    pvUpdate(dt);
    moverNieve(dt);
    winUpdate(dt);
    animarPaneles(dt);
    // el Conductor sigue a la cancion para que el ritmo quede sincronizado
    try { if (cbkMusicStarted && FlxG.sound.music != null) Conductor.songPosition = FlxG.sound.music.time; } catch(e:Dynamic) {}

    clockTimer += dt;
    if (clockTimer >= 0.25) {
        clockTimer = 0.0;
        var cs:String = clockString();
        var dateMaxH:Float = (pDate != null) ? (pDate.h - 4.0) : 0.0;
        if (cs != lastClockStr && dateTxt != null && dateTxt.text.length == cs.length) { lastClockStr = cs; dateTxt.text = cs; }   // mismo largo: sin reajustar tamaño
        if (cs != lastClockStr && dateTxt != null) { lastClockStr = cs; fitTxt(dateTxt, cs, fsz(24), C_TEXT, FlxTextAlign.CENTER, dateTxt.fieldWidth - 2.0, dateMaxH); registerTextIntro(dateTxt, 1, 0.0, 8.0, 1.0); }
    }

    if (cbkSavePending) {
        cbkSaveDebounce -= dt;
        if (cbkSaveDebounce <= 0.0) flushPendingSave();
    }

    if (savedFlashTimer > 0.0) { savedFlashTimer -= dt; if (savedFlashTimer <= 0.0) { savedFlashTimer = 0.0; refreshSaveVisuals(); } }

    if (Std.int(Math.max(320, FlxG.width)) != lastLayoutW || Std.int(Math.max(240, FlxG.height)) != lastLayoutH) { resetPanelIntroAnim(); layoutUI(true); if (winMode != 0) winDraw(); }

    handlePointer();
    if (exiting) return;
    handleKeys();
}

// baja el contador de FPS del engine a su franja, debajo del menu
function moverFps():Void {
    try {
        var st:Dynamic = FlxG.stage;
        if (fpsObj == null && _frameCounter % 60 == 1) {   // si no aparece, se busca 1 vez por segundo y no cada frame
            for (cont in [FlxG.game.parent, st]) {
                if (cont == null || fpsObj != null) continue;
                for (i in 0...cont.numChildren) {
                    var o:Dynamic = cont.getChildAt(i);
                    var n:String = Std.string(Type.getClassName(Type.getClass(o))).toLowerCase();
                    if (n.indexOf("fps") >= 0 || n.indexOf("debugdisplay") >= 0 || n.indexOf("counter") >= 0) { fpsObj = o; fpsOldY = o.y; break; }
                }
            }
        }
        if (fpsObj != null) {
            fpsObj.y = st.stageHeight - fpsObj.height - 4.0;
        }
    } catch(e:Dynamic) {}
}

function onDestroy():Void {
    if (fpsObj != null) { try { fpsObj.y = fpsOldY; } catch(e:Dynamic) {} fpsObj = null; }
    if (hasUnsavedChanges) savePrefs(true);
    restoreFps();
}
