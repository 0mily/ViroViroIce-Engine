package objects.noteShit; // the lonely one

import backend.animation.PsychAnimationController;
import backend.PsychCamera;

import shaders.RGBPalette;
import shaders.RGBPalette.RGBShaderReference;

import objects.noteShit.misc.StrumNote;
import objects.noteShit.sustains.SustainSplash;
import objects.noteShit.misc.NoteSplash;
import objects.noteShit.notes.NoteSkinData.NoteSkinConfig;
import objects.noteShit.notes.NoteSkinData.NoteSkinOffset;
import objects.noteShit.misc.QuantNotes;
import objects.noteShit.notes.NoteLaneConfig;
import objects.noteShit.notes.NoteSkinData;
import objects.noteShit.notes.NoteTypesConfig;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.graphics.frames.FlxFrame;
import flixel.math.FlxRect;

using StringTools;

typedef EventNote = {
	strumTime:Float,
	event:String,
	value1:String,
	value2:String,
	?values:Array<String>
}

typedef NoteSplashData = {
	disabled:Bool,
	texture:String,
	useGlobalShader:Bool, //breaks r/g/b but makes it copy default colors for your custom note
	useRGBShader:Bool,
	antialiasing:Bool,
	r:FlxColor,
	g:FlxColor,
	b:FlxColor,
	a:Float
}

/**
 * The note object used as a data structure to spawn and manage notes during gameplay.
 * 
 * If you want to make a custom note type, you should search for: "function set_noteType"
**/
class Note extends FlxSprite
{
	//This is needed for the hardcoded note types to appear on the Chart Editor,
	//It's also used for backwards compatibility with 0.1 - 0.3.2 charts.
	public static final defaultNoteTypes:Array<String> = [
		'', //Always leave this one empty pls
		'Alt Animation',
		'Hey!',
		'Mine Note',
		'GF Sing',
		'No Animation'
	];

	public var strumTime:Float = 0;
	/** totally optional render thingie used by the exact visual end of a sustain */
	public var visualStrumTime:Null<Float> = null;
	public var noteData:Int = 0;
	public var quant(default, null):Int = 4; // quanty wuggy

	public var mustPress(default, set):Bool = false;
	public var canBeHit:Bool = false;
	public var tooLate:Bool = false;

	public var wasGoodHit:Bool = false;
	public var missed:Bool = false;

	public var ignoreNote:Bool = false;
	public var hitByOpponent:Bool = false;
	public var noteWasHit:Bool = false;
	public var prevNote:Note;
	public var nextNote:Note;

	public var spawned:Bool = false;

	public var tail:Array<Note> = []; // for sustains
	public var parent:Note;
	public var sustainMeshStartX:Float = Math.NaN;
	public var sustainMeshStartY:Float = Math.NaN;
	public var sustainCropTargetX:Float = Math.NaN;
	public var sustainCropTargetY:Float = Math.NaN;
	
	public var blockHit:Bool = false; // only works for player

	public var sustainLength:Float = 0;
	public var isSustainEnd:Bool = false;
	public var isSustainNote:Bool = false;

	// optimization + no more bugs on scrollspeed ig?
	public var milyMCSustainDrawLength:Float = 0;
	public var milyMCSustainTileLength:Float = 0;
	public var milyMCSustainStrip:Bool = false;
	public var noteType(default, set):String = null;

	public var eventName:String = '';
	public var eventLength:Int = 0;
	public var eventVal1:String = '';
	public var eventVal2:String = '';

	public var rgbShader:RGBShaderReference;
	public var useRGBShader(default, set):Bool = true;
	public static var globalRgbShaders:Array<RGBPalette> = [];
	public var inEditor:Bool = false;
	
	public var character:Character = null;
	public var animSuffix:String = '';
	public var gfNote:Bool = false;
	public var earlyHitMult:Float = 1;
	public var lateHitMult:Float = 1;
	public var hitPriority:Float = 1;
	public var lowPriority(get, set):Bool;

	public static var SUSTAIN_SIZE:Int = 44;
	public static var swagWidth:Float = 160 * 0.7;
	public static var dirArray:Array<String> = ['left', 'down', 'up', 'right'];
	public static var colArray:Array<String> = ['purple', 'blue', 'green', 'red'];
	public static var defaultNoteSkin(default, never):String = '${NoteSkinData.NOTES_PATH}/default';

	public var noteSplashData:NoteSplashData = {
		disabled: false,
		texture: null,
		antialiasing: !PlayState.isPixelStage,
		useGlobalShader: false,
		useRGBShader: (PlayState.SONG != null) ? !(PlayState.SONG.disableNoteRGB == true) : true,
		r: -1,
		g: -1,
		b: -1,
		a: ClientPrefs.data.splashAlpha
	};
	public var noteHoldSplash:SustainSplash;

	public var offsetX:Float = 0;
	public var offsetY:Float = 0;
	public var offsetAngle:Float = 0;
	public var offsetDirection:Float = 0;
	public var multAlpha:Float = 1;
	public var multSpeed:Float = 1;

	public var copyX:Bool = true;
	public var copyY:Bool = true;
	public var copyAngle:Bool = true;
	public var copyAlpha:Bool = true;

	public var hitHealth:Float = 0.02;
	public var missHealth:Float = 0.1;
	public var rating:String = 'unknown';
	public var ratingMod:Float = 0; //9 = unknown, 0.25 = shit, 0.5 = bad, 0.75 = good, 1 = sick
	public var ratingDisabled:Bool = false;
	public var noteSplash:NoteSplash = null;
	public var playField(get, never):FlxTypedGroup<StrumNote>;
	
	public var loadedTexture:String = null;
	public var texture(default, set):String = null;
	public var skinConfig:NoteSkinConfig = null;
	var skinOffsetX:Float = 0;
	var skinOffsetY:Float = 0;
	var skinOffsetAngle:Float = 0;
	public var rgbOverrideR:Null<FlxColor> = null;
	public var rgbOverrideG:Null<FlxColor> = null;
	public var rgbOverrideB:Null<FlxColor> = null;
	public var holdSplashTexture:String = null;

	public var noAnimation:Bool = false;
	public var noMissAnimation:Bool = false;
	public inline function shouldPlayAnim():Bool
		return !noAnimation && noteType != 'No Animation'; // then the no anim note will work

	public inline function shouldMissAnim():Bool
		return !noMissAnimation && noteType != 'No Animation';

	public var hitCausesMiss:Bool = false;
	public var distance:Float = 2000; //plan on doing scroll directions soon -bb
	
	public var playMissSound:Bool = false;
	public var hitsoundDisabled:Bool = false;
	public var hitsoundChartEditor:Bool = true;
	/**
	 * Forces the hitsound to be played even if the user's hitsound volume is set to 0
	**/
	public var hitsoundForce:Bool = false;
	public var hitsoundVolume(get, default):Float = 1.0;
	function get_hitsoundVolume():Float {
		if(ClientPrefs.data.hitsoundVolume > 0)
			return ClientPrefs.data.hitsoundVolume;
		return hitsoundForce ? hitsoundVolume : 0.0;
	}

	function get_playField():FlxTypedGroup<StrumNote>
	{
		if(PlayState.instance == null)
			return null;
		return mustPress ? PlayState.instance.playerStrums : PlayState.instance.opponentStrums;
	}
	public var hitsound:String = 'hitsound';
	
	public var section:Int = 0;

	// static var nmvNoteSkinCache:Map<String, Dynamic> = new Map();

	public static function resolveNoteSkinPath(skin:String, player:Int = 1):String
	{
		return NoteSkinData.resolveNoteSkinPath(skin, player);
	}

	/* static function getNMVNoteSkinData(skin:String):Dynamic
	{
		var key:String = skin.replace('\\', '/').trim();
		var notesPathPrefix:String = NoteSkinData.NOTES_PATH + '/';
		if (key.startsWith(notesPathPrefix))
			key = key.substr(notesPathPrefix.length);
		else if (key.startsWith('noteskins/'))
			key = key.substr('noteskins/'.length);
		if(key.endsWith('.json'))
			key = key.substr(0, key.length - '.json'.length);
		if(key.length < 1)
			return null;

		if(nmvNoteSkinCache.exists(key))
			return nmvNoteSkinCache.get(key);

		var data:Dynamic = null;
		try
		{
			var raw:String = Paths.getTextFromFile('images/${NoteSkinData.NOTES_PATH}/$key.json');
			if(raw != null && raw.trim().length > 0)
				data = tjson.TJSON.parse(raw);
		}
		catch(e:Dynamic) {}

		nmvNoteSkinCache.set(key, data);
		return data;
	}*/

	static function readNoteSkinString(data:Dynamic, field:String):String
	{
		if(data == null || field == null || !Reflect.hasField(data, field))
			return null;

		var value:Dynamic = Reflect.field(data, field);
		return value != null ? Std.string(value) : null;
	}

	function set_mustPress(value:Bool):Bool
	{
		var changed:Bool = mustPress != value;
		mustPress = value;
		if(changed && noteData > -1 && texture != null && animation != null)
			reloadNote(texture);
		return value;
	}

	private function set_texture(value:String):String {
		if(texture != value) {
			texture = value;
			reloadNote(value);
		}
		return value;
	}
	
	function set_lowPriority(value:Bool):Bool {
		hitPriority = (value ? Math.NEGATIVE_INFINITY : 1);
		return value;
	}
	function get_lowPriority():Bool {
		return (hitPriority == Math.NEGATIVE_INFINITY);
	}

	public function defaultRGB()
	{
		if (!useRGBShader)
		{
			if (rgbShader != null)
				rgbShader.enabled = false;
			return;
		}

		var useQuantPalette:Bool = ClientPrefs.data.quantNotes && noteData > -1;
		var paletteIndex:Int = NoteLaneConfig.colorIndex(noteData);
		var arr:Array<FlxColor> = useQuantPalette ? QuantNotes.getPalette(quant) : ClientPrefs.data.arrowRGB[paletteIndex];
		if(!useQuantPalette && PlayState.isPixelStage) arr = ClientPrefs.data.arrowRGBPixel[paletteIndex];

		var paletteCount:Int = PlayState.isPixelStage ? ClientPrefs.data.arrowRGBPixel.length : ClientPrefs.data.arrowRGB.length;
		if (arr != null && arr.length >= 3 && noteData > -1 && (useQuantPalette || (paletteIndex >= 0 && paletteIndex < paletteCount)))
		{
			rgbShader.r = arr[0];
			rgbShader.g = arr[1];
			rgbShader.b = arr[2];
		}
		else
		{
			rgbShader.r = 0xFFFF0000;
			rgbShader.g = 0xFF00FF00;
			rgbShader.b = 0xFF0000FF;
		}
		rgbShader.enabled = true;
		if (useQuantPalette && noteSplashData != null && !hasRGBOverride())
		{
			noteSplashData.r = arr[0];
			noteSplashData.g = arr[1];
			noteSplashData.b = arr[2];
		}
		applyRGBOverride();
	}

	public function setRGBOverride(color:Null<FlxColor>):Void
	{
		setRGBPalette(color, color, color);
	}

	public function setRGBPalette(r:Null<FlxColor>, g:Null<FlxColor>, b:Null<FlxColor>):Void
	{
		rgbOverrideR = r;
		rgbOverrideG = g;
		rgbOverrideB = b;
		if (noteSplashData != null)
		{
			noteSplashData.r = r != null ? r : -1;
			noteSplashData.g = g != null ? g : -1;
			noteSplashData.b = b != null ? b : -1;
		}

		if (!hasRGBOverride())
			defaultRGB();
		else
		{
			useRGBShader = true;
			applyRGBOverride();
		}
	}

	public function applyRGBOverride():Void
	{
		if (rgbShader == null)
			return;

		if (!useRGBShader)
		{
			rgbShader.enabled = false;
			return;
		}

		if (!hasRGBOverride())
			return;

		rgbShader.enabled = true;
		if (rgbOverrideR != null) rgbShader.r = rgbOverrideR;
		if (rgbOverrideG != null) rgbShader.g = rgbOverrideG;
		if (rgbOverrideB != null) rgbShader.b = rgbOverrideB;
	}

	public inline function hasRGBOverride():Bool
		return rgbOverrideR != null || rgbOverrideG != null || rgbOverrideB != null;

	public function clearRGBOverride():Void
	{
		rgbOverrideR = null;
		rgbOverrideG = null;
		rgbOverrideB = null;
		if (noteSplashData != null)
		{
			noteSplashData.r = -1;
			noteSplashData.g = -1;
			noteSplashData.b = -1;
		}
	}

	function set_useRGBShader(value:Bool):Bool
	{
		useRGBShader = value;
		if (noteSplashData != null)
			noteSplashData.useRGBShader = value;

		if (rgbShader == null)
			return value;

		if (!value)
		{
			clearRGBOverride();
			rgbShader.enabled = false;
		}
		else if (hasRGBOverride())
			applyRGBOverride();
		else
			defaultRGB();

		return value;
	}

	private function set_noteType(value:String):String {
		if(noteData > -1 && noteType != value) {
			var forceNoAnimation:Bool = value == 'No Animation';
			noteSplashData.texture = PlayState.SONG != null ? PlayState.SONG.splashSkin : NoteSplash.defaultNoteSplash;
			defaultRGB();
			
			switch(value) {
				case 'Mine Note':
					ignoreNote = mustPress;
					//reloadNote('HURTNOTE_assets');
					//this used to change the note texture to HURTNOTE_assets.png,
					//but i've changed it to something more optimized with the implementation of RGBPalette:

					// note colors
					rgbShader.r = 0xFF101010;
					rgbShader.g = 0xFFFF0000;
					rgbShader.b = 0xFF990022;

					// splash data and colors
					noteSplashData.r = 0xFFFF0000;
					noteSplashData.g = 0xFF101010;
					noteSplashData.texture = NoteSplash.resolveSplashPath('Electric');

					// gameplay data
					lowPriority = true;
					missHealth = isSustainNote ? 0.25 : 0.1;
					hitCausesMiss = true;
					hitsound = 'general/cancelMenu';
					hitsoundChartEditor = false;
				case 'Alt Animation':
					animSuffix = '-alt';
				case 'No Animation':
					noAnimation = true;
					noMissAnimation = true;
				case 'GF Sing':
					gfNote = true;
			}
			if (value != null && value.length > 1) NoteTypesConfig.applyNoteTypeData(this, value);
			applyNoteSkinProperties();
			if(forceNoAnimation)
			{
				noAnimation = true;
				noMissAnimation = true;
			}
			if (hitsound != 'hitsound' && hitsoundVolume > 0) Paths.sound(hitsound); //precache new sound for being idiot-proof
		}
		return noteType = value;
	}

	public function new(strumTime:Float, noteData:Int, ?prevNote:Note, ?sustainNote:Bool = false, ?inEditor:Bool = false, ?createdFrom:Dynamic = null)
	{
		super();

		animation = new PsychAnimationController(this);

		antialiasing = ClientPrefs.data.antialiasing;
		if(createdFrom == null) createdFrom = PlayState.instance;

		if (prevNote == null)
			prevNote = this;

		this.prevNote = prevNote;
		isSustainNote = sustainNote;
		this.inEditor = inEditor;
		this.moves = false;

		x += (ClientPrefs.data.middleScroll ? PlayState.STRUM_X_MIDDLESCROLL : PlayState.STRUM_X) + 50;
		// MAKE SURE ITS DEFINITELY OFF SCREEN?
		y -= 2000;
		this.strumTime = strumTime;
		if(!inEditor) this.strumTime += ClientPrefs.data.noteOffset;
		quant = isSustainNote && prevNote != this ? prevNote.quant : QuantNotes.fromTime(strumTime);

		this.noteData = noteData;

		if(noteData > -1)
		{
			rgbShader = new RGBShaderReference(this, initializeGlobalRGBShader(noteData));
			if(PlayState.SONG != null && PlayState.SONG.disableNoteRGB) useRGBShader = false;
			texture = '';
			defaultRGB();
			
			x += swagWidth * (noteData);
			if(!isSustainNote && noteData >= 0) {
				var animToPlay:String = '';
				animToPlay = colArray[NoteLaneConfig.animationIndex(noteData)];
				animation.play(animToPlay + 'Scroll');
				updateHitbox();
			}
		}

		if(prevNote != null)
			prevNote.nextNote = this;

		if (isSustainNote && prevNote != null)
		{
			alpha = ClientPrefs.data.sustainAlpha;
			multAlpha = ClientPrefs.data.sustainAlpha;
			hitsoundDisabled = true;

			animation.play(colArray[NoteLaneConfig.animationIndex(noteData)] + 'holdend');
			updateHitbox();

			if (prevNote.isSustainNote) {
				prevNote.isSustainEnd = false;
				prevNote.animation.play(colArray[NoteLaneConfig.animationIndex(prevNote.noteData)] + 'hold');
				prevNote.applyNoteSkinOffsets();
			}
			
			isSustainEnd = true;
			applyNoteSkinOffsets();
			earlyHitMult = 0;
		}
		else if(!isSustainNote)
		{
			centerOffsets();
			centerOrigin();
		}
		x += offsetX;
	}

	public static function initializeGlobalRGBShader(noteData:Int, ?paletteIndexOverride:Int)
	{
		var paletteIndex:Int = paletteIndexOverride == null ? NoteLaneConfig.colorIndex(noteData) : paletteIndexOverride;
		if(globalRgbShaders[paletteIndex] == null)
		{
			var newRGB:RGBPalette = new RGBPalette();
			var palettes:Array<Array<FlxColor>> = (!PlayState.isPixelStage) ? ClientPrefs.data.arrowRGB : ClientPrefs.data.arrowRGBPixel;
			var arr:Array<FlxColor> = paletteIndex >= 0 && paletteIndex < palettes.length ? palettes[paletteIndex] : null;
			
			if (arr != null && arr.length >= 3)
			{
				newRGB.r = arr[0];
				newRGB.g = arr[1];
				newRGB.b = arr[2];
			}
			else
			{
				newRGB.r = 0xFFFF0000;
				newRGB.g = 0xFF00FF00;
				newRGB.b = 0xFF0000FF;
			}
			
			globalRgbShaders[paletteIndex] = newRGB;
		}
		return globalRgbShaders[paletteIndex];
	}

	var _lastNoteOffX:Float = 0;
	var _lastSustainScaleY:Float = Math.NaN;
	var _lastSustainFrameHeight:Int = -1;
	
	public function reloadNote(texture:String = '', postfix:String = '') {
		var skin:String = texture + postfix;
		
		if (texture.length < 1) {
			skin = PlayState.SONG != null ? PlayState.SONG.arrowSkin : null;
			if (skin == null || skin.length < 1)
				skin = defaultNoteSkin + postfix;
		}
		skin = resolveNoteSkinPath(skin, mustPress ? 1 : 0);

		var animName:String = animation.curAnim?.name;
		
		var skinPostfix:String = '';
		var checkSkin:String = '';
		var validSkin:String = null;
		
		for (path in [PlayState.uiPrefix + skin, skin]) {
			skinPostfix = getNoteSkinPostfix();
			checkSkin = path + skinPostfix;
			
			if (!Paths.fileExists('images/$checkSkin.png', IMAGE)) {
				skinPostfix = '';
				checkSkin = path;
			}
			
			if (Paths.fileExists('images/$checkSkin.png', IMAGE)) {
				validSkin = path;
				break;
			}
		}
		
		if (validSkin != null) {
			var actualSkin:String = '$validSkin$skinPostfix';
			if (loadedTexture == actualSkin && graphic != null)
			{
				skinConfig = NoteSkinData.getNoteConfigForImage(actualSkin);
				applyNoteSkinOffsets();
				applyNoteSkinProperties();
				if (animName != null)
					animation.play(animName, true);
				return;
			}
			loadedTexture = actualSkin;
			skinConfig = NoteSkinData.getNoteConfigForImage(actualSkin);
			
			if (PlayState.isPixelStage) {
				if(isSustainNote) {
					loadGraphic(Paths.image(getPixelSustainSkinPath(validSkin, skinPostfix)));
					width = width / 4;
					height = height / 2;
					loadGraphic(graphic, true, Math.floor(width), Math.floor(height));
				} else {
					loadGraphic(Paths.image(actualSkin));
					width = width / 4;
					height = height / 5;
					loadGraphic(graphic, true, Math.floor(width), Math.floor(height));
				}
				loadPixelNoteAnims();
				antialiasing = false;
				
				scale.set(PlayState.daPixelZoom, PlayState.daPixelZoom);
			} else {
				frames = Paths.getSparrowAtlas(actualSkin);
				loadNoteAnims();
			}

			var skinType:String = isSustainNote ? (isSustainEnd ? 'sustain_end' : 'sustain') : 'notes';
			NoteSkinData.applyBitmapSize(this, skinConfig, skinType);
			if (!isSustainNote)
			{
				centerOffsets();
				if (!NoteSkinData.applyPivot(this, skinConfig, skinType))
					centerOrigin();
			}
			
			updateHitbox();
			applyNoteSkinOffsets();
			applyNoteSkinProperties();

			if (animName != null)
				animation.play(animName, true);
			applyRGBOverride();
		}
	}

	static function getPixelSustainSkinPath(validSkin:String, skinPostfix:String):String
	{
		var candidates:Array<String> = [];
		candidates.push('${validSkin}ENDS$skinPostfix');

		var slash:Int = validSkin.lastIndexOf('/');
		var folder:String = slash >= 0 ? validSkin.substr(0, slash + 1) : '';
		var file:String = slash >= 0 ? validSkin.substr(slash + 1) : validSkin;
		if (file.startsWith('NOTE_assets-'))
			candidates.push(folder + 'NOTE_assetsENDS-' + file.substr('NOTE_assets-'.length));
		candidates.push('${validSkin}ENDS');

		for (candidate in candidates)
			if (Paths.fileExists('images/$candidate.png', IMAGE))
				return candidate;
		return candidates[0];
	}

	public static function getNoteSkinPostfix()
	{
		var skin:String = '';
		if(ClientPrefs.data.noteSkin != ClientPrefs.defaultData.noteSkin)
			skin = '-' + ClientPrefs.data.noteSkin.trim().toLowerCase().replace(' ', '_');
		return skin;
	}

	function loadNoteAnims() {
		var colorLane:Int = NoteLaneConfig.animationIndex(noteData);
		if (noteData < 0 || colArray[colorLane] == null)
			return;

		if (isSustainNote)
		{
			var endFPS:Int = NoteSkinData.getFPS(skinConfig, 'sustain_end', 24);
			var sustainFPS:Int = NoteSkinData.getFPS(skinConfig, 'sustain', 24);
			attemptToAddAnimationByPrefix('purpleholdend', 'pruple end hold', endFPS, true); // this fixes some retarded typo from the original note .FLA
			animation.addByPrefix(colArray[colorLane] + 'holdend', colArray[colorLane] + ' hold end', endFPS, true);
			animation.addByPrefix(colArray[colorLane] + 'hold', colArray[colorLane] + ' hold piece', sustainFPS, true);
		}
		else animation.addByPrefix(colArray[colorLane] + 'Scroll', colArray[colorLane] + '0', NoteSkinData.getFPS(skinConfig, 'notes', 24));

		setGraphicSize(Std.int(width * 0.7));
		updateHitbox();
	}

	function loadPixelNoteAnims() {
		var colorLane:Int = NoteLaneConfig.animationIndex(noteData);
		if (noteData < 0 || colArray[colorLane] == null)
			return;

		if(isSustainNote)
		{
			animation.add(colArray[colorLane] + 'holdend', [colorLane + 4], NoteSkinData.getFPS(skinConfig, 'sustain_end', 24), true);
			animation.add(colArray[colorLane] + 'hold', [colorLane], NoteSkinData.getFPS(skinConfig, 'sustain', 24), true);
		} else animation.add(colArray[colorLane] + 'Scroll', [colorLane + 4], NoteSkinData.getFPS(skinConfig, 'notes', 24), true);
	}

	public function getSustainBodyFrame():FlxFrame
	{
		if (!isSustainNote || frames == null || animation == null)
			return frame;

		var bodyAnimation = animation.getByName(colArray[NoteLaneConfig.animationIndex(noteData)] + 'hold');
		if (bodyAnimation == null || bodyAnimation.frames == null || bodyAnimation.frames.length < 1)
			return frame;

		var animationFrame:Int = 0;
		if (animation.curAnim == bodyAnimation)
			animationFrame = bodyAnimation.curFrame;
		animationFrame = Std.int(FlxMath.bound(animationFrame, 0, bodyAnimation.frames.length - 1));
		return frames.frames[bodyAnimation.frames[animationFrame]];
	}

	public function getSustainEndFrame():FlxFrame
	{
		if (!isSustainNote || frames == null || animation == null)
			return frame;

		var endAnimation = animation.getByName(colArray[NoteLaneConfig.animationIndex(noteData)] + 'holdend');
		if (endAnimation == null || endAnimation.frames == null || endAnimation.frames.length < 1)
			return frame;

		var animationFrame:Int = 0;
		if (animation.curAnim == endAnimation)
			animationFrame = endAnimation.curFrame;
		animationFrame = Std.int(FlxMath.bound(animationFrame, 0, endAnimation.frames.length - 1));
		return frames.frames[endAnimation.frames[animationFrame]];
	}

	function attemptToAddAnimationByPrefix(name:String, prefix:String, framerate:Float = 24, doLoop:Bool = true)
	{
		var animFrames = [];
		@:privateAccess
		animation.findByPrefix(animFrames, prefix); // adds valid frames to animFrames
		if(animFrames.length < 1) return;

		animation.addByPrefix(name, prefix, framerate, doLoop);
	}

	public function applyNoteSkinOffsets():Void
	{
		if (noteData < 0)
			return;

		offsetX -= skinOffsetX;
		offsetY -= skinOffsetY;
		offsetAngle -= skinOffsetAngle;

		var type:String = isSustainNote ? (isSustainEnd ? 'sustain_end' : 'sustain') : 'notes';
		var skinOffset:NoteSkinOffset = NoteSkinData.getOffset(skinConfig, type, noteData);
		skinOffsetX = skinOffset.x;
		skinOffsetY = skinOffset.y;
		skinOffsetAngle = skinOffset.angle;

		offsetX += skinOffsetX;
		offsetY += skinOffsetY;
		offsetAngle += skinOffsetAngle;
	}

	function applyNoteSkinProperties():Void
	{
		NoteSkinData.applyPropertiesToNote(this, skinConfig);
		applyRGBOverride();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (mustPress)
		{
			canBeHit = (strumTime > Conductor.songPosition - (Conductor.safeZoneOffset * lateHitMult) &&
						strumTime < Conductor.songPosition + (Conductor.safeZoneOffset * earlyHitMult));
		}
		else
		{
			canBeHit = false;

			if (!wasGoodHit && strumTime <= Conductor.songPosition)
			{
				if(!isSustainNote || (prevNote.wasGoodHit && !ignoreNote))
					wasGoodHit = true;
			}
		}

		if (tooLate && !inEditor)
		{
			if (alpha > 0.3)
				alpha = 0.3;
		}
	}

	public function followStrumNote(myStrum:StrumNote, songSpeed:Float = 1)
	{
		milyMCSustainDrawLength = 0;
		milyMCSustainTileLength = 0;
		milyMCSustainStrip = false;

		var noteSpeed:Float = songSpeed * multSpeed;
		var strumDir:Float = myStrum.direction;
		
		var renderTime:Float = visualStrumTime != null ? visualStrumTime : strumTime;
		distance = getDistance(renderTime - Conductor.songPosition, noteSpeed);
		var scrollMult:Int = (myStrum.downScroll ? -1 : 1);
		
		if(copyAlpha && !isGuitarHeroSustainMissed())
			alpha = myStrum.alpha * multAlpha;
		
		var angleDir:Float = strumDir * Math.PI / 180;
		if(copyX)
			x = myStrum.x + offsetX + Math.cos(angleDir) * distance;
		if(copyY)
			y = myStrum.y + offsetY + Math.sin(angleDir) * distance * scrollMult;
		if (copyAngle)
			angle = (isSustainNote ? strumDir - 90 : myStrum.angle) + offsetAngle;
		
		if (isSustainNote)
		{
			sustainCropTargetX = myStrum.x + myStrum.width * 0.5;
			sustainCropTargetY = myStrum.y + myStrum.height * 0.5;
			updateSustain(myStrum, noteSpeed);
		}
	}

	public inline function storeSustainMeshStart():Void
	{
		if (offset == null || origin == null)
			return;
		sustainMeshStartX = x - offset.x + origin.x;
		sustainMeshStartY = y - offset.y + origin.y;
	}

	public inline function sustainEndDisplayLength():Float
		return isSustainEnd ? Math.max(0, Math.abs(scale.y * frameHeight)) : 0;

	public inline function isGuitarHeroSustainMissed():Bool
	{
		var playState:PlayState = PlayState.instance;
		var guitarHeroEnabled:Bool = playState != null
			? playState.guitarHeroSustains
			: (inEditor && ClientPrefs.data.guitarHeroSustains);
		return missed && guitarHeroEnabled && (isSustainNote || parent != null || tail.length > 0);
	}

	public inline function shouldPassThroughSustainCrop():Bool
		return isSustainNote && isGuitarHeroSustainMissed();

	public function updateSustain(myStrum:StrumNote, noteSpeed:Float = 1) {
		if (!isSustainEnd) {
			// probably will makes that one sustain 1px bug fixed
			var sustainPixels:Float = Note.getDistance(sustainLength, noteSpeed);
			var isFinalBodyTile:Bool = nextNote != null && nextNote.isSustainEnd;
			var seamOverlap:Float = isFinalBodyTile ? 0 : (sustainPixels == 0 ? 0 : (sustainPixels < 0 ? -1 : 1));
			var sustainScaleY:Float = (sustainPixels + seamOverlap) / frameHeight; // PROVAVELMENTE otimiza principalmente no mily mc
			scale.y = sustainScaleY;

			if (_lastSustainScaleY != sustainScaleY || _lastSustainFrameHeight != frameHeight) {
				_lastSustainScaleY = sustainScaleY;
				_lastSustainFrameHeight = frameHeight;
				updateHitbox();
			}
		}
		var skinType:String = isSustainEnd ? 'sustain_end' : 'sustain';
		if (!NoteSkinData.applyPivot(this, skinConfig, skinType))
			origin.set(frameWidth * .5, 0);
		offset.set();
		
		flipX = myStrum.downScroll;
		x += (myStrum.width - frameWidth) * .5;
		y += myStrum.height * .5;
		if (myStrum.downScroll)
			angle = 180 - angle;
	}
	public static function getDistance(time:Float, speed:Float) {
		return (0.45 * time * speed);
	}

	public function clipToStrumNote(myStrum:StrumNote)
	{
		if (shouldPassThroughSustainCrop())
		{
			// tentando deixar isso transparente fds
			clipRect = null;
			return;
		}

		if ((mustPress || !ignoreNote) && wasGoodHit) {
			var clipScale:Float = isSustainEnd ? Math.abs(scale.y) : scale.y;
			if (Math.abs(clipScale) <= 0)
				return;

			var clipDistance:Float = Math.max(-distance, 0);
			clipRect ??= new FlxRect(0, 0, frameWidth);
			
			clipRect.y = clipDistance / clipScale;
			clipRect.height = isSustainEnd ? Math.max(0, frameHeight - clipRect.y) : frameHeight - clipRect.y;
			
			clipRect = clipRect;
		}
		else
			clipRect = null;
	}

	inline function shouldTileMilyMCSustain():Bool
	{
		return isSustainNote && !isSustainEnd && frameHeight > 0
			&& !milyMCSustainStrip
			&& milyMCSustainDrawLength > milyMCSustainTileLength * 3;
	}

	function drawMilyMCSustainTiles(camera:FlxCamera):Void
	{
		final savedX:Float = x;
		final savedY:Float = y;
		final savedScaleY:Float = scale.y;
		final savedClip:FlxRect = clipRect;
		final fullLength:Float = milyMCSustainDrawLength;
		var clippedRatio:Float = 0;

		if (savedClip != null && frameHeight > 0)
			clippedRatio = FlxMath.bound(savedClip.y / frameHeight, 0, 1);

		final clippedLength:Float = fullLength * clippedRatio;
		final visibleLength:Float = Math.max(0, fullLength - clippedLength);
		if (visibleLength <= 0.001)
			return;

		final maxTiles:Int = 4;
		var tileLength:Float = Math.max(1, milyMCSustainTileLength * 2);
		if (visibleLength / tileLength > maxTiles)
			tileLength = visibleLength / maxTiles;

		final radians:Float = angle * Math.PI / 180;
		final directionX:Float = -Math.sin(radians);
		final directionY:Float = Math.cos(radians);
		var offset:Float = clippedLength;
		var remaining:Float = visibleLength;

		if (savedClip != null)
			clipRect = null;

		while (remaining > 0.001)
		{
			final pieceHeck:Float = Math.min(tileLength, remaining);
			final seamOverlap:Float = remaining > pieceHeck ? Math.min(1, pieceHeck * 0.1) : 0;

			x = savedX + directionX * offset;
			y = savedY + directionY * offset;
			scale.y = Math.max(0.001, (pieceHeck + seamOverlap) / frameHeight);
			super.drawComplex(camera);

			offset += pieceHeck;
			remaining -= pieceHeck;
		}

		x = savedX;
		y = savedY;
		scale.y = savedScaleY;
		if (savedClip != null)
			clipRect = savedClip;
	}

	@:noCompletion
	override function drawSimple(camera:FlxCamera):Void
	{
		if (shouldTileMilyMCSustain())
			drawMilyMCSustainTiles(camera);
		else
			super.drawSimple(camera);
	}

	@:noCompletion
	override function drawComplex(camera:FlxCamera):Void
	{
		if (shouldTileMilyMCSustain())
			drawMilyMCSustainTiles(camera);
		else
			super.drawComplex(camera);
	}

	override public function isOnScreen(?camera:FlxCamera):Bool
	{
		if(camera == null)
			camera = getDefaultCamera();

		var playState:PlayState = PlayState.instance;
		if(ClientPrefs.data.downScroll && !inEditor && playState != null && camera == playState.camHUD)
			return PsychCamera.containsRectWithPadding(camera, getScreenBounds(_rect, camera), playState.getDownscrollNoteCullPadding(this));

		return super.isOnScreen(camera);
	}

	override public function destroy():Void
	{
		if (!isSustainNote && tail.length > 0 && Math.isNaN(sustainMeshStartX))
			storeSustainMeshStart();
		super.destroy();
	}

	@:noCompletion
	override function set_clipRect(rect:FlxRect):FlxRect
	{
		clipRect = rect;

		if (frames != null)
			frame = frames.frames[animation.frameIndex];

		return rect;
	}
}
