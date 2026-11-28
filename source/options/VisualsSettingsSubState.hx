package options;

import objects.noteShit.Note;
import objects.noteShit.misc.StrumNote;
import objects.noteShit.misc.NoteSplash;
import objects.noteShit.notes.NoteLaneConfig;
import objects.noteShit.notes.NoteSkinData;
import objects.noteShit.sustains.SustainSplash;
import objects.Alphabet;

class VisualsSettingsSubState extends BaseOptionsMenu
{
	var noteOptionID:Int = -1;
	var notes:FlxTypedGroup<StrumNote>;
	var splashes:FlxTypedGroup<NoteSplash>;
	var holdSplashes:FlxTypedGroup<SustainSplash>;
	var noteY:Float = 90;
	public function new() {
		super(Language.getPhrase('visuals_menu', 'Visual Settings'), 'Visual Settings Menu');
		
		// for note skins and splash skins
		notes = new FlxTypedGroup<StrumNote>();
		splashes = new FlxTypedGroup<NoteSplash>();
		holdSplashes = new FlxTypedGroup<SustainSplash>();
		for (i in 0...Note.colArray.length)
		{
			var note:StrumNote = new StrumNote(370 + (560 / Note.colArray.length) * i, -200, i, 0, NoteLaneConfig.colorIndex(i, NoteLaneConfig.DEFAULT_COUNT), NoteLaneConfig.DEFAULT_COUNT);
			changeNoteSkin(note);
			notes.add(note);
			
			var splash:NoteSplash = new NoteSplash(0, 0, NoteSplash.defaultNoteSplash + NoteSplash.getSplashSkinPostfix());
			splash.inEditor = true;
			splash.babyArrow = note;
			splash.ID = i;
			splash.kill();
			splashes.add(splash);

			var holdSplash:SustainSplash = new SustainSplash();
			holdSplash.strumNote = note;
			holdSplash.kill();
			holdSplashes.add(holdSplash);
		}

		// options
		var option:Option = new Option('Quantized Notes',
			'Colors notes by their rhythmic subdivision instead of their direction.',
			'quantNotes',
			BOOL,
			null,
			'quant_notes');
		addOption(option);

		var noteSkins:Array<String> = Mods.mergeAllTextsNamed('images/${NoteSkinData.NOTES_PATH}/list.txt');
		for (skin in Mods.mergeAllTextsNamed('images/noteSkins/list.txt'))
			if (!noteSkins.contains(skin))
				noteSkins.push(skin);
		if(noteSkins.length > 0)
		{
			if(!noteSkins.contains(ClientPrefs.data.noteSkin))
				ClientPrefs.data.noteSkin = ClientPrefs.defaultData.noteSkin; //Reset to default if saved noteskin couldnt be found

			noteSkins.insert(0, ClientPrefs.defaultData.noteSkin); //Default skin always comes first
			var option:Option = new Option('Note Skin:',
				"Select your preferred Note skin.",
				'noteSkin',
				STRING,
				noteSkins,
				'note_skins');
			addOption(option);
			option.onChange = onChangeNoteSkin;
			noteOptionID = optionsArray.length - 1;
		}
		
		var noteSplashes:Array<String> = Mods.mergeAllTextsNamed('images/${NoteSkinData.SPLASHES_PATH}/list.txt');
		for (splash in Mods.mergeAllTextsNamed('images/noteSplashes/list.txt'))
			if (!noteSplashes.contains(splash))
				noteSplashes.push(splash);
		if(noteSplashes.length > 0)
		{
			if(!noteSplashes.contains(ClientPrefs.data.splashSkin))
				ClientPrefs.data.splashSkin = ClientPrefs.defaultData.splashSkin; //Reset to default if saved splashskin couldnt be found

			noteSplashes.insert(0, ClientPrefs.defaultData.splashSkin); //Default skin always comes first
			var option:Option = new Option('Note Splashes:',
				"Select your preferred Note Splashes variation.",
				'splashSkin',
				STRING,
				noteSplashes);
			addOption(option);
			option.onChange = onChangeSplashSkin;
		}

		var holdSplashSkins:Array<String> = Mods.mergeAllTextsNamed('images/${NoteSkinData.HOLD_SPLASHES_PATH}/list.txt');
		if(holdSplashSkins.length > 0)
		{
			if(!holdSplashSkins.contains(ClientPrefs.data.holdSkin))
				ClientPrefs.data.holdSkin = ClientPrefs.defaultData.holdSkin; //Reset to default if saved holdskin couldnt be found

			holdSplashSkins.insert(0, ClientPrefs.defaultData.holdSkin); //Default skin always comes first
			var option:Option = new Option('Hold Splashes:',
				"Select your preferred Hold Splashes variation.",
				'holdSkin',
				STRING,
				holdSplashSkins);
			addOption(option);
			option.onChange = onChangeHoldSplashSkin;
		}

		var option:Option = new Option('Note Splash Opacity',
			'Changes the transparency of the Note Splashes.',
			'splashAlpha',
			PERCENT);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);
		option.onChange = playNoteSplashes;

		var option:Option = new Option('Note Hold Splash Opacity',
			'How much transparent should the Note Hold Splash be.\n0% disables it.',
			'holdSplashAlpha',
			PERCENT);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);

		var option:Option = new Option('Opaque Notes',
			'If checked, the displayed notes will become opaque.',
			'opaqueSustains',
			BOOL);
		addOption(option);

		var option:Option = new Option('Long Note Opacity',
			'How much transparent should the Long Note be.',
			'sustainAlpha',
			PERCENT);
		option.scrollSpeed = 1.6;
		option.minValue = 0.2;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);

		var option:Option = new Option('Hide HUD',
			'If checked, most HUD elements will be hidden.',
			'hideHud',
			BOOL);
		addOption(option);
		
		var option:Option = new Option('Time Bar:',
			"What should the Time Bar display?",
			'timeBarType',
			STRING,
			['Time Elapsed', 'Song Name', 'Disabled']);
		addOption(option);

		var option:Option = new Option('Flashing Lights',
			"Uncheck this if you're sensitive to flashing lights!",
			'flashing',
			BOOL);
		addOption(option);

		var option:Option = new Option('Camera Pulse',
			"If checked, the camera will pulse to the rhythm of the song.",
			'camZooms',
			BOOL,
			'camera_zooms');
		addOption(option);

		var option:Option = new Option('Health Bar Opacity',
			'Changes the transparency of the health bar and icons.',
			'healthBarAlpha',
			PERCENT);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);
		
		#if !mobile
		var option:Option = new Option('FPS Counter',
			'If checked, an FPS counter will show on the top left corner of the screen.',
			'showFPS',
			BOOL);
		addOption(option);
		option.onChange = onChangeFPSCounter;
		#end
		
		var option:Option = new Option('Pause Music:',
			"What song do you prefer for the Pause Screen?",
			'pauseMusic',
			STRING,
			['None', 'Tea Time', 'Breakfast', 'Breakfast (Pico)']);
		addOption(option);
		option.onChange = onChangePauseMusic;
		
		#if CHECK_FOR_UPDATES
		var option:Option = new Option('Check for Updates',
			'If checked, notifications for future updates to this fork will show up in the main menu.',
			'checkForUpdates',
			BOOL);
		addOption(option);
		#end

		#if DISCORD_ALLOWED
		var option:Option = new Option('Discord Rich Presence',
			"If checked, the game will show on your Discord Activity Status.",
			'discordRPC',
			BOOL);
		addOption(option);
		#end

		var option:Option = new Option('Combo Stacking',
			"If unchecked, the Ratings and Combo Counter won't stack, for increased readability.",
			'comboStacking',
			BOOL);
		addOption(option);
		
		add(notes);
		add(splashes);
		add(holdSplashes);
	}

	var notesShown:Bool = false;
	override function changeSelection(change:Int = 0)
	{
		super.changeSelection(change);
		
		switch(curOption.variable)
		{
			case 'noteSkin', 'splashSkin', 'splashAlpha', 'opaqueSustains', 'holdSkin', 'holdSplashAlpha':
				if(!notesShown)
				{
					for (note in notes.members)
					{
						FlxTween.cancelTweensOf(note);
						FlxTween.tween(note, {y: noteY}, Math.abs(note.y / (200 + noteY)) / 3, {ease: FlxEase.quadInOut});
					}
				}
				notesShown = true;
				if(curOption.variable != 'holdSkin' && curOption.variable != 'holdSplashAlpha')
					stopHoldSplashes();
				if(curOption.variable.startsWith('splash') && Math.abs(notes.members[0].y - noteY) < 25) playNoteSplashes();
				if(curOption.variable == 'holdSkin' || curOption.variable == 'holdSplashAlpha') playHoldSplashes();

			default:
				stopHoldSplashes();
				if(notesShown) 
				{
					for (note in notes.members)
					{
						FlxTween.cancelTweensOf(note);
						FlxTween.tween(note, {y: -200}, Math.abs(note.y / (200 + noteY)) / 3, {ease: FlxEase.quadInOut});
					}
				}
				notesShown = false;
		}
	}

	var changedMusic:Bool = false;
	function onChangePauseMusic(?_, ?_)
	{
		if(ClientPrefs.data.pauseMusic == 'None')
			FlxG.sound.music.volume = 0;
		else
			FlxG.sound.playMusic(Paths.pauseMusic(ClientPrefs.data.pauseMusic, PlayState.instance?.boyfriend?.curCharacter, PlayState.stageUI));

		changedMusic = true;
	}

	function onChangeNoteSkin(?_, ?_)
	{
		notes.forEachAlive(function(note:StrumNote) {
			changeNoteSkin(note);
			note.centerOffsets();
			note.centerOrigin();
			
			note.playAnim('confirm', true);
			if (note.animation.curAnim != null) note.resetAnim = note.animation.curAnim.numFrames * note.animation.curAnim.frameDuration;
		});
	}

	function changeNoteSkin(note:StrumNote)
	{
		var skin:String = Note.defaultNoteSkin;
		var customSkin:String = skin + Note.getNoteSkinPostfix();
		if(Paths.fileExists('images/$customSkin.png', IMAGE)) skin = customSkin;

		note.texture = skin; //Load texture and anims
		note.reloadNote();
		note.playAnim('static');
	}

	function onChangeSplashSkin(?_, ?_)
	{
		var skin:String = NoteSplash.defaultNoteSplash + NoteSplash.getSplashSkinPostfix();
		for (splash in splashes)
			splash.loadSplash(skin);

		playNoteSplashes();
	}

	function onChangeHoldSplashSkin(?_, ?_)
	{
		playHoldSplashes();
	}

	function playHoldSplashes(?_, ?_)
	{
		var skin:String = '${NoteSkinData.HOLD_SPLASHES_PATH}/${ClientPrefs.data.holdSkin}';
		for (splash in holdSplashes)
			splash.playPreview(splash.strumNote, skin);
	}

	function stopHoldSplashes():Void
	{
		for (splash in holdSplashes)
			splash.stopPreview();
	}

	function playNoteSplashes(?_, ?_)
	{
		var rand:Int = 0;
		if (splashes.members[0] != null && splashes.members[0].maxAnims > 1)
			rand = FlxG.random.int(0, splashes.members[0].maxAnims - 1); // For playing the same random animation on all 4 splashes
		
		notes.forEachAlive(function(note:StrumNote) {
			note.playAnim('confirm', true);
			note.resetAnim = note.animation.curAnim.numFrames * note.animation.curAnim.frameDuration;
		});

		for (splash in splashes)
		{
			splash.revive();

			splash.spawnSplashNote(0, 0, splash.ID, null, false, NoteLaneConfig.DEFAULT_COUNT);
			if (splash.maxAnims > 1)
				splash.noteData = splash.noteData % Note.colArray.length + (rand * Note.colArray.length);

			var anim:String = splash.playDefaultAnim();
			var conf = splash.config.animations.get(anim);
			var offsets:Array<Float> = [0, 0];

			var minFps:Int = 22;
			var maxFps:Int = 26;
			if (conf != null)
			{
				offsets = conf.offsets;

				minFps = conf.fps[0];
				if (minFps < 0) minFps = 0;

				maxFps = conf.fps[1];
				if (maxFps < 0) maxFps = 0;
			}

			splash.offset.set(10, 10);
			if (offsets != null)
			{
				splash.offset.x += offsets[0];
				splash.offset.y += offsets[1];
			}

			if (splash.animation.curAnim != null)
				splash.animation.curAnim.frameRate = FlxG.random.int(minFps, maxFps);
		}
	}

	override function destroy()
	{
		if(changedMusic && !OptionsState.onPlayState) FlxG.sound.playMusic(Paths.menuMusic('mainMenu'), 1, true);
		Note.globalRgbShaders = [];
		stopHoldSplashes();
		super.destroy();
	}

	#if !mobile
	function onChangeFPSCounter(?_, ?_)
	{
		if(Main.fpsVar != null)
			Main.fpsVar.visible = ClientPrefs.data.showFPS;
	}
	#end
}
