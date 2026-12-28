function onUpdate(elapsed:Float):Void
{
	if (FlxG.keys.justPressed.SPACE && boyfriend.curCharacter == 'realyellow')
	{
		var rand:Int = FlxG.random.int(1, 5);
		boyfriend.playAnim('v' + rand);
		boyfriend.specialAnim = true;
		boyfriend.holding = true;
	}
}