// Consola y notificaciones: traces, avisos y errores
// Toca el botón CMD (o pulsa F4) para abrirla
// Va en: content/scripts/plugins/Consola.hx

import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import crowplexus.iris.Iris;
import haxe.Log;
import funkin.Mods;
import funkin.backend.plugins.DebugTextPlugin;

var LINEAS = 12;
var ALTO_LINEA = 17;
var GUARDADAS = 100;

var panel;
var boton;
var letras;
var filas = [];
var mensajes = [];
var errores = 0;
var subida = 0;
var ocupado = false;
var ultimoAviso = -2000;
var sucio = false; // hay mensajes sin dibujar
var ultimoMotor = 0;
var vistoAncho = 0;
var vistoAlto = 0;

// tarjeta de error
var ANCHO_TARJETA = 340;
var ALTO_TARJETA = 112;
var ENTRADA = 350;
var ESPERA = 4000;
var SALIDA = 250;

var tarjeta;
var barra;
var titulo;
var cuerpo;
var origen;
var etiquetaEngine;
var etiquetaMod;
var inicioTarjeta = -1;
var mensajeTarjeta = '';
var repeticiones = 1;

var vistos = [];
var AVISO_ANCHO = 360;
var AVISO_ALTO = 56;
var DURACION = 3200;
var AVISO_MAXIMO = 3;

var capaAvisos;
var activas = []; // {sprite, icono, barra, inicio, y}

// datos de la partida para saber qué acaba de pasar
var partida = null;
var listado = false;
var tiempoEnCancion = 0.0;

var printOriginal;
var warnOriginal;
var errorOriginal;
var fatalOriginal;

function crearTexto(padre, x, y, ancho, texto)
{
	var t = new TextField();
	t.defaultTextFormat = new TextFormat('_sans', 13, 0xFFFFFF);
	t.selectable = false;
	t.mouseEnabled = false;
	t.x = x;
	t.y = y;
	t.width = ancho;
	t.height = ALTO_LINEA + 4;
	t.text = texto;
	padre.addChild(t);
	return t;
}

function caja(sprite, x, y, ancho, alto, color, opacidad)
{
	sprite.graphics.beginFill(color, opacidad);
	sprite.graphics.drawRect(x, y, ancho, alto);
	sprite.graphics.endFill();
}

function quitar(nombre)
{
	var viejo = FlxG.game.parent.getChildByName(nombre);
	if (viejo != null) FlxG.game.parent.removeChild(viejo);
}

function onLoad()
{
	quitar('panelConsola');
	quitar('botonConsola');
	quitar('tarjetaError');
	quitar('notificaciones');
	
	var ancho = FlxG.stage.stageWidth - 20;
	var alto = (LINEAS + 1) * ALTO_LINEA + 24;
	
	panel = new Sprite();
	panel.name = 'panelConsola';
	panel.visible = false;
	panel.x = 10;
	caja(panel, 0, 0, ancho, alto, 0x000000, 0.8);
	
	// barra de botones: subir, bajar, limpiar
	var nombres = ['SUBIR', 'BAJAR', 'LIMPIAR'];
	for (i in 0...3)
	{
		caja(panel, i * 90 + 4, 4, 84, 24, 0x444444, 1);
		crearTexto(panel, i * 90 + 18, 7, 70, nombres[i]);
	}
	
	for (i in 0...LINEAS)
		filas.push(crearTexto(panel, 6, 32 + i * ALTO_LINEA, ancho - 12, ''));
	
	boton = new Sprite();
	boton.name = 'botonConsola';
	letras = crearTexto(boton, 8, 9, 80, 'CMD');
	
	FlxG.game.parent.addChild(panel);
	FlxG.game.parent.addChild(boton);
	
	capaAvisos = new Sprite();
	capaAvisos.name = 'notificaciones';
	capaAvisos.mouseEnabled = false;
	capaAvisos.mouseChildren = false;
	FlxG.game.parent.addChild(capaAvisos);
	
	crearTarjeta();
	enganchar();
	pintarBoton();
	colocar();
	FlxG.signals.postUpdate.add(cadaFrame);
}

function crearEtiqueta(color)
{
	var etiqueta = new Sprite();
	var t = crearTexto(etiqueta, 6, 1, 160, '');
	tarjeta.addChild(etiqueta);
	return {sprite: etiqueta, texto: t, color: color};
}

function escribirEtiqueta(etiqueta, valor, x)
{
	var corto = valor.length > 20 ? valor.substr(0, 19) + '…' : valor;
	etiqueta.texto.text = corto;
	var ancho = etiqueta.texto.textWidth + 16;
	etiqueta.sprite.graphics.clear();
	etiqueta.sprite.graphics.beginFill(etiqueta.color);
	etiqueta.sprite.graphics.drawRoundRect(0, 0, ancho, 20, 10, 10);
	etiqueta.sprite.graphics.endFill();
	etiqueta.sprite.x = x;
	etiqueta.sprite.y = 8;
	return ancho;
}

function crearTarjeta()
{
	tarjeta = new Sprite();
	tarjeta.name = 'tarjetaError';
	tarjeta.visible = false;
	tarjeta.y = 10;
	caja(tarjeta, 0, 0, ANCHO_TARJETA, ALTO_TARJETA, 0x16161C, 0.95);
	caja(tarjeta, 0, 0, 5, ALTO_TARJETA, 0xFF4444, 1);
	
	etiquetaEngine = crearEtiqueta(0x2D6CDF);
	etiquetaMod = crearEtiqueta(0x8E44AD);
	
	titulo = crearTexto(tarjeta, 12, 33, ANCHO_TARJETA - 20, '');
	titulo.textColor = 0xFF6666;
	
	cuerpo = crearTexto(tarjeta, 12, 51, ANCHO_TARJETA - 20, '');
	cuerpo.multiline = true;
	cuerpo.wordWrap = true;
	cuerpo.height = 36;
	
	origen = crearTexto(tarjeta, 12, 88, ANCHO_TARJETA - 20, '');
	origen.textColor = 0x999999;
	
	barra = new Sprite();
	barra.y = ALTO_TARJETA - 3;
	caja(barra, 0, 0, ANCHO_TARJETA, 3, 0xFF4444, 1);
	tarjeta.addChild(barra);
	
	FlxG.game.parent.addChild(tarjeta);
}

// saca el nombre del mod de la ruta del script con el error
function nombreMod(pos)
{
	if (pos != null)
	{
		var partes = pos.fileName.split('content/');
		if (partes.length > 1 && partes[1].split('/')[0] != 'scripts') return partes[1].split('/')[0];
	}
	var actual = Mods.currentModDirectory;
	return actual != null && actual != '' ? actual : 'Sin mod';
}

function mostrarTarjeta(valor, pos)
{
	var mensaje = Std.string(valor);
	var ahora = Lib.getTimer();
	
	// el mismo error seguido no reinicia la animación
	if (tarjeta.visible && mensaje == mensajeTarjeta)
	{
		repeticiones++;
		titulo.text = 'ERROR  x' + repeticiones;
		if (ahora - inicioTarjeta > ENTRADA) inicioTarjeta = ahora - ENTRADA;
		return;
	}
	
	mensajeTarjeta = mensaje;
	repeticiones = 1;
	inicioTarjeta = ahora;
	
	var ancho = escribirEtiqueta(etiquetaEngine, 'NMV ' + version, 12);
	escribirEtiqueta(etiquetaMod, nombreMod(pos), 18 + ancho);
	
	titulo.text = 'ERROR';
	cuerpo.text = mensaje;
	origen.text = pos == null ? '' : pos.fileName.split('/').pop() + '  línea ' + pos.lineNumber;
	
	tarjeta.x = FlxG.stage.stageWidth;
	tarjeta.visible = true;
}

// entra con rebote, tiembla, espera y sale
function animarTarjeta()
{
	if (!tarjeta.visible) return;
	
	var tiempo = Lib.getTimer() - inicioTarjeta;
	var fuera = FlxG.stage.stageWidth;
	var destino = fuera - ANCHO_TARJETA - 10;
	var x = destino;
	
	if (tiempo < ENTRADA)
	{
		var t = tiempo / ENTRADA - 1;
		x = fuera + (destino - fuera) * (t * t * (2.7 * t + 1.7) + 1);
	}
	else if (tiempo < ENTRADA + 300)
	{
		var resto = 1 - (tiempo - ENTRADA) / 300;
		x = destino + Math.sin(tiempo / 18) * 6 * resto;
	}
	else if (tiempo > ENTRADA + ESPERA)
	{
		var t = (tiempo - ENTRADA - ESPERA) / SALIDA;
		if (t >= 1)
		{
			tarjeta.visible = false;
			return;
		}
		x = destino + (fuera - destino) * t * t;
	}
	
	tarjeta.x = x;
	barra.scaleX = Math.max(0, Math.min(1, 1 - (tiempo - ENTRADA) / ESPERA));
}

function enganchar()
{
	// devuelve las funciones originales para no encadenar al recargar
	FunkinScript.init();
	
	printOriginal = Iris.print;
	warnOriginal = Iris.warn;
	errorOriginal = Iris.error;
	fatalOriginal = Iris.fatal;
	
	Iris.print = alPrint;
	Iris.warn = alWarn;
	Iris.error = alError;
	Iris.fatal = alFatal;
	Log.trace = alTrace;
}

function alPrint(x, ?pos)
{
	printOriginal(x, pos);
	agregar(x, pos, 0xFFFFFF, false);
}

function alWarn(x, ?pos)
{
	warnOriginal(x, pos);
	agregar(x, pos, 0xFFCC33, false);
}

function alError(x, ?pos)
{
	errorOriginal(x, pos);
	agregar(x, pos, 0xFF5555, true);
}

function alFatal(x, ?pos)
{
	fatalOriginal(x, pos);
	agregar(x, pos, 0xFF5555, true);
}

function alTrace(v, ?infos)
{
	Sys.println(Std.string(v));
	agregar(v, infos, 0x99DDFF, false);
}

function agregar(valor, pos, color, esError)
{
	if (ocupado) return;
	ocupado = true;
	
	var texto = Std.string(valor).split('\n').join(' ');
	if (pos != null) texto = pos.fileName.split('/').pop() + ':' + pos.lineNumber + '  ' + texto;
	
	// los mensajes repetidos se cuentan en una sola línea
	var ultimo = mensajes.length > 0 ? mensajes[mensajes.length - 1] : null;
	if (ultimo != null && ultimo.texto == texto) ultimo.veces++;
	else
	{
		mensajes.push({texto: texto, crudo: Std.string(valor), color: color, veces: 1});
		if (mensajes.length > GUARDADAS) mensajes.shift();
		if (esError) errores++;
	}
	
	// se dibuja una sola vez por frame, aunque lleguen muchos mensajes
	sucio = true;
	if (esError) mostrarTarjeta(valor, pos);
	else if (color == 0xFFFFFF) avisarScript(valor, pos);
	ocupado = false;
}

// errores del motor que no pasan por los scripts (sintaxis, shaders...)
// el motor solo los escribe en pantalla con Dev Mode activado
function leerMotor()
{
	if (DebugTextPlugin.instance == null) return;
	
	// basta con revisar 5 veces por segundo
	if (Lib.getTimer() - ultimoMotor < 200) return;
	ultimoMotor = Lib.getTimer();
	
	var activos = [];
	for (txt in DebugTextPlugin.instance.members)
	{
		if (txt == null || !txt.alive) continue;
		
		var rojo = txt.color == -65536;
		if (!rojo && txt.color != -256) continue;
		
		var mensaje = txt._trace;
		var clave = mensaje + '|' + txt.traceCount;
		activos.push(clave);
		
		if (vistos.indexOf(clave) != -1 || yaCapturado(mensaje)) continue;
		agregar(mensaje, null, rojo ? 0xFF5555 : 0xFFCC33, rojo);
	}
	vistos = activos;
}

// para no repetir los que ya llegaron desde un script
function yaCapturado(mensaje)
{
	for (m in mensajes)
		if (mensaje.indexOf('] - ' + m.crudo) != -1) return true;
	return false;
}

// manda los print/trace de los scripts a Notificaciones
function avisarScript(valor, pos)
{
	// como mucho uno cada 1,5 segundos; todos quedan en la consola
	if (Lib.getTimer() - ultimoAviso < 1500) return;
	ultimoAviso = Lib.getTimer();
	
	var archivo = pos == null ? 'script' : pos.fileName.split('/').pop();
	notificar(nombreMod(pos) + ' · ' + archivo, Std.string(valor).split('\n').join(' '), 0x99DDFF, '>');
}

function pintarBoton()
{
	boton.graphics.clear();
	caja(boton, 0, 0, 80, 36, errores > 0 ? 0xAA2222 : 0x000000, 0.6);
	letras.text = errores > 0 ? 'CMD (' + errores + ')' : 'CMD';
}

function pintar()
{
	var fin = mensajes.length - subida;
	var inicio = Std.int(Math.max(0, fin - LINEAS));
	
	for (i in 0...LINEAS)
	{
		var m = inicio + i < fin ? mensajes[inicio + i] : null;
		var color = m == null ? 0xFFFFFF : m.color;
		var linea = m == null ? '' : (m.veces > 1 ? '[' + m.veces + '] ' : '') + m.texto;
		
		// cambiar un TextField cuesta: solo si es distinto
		if (filas[i].textColor != color) filas[i].textColor = color;
		if (filas[i].text != linea) filas[i].text = linea;
	}
}

// botón abajo a la derecha y la consola encima
function colocar()
{
	vistoAncho = FlxG.stage.stageWidth;
	vistoAlto = FlxG.stage.stageHeight;
	boton.x = FlxG.stage.stageWidth - 90;
	boton.y = FlxG.stage.stageHeight - 46;
	panel.y = boton.y - ((LINEAS + 1) * ALTO_LINEA + 30);
}

// se ejecuta en todas las pantallas, también con la pausa u opciones abiertas
function onDestroy()
{
	FlxG.signals.postUpdate.remove(cadaFrame);
}

function cadaFrame()
{
	if (panel == null) return;
	
	recogerAvisos();
	revisarPartida();
	animar();
	if (FlxG.stage.stageWidth != vistoAncho || FlxG.stage.stageHeight != vistoAlto) colocar();
	leerMotor();
	if (sucio)
	{
		sucio = false;
		pintarBoton();
		if (panel.visible) pintar();
	}
	animarTarjeta();
	
	var mx = FlxG.stage.mouseX;
	var my = FlxG.stage.mouseY;
	var toque = FlxG.mouse.justPressed;
	
	// tocar la tarjeta abre la consola
	var enTarjeta = toque && tarjeta.visible && mx >= tarjeta.x && mx <= tarjeta.x + ANCHO_TARJETA && my >= tarjeta.y && my <= tarjeta.y + ALTO_TARJETA;
	if (enTarjeta)
	{
		tarjeta.visible = false;
		panel.visible = true;
		errores = 0;
		subida = 0;
		pintarBoton();
		pintar();
		return;
	}
	
	if (FlxG.keys.justPressed.F4 || (toque && mx >= boton.x && mx <= boton.x + 80 && my >= boton.y && my <= boton.y + 36))
	{
		panel.visible = !panel.visible;
		errores = 0;
		subida = 0;
		pintarBoton();
		pintar();
		return;
	}
	
	if (!panel.visible || !toque) return;
	
	var px = mx - panel.x;
	var py = my - panel.y;
	if (py < 4 || py > 28 || px < 0 || px > 270) return;
	
	var cual = Std.int(px / 90);
	if (cual == 0) subida = Std.int(Math.min(subida + LINEAS, Math.max(0, mensajes.length - LINEAS)));
	else if (cual == 1) subida = Std.int(Math.max(0, subida - LINEAS));
	else
	{
		mensajes = [];
		errores = 0;
		subida = 0;
		pintarBoton();
	}
	pintar();
}

function notificar(titulo, mensaje, color, simbolo)
{
	var tarjeta = new Sprite();
	tarjeta.graphics.beginFill(0x101018, 0.92);
	tarjeta.graphics.drawRoundRect(0, 0, AVISO_ANCHO, AVISO_ALTO, 18, 18);
	tarjeta.graphics.endFill();
	
	var icono = new Sprite();
	icono.graphics.beginFill(color);
	icono.graphics.drawCircle(0, 0, 16);
	icono.graphics.endFill();
	icono.x = 30;
	icono.y = AVISO_ALTO / 2 - 2;
	tarjeta.addChild(icono);
	
	var letra = textoAviso(icono, -20, -13, 40, 18, 0x101018, simbolo);
	letra.width = 40;
	letra.x = -letra.textWidth / 2 - 2;
	
	textoAviso(tarjeta, 56, 6, AVISO_ANCHO - 66, 13, color, titulo);
	textoAviso(tarjeta, 56, 24, AVISO_ANCHO - 66, 16, 0xFFFFFF, mensaje);
	
	// barra que muestra el tiempo que queda
	var barra = new Sprite();
	barra.graphics.beginFill(color);
	barra.graphics.drawRect(0, 0, AVISO_ANCHO - 28, 3);
	barra.graphics.endFill();
	barra.x = 14;
	barra.y = AVISO_ALTO - 6;
	tarjeta.addChild(barra);
	
	tarjeta.alpha = 0;
	capaAvisos.addChild(tarjeta);
	activas.push({sprite: tarjeta, icono: icono, barra: barra, inicio: Lib.getTimer(), y: -AVISO_ALTO});
	
	if (activas.length > AVISO_MAXIMO) capaAvisos.removeChild(activas.shift().sprite);
}

function textoAviso(padre, x, y, ancho, tam, color, valor)
{
	var t = new TextField();
	t.defaultTextFormat = new TextFormat('_sans', tam, color, true);
	t.selectable = false;
	t.mouseEnabled = false;
	t.x = x;
	t.y = y;
	t.width = ancho;
	t.height = tam + 10;
	t.text = valor;
	padre.addChild(t);
	return t;
}

// avisa de los scripts al entrar en una canción
function revisarPartida()
{
	if (!Std.isOfType(FlxG.state, PlayState))
	{
		partida = null;
		return;
	}
	
	var juego = FlxG.state;
	if (partida != juego)
	{
		partida = juego;
		listado = false;
		tiempoEnCancion = 0;
		return;
	}
	
	// al segundo de entrar, cuando ya cargó todo
	tiempoEnCancion += FlxG.elapsed;
	if (!listado && tiempoEnCancion > 1)
	{
		listado = true;
		avisarScripts(juego);
	}
}

// cuántos scripts cargó la canción y de qué mods
function avisarScripts(juego)
{
	var total = 0;
	var mods = [];
	
	for (grupo in [juego.scripts, juego.eventScripts, juego.noteTypeScripts])
	{
		if (grupo == null) continue;
		
		for (script in grupo.members)
		{
			total++;
			var partes = script.name.split('content/');
			if (partes.length < 2) continue;
			
			var mod = partes[1].split('/')[0];
			if (mod != 'scripts' && mod != 'songs' && mods.indexOf(mod) == -1) mods.push(mod);
		}
	}
	
	if (total == 0) return;
	var detalle = mods.length > 0 ? ': ' + mods.join(', ') : '';
	notificar('SCRIPTS', total + ' cargados' + detalle, 0xAA88FF, '#');
}

// avisos que dejan otros scripts (por ejemplo, Capturas)
function recogerAvisos()
{
	// recoge los avisos que dejan otros scripts
	var padre = FlxG.game.parent;
	var i = padre.numChildren - 1;
	while (i >= 0)
	{
		var hijo = padre.getChildAt(i);
		i--;
		if (hijo.name == null) continue;
		
		if (hijo.name.indexOf('aviso:') != 0) continue;
		
		padre.removeChild(hijo);
		notificar('AVISO', hijo.name.substr(6), 0x3EE6B8, 'i');
	}
	
}

// entran con rebote, se acomodan suavemente y salen hacia un lado
function animar()
{
	var ahora = Lib.getTimer();
	var centro = (FlxG.stage.stageWidth - AVISO_ANCHO) / 2;
	var n = activas.length - 1;
	
	while (n >= 0)
	{
		var aviso = activas[n];
		var tiempo = ahora - aviso.inicio;
		
		var destino = 10 + n * (AVISO_ALTO + 8);
		aviso.y += (destino - aviso.y) * Math.min(1, FlxG.elapsed * 14);
		
		var x = centro;
		var alfa = 1.0;
		var escala = 1.0;
		
		if (tiempo < 350)
		{
			var t = tiempo / 350 - 1;
			escala = 0.6 + 0.4 * (t * t * (2.7 * t + 1.7) + 1);
			alfa = Math.min(1, tiempo / 150);
		}
		else if (tiempo > DURACION)
		{
			var t = Math.min(1, (tiempo - DURACION) / 300);
			x = centro + t * t * 200;
			alfa = 1 - t;
		}
		
		aviso.sprite.scaleX = escala;
		aviso.sprite.scaleY = escala;
		aviso.sprite.x = x + AVISO_ANCHO * (1 - escala) / 2;
		aviso.sprite.y = aviso.y;
		aviso.sprite.alpha = alfa;
		
		// el icono late una vez al llegar
		var latido = tiempo > 250 && tiempo < 650 ? Math.sin((tiempo - 250) / 400 * Math.PI) * 0.3 : 0;
		aviso.icono.scaleX = 1 + latido;
		aviso.icono.scaleY = 1 + latido;
		aviso.barra.scaleX = Math.max(0, 1 - tiempo / DURACION);
		
		if (tiempo > DURACION + 300)
		{
			capaAvisos.removeChild(aviso.sprite);
			activas.splice(n, 1);
		}
		n--;
	}
}
