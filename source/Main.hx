package;

import flixel.graphics.FlxGraphic;
import flixel.FlxG;
import flixel.FlxGame;
import flixel.FlxState;
import openfl.Assets;
import openfl.Lib;
import openfl.display.FPS;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.display.StageScaleMode;
#if android
import androidmanager.callback.Callback;
import androidmanager.view.Window;
#end
import mobile.MobileInput;
import haxe.CallStack;
import lime.app.Application;
import openfl.events.UncaughtErrorEvent;

class Main extends Sprite
{
	var gameWidth:Int = 1280; // Width of the game in pixels (might be less / more in actual pixels depending on your zoom).
	var gameHeight:Int = 720; // Height of the game in pixels (might be less / more in actual pixels depending on your zoom).
	var initialState:Class<FlxState> = TitleState; // The FlxState the game starts with.
	var framerate:Int = 60; // How many frames per second the game should run at.
	var skipSplash:Bool = true; // Whether to skip the flixel splash screen that appears in release mode.
	var startFullscreen:Bool = false; // Whether to start the game in fullscreen on desktop targets
	public static var fpsVar:FPS;

	// You can pretty much ignore everything from here on - your code should go in your states.

	public static function main():Void
	{
		Lib.current.addChild(new Main());
	}

	public function new()
	{
		super();

		if (stage != null)
		{
			init();
		}
		else
		{
			addEventListener(Event.ADDED_TO_STAGE, init);
		}
	}

	private function init(?E:Event):Void
	{
		if (hasEventListener(Event.ADDED_TO_STAGE))
		{
			removeEventListener(Event.ADDED_TO_STAGE, init);
		}

		setupGame();
	}

	private function setupGame():Void
	{
		#if !debug
		initialState = TitleState;
		#end
	
		ClientPrefs.loadDefaultKeys();
		// fuck you, persistent caching stays ON during sex
		FlxGraphic.defaultPersist = true;
		// the reason for this is we're going to be handling our own cache smartly
		addChild(new FlxGame(gameWidth, gameHeight, initialState, framerate, framerate, skipSplash, startFullscreen));

		fpsVar = new FPS(10, 3, 0xFFFFFF);
		addChild(fpsVar);
		Lib.current.stage.align = "tl";
		Lib.current.stage.scaleMode = StageScaleMode.NO_SCALE;
		if(fpsVar != null) {
			fpsVar.visible = ClientPrefs.showFPS;
		}

		#if mobile
		stage.addEventListener(Event.RESIZE, onResize);
		onResize();
		#end

		MobileInput.init();

		Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onCrash);
		#if cpp
		untyped __global__.__hxcpp_set_critical_error_handler(onCriticalError);
		#end

		#if android
		Window.keepScreenOn = true;
		Window.immersive = true;
		Callback.init();
		Callback.onPause.add(onAppPause);
		FlxG.android.preventDefaultKeys = [BACK];
		#end

		#if mobile
		FlxG.mouse.visible = false;
		#end

		#if html5
		FlxG.autoPause = false;
		FlxG.mouse.visible = false;
		#end
	}

	function onAppPause():Void
	{
		if (Std.isOfType(FlxG.state, PlayState) && FlxG.state.subState == null)
			MobileInput.inject(PAUSE);
	}

	function onCrash(event:UncaughtErrorEvent):Void
	{
		reportCrash(Std.string(event.error), CallStack.exceptionStack(true));
	}

	function onCriticalError(message:Dynamic):Void
	{
		reportCrash(Std.string(message), CallStack.callStack());
	}

	function reportCrash(error:String, stack:Array<StackItem>):Void
	{
		var lines:Array<String> = [];
		for (item in stack)
		{
			switch (item)
			{
				case FilePos(_, file, line, _):
					lines.push(file + ':' + line);
				case Method(classname, method):
					lines.push(classname + '.' + method);
				default:
			}
		}

		var message:String = 'Error: ' + error + '\n\n' + lines.join('\n');

		#if sys
		try
		{
			var path:String = haxe.io.Path.addTrailingSlash(lime.system.System.applicationStorageDirectory) + 'crash/';
			if (!sys.FileSystem.exists(path))
				sys.FileSystem.createDirectory(path);
			sys.io.File.saveContent(path + 'crash-' + Date.now().getTime() + '.txt', message);
		}
		catch (e:Dynamic) {}
		#end

		Application.current.window.alert(message, 'FNF: QT Mod crashed');
		#if sys
		Sys.exit(1);
		#end
	}

	function onResize(?event:Event):Void
	{
		if (fpsVar == null)
			return;

		var scale:Float = Math.min(stage.stageWidth / gameWidth, stage.stageHeight / gameHeight);
		var offsetX:Float = (stage.stageWidth - gameWidth * scale) / 2;
		var offsetY:Float = (stage.stageHeight - gameHeight * scale) / 2;

		fpsVar.scaleX = fpsVar.scaleY = scale * 1.5;
		fpsVar.x = offsetX + 10 * scale;
		fpsVar.y = offsetY + 6 * scale;
	}
}
