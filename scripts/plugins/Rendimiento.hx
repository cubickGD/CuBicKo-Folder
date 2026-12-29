// Monitor de rendimiento: usa la opción "Debug Display Type" del motor
// Va en: content/scripts/plugins/Rendimiento.hx
// Usa los botones < > del panel (o F6) para cambiar de página.
// "Espacio y RAM" se calcula solo; sal y vuelve a entrar para recalcular.

import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.system.System;
import funkin.backend.DebugDisplay;
import sys.FileSystem;
import sys.io.File;
import haxe.Json;
import funkin.FunkinAssets;

// pon 'Simple' o 'Advanced' si tu APK no muestra la opción; '' = usar la opción
var FORZAR = '';

var MUESTRAS = 240; // para el 1% bajo
var ANCHO = 310;
var ESCALA = 0.8; // tamaño del panel
var mini = true; // solo el número de FPS

var panel;
var fondo;
var texto;
var frames = [];
var indice = 0;
var fondoDibujado = '';
var ultimo = 0;
var pico = 0.0;
var enlazado = false;
var ultimoDibujo = 0;

var ARCHIVO_MODS = 'rendimiento_mods.txt';
var lineasMods = []; // resultado del último cálculo
var calculado = false;
var midiendo = false; // hay una medición en segundo plano
var inicioMedida = 0;
var globales = [];
var lineasNivel = [];
var cancionMedida = ''; // canción ya medida o midiéndose
var archivoNivel = '';
var midiendoNivel = false;
var ultimaRevision = 0;
var inicioNivel = 0;

var TITULOS = ['Resumen', 'Rendimiento', 'Memoria', 'Juego', 'Partida', 'Objetos', 'Sistema', 'Espacio y RAM'];
var pagina = 0;
var modoPrevio = '';
var altoPanel = 112;

var ARCHIVO = 'rendimiento_sistema.txt';
var textoRam = 'RAM: no disponible';
var textoDisco = 'Memoria: no disponible';
var ultimaLectura = -100000;

var numero;
var resumen;
var extremos;
var anim = 1.0; // avance de la animación de página (0 a 1)
var paginaDibujada = -1;
var altoFondo = 112.0; // alto del fondo mientras se anima
var lecturas = []; // FPS del contador en los últimos 30 segundos

function onLoad()
{
	// al recargar los plugins, quita el panel anterior
	var viejo = FlxG.game.parent.getChildByName('panelRendimiento');
	if (viejo != null) FlxG.game.parent.removeChild(viejo);
	
	panel = new Sprite();
	panel.name = 'panelRendimiento';
	panel.mouseEnabled = false;
	panel.mouseChildren = false;
	panel.visible = false;
	panel.x = FlxG.save.data.rendX != null ? FlxG.save.data.rendX : FlxG.width;
	panel.y = FlxG.save.data.rendY != null ? FlxG.save.data.rendY : FlxG.height;
	
	panel.scaleX = ESCALA;
	panel.scaleY = ESCALA;
	if (FlxG.save.data.rendMini != null) mini = FlxG.save.data.rendMini;
	
	fondo = new Sprite();
	panel.addChild(fondo);
	
	texto = new TextField();
	texto.defaultTextFormat = new TextFormat('_sans', 14, 0xFFFFFF);
	texto.selectable = false;
	texto.multiline = true;
	texto.x = 8;
	texto.y = 76;
	texto.width = ANCHO - 12;
	panel.addChild(texto);
	
	// número grande de FPS y datos al lado
	numero = new TextField();
	numero.defaultTextFormat = new TextFormat('_sans', 30, 0xFFFFFF, true);
	numero.selectable = false;
	numero.x = 8;
	numero.y = 2;
	numero.width = 70;
	numero.height = 40;
	panel.addChild(numero);
	
	resumen = new TextField();
	resumen.defaultTextFormat = new TextFormat('_sans', 13, 0xCCCCCC);
	resumen.selectable = false;
	resumen.multiline = true;
	resumen.x = 80;
	resumen.y = 4;
	resumen.width = ANCHO - 86;
	resumen.height = 56;
	panel.addChild(resumen);
	
	// FPS bajo, medio y alto
	extremos = new TextField();
	extremos.defaultTextFormat = new TextFormat('_sans', 13, 0xFFFFFF);
	extremos.selectable = false;
	extremos.x = 8;
	extremos.y = 55;
	extremos.width = ANCHO - 12;
	extremos.height = 20;
	panel.addChild(extremos);
	
	FlxG.game.parent.addChild(panel);
	enlazar();
	FlxG.signals.postUpdate.add(cadaFrame);
}

// sustituye el contador del motor por este panel
function enlazar()
{
	if (enlazado || DebugDisplay.instance == null) return;
	
	DebugDisplay.instance.alpha = 0;
	DebugDisplay.instance.updateText = actualizar;
	enlazado = true;
}

// guarda la duración de cada frame para el mínimo y el 1% bajo
// se ejecuta en todas las pantallas, también con la pausa u opciones abiertas
function onDestroy()
{
	FlxG.signals.postUpdate.remove(cadaFrame);
}

function cadaFrame()
{
	enlazar();
	
	var ahora = Lib.getTimer();
	var delta = (ahora - ultimo) / 1000;
	ultimo = ahora;
	
	// ignora cargas y pausas largas
	if (delta <= 0 || delta > 0.5) delta = 0;
	
	animar(delta);
	revisarToque();
	// mirar el disco 2 veces por segundo basta mientras se mide
	if ((midiendo || midiendoNivel) && ahora - ultimaRevision >= 500)
	{
		ultimaRevision = ahora;
		revisarMedida();
		if (midiendoNivel && Std.isOfType(FlxG.state, PlayState)) revisarNivel();
	}
	if (delta == 0) return;
	
	// buffer circular: no mueve toda la lista en cada frame
	if (frames.length < MUESTRAS) frames.push(delta);
	else frames[indice] = delta;
	indice = (indice + 1) % MUESTRAS;
}

// el motor llama a esto unas 10 veces por segundo
function actualizar()
{
	var modo = FORZAR != '' ? FORZAR : ClientPrefs.fpsDisplayType;
	
	DebugDisplay.instance.visible = true;
	DebugDisplay.instance.alpha = 0;
	panel.visible = modo == 'Simple' || modo == 'Advanced';
	if (!panel.visible) return;
	
	// al cambiar la opción, empieza en su página (después, solo a mano)
	if (modo != modoPrevio)
	{
		modoPrevio = modo;
		var guardada = FlxG.save.data.rendPagina;
		// al abrir el juego vuelve a la última página usada
		if (paginaDibujada == -1 && guardada != null && guardada < TITULOS.length) pagina = guardada;
		else pagina = modo == 'Advanced' ? 1 : 0;
	}
	
	var memoria = System.totalMemory / 1048576;
	if (memoria > pico) pico = memoria;
	// redibujar solo 2 veces por segundo para no gastar rendimiento
	if (Lib.getTimer() - ultimoDibujo >= 500)
	{
		var actual = DebugDisplay.instance.currentFPS;
		if (actual > 0) lecturas.push(actual);
		if (lecturas.length > 60) lecturas.shift();
		dibujar();
	}
	leerSistema();
}

// cambia de página o pide el cálculo al tocar el panel
function revisarToque()
{
	if (panel == null || !panel.visible) return;
	
	// en un nivel mide la canción y su mod; en menús, los globales
	if (Std.isOfType(FlxG.state, PlayState))
	{
		calculado = false;
		if (pagina == 7 && !mini && PlayState.SONG != null && PlayState.SONG.song != cancionMedida)
		{
			calcularNivel();
			dibujar();
		}
	}
	else if (pagina == 7 && !mini && !calculado && !midiendo)
	{
		calcularMods();
		dibujar();
	}
	
	var paso = FlxG.keys.justPressed.F6 && !mini ? 1 : 0;
	
	// solo responden los botones; el resto del cuadro no hace nada
	if (FlxG.mouse.justPressed)
	{
		var x = (FlxG.stage.mouseX - panel.x) / ESCALA;
		var y = (FlxG.stage.mouseY - panel.y) / ESCALA;
		
		// botón de minimizar o abrir
		var bx = mini ? 68 : ANCHO - 34;
		if (x >= bx - 4 && x <= bx + 34 && y >= 0 && y <= 36)
		{
			mini = !mini;
			FlxG.save.data.rendMini = mini;
			FlxG.save.flush();
			dibujar();
			return;
		}
		
		if (!mini && y >= altoPanel - 34 && y <= altoPanel)
		{
			if (x >= 0 && x <= 80) paso = -1;
			else if (x >= ANCHO - 80 && x <= ANCHO) paso = 1;
		}
	}
	
	if (paso != 0)
	{
		pagina = (pagina + paso + TITULOS.length) % TITULOS.length;
		calculado = false;
		cancionMedida = '';
		FlxG.save.data.rendPagina = pagina;
		FlxG.save.flush();
		dibujar();
	}
}

// mide en segundo plano las carpetas de la canción y el mod que la contiene
function calcularNivel()
{
	cancionMedida = PlayState.SONG.song;
	midiendoNivel = false;
	
	if (!FileSystem.exists('/proc/meminfo'))
	{
		lineasNivel = ['Solo disponible en Android'];
		return;
	}
	
	var cancion = cancionMedida.toLowerCase().split('"').join('').split("$").join('').split('`').join('');
	var guiones = cancion.split(' ').join('-');
	
	archivoNivel = 'rendimiento_nivel_' + Lib.getTimer() + '.txt';
	var temporal = archivoNivel + '.tmp';
	
	var orden = '(nice -n 19 find . -type d \\( -iname "' + cancion + '" -o -iname "' + guiones + '" \\) -prune -exec du -sk {} \\; > ' + temporal + '; ';
	// el mod sale de la ruta: content/MOD/carpeta/cancion
	orden += "m=$(sed -n 's|^.*\\./content/\\([^/]*\\)/[^/]*/.*|\\1|p' " + temporal + " | head -n 1); ";
	orden += "[ -n \"$m\" ] && nice -n 19 du -sk \"./content/$m\" >> " + temporal + "; ";
	orden += 'mv ' + temporal + ' ' + archivoNivel + ') >/dev/null 2>&1 &';
	Sys.command(orden);
	
	midiendoNivel = true;
	inicioNivel = Lib.getTimer();
	lineasNivel = ['Calculando...'];
}

function revisarNivel()
{
	if (!midiendoNivel) return;
	
	if (!FileSystem.exists(archivoNivel))
	{
		if (Lib.getTimer() - inicioNivel > 600000)
		{
			midiendoNivel = false;
			lineasNivel = ['No se pudo calcular'];
		}
		return;
	}
	midiendoNivel = false;
	
	var mod = '';
	var pesoMod = 0.0;
	var carpetas = [];
	var pesos = [];
	for (linea in File.getContent(archivoNivel).split('\n'))
	{
		var limpia = StringTools.trim(linea.split('\t').join(' '));
		var corte = limpia.indexOf(' ');
		if (corte == -1) continue;
		var kb = Std.parseFloat(limpia.substr(0, corte));
		var ruta = StringTools.trim(limpia.substr(corte + 1)).substr(2); // quita ./
		var partes = ruta.split('/');
		
		if (partes.length == 2 && partes[0] == 'content' && mod == '' && carpetas.length > 0 && partes[1].toLowerCase() != PlayState.SONG.song.toLowerCase())
		{
			mod = partes[1];
			pesoMod = kb;
		}
		else
		{
			carpetas.push(ruta);
			pesos.push(kb);
		}
	}
	FileSystem.deleteFile(archivoNivel);
	
	var pesoCancion = 0.0;
	for (i in 0...carpetas.length)
		if (mod == '' || carpetas[i].indexOf('content/' + mod + '/') == 0) pesoCancion += pesos[i];
	
	var ram = ramPorCarpeta();
	var ramTotal = ram.juego;
	for (bytes in ram.bytes) ramTotal += bytes;
	
	lineasNivel = [
		'Canción: ' + cancionMedida,
		'   ' + (carpetas.length > 0 ? megas(pesoCancion) : 'carpeta no encontrada')
	];
	if (mod != '')
	{
		lineasNivel.push('Mod: ' + (mod.length > 24 ? mod.substr(0, 23) + '…' : mod));
		lineasNivel.push('   ' + megas(pesoMod) + '  |  RAM img: ' + megas(tamanoDe(ram.nombres, ram.bytes, mod) / 1024));
	}
	else lineasNivel.push('Mod: juego base');
	lineasNivel.push('RAM img del nivel: ' + megas(ramTotal / 1024));
	dibujar();
}

// lanza la medición de los mods globales activos sin parar el juego
function calcularMods()
{
	calculado = true;
	
	if (!FileSystem.exists('/proc/meminfo'))
	{
		lineasMods = ['Solo disponible en Android'];
		return;
	}
	
	var apagados = leerLista();
	var rutas = '';
	globales = [];
	
	if (FileSystem.exists('content'))
		for (carpeta in FileSystem.readDirectory('content'))
		{
			var base = 'content/' + carpeta;
			if (FileSystem.isDirectory(base) && apagados.indexOf(carpeta) == -1 && esGlobal(base))
			{
				globales.push(carpeta);
				rutas += ' "' + base + '"';
			}
		}
	
	if (globales.length == 0)
	{
		lineasMods = ['No hay mods globales activos'];
		return;
	}
	
	if (FileSystem.exists(ARCHIVO_MODS)) FileSystem.deleteFile(ARCHIVO_MODS);
	
	// el & del final lo deja en segundo plano; el archivo aparece al terminar
	var temporal = ARCHIVO_MODS + '.tmp';
	Sys.command('(nice -n 19 du -sk' + rutas + ' > ' + temporal + ' 2>/dev/null; mv ' + temporal + ' ' + ARCHIVO_MODS + ') >/dev/null 2>&1 &');
	
	midiendo = true;
	inicioMedida = Lib.getTimer();
	lineasMods = ['Calculando...'];
}

// mira si ya terminó la medición
function revisarMedida()
{
	if (!midiendo || Std.isOfType(FlxG.state, PlayState)) return;
	
	if (!FileSystem.exists(ARCHIVO_MODS))
	{
		if (Lib.getTimer() - inicioMedida > 600000) // los mods pesados tardan
		{
			midiendo = false;
			lineasMods = ['No se pudo calcular'];
		}
		return;
	}
	midiendo = false;
	
	var rutas = [];
	var tamanos = [];
	for (linea in File.getContent(ARCHIVO_MODS).split('\n'))
	{
		var limpia = StringTools.trim(linea.split('\t').join(' '));
		var corte = limpia.indexOf(' ');
		if (corte == -1) continue;
		tamanos.push(Std.parseFloat(limpia.substr(0, corte)));
		rutas.push(StringTools.trim(limpia.substr(corte + 1)));
	}
	
	var ram = ramPorCarpeta();
	lineasMods = ['Mods globales activos:'];
	
	for (carpeta in globales)
	{
		var nombre = carpeta.length > 28 ? carpeta.substr(0, 27) + '…' : carpeta;
		lineasMods.push(nombre);
		lineasMods.push('   ' + megas(tamanoDe(rutas, tamanos, 'content/' + carpeta)) + '  |  RAM img: ' + megas(tamanoDe(ram.nombres, ram.bytes, carpeta) / 1024));
	}
	dibujar();
}

function tamanoDe(rutas, tamanos, ruta)
{
	var i = rutas.indexOf(ruta);
	return i == -1 ? 0 : tamanos[i];
}

// recibe KB
function megas(kb)
{
	return (Math.round(kb / 1024 * 10) / 10) + ' MB';
}

// mods apagados en modsList.txt
function leerLista()
{
	var apagados = [];
	if (!FileSystem.exists('modsList.txt')) return apagados;
	
	for (linea in File.getContent('modsList.txt').split('\n'))
	{
		var datos = StringTools.trim(linea).split('|');
		if (datos.length > 1 && datos[1] == '0') apagados.push(datos[0]);
	}
	return apagados;
}

function esGlobal(base)
{
	var ruta = base + '/meta.json';
	if (!FileSystem.exists(ruta)) return false;
	
	var texto = File.getContent(ruta);
	try
	{
		return Json.parse(texto).global == true;
	}
	catch (e:Dynamic) {}
	
	// meta.json con comentarios o comas de más
	return texto.split(' ').join('').indexOf('"global":true') != -1;
}

// RAM aproximada de las imágenes cargadas ahora (ancho x alto x 4 bytes), en bytes
function ramPorCarpeta()
{
	var juego = 0.0;
	var nombres = [];
	var porMod = [];
	var imagenes = FunkinAssets.cache.currentTrackedGraphics;
	
	for (clave in imagenes.keys())
	{
		var grafico = imagenes.get(clave);
		if (grafico == null) continue;
		
		var bytes = grafico.width * grafico.height * 4.0;
		var partes = clave.split('content/');
		if (partes.length < 2)
		{
			juego += bytes;
			continue;
		}
		
		var mod = partes[1].split('/')[0];
		var i = nombres.indexOf(mod);
		if (i == -1)
		{
			nombres.push(mod);
			porMod.push(bytes);
		}
		else porMod[i] = porMod[i] + bytes;
	}
	
	return {juego: juego, nombres: nombres, bytes: porMod};
}

// RAM y almacenamiento del teléfono (Android)
function leerSistema()
{
	var ahora = Lib.getTimer();
	
	// cada 15 segundos, y no durante una canción para evitar tirones
	if (ahora - ultimaLectura < (textoRam == 'RAM: no disponible' ? 2000 : 15000)) return;
	if (ultimaLectura >= 0 && Std.isOfType(FlxG.state, PlayState)) return;
	ultimaLectura = ahora;
	
	// en PC no existe: no lanza comandos
	if (!FileSystem.exists('/proc/meminfo')) return;
	
	// lee el resultado anterior y pide otro en segundo plano
	var temporal = ARCHIVO + '.tmp';
	Sys.command('(cat /proc/meminfo > ' + temporal + '; df -k /data >> ' + temporal + '; mv ' + temporal + ' ' + ARCHIVO + ') >/dev/null 2>&1 &');
	if (!FileSystem.exists(ARCHIVO)) return;
	
	var total = 0.0;
	var libre = 0.0;
	
	for (linea in File.getContent(ARCHIVO).split('\n'))
	{
		var partes = [];
		for (parte in linea.split(' '))
			if (parte != '') partes.push(parte);
		
		if (partes.length < 2) continue;
		
		// los valores vienen en KB
		if (partes[0] == 'MemTotal:') total = Std.parseFloat(partes[1]);
		else if (partes[0] == 'MemAvailable:') libre = Std.parseFloat(partes[1]);
		else if (partes[partes.length - 1].indexOf('/') == 0 && partes.length >= 6)
			textoDisco = 'Memoria: ' + gigas(Std.parseFloat(partes[2])) + ' / ' + gigas(Std.parseFloat(partes[1])) + ' GB';
	}
	
	if (total > 0 && libre > 0) textoRam = 'RAM: ' + gigas(total - libre) + ' / ' + gigas(total) + ' GB';
}

function gigas(kb)
{
	return Math.round(kb / 1048576 * 10) / 10;
}

function dibujar()
{
	ultimoDibujo = Lib.getTimer();
	
	var fps = DebugDisplay.instance.currentFPS;
	var meta = FlxG.drawFramerate;
	var memoria = System.totalMemory / 1048576;
	var color = fps >= meta * 0.85 ? 0x44DD66 : (fps >= meta * 0.5 ? 0xFFCC33 : 0xFF4444);
	
	numero.text = '' + fps;
	numero.textColor = color;
	
	// minimizado solo se ve el número: no hace falta armar el resto
	if (mini)
	{
		altoPanel = 40;
		altoFondo = 40;
		resumen.visible = false;
		extremos.visible = false;
		texto.visible = false;
		dibujarFondo();
		return;
	}
	
	resumen.text = 'Real: ' + fps + '  |  Juego: ' + meta + ' FPS\n' + textoDisco + '\n' + textoRam;
	
	var menor = 0;
	var mayor = 0;
	var suma = 0.0;
	for (v in lecturas)
	{
		if (menor == 0 || v < menor) menor = v;
		if (v > mayor) mayor = v;
		suma += v;
	}
	var medio = lecturas.length > 0 ? Math.round(suma / lecturas.length) : 0;
	extremos.textColor = menor >= meta * 0.85 ? 0x44DD66 : (menor >= meta * 0.5 ? 0xFFCC33 : 0xFF4444);
	extremos.text = 'Bajo: ' + menor + '   Medio: ' + medio + '   Alto: ' + mayor;
	
	var info = pagina > 0 ? TITULOS[pagina] : '';
	
	if (pagina == 1)
	{
		var total = 0.0;
		var peor = 0.0;
		for (f in frames)
		{
			total += f;
			if (f > peor) peor = f;
		}
		
		info += '\nObjetivo: ' + meta + ' FPS';
		if (frames.length > 0)
		{
			info += '\nMin: ' + Math.round(1 / peor) + ' FPS';
			info += '\nMedia: ' + Math.round(frames.length / total) + ' FPS';
			info += '\n1% bajo: ' + bajo() + ' FPS';
		}
	}
	else if (pagina == 2)
	{
		info += '\nActual: ' + Math.round(memoria) + ' MB';
		info += '\nPico: ' + Math.round(pico) + ' MB';
	}
	else if (pagina == 3)
	{
		info += '\nState: ' + Type.getClassName(Type.getClass(FlxG.state)).split('.').pop();
		info += '\nBPM: ' + Conductor.bpm;
		
		if (Std.isOfType(FlxG.state, PlayState))
		{
			info += '\nCanción: ' + PlayState.SONG.song;
			info += '\nStep: ' + FlxG.state.curStep + '  Beat: ' + FlxG.state.curBeat;
			info += '\nSección: ' + FlxG.state.curSection;
		}
	}
	else if (pagina == 4)
	{
		if (Std.isOfType(FlxG.state, PlayState))
		{
			info += '\nPuntos: ' + FlxG.state.songScore + '  Fallos: ' + FlxG.state.songMisses;
			info += '\nCombo: ' + FlxG.state.combo + '  Aciertos: ' + FlxG.state.songHits;
			info += '\nPrecisión: ' + (Math.round(FlxG.state.ratingPercent * 10000) / 100) + '% ' + FlxG.state.ratingFC;
			info += '\nVida: ' + Math.round(FlxG.state.health * 50) + '%';
			info += '\nVelocidad: ' + FlxG.state.songSpeed + (FlxG.state.cpuControlled ? '  (BotPlay)' : '');
		}
		else info += '\nSolo disponible en una canción';
	}
	else if (pagina == 5)
	{
		info += '\nObjetos en el state: ' + FlxG.state.members.length;
		info += '\nCámaras: ' + FlxG.cameras.list.length;
		info += '\nSonidos: ' + FlxG.sound.list.length;
		
		if (Std.isOfType(FlxG.state, PlayState) && FlxG.state.notes != null)
			info += '\nNotas activas: ' + FlxG.state.notes.length;
	}
	else if (pagina == 7)
	{
		var lineas = Std.isOfType(FlxG.state, PlayState) ? lineasNivel : lineasMods;
		info += lineas.length > 0 ? '\n' + lineas.join('\n') : '\nCalculando...';
	}
	else if (pagina == 6)
	{
		info += '\nJuego: ' + FlxG.width + 'x' + FlxG.height;
		info += '\nPantalla: ' + FlxG.stage.stageWidth + 'x' + FlxG.stage.stageHeight;
		info += '\nLímite: ' + meta + ' FPS';
		info += '\nMotor: ' + version;
		if (modFolder != null) info += '\nMod: ' + modFolder;
	}
	
	var altoTexto = pagina > 0 ? info.split('\n').length * 18 + 6 : 0;
	altoPanel = 112 + altoTexto; // incluye la fila de botones
	
	if (mini) altoPanel = 40;
	resumen.visible = !mini;
	extremos.visible = !mini;
	texto.visible = !mini && pagina > 0;
	if (mini) altoFondo = altoPanel;
	texto.height = altoTexto;
	texto.text = info;
	
	if (pagina != paginaDibujada)
	{
		paginaDibujada = pagina;
		anim = 0;
		texto.alpha = 0;
	}
	dibujarFondo();
}

// texto que entra deslizándose y fondo que crece o encoge suave
function animar(delta)
{
	if (panel == null || !panel.visible || delta <= 0) return;
	
	if (anim < 1)
	{
		anim = Math.min(1, anim + delta / 0.22);
		var suave = 1 - (1 - anim) * (1 - anim);
		texto.alpha = suave;
		texto.x = 8 + (1 - suave) * 26;
	}
	
	if (altoFondo != altoPanel)
	{
		altoFondo += (altoPanel - altoFondo) * Math.min(1, delta * 16);
		if (Math.abs(altoPanel - altoFondo) < 1) altoFondo = altoPanel;
		dibujarFondo();
	}
}

// fondo redondeado y puntos de página: solo si cambian
function dibujarFondo()
{
	var alto = Math.round(altoFondo);
	// pegado abajo a la izquierda
	panel.x = 6;
	panel.y = FlxG.stage.stageHeight - alto * ESCALA - 4;
	
	var clave = pagina + '_' + alto + '_' + mini + '_' + numero.textColor;
	if (clave == fondoDibujado) return;
	fondoDibujado = clave;
	
	fondo.graphics.clear();
	fondo.graphics.beginFill(0x101018, mini ? 0.45 : 0.65);
	fondo.graphics.drawRoundRect(0, 0, mini ? 102 : ANCHO, alto, 16, 16);
	fondo.graphics.endFill();
	
	// franja de color segun los FPS
	fondo.graphics.beginFill(numero.textColor);
	fondo.graphics.drawRoundRect(3, 8, 3, alto - 16, 3, 3);
	fondo.graphics.endFill();
	
	// botón - (minimizar) o + (abrir)
	var bx = mini ? 68 : ANCHO - 34;
	fondo.graphics.beginFill(0x333348);
	fondo.graphics.drawRoundRect(bx, 7, 28, 26, 10, 10);
	fondo.graphics.endFill();
	fondo.graphics.beginFill(0xFFFFFF);
	fondo.graphics.drawRect(bx + 7, 19, 14, 3);
	fondo.graphics.endFill();
	if (mini)
	{
		fondo.graphics.beginFill(0xFFFFFF);
		fondo.graphics.drawRect(bx + 12.5, 13.5, 3, 14);
		fondo.graphics.endFill();
	}
	if (mini) return;
	
	// botones anterior y siguiente
	fondo.graphics.beginFill(0x333348);
	fondo.graphics.drawRoundRect(8, alto - 30, 64, 26, 10, 10);
	fondo.graphics.drawRoundRect(ANCHO - 72, alto - 30, 64, 26, 10, 10);
	fondo.graphics.endFill();
	
	fondo.graphics.beginFill(0xFFFFFF);
	fondo.graphics.moveTo(34, alto - 17);
	fondo.graphics.lineTo(46, alto - 24);
	fondo.graphics.lineTo(46, alto - 10);
	fondo.graphics.moveTo(ANCHO - 34, alto - 17);
	fondo.graphics.lineTo(ANCHO - 46, alto - 24);
	fondo.graphics.lineTo(ANCHO - 46, alto - 10);
	fondo.graphics.endFill();
	
	if (pagina > 0)
	{
		var total = TITULOS.length - 1;
		for (i in 0...total)
		{
			var activo = i + 1 == pagina;
			fondo.graphics.beginFill(activo ? 0x44DD66 : 0x555566);
			fondo.graphics.drawCircle(ANCHO / 2 + (i - (total - 1) / 2) * 12, alto - 17, activo ? 4 : 3);
			fondo.graphics.endFill();
		}
	}
}

// FPS del 1% de frames más lentos (sin ordenar la lista, que es muy lento en script)
function bajo()
{
	var a = 0.0;
	var b = 0.0;
	var c = 0.0;
	
	for (f in frames)
	{
		if (f > a)
		{
			c = b;
			b = a;
			a = f;
		}
		else if (f > b)
		{
			c = b;
			b = f;
		}
		else if (f > c) c = f;
	}
	
	return c > 0 ? Math.round(3 / (a + b + c)) : 0;
}
