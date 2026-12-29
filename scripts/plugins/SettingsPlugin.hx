// content/scripts/plugins/SettingsPlugin.hx
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxSave;
import funkin.scripting.ScriptedState;
import funkin.Paths;
import openfl.media.Sound;
import sys.FileSystem;
import sys.io.File;

var settingsSave:FlxSave = null;

// Música propia del menú principal:
//   content/music/menu.ogg  -> archivo
//   content/music/menu.txt  -> página de audio de Newgrounds (PRUEBA, manda sobre el archivo si carga)
//       ejemplo: https://www.newgrounds.com/audio/listen/123456
var MUSICA_OGG = 'content/music/menu.ogg';
var MUSICA_LINK = 'content/music/menu.txt';
var cancionMenu = null;
var estadoMusica = '';    // se muestra en el menú principal para saber qué pasa
var avisoMusica = null;
var avisoTexto = '';
var avisoVida = 0.0;
var flote = 0.0;

// Botones del menú principal (de derecha a izquierda)
var BOTONES = [
	{state: 'CBKModMenu', titulo: 'tituloCBKHud', texto: 'CBK HUD', iconos: ['CBK', 'CBKLogo', 'CBKUmbreon']},
	{state: 'OstState', titulo: 'tituloOST', texto: 'OST', iconos: ['CBKost']}
];
var ESCALA = 1.5;
var MARGEN = 90; // deja libre la esquina del botón CMD
var SEPARACION = 10;
// píxeles vacíos arriba de cada ícono
var VACIO_ARRIBA = ['CBK' => 20, 'CBKLogo' => 34, 'CBKUmbreon' => 19, 'CBKost' => 31];

var creados = []; // {datos, icono, titulo, x, yIcono, yTitulo}
var elegido = null;
var tiempo = 0.0;
var abriendo = false;
var estadoVisto = null;
var enMenu = false;

var config:Dynamic = {
	cbkMod: true,
	muted: false,
	volume: 0.8,
	fpsCap: 120,
	notesTint: true,
	hudBar: true
};

function applyConfig() {
	if (config == null) return;
	if (config.muted != null) FlxG.sound.muted = (config.muted == true);
	if (config.volume != null) FlxG.sound.volume = config.volume;

	if (config.fpsCap != null && config.fpsCap > 0) {
		FlxG.drawFramerate = Std.int(config.fpsCap);
		FlxG.updateFramerate = Std.int(config.fpsCap);
	}
}

function loadConfig() {
	if (settingsSave == null || settingsSave.data == null) return;
	var d = settingsSave.data;
	if (d.cbkMod != null) config.cbkMod = d.cbkMod;
	if (d.muted != null) config.muted = d.muted;
	if (d.volume != null) config.volume = d.volume;
	if (d.fpsCap != null) config.fpsCap = d.fpsCap;
	if (d.notesTint != null) config.notesTint = d.notesTint;
	if (d.hudBar != null) config.hudBar = d.hudBar;
}

function saveConfig() {
	if (settingsSave == null || settingsSave.data == null || config == null) return;
	var d = settingsSave.data;
	d.cbkMod = config.cbkMod;
	d.muted = config.muted;
	d.volume = config.volume;
	d.fpsCap = config.fpsCap;
	d.notesTint = config.notesTint;
	d.hudBar = config.hudBar;
	settingsSave.flush();
	applyConfig();
}

function cargarImagen(nombre) {
	var grafico = Paths.image('freeplayMod/' + nombre);
	if (grafico != null) return grafico;
	return Paths.image('images/freeplayMod/' + nombre);
}

function esMenuPrincipal(state):Bool {
	if (state == null) return false;
	var nombre = Type.getClassName(Type.getClass(state));
	return nombre != null && StringTools.endsWith(nombre, 'MainMenuState');
}

function cargarMusica() {
	cancionMenu = null;
	try {
		estadoMusica = 'no encontré menu.ogg ni menu.txt en content/music/';
		if (FileSystem.exists(MUSICA_OGG)) {
			cancionMenu = Sound.fromFile(MUSICA_OGG);
			estadoMusica = cancionMenu != null ? 'usando menu.ogg' : 'no pude leer menu.ogg';
		}
		if (!FileSystem.exists(MUSICA_LINK)) return;
		var link = StringTools.trim(File.getContent(MUSICA_LINK));
		var marca = 'newgrounds.com/audio/listen/';
		var donde = link.indexOf(marca);
		if (donde == -1) {
			estadoMusica = 'menu.txt no tiene un enlace newgrounds.com/audio/listen/';
			return;
		}
		// el número de la canción es lo que va después de /listen/
		var id = Std.parseInt(link.substr(donde + marca.length));
		if (id == null) {
			estadoMusica = 'al enlace le falta el número de la canción';
			return;
		}
		estadoMusica = 'descargando de Newgrounds...';
		// descarga oficial: solo responde si el autor la permite
		var carga = Sound.loadFromFile('https://www.newgrounds.com/audio/download/' + id);
		carga.onComplete(function(sonido) {
			// si el motor no pudo leer el MP3, se queda la música que había
			if (sonido != null && sonido.length > 0) {
				cancionMenu = sonido;
				estadoMusica = 'usando la canción de Newgrounds';
			}
			else estadoMusica = 'el motor no pudo leer el MP3 de Newgrounds';
		});
		carga.onError(function(error) estadoMusica = 'falló la descarga: ' + error);
	} catch (e:Dynamic) {
		estadoMusica = 'error: ' + e;
	}
}

// cambia la música del motor por la tuya solo en el menú principal
function ponerMusica() {
	if (cancionMenu == null) return;
	if (FlxG.sound.music != null && Reflect.getProperty(FlxG.sound.music, '_sound') == cancionMenu) return;
	FlxG.sound.playMusic(cancionMenu, 0.7, true);
}

// el aviso solo sale cuando cambia algo y se quita a los 5 segundos
function mostrarEstado(elapsed:Float) {
	if (estadoMusica != avisoTexto) {
		avisoTexto = estadoMusica;
		avisoVida = 5.0;
		if (avisoMusica == null || FlxG.state.members.indexOf(avisoMusica) == -1) {
			avisoMusica = new FlxText(FlxG.width - 430, 12, 420, '', 18);
			avisoMusica.alignment = 'right';
			avisoMusica.scrollFactor.set();
			FlxG.state.add(avisoMusica);
		}
		avisoMusica.text = 'Música: ' + estadoMusica;
		avisoMusica.visible = true;
	}
	if (avisoVida > 0 && avisoMusica != null) {
		avisoVida -= elapsed;
		avisoMusica.alpha = Math.max(0, Math.min(1, avisoVida));
		if (avisoVida <= 0) avisoMusica.visible = false;
	}
}

function crearBotones() {
	var derecha = FlxG.width - MARGEN;
	var lado = Std.int(96 * ESCALA);

	for (datos in BOTONES) {
		var x = derecha - lado;

		// primer ícono que exista, empezando por uno al azar en CBK
		var icono = new FlxSprite();
		var grafico = null;
		var usado = datos.iconos[0];
		var inicio = datos.state == 'CBKModMenu' ? FlxG.random.int(0, datos.iconos.length - 1) : 0;
		for (i in 0...datos.iconos.length) {
			if (grafico == null) {
				usado = datos.iconos[(inicio + i) % datos.iconos.length];
				grafico = cargarImagen(usado);
			}
		}
		if (grafico != null) icono.loadGraphic(grafico);
		else icono.makeGraphic(64, 64, 0xFF3EE6B8);
		icono.setGraphicSize(lado, lado);
		icono.updateHitbox();
		icono.setPosition(x, FlxG.height - lado);

		// título: imagen si existe, si no texto
		var titulo;
		var imagenTitulo = cargarImagen(datos.titulo);
		if (imagenTitulo != null) {
			titulo = new FlxSprite();
			titulo.loadGraphic(imagenTitulo);
			titulo.scale.set(ESCALA, ESCALA);
			titulo.updateHitbox();
			titulo.height = 33 * ESCALA;
		} else {
			titulo = new FlxText(0, 0, lado, datos.texto, 28);
			titulo.alignment = 'center';
			titulo.color = 0xFF3EE6B8;
		}
		// justo encima del dibujo del ícono
		titulo.setPosition(x + (lado - titulo.width) / 2, icono.y + VACIO_ARRIBA.get(usado) * ESCALA - titulo.height - 4);

		for (cosa in [icono, titulo]) {
			cosa.antialiasing = true;
			cosa.scrollFactor.set();
			cosa.alpha = 0;
			FlxG.state.add(cosa);
		}

		creados.push({datos: datos, icono: icono, titulo: titulo, x: titulo.x, yTitulo: titulo.y, base: icono.scale.x, zoom: 1.0, yIcono: icono.y});
		derecha = x - SEPARACION;
	}
}

function reiniciarBotones() {
	creados = [];
	elegido = null;
	tiempo = 0;
	abriendo = false;
}

function elegir(boton) {
	elegido = boton;
	tiempo = 0;
}

function onLoad() {
	reiniciarBotones();
	settingsSave = new FlxSave();
	settingsSave.bind('cbk_settings_data');
	loadConfig();
	applyConfig();
	cargarMusica();
}

function onStateSwitchPost(newState) {
	reiniciarBotones();
	avisoMusica = null;
	avisoTexto = '';
	applyConfig();
}

function onUpdate(elapsed:Float) {
	// el nombre del state solo se consulta cuando cambia
	if (estadoVisto != FlxG.state) {
		estadoVisto = FlxG.state;
		enMenu = esMenuPrincipal(estadoVisto);
	}
	if (abriendo || !enMenu) return;
	ponerMusica();
	mostrarEstado(elapsed);

	// se crean aquí para que queden por encima del fondo del menú
	if (creados.length == 0 || FlxG.state.members.indexOf(creados[0].icono) == -1) {
		reiniciarBotones();
		crearBotones();
	}

	if (elegido != null) {
		// el título sube y los dos se desvanecen
		tiempo += elapsed / 0.35;
		var t = Math.min(1, tiempo);
		elegido.titulo.y = elegido.yTitulo - 200 * t * t;
		for (boton in creados) {
			boton.icono.alpha = 1 - t;
			boton.titulo.alpha = 1 - t;
		}
		if (t >= 1) {
			abriendo = true;
			var nombre = elegido.datos.state;
			FlxG.switchState(() -> new ScriptedState(nombre));
		}
		return;
	}

	flote += elapsed * 2.5;
	for (boton in creados) {
		// los íconos flotan suavemente
		boton.icono.y = boton.yIcono - (Math.sin(flote + boton.x * 0.02) + 1) * 3;
		boton.icono.alpha = Math.min(1, boton.icono.alpha + elapsed * 3);
		boton.titulo.alpha = boton.icono.alpha;

		// crece un poco al pasar por encima
		var meta = FlxG.mouse.overlaps(boton.icono) ? 1.1 : 1.0;
		if (boton.zoom != meta) {
			boton.zoom += (meta - boton.zoom) * Math.min(1, elapsed * 12);
			if (Math.abs(meta - boton.zoom) < 0.005) boton.zoom = meta;
			boton.icono.scale.set(boton.base * boton.zoom, boton.base * boton.zoom);
		}

		if (FlxG.mouse.justPressed && (FlxG.mouse.overlaps(boton.icono) || FlxG.mouse.overlaps(boton.titulo))) {
			elegir(boton);
			return;
		}
	}

	// tecla 7: CBK HUD, tecla 8: OST
	if (FlxG.keys.justPressed.SEVEN) elegir(creados[0]);
	else if (FlxG.keys.justPressed.EIGHT) elegir(creados[1]);
}

function getSetting(key:String) {
	if (config == null || key == null) return null;
	return Reflect.field(config, key);
}

function setSetting(key:String, value:Dynamic) {
	if (config == null || key == null) return;
	Reflect.setField(config, key, value);
	saveConfig();
}
