// Capturas de pantalla: toca el botón FOTO (o pulsa F2)
// Va en: content/scripts/plugins/Capturas.hx

import openfl.display.Sprite;
import openfl.display.BitmapData;
import openfl.display.PNGEncoderOptions;
import openfl.text.TextField;
import openfl.text.TextFormat;
import sys.FileSystem;
import sys.io.File;

var CARPETA_ANDROID = '/storage/emulated/0/Pictures/ImpostorLegacy';
var CARPETA_PC = 'screenshots';
var OCULTAR = ['panelRendimiento', 'panelConsola', 'botonConsola', 'tarjetaError', 'notificaciones', 'botonCaptura'];

var boton;
var espera = 0;

function onLoad()
{
	var viejo = FlxG.game.parent.getChildByName('botonCaptura');
	if (viejo != null) FlxG.game.parent.removeChild(viejo);
	
	boton = new Sprite();
	boton.name = 'botonCaptura';
	boton.graphics.beginFill(0x000000, 0.45);
	boton.graphics.drawRoundRect(0, 0, 64, 40, 14, 14);
	boton.graphics.endFill();
	
	var texto = new TextField();
	texto.defaultTextFormat = new TextFormat('_sans', 14, 0xFFFFFF);
	texto.selectable = false;
	texto.mouseEnabled = false;
	texto.text = 'FOTO';
	texto.x = 12;
	texto.y = 10;
	texto.width = 50;
	texto.height = 22;
	boton.addChild(texto);
	FlxG.game.parent.addChild(boton);
	
	FlxG.signals.postUpdate.add(cadaFrame);
}

function onDestroy()
{
	FlxG.signals.postUpdate.remove(cadaFrame);
}

// oculta los paneles de los plugins para que no salgan en la foto
function mostrarPaneles(alfa)
{
	for (nombre in OCULTAR)
	{
		var panel = FlxG.game.parent.getChildByName(nombre);
		if (panel != null) panel.alpha = alfa;
	}
}

function avisar(mensaje)
{
	var aviso = new Sprite();
	aviso.name = 'aviso:' + mensaje;
	FlxG.game.parent.addChild(aviso);
}

function cadaFrame()
{
	boton.x = FlxG.stage.stageWidth - 74;
	boton.y = FlxG.stage.stageHeight * 0.45;
	
	// espera unos frames a que los paneles desaparezcan
	if (espera > 0)
	{
		espera--;
		if (espera == 0) capturar();
		return;
	}
	
	var mx = FlxG.stage.mouseX;
	var my = FlxG.stage.mouseY;
	var tocado = FlxG.mouse.justPressed && mx >= boton.x && mx <= boton.x + 64 && my >= boton.y && my <= boton.y + 40;
	
	if (tocado || FlxG.keys.justPressed.F2)
	{
		mostrarPaneles(0);
		espera = 3;
	}
}

function capturar()
{
	// primero se restauran, por si guardar falla
	var imagen = FlxG.stage.window.readPixels();
	mostrarPaneles(1);
	
	var foto = BitmapData.fromImage(imagen);
	var datos = foto.encode(foto.rect, new PNGEncoderOptions(true));
	
	// en Android va a Imágenes; en PC, junto al juego
	var carpeta = FileSystem.exists('/storage/emulated/0') ? CARPETA_ANDROID : CARPETA_PC;
	if (!FileSystem.exists(carpeta)) FileSystem.createDirectory(carpeta);
	var nombre = 'captura_' + Std.int(Date.now().getTime() / 1000) + '.png';
	File.saveBytes(carpeta + '/' + nombre, datos);
	
	foto.dispose();
	avisar('Guardada: ' + nombre);
	// la ruta completa queda en la consola CMD
	trace('Captura en: ' + FileSystem.absolutePath(carpeta + '/' + nombre));
}
