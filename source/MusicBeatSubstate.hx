package;

import Conductor.BPMChangeEvent;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.FlxBasic;
import flixel.FlxSprite;

class MusicBeatSubstate extends FlxSubState
{
	public function new()
	{
		super();
	}

	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	private var curStep:Int = 0;
	private var curBeat:Int = 0;
	private var controls(get, never):Controls;

	inline function get_controls():Controls
		return PlayerSettings.player1.controls;

	public var hitbox:mobile.Hitbox;
	public var backButton:mobile.MobileButton;
	public var pauseButton:mobile.MobileButton;

	var mobileCamera:flixel.FlxCamera;

	function getMobileCamera():flixel.FlxCamera
	{
		if (mobileCamera == null)
			mobileCamera = mobile.MobileControls.createCamera();
		return mobileCamera;
	}

	public function enableTouchMenu():Void
	{
		mobile.MobileInput.addSwipeState(this);
	}

	public function addBackButton():Void
	{
		backButton = mobile.MobileControls.createBackButton(this, getMobileCamera());
		add(backButton);
	}

	public function addPauseButton():Void
	{
		pauseButton = mobile.MobileControls.createPauseButton(this, getMobileCamera());
		add(pauseButton);
	}

	public function addHitbox(withDodge:Bool, dodgeOnTop:Bool):Void
	{
		hitbox = mobile.MobileControls.createHitbox(this, getMobileCamera(), withDodge, dodgeOnTop);
		add(hitbox);
	}

	function touchList(items:Array<Dynamic>, selected:Int, change:Int->Void):Void
	{
		mobile.MobileControls.handleList(this, cast items, selected, change);
	}

	function touchTap(?object:flixel.FlxBasic, control:Controls.Control):Bool
	{
		return mobile.MobileControls.handleTap(this, object, control);
	}

	function touchedAnywhere():Bool
	{
		return this == mobile.MobileInput.topState() && mobile.TouchUtil.tapped();
	}

	override function destroy()
	{
		mobile.MobileInput.removeSwipeState(this);
		mobile.MobileControls.destroyCamera(mobileCamera);
		mobileCamera = null;
		super.destroy();
	}

	override function update(elapsed:Float)
	{
		//everyStep();
		var oldStep:Int = curStep;

		updateCurStep();
		curBeat = Math.floor(curStep / 4);

		if (oldStep != curStep && curStep > 0)
			stepHit();


		super.update(elapsed);
	}

	private function updateCurStep():Void
	{
		var lastChange:BPMChangeEvent = {
			stepTime: 0,
			songTime: 0,
			bpm: 0
		}
		for (i in 0...Conductor.bpmChangeMap.length)
		{
			if (Conductor.songPosition > Conductor.bpmChangeMap[i].songTime)
				lastChange = Conductor.bpmChangeMap[i];
		}

		curStep = lastChange.stepTime + Math.floor((Conductor.songPosition - lastChange.songTime) / Conductor.stepCrochet);
	}

	public function stepHit():Void
	{
		if (curStep % 4 == 0)
			beatHit();
	}

	public function beatHit():Void
	{
		//do literally nothing dumbass
	}
}
