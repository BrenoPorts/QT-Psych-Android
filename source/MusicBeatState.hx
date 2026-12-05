package;

import Conductor.BPMChangeEvent;
import flixel.FlxG;
import flixel.addons.ui.FlxUIState;
import flixel.math.FlxRect;
import flixel.util.FlxTimer;
import flixel.addons.transition.FlxTransitionableState;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.FlxSprite;
import flixel.util.FlxColor;
import flixel.util.FlxGradient;
import flixel.FlxState;
import flixel.FlxBasic;

class MusicBeatState extends FlxUIState
{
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

	override function create() {
		var skip:Bool = FlxTransitionableState.skipNextTransOut;
		super.create();

		if(!skip) {
			openSubState(new CustomFadeTransition(0.7, true));
		}
		FlxTransitionableState.skipNextTransOut = false;
	}
	
	#if (VIDEOS_ALLOWED && windows)
	override public function onFocus():Void
	{
		FlxVideo.onFocus();
		super.onFocus();
	}
	
	override public function onFocusLost():Void
	{
		FlxVideo.onFocusLost();
		super.onFocusLost();
	}
	#end

	override function update(elapsed:Float)
	{
		//everyStep();
		var oldStep:Int = curStep;

		updateCurStep();
		updateBeat();

		if (oldStep != curStep && curStep > 0)
			stepHit();

		if(FlxG.save.data != null) FlxG.save.data.fullscreen = FlxG.fullscreen;

		super.update(elapsed);
	}

	private function updateBeat():Void
	{
		curBeat = Math.floor(curStep / 4);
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
			if (Conductor.songPosition >= Conductor.bpmChangeMap[i].songTime)
				lastChange = Conductor.bpmChangeMap[i];
		}

		curStep = lastChange.stepTime + Math.floor(((Conductor.songPosition - ClientPrefs.noteOffset) - lastChange.songTime) / Conductor.stepCrochet);
	}

	public static function switchState(nextState:FlxState) {
		// Custom made Trans in
		var curState:Dynamic = FlxG.state;
		var leState:MusicBeatState = curState;
		if(leState.backButton != null) leState.backButton.visible = false;
		if(!FlxTransitionableState.skipNextTransIn) {
			leState.openSubState(new CustomFadeTransition(0.6, false));
			if(nextState == FlxG.state) {
				CustomFadeTransition.finishCallback = function() {
					rebuildState();
				};
				//trace('resetted');
			} else {
				CustomFadeTransition.finishCallback = function() {
					FlxG.switchState(nextState);
				};
				//trace('changed state');
			}
			return;
		}
		FlxTransitionableState.skipNextTransIn = false;
		if(nextState == FlxG.state)
			rebuildState();
		else
			FlxG.switchState(nextState);
	}

	public static function rebuildState():Void
	{
		var stateClass:Class<FlxState> = Type.getClass(FlxG.state);
		FlxG.switchState(() -> Type.createInstance(stateClass, []));
	}

	public static function resetState() {
		MusicBeatState.switchState(FlxG.state);
	}

	public static function getState():MusicBeatState {
		var curState:Dynamic = FlxG.state;
		var leState:MusicBeatState = curState;
		return leState;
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
