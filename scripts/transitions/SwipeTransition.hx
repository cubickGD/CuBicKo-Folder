// scripts/transitions/SwipeTransition.hx
// La silueta crece hasta tapar la pantalla y luego se encoge
// Imagen: images/CBK.png (720x720)


function onLoad()
{
	camera = FlxG.cameras.list[FlxG.cameras.list.length - 1];

	// solo la transicion de salida trae finishCallback
	var entrando = finishCallback != null;

	var logo = new FlxSprite().loadGraphic(Paths.image('CBK'));
	logo.antialiasing = true;
	logo.scrollFactor.set();

	// punto de la cara desde donde crece
	logo.origin.set(360, 472);
	logo.setPosition(FlxG.width / 2 - 360, FlxG.height / 2 - 472);
	logo.cameras = [camera];
	add(logo);

	// escala grande para que tape también pantallas anchas
	var max = 7;
	var inicio = entrando ? 0 : max;
	var fin = entrando ? max : 0;

	logo.scale.set(inicio, inicio);

	// gira un poco mientras crece o se encoge
	logo.angle = entrando ? -25 : 0;
	FlxTween.tween(logo, {angle: entrando ? 0 : 25}, 0.6, {ease: entrando ? FlxEase.cubeIn : FlxEase.cubeOut});

	FlxTween.tween(logo.scale, {x: fin, y: fin}, 0.6, {
		ease: entrando ? FlxEase.cubeIn : FlxEase.cubeOut,
		onComplete: function(t) dispatchFinish()
	});
}
