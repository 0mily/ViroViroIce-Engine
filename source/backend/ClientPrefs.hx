package backend;

import flixel.util.FlxSave;
import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepadInputID;

import states.TitleState;

using StringTools;

// Add a variable here and it will get automatically saved
@:structInit class SaveVariables {

// ======================[Gameplay]
	
	public var downScroll:Bool = false;
	public var middleScroll:Bool = false;
	
	public var mechanics:Bool = true;
	public var modchart:Bool = true;
	public var ghostTapping:Bool = true;
	public var safeFrames:Float = 10.0;
	public var guitarHeroSustains:Bool = true;
	public var noteOffset:Int = 0;
	public var ratingOffset:Int = 0;
	public var neatRating:Bool = true;

	public var noReset:Bool = false;
		
	public var neatWindow:Float = 22.0;
	public var sickWindow:Float = 45.0;
	public var goodWindow:Float = 90.0;
	public var badWindow:Float = 135.0;
	
// ======================[Visuals]
	
	public var noteSkin:String = 'Default';
	public var splashSkin:String = 'ViroViroIce';
	public var holdSkin:String = 'vanilla';
	public var quantNotes:Bool = false;
	
	public var opaqueSustains:Bool = true; // isso não deveria ser strums ao invés de sustains?? -Shiho // sla - Mily
	public var splashAlpha:Float = 0.8;
	public var holdSplashAlpha:Float = 1;
	public var sustainAlpha:Float = 1;

	public var healthBarAlpha:Float = 1;
	public var camZooms:Bool = true;
	public var hideHud:Bool = false;
	public var scoreZoom:Bool = true;

	public var weekpixel:Bool = true;

// ======================[Graphics]

	public var lowQuality:Bool = false;
	public var antialiasing:Bool = true;
	public var shaders:Bool = true;
	public var cacheOnGPU:Bool = #if !switch false #else true #end; // GPU Caching made by Raltyro

	public var framerate:Int = 60;
	public var unlockedFPS:Bool = false;
	
// ======================[QoL]

	public var flashing:Bool = true;
	public var autoPause:Bool = true;
	public var comboStacking:Bool = true;
	public var multithreadedLoading:Bool = #if (desktop || cpp || hl) true #else false #end;
	public var screenshots:Bool = true;
	public var pauseMusic:String = 'Tea Time';
	public var hitsound:String = 'ViroViroIce';
	public var hitsoundVolume:Float = 0;
	
// ======================[Misc.]

	public var showFPS:Bool = true; // change to showDEBUG pls - Mily
	public var developerMode:Bool = false;
	public var discordRPC:Bool = true;
	public var checkForUpdates:Bool = true;

// ======================[Too Specific to organize]

	public var arrowRGB:Array<Array<FlxColor>> = [
		[0xFF3146C8, 0xFFFFFFFF, 0xFF101B68], // DLEFT
		[0xFFC24B99, 0xFFFFFFFF, 0xFF3C1F56], // LEFT
		[0xFFF47722, 0xFFFFFFFF, 0xFF8E3200], // ULEFT
		[0xFF00FFFF, 0xFFFFFFFF, 0xFF1542B7], // DOWN
		[0xFFAAAAAA, 0xFFFFFFFF, 0xFF454545], // BAR
		[0xFF12FA05, 0xFFFFFFFF, 0xFF0A4447], // UP
		[0xFFFFD900, 0xFFFFFFFF, 0xFF9A5100], // URIGHT
		[0xFFF9393F, 0xFFFFFFFF, 0xFF651038], // RIGHT
		[0xFFB400D0, 0xFFFFFFFF, 0xFF570065]]; // DRIGHT
	public var arrowRGBPixel:Array<Array<FlxColor>> = [
		[0xFF3856E8, 0xFFF4F6FF, 0xFF101B68], // DLEFT
		[0xFFE276FF, 0xFFFFF9FF, 0xFF60008D], // LEFT
		[0xFFFF8A32, 0xFFFFF5E9, 0xFF8E3200], // ULEFT
		[0xFF3DCAFF, 0xFFF4FFFF, 0xFF003060], // DOWN
		[0xFFB6B6B6, 0xFFFFFFFF, 0xFF454545], // BAR
		[0xFF71E300, 0xFFF6FFE6, 0xFF003100], // UP
		[0xFFFFE21C, 0xFFFFFCE6, 0xFF9A5100], // URIGHT
		[0xFFFF884E, 0xFFFFFAF5, 0xFF6C0000], // RIGHT
		[0xFFC52BDA, 0xFFFFF4FF, 0xFF570065]]; // DRIGHT

	public var language:String = 'en-US';
	public var loadingScreen:Bool = true;
	public var comboOffset:Array<Int> = [0, 0, 0, 0];

// ======================[Unused or just fucked up]

	public var mikudside:Bool = false;
	public var extra:Bool = false;
	public var opponentStrums:Bool = true; // prob not making this an option on Options? It's quite useless.
	public var timeBarType:String = 'Time Elapsed';

// ======================[MODIFIERS]

	public var gameplaySettings:Map<String, Dynamic> = [
		'scrollspeed' => 1.0,
		'scrolltype' => 'multiplicative', // whatever you say, Kade! We love you! - Mily
		'songspeed' => 1.0,
		'healthgain' => 1.0,
		'healthloss' => 1.0,
		'instakill' => false,
		'practice' => false,
		'botplay' => false,
		'opponentplay' => false
	];

// ======================[Editors]
	
	public var editorSFX:Bool = true;
	public var chartEditorMusic:Bool = true;
	public var chartEditorMusicVolume:Float = 0.35;
	public var chartEditorLegacyAutosave:Bool = false;
	public var chartEditorDefaultConverter:String = '';
	public var chartEditorDefaultConverterDifficulty:String = 'normal';
	
}

// ======================[Resto!!!]

class ClientPrefs {
	public static inline final UNLOCKED_FPS_CAP:Int = 1000;

	public static var data:SaveVariables = {};
	public static var defaultData:SaveVariables = {};
	// which control has til 2 binds. If the array is empty, it means thres no bind. NEVER store NONE here (see clearInvalidKeys)
	// extra keys are in extraKeysBinds()
	public static var keyBinds:Map<String, Array<FlxKey>> = [
		//Key Bind, Name for ControlsSubState
		'note_up'		=> [W, UP],
		'note_left'		=> [A, LEFT],
		'note_down'		=> [S, DOWN],
		'note_right'	=> [D, RIGHT],
		
		'ui_up'			=> [W, UP],
		'ui_left'		=> [A, LEFT],
		'ui_down'		=> [S, DOWN],
		'ui_right'		=> [D, RIGHT],
		
		'accept'		=> [SPACE, ENTER],
		'back'			=> [BACKSPACE, ESCAPE],
		'pause'			=> [ENTER, ESCAPE],
		'reset'			=> [R],
		'screenshot'	=> [F3],
		
		'volume_mute'	=> [ZERO],
		'volume_up'		=> [NUMPADPLUS, PLUS],
		'volume_down'	=> [NUMPADMINUS, MINUS],
		
		'debug_1'		=> [SEVEN],
		'debug_2'		=> [EIGHT]
	];
	public static var gamepadBinds:Map<String, Array<FlxGamepadInputID>> = [
		'note_up'		=> [DPAD_UP, Y],
		'note_left'		=> [DPAD_LEFT, X],
		'note_down'		=> [DPAD_DOWN, A],
		'note_right'	=> [DPAD_RIGHT, B],
		
		'ui_up'			=> [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'ui_left'		=> [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'ui_down'		=> [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'ui_right'		=> [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],
		
		'accept'		=> [A, START],
		'back'			=> [B],
		'pause'			=> [START],
		'reset'			=> [BACK],
		'screenshot'    => [RIGHT_ANALOG_STICK] // ? // ??? -Shiho
	];
	public static var defaultKeys:Map<String, Array<FlxKey>> = null;
	public static var defaultButtons:Map<String, Array<FlxGamepadInputID>> = null;
	
	public static var modsEnabled:Map<String, Bool> = [];
	public static var selectedContent:String = '';
	public static var pendingSelectedContent:String = '';
	public static var contentBootStatus:String = '';
	
	public static var controlsSave(default, null):FlxSave;
	public static var modsSave(default, null):FlxSave;

	public static function resetKeys(controller:Null<Bool> = null) //Null = both, False = Keyboard, True = Controller
	{
		if(controller != true)
			for (key in keyBinds.keys())
				if(defaultKeys.exists(key))
					keyBinds.set(key, defaultKeys.get(key).copy());

		if(controller != false)
			for (button in gamepadBinds.keys())
				if(defaultButtons.exists(button))
					gamepadBinds.set(button, defaultButtons.get(button).copy());
	}

	public static function clearInvalidKeys(key:String)
	{
		var keyBind:Array<FlxKey> = keyBinds.get(key);
		var gamepadBind:Array<FlxGamepadInputID> = gamepadBinds.get(key);
		while(keyBind != null && keyBind.contains(NONE)) keyBind.remove(NONE);
		while(gamepadBind != null && gamepadBind.contains(NONE)) gamepadBind.remove(NONE);
	}

	public static function saveSettings() {
		for (key in Reflect.fields(data))
			Reflect.setField(FlxG.save.data, key, Reflect.field(data, key));

		#if ACHIEVEMENTS_ALLOWED Achievements.save(); #end

		// separate saves so that they can be manually deleted without removing your Score and stuff
		
		controlsSave.data.keyboard = keyBinds;
		controlsSave.data.gamepad = gamepadBinds;
		controlsSave.flush();
		
		ensureModsSave();
		modsSave.data.modsEnabled = modsEnabled;
		saveContentSelectionState();
		
		FlxG.save.flush();
		FlxG.log.add("Settings saved!");
	}

	public static function ensureModsSave():Void
	{
		if (modsSave == null) {
			modsSave = new FlxSave();
			modsSave.bind('mods', CoolUtil.getSavePath());
		}
	}

	static function saveString(value:Dynamic):String
		return value == null ? '' : Std.string(value).trim();

	static function loadContentSelectionStateFromSave():Void
	{
		ensureModsSave();

		selectedContent = Mods.normalizeFolderKey(saveString(Mods.parseContentList().selected)); // ei doido...
		pendingSelectedContent = Mods.normalizeFolderKey(saveString(modsSave.data.pendingSelectedContent));
		contentBootStatus = saveString(modsSave.data.contentBootStatus).toLowerCase();
	}

	public static function saveContentSelectionState(?flush:Bool = true):Void
	{
		ensureModsSave();
		modsSave.data.selectedContent = selectedContent;
		modsSave.data.pendingSelectedContent = pendingSelectedContent;
		modsSave.data.contentBootStatus = contentBootStatus;
		if (flush)
			modsSave.flush();
	}

	public static function preloadContentSelection():Void
	{
		ensureModsSave();
		loadContentSelectionStateFromSave();
	}

	public static function loadPrefs() {
		#if ACHIEVEMENTS_ALLOWED Achievements.load(); #end
		extraKeysBinds();
		if (defaultKeys == null)
		{
			defaultKeys = [];
			for (key => binds in keyBinds)
				defaultKeys.set(key, binds.copy());
		}
		if (defaultButtons == null)
		{
			defaultButtons = [];
			for (button => binds in gamepadBinds)
				defaultButtons.set(button, binds.copy());
		}

		for (key in Reflect.fields(data))
			if (key != 'gameplaySettings' && Reflect.hasField(FlxG.save.data, key))
				Reflect.setField(data, key, Reflect.field(FlxG.save.data, key));
		
		if(Main.fpsVar != null)
			Main.fpsVar.visible = data.showFPS;

		#if (!html5 && !switch)
		FlxG.autoPause = ClientPrefs.data.autoPause;

		if(FlxG.save.data.framerate == null) {
			final refreshRate:Int = FlxG.stage.application.window.displayMode.refreshRate;
			data.framerate = Std.int(FlxMath.bound(refreshRate, 60, 240));
		}
		#end

		applyFramerate(data.framerate);

		if(FlxG.save.data.gameplaySettings != null)
		{
			var savedMap:Map<String, Dynamic> = FlxG.save.data.gameplaySettings;
			for (name => value in savedMap)
				data.gameplaySettings.set(name, value);
		}
		
		// flixel automatically saves your volume!
		if (FlxG.save.data.volume != null)
			FlxG.sound.volume = FlxG.save.data.volume;
		if (FlxG.save.data.mute != null)
			FlxG.sound.muted = FlxG.save.data.mute;

		#if DISCORD_ALLOWED DiscordClient.check(); #end
		
		// Controls and Mods on separate save files
		if (controlsSave == null) {
			controlsSave = new FlxSave();
			controlsSave.bind('controls_v3', CoolUtil.getSavePath());
		}
		ensureModsSave();
		
		var loadedKeyboard:Map<String, Array<FlxKey>> = controlsSave.data.keyboard;
		var loadedGamepad:Map<String, Array<FlxGamepadInputID>> = controlsSave.data.gamepad;
		var loadedMods:Map<String, Bool> = modsSave.data.modsEnabled;
		
		if (loadedKeyboard != null) {
			for (control => keys in loadedKeyboard)
				if (keyBinds.exists(control) && keys != null) keyBinds.set(control, keys);
		}
		if (loadedGamepad != null) {
			for (control => keys in loadedGamepad)
				if (gamepadBinds.exists(control) && keys != null) gamepadBinds.set(control, keys);
		}
			// Clean old none binds 
		for (control in keyBinds.keys()) clearInvalidKeys(control);
		for (control in gamepadBinds.keys()) clearInvalidKeys(control);
		ensureNoteColorPalettes();
		if (loadedMods != null) {
			for (mod => enabled in loadedMods)
				modsEnabled.set(mod, enabled);
		}
		loadContentSelectionStateFromSave();
		#if ADDONS_ALLOWED
		Mods.loadTopMod();
		Mods.pushGlobalMods();
		#end
		
		reloadVolumeKeys();
	}

	// fixin the none thin g
	static function extraKeysBinds():Void
	{
		for (count in [1, 2, 3, 5, 6, 7, 8, 9])
			for (lane in 1...count + 1)
			{
				var action:String = 'note_${count}k_$lane';
				if (!keyBinds.exists(action)) keyBinds.set(action, []);
				if (!gamepadBinds.exists(action)) gamepadBinds.set(action, []);
			}
	}

	static function ensureNoteColorPalettes():Void
	{
		var defaults:SaveVariables = {};
		if (data.arrowRGB.length == 4)
		{
			var previous:Array<Array<FlxColor>> = data.arrowRGB;
			data.arrowRGB = [for (palette in defaults.arrowRGB) palette.copy()];
			data.arrowRGB[1] = previous[0];
			data.arrowRGB[3] = previous[1];
			data.arrowRGB[5] = previous[2];
			data.arrowRGB[7] = previous[3];
		}
		if (data.arrowRGBPixel.length == 4)
		{
			var previousPixel:Array<Array<FlxColor>> = data.arrowRGBPixel;
			data.arrowRGBPixel = [for (palette in defaults.arrowRGBPixel) palette.copy()];
			data.arrowRGBPixel[1] = previousPixel[0];
			data.arrowRGBPixel[3] = previousPixel[1];
			data.arrowRGBPixel[5] = previousPixel[2];
			data.arrowRGBPixel[7] = previousPixel[3];
		}
		for (i in 0...defaults.arrowRGB.length)
		{
			while (data.arrowRGB.length <= i) data.arrowRGB.push(defaults.arrowRGB[data.arrowRGB.length].copy());
			while (data.arrowRGBPixel.length <= i) data.arrowRGBPixel.push(defaults.arrowRGBPixel[data.arrowRGBPixel.length].copy());
		}
	}

	public static function applyFramerate(fps:Int = 60):Void
	{
		// adapted from NMV based
		final targetFramerate:Int = data.unlockedFPS ? UNLOCKED_FPS_CAP : Std.int(FlxMath.bound(fps, 60, 240));

		if(targetFramerate > FlxG.drawFramerate)
		{
			FlxG.updateFramerate = targetFramerate;
			FlxG.drawFramerate = targetFramerate;
		}
		else
		{
			FlxG.drawFramerate = targetFramerate;
			FlxG.updateFramerate = targetFramerate;
		}
	}

	inline public static function getGameplaySetting(name:String, defaultValue:Dynamic = null, ?customDefaultValue:Bool = false):Dynamic
	{
		if(!customDefaultValue) defaultValue = defaultData.gameplaySettings.get(name);
		return /*PlayState.isStoryMode ? defaultValue : */ (data.gameplaySettings.exists(name) ? data.gameplaySettings.get(name) : defaultValue);
	}

	public static function reloadVolumeKeys()
	{
		TitleState.muteKeys = keyBinds.get('volume_mute').copy();
		TitleState.volumeDownKeys = keyBinds.get('volume_down').copy();
		TitleState.volumeUpKeys = keyBinds.get('volume_up').copy();
		toggleVolumeKeys(true);
	}
	public static function toggleVolumeKeys(?turnOn:Bool = true)
	{
		final emptyArray = [];
		FlxG.sound.muteKeys = turnOn ? TitleState.muteKeys : emptyArray;
		FlxG.sound.volumeDownKeys = turnOn ? TitleState.volumeDownKeys : emptyArray;
		FlxG.sound.volumeUpKeys = turnOn ? TitleState.volumeUpKeys : emptyArray;
	}
}
