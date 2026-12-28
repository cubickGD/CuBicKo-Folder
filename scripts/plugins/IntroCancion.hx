// Intro animada con el nombre de la canción
// Va en: content/scripts/plugins/IntroCancion.hx
// Texto: songs/<canción>/info.txt (línea 1: canción; las demás salen debajo)

import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import funkin.Paths;

var ANCHO = 460;
var ALTO = 110; // crece según las líneas
var ENTRADA = 0.5;
var ESPERA = 2.5;
var SALIDA = 0.4;

var cartel;
var nombre;
var linea;
var extras = []; // líneas 2, 3, 4...
var espera = 2.5;
var tiempo = -1.0;
var cancionVista = null; // el PlayState que ya mostró su intro

function crearTexto(y, tam, color)
{
	var t = new TextField();
	t.defaultTextFormat = new TextFormat('_sans', tam, color, true);
	t.selectable = false;
	t.x = 24;
	t.y = y;
	t.width = ANCHO - 40;
	t.height = tam + 14;
	cartel.addChild(t);
	return t;
}

// alto del fondo y posición de la barra según las líneas extra
function ajustar(cantidad)
{
	var alto = ALTO + cantidad * 24;
	cartel.graphics.clear();
	cartel.graphics.beginFill(0x101018, 0.85);
	cartel.graphics.drawRoundRect(-20, 0, ANCHO + 20, alto, 24, 24);
	cartel.graphics.endFill();
	linea.y = alto - 18;
}

// el motor resuelve la ruta songs/<canción>/info.txt
function leerInfo(cancion)
{
	var ruta = 'songs/' + cancion.toLowerCase().split(' ').join('-') + '/info.txt';
	var contenido = Paths.getTextFromFile(ruta);
	
	var lineas = [];
	for (renglon in contenido.split('\n'))
	{
		var limpio = StringTools.trim(renglon);
		if (limpio != '') lineas.push(limpio);
	}
	
	if (lineas.length == 0) trace('Falta o está vacío: ' + ruta);
	return lineas;
}

function preparar()
{
	for (t in extras) cartel.removeChild(t);
	extras = [];
	
	var cancion = PlayState.SONG.song;
	var lineas = leerInfo(cancion);
	
	// sin archivo, usa el nombre de la canción
	nombre.text = lineas.length > 0 ? lineas[0] : cancion.split('-').join(' ').toUpperCase();
	
	for (i in 1...lineas.length)
	{
		var t = crearTexto(80 + (i - 1) * 24, 17, 0xCCCCCC);
		t.text = lineas[i];
		extras.push(t);
	}
	
	ajustar(extras.length);
	// más tiempo cuanto más texto haya
	espera = ESPERA + extras.length * 0.6;
}

function onLoad()
{
	var viejo = FlxG.game.parent.getChildByName('introCancion');
	if (viejo != null) FlxG.game.parent.removeChild(viejo);
	
	cartel = new Sprite();
	cartel.name = 'introCancion';
	cartel.mouseEnabled = false;
	cartel.mouseChildren = false;
	cartel.visible = false;
	
	crearTexto(10, 16, 0x3EE6B8).text = 'AHORA SUENA';
	nombre = crearTexto(34, 34, 0xFFFFFF);
	
	linea = new Sprite();
	linea.graphics.beginFill(0x3EE6B8);
	linea.graphics.drawRect(0, 0, ANCHO - 48, 4);
	linea.graphics.endFill();
	linea.x = 24;
	cartel.addChild(linea);
	ajustar(0);
	
	FlxG.game.parent.addChild(cartel);
	FlxG.signals.postUpdate.add(cadaFrame);
}

function onDestroy()
{
	FlxG.signals.postUpdate.remove(cadaFrame);
}

function cadaFrame()
{
	if (!Std.isOfType(FlxG.state, PlayState))
	{
		cartel.visible = false;
		tiempo = -1;
		cancionVista = null;
		return;
	}
	
	// empieza cuando suena la música, no durante la cuenta atrás
	if (cancionVista != FlxG.state && PlayState.SONG != null && Conductor.songPosition >= 0)
	{
		cancionVista = FlxG.state;
		preparar();
		tiempo = 0;
	}
	
	if (tiempo < 0) return;
	
	// se esconde con la pausa y sigue al volver
	if (FlxG.state.subState != null)
	{
		cartel.visible = false;
		return;
	}
	
	tiempo += FlxG.elapsed;
	if (tiempo > ENTRADA + espera + SALIDA)
	{
		cartel.visible = false;
		tiempo = -1;
		return;
	}
	
	var avance = Math.min(1, tiempo / ENTRADA);
	var suave = 1 - (1 - avance) * (1 - avance) * (1 - avance);
	if (tiempo > ENTRADA + espera) suave = 1 - (tiempo - ENTRADA - espera) / SALIDA;
	
	cartel.visible = true;
	cartel.x = -ANCHO * (1 - suave);
	cartel.y = FlxG.stage.stageHeight * 0.32;
	cartel.alpha = Math.max(0, Math.min(1, suave));
	linea.scaleX = Math.max(0, Math.min(1, (tiempo - 0.3) / 0.8));
}
