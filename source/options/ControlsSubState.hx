package options;

import backend.InputFormatter;
import backend.Controls;
import objects.AttachedSprite;

import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepad;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.gamepad.FlxGamepadManager;

class ControlsSubState extends MusicBeatSubstate { // TODO: scriptable?
	var curSelected:Int = 0;
	var curAlt:Bool = false;

	//Show on gamepad - Display name - Save file key - Rebind display name
	var options:Array<Dynamic> = [];
	var selectedLayout:Int = 4;
	var baseOptions:Array<Array<Dynamic>> = [
		[true, 'UI'],
		[true, 'Left', 'ui_left', 'UI Left'],
		[true, 'Down', 'ui_down', 'UI Down'],
		[true, 'Up', 'ui_up', 'UI Up'],
		[true, 'Right', 'ui_right', 'UI Right'],
		[true],
		[true, 'Reset', 'reset', 'Reset'],
		[true, 'Accept', 'accept', 'Accept'],
		[true, 'Back', 'back', 'Back'],
		[true, 'Pause', 'pause', 'Pause'],
		[false],
		[false, 'VOLUME'],
		[false, 'Mute', 'volume_mute', 'Volume Mute'],
		[false, 'Up', 'volume_up', 'Volume Up'],
		[false, 'Down', 'volume_down', 'Volume Down'],
		[false],
		[false, 'DEBUG'],
		[false, 'Key 1', 'debug_1', 'Debug Key #1'],
		[false, 'Key 2', 'debug_2', 'Debug Key #2'],
		[false, 'Screenshot', 'screenshot', 'Screenshot']
	];
	var curOptions:Array<Int>;
	var curOptionsValid:Array<Int>;
	static var defaultKey:String = 'Reset to Default Keys';

	var bg:FlxSprite;
	var grpDisplay:FlxTypedGroup<Alphabet>;
	var grpBlacks:FlxTypedGroup<AttachedSprite>;
	var grpOptions:FlxTypedGroup<Alphabet>;
	var grpBinds:FlxTypedGroup<Alphabet>;
	var modeTabs:FlxTypedGroup<Alphabet>;
	var layoutTabs:FlxTypedGroup<Alphabet>;
	var selectSpr:AttachedSprite;

	var gamepadColor:FlxColor = 0xfffd7194;
	var keyboardColor:FlxColor = 0xff7192fd;
	var onKeyboardMode:Bool = true;
	
	var controllerSpr:FlxSprite;
	
	public function new()
	{
		super();
		
		rpcDetails = 'Controls Menu';
		
		baseOptions.push([true, defaultKey]);

		bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.color = keyboardColor;
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.screenCenter();
		add(bg);
		
		grpDisplay = new FlxTypedGroup<Alphabet>();
		add(grpDisplay);
		grpOptions = new FlxTypedGroup<Alphabet>();
		add(grpOptions);
		grpBlacks = new FlxTypedGroup<AttachedSprite>();
		add(grpBlacks);
		selectSpr = new AttachedSprite();
		selectSpr.makeGraphic(1, 1, FlxColor.WHITE);
		selectSpr.copyAlpha = false;
		selectSpr.alpha = 0.75;
		add(selectSpr);
		grpBinds = new FlxTypedGroup<Alphabet>();
		add(grpBinds);
		modeTabs = new FlxTypedGroup<Alphabet>();
		add(modeTabs);
		layoutTabs = new FlxTypedGroup<Alphabet>();
		add(layoutTabs);

		controllerSpr = new FlxSprite(50, 40).loadGraphic(Paths.image('controllertype'), true, 82, 60);
		controllerSpr.antialiasing = ClientPrefs.data.antialiasing;
		controllerSpr.animation.add('keyboard', [0], 1, false);
		controllerSpr.animation.add('gamepad', [1], 1, false);
		add(controllerSpr);

		var text:Alphabet = new Alphabet(60, 90, 'CTRL', false);
		text.alignment = CENTERED;
		text.setScale(0.4);
		add(text);
		createTabs();

		createTexts();
	}

	function buildOptions():Void
	{
		options = [[true, 'NOTES']];
		for (lane in 0...selectedLayout)
		{
			var style:String = objects.noteShit.notes.NoteLaneConfig.NamyForLane(lane, selectedLayout);
			var action:String = objects.noteShit.notes.NoteLaneConfig.inputActionForLane(lane, selectedLayout);
			options.push([true, '${lane + 1} - $style', action, '${selectedLayout}K $style']);
		}
		options.push([true]);
		for (option in baseOptions)
			options.push(option);
	}

	function createTabs():Void
	{
		for (i in 0...2)
		{
			var label:String = i == 0 ? 'Keyboard' : 'Gamepad';
			var tab:Alphabet = new Alphabet(0, 112, label, false);
			tab.alignment = CENTERED;
			tab.screenCenter(X);
			tab.x += i == 0 ? -120 : 120;
			tab.ID = i;
			tab.setScale(0.6);
			modeTabs.add(tab);
		}
		for (i in 1...10)
		{
			var tab:Alphabet = new Alphabet(0, 190, '${i}K', false);
			tab.alignment = CENTERED;
			tab.x = 115 + (i - 1) * 130;
			tab.ID = i;
			tab.setScale(0.52);
			layoutTabs.add(tab);
		}
		updateTabs();
	}

	function updateTabs():Void
	{
		for (tab in modeTabs)
			tab.alpha = ((tab.ID == 0) == onKeyboardMode) ? 1 : 0.55;
		for (tab in layoutTabs)
			tab.alpha = tab.ID == selectedLayout ? 1 : 0.55;
	}

	function changeLayout(count:Int):Void
	{
		count = objects.noteShit.notes.NoteLaneConfig.normalizeLaneCount(count);
		if (count == selectedLayout) return;
		selectedLayout = count;
		curSelected = 0;
		curAlt = false;
		createTexts();
		updateTabs();
	}

	var lastID:Int = 0;
	function createTexts()
	{
		buildOptions();
		curOptions = [];
		curOptionsValid = [];
		grpDisplay.forEachAlive(function(text:Alphabet) text.destroy());
		grpBlacks.forEachAlive(function(black:AttachedSprite) black.destroy());
		grpOptions.forEachAlive(function(text:Alphabet) text.destroy());
		grpBinds.forEachAlive(function(text:Alphabet) text.destroy());
		grpDisplay.clear();
		grpBlacks.clear();
		grpOptions.clear();
		grpBinds.clear();

		var myID:Int = 0;
		for (i => option in options)
		{
			if(onKeyboardMode || option[0])
			{
				if(option.length > 1)
				{
					var isCentered:Bool = (option.length < 3);
					var isDefaultKey:Bool = (option[1] == defaultKey);
					var isDisplayKey:Bool = (isCentered && !isDefaultKey);

					var str:String = option[1];
					var keyStr:String = option[2];
					if(isDefaultKey) str = Language.getPhrase(str);
					var text:Alphabet = new Alphabet(320, 300, !isDisplayKey ? Language.getPhrase('key_$keyStr', str) : Language.getPhrase('keygroup_$str', str), !isDisplayKey);
					text.isMenuItem = true;
					text.changeX = false;
					text.distancePerItem.y = 60;
					text.targetY = myID;
					text.ID = myID;
					lastID = myID;

					if(!isDisplayKey)
					{
						text.scaleY = .82;
						if (isCentered) {
							text.scaleX = text.scaleY;
						} else {
							text.scaleX = Math.min(text.scaleY, (320 - 50) / text.width);
							text.alignment = RIGHT;
						}
						grpOptions.add(text);
						curOptions.push(i);
						curOptionsValid.push(myID);
					}
					else grpDisplay.add(text);
					
					if(isCentered) addCenteredText(text, option, myID);
					else addKeyText(text, option, myID);

					text.snapToPosition();
					text.y += FlxG.height * 2;
				}
				myID++;
			}
		}
		updateText();
		updateTabs();
	}

	function addCenteredText(text:Alphabet, option:Array<Dynamic>, id:Int)
	{
		text.alignment = LEFT;
		text.screenCenter(X);
		text.y -= 55;
		text.startPosition.y -= 55;
	}
	function addKeyText(text:Alphabet, option:Array<Dynamic>, id:Int)
	{
		var keys:Array<FlxKey> = slotsKeyboard(option[2]);
		var gmpds:Array<FlxGamepadInputID> = slotsGamepad(option[2]);

		for (n in 0 ... 2)
		{
			var key:String = null;
			if(onKeyboardMode)
				key = InputFormatter.getKeyName(keys[n]);
			else
				key = InputFormatter.getGamepadName(gmpds[n]);

			var attach:Alphabet = new Alphabet(400 + n * 420, 265, key, false);
			attach.isMenuItem = true;
			attach.changeX = false;
			attach.scaleY = .75;
			attach.distancePerItem.y = 60;
			attach.targetY = text.targetY;
			attach.ID = Math.floor(grpBinds.length / 2);
			attach.snapToPosition();
			attach.y += FlxG.height * 2;
			grpBinds.add(attach);

			playstationCheck(attach);
			attach.scaleX = Math.min(attach.scaleY, (420 - 30) / attach.width);
			//attach.text = key;

			// spawn black bars at the right of the key name
			var black:AttachedSprite = new AttachedSprite();
			black.makeGraphic(410, 68, FlxColor.BLACK);
			black.alphaMult = 0.4;
			black.sprTracker = attach;
			black.yAdd = 30;
			black.xAdd = -15;
			grpBlacks.add(black);
		}
	}
	
	// copies the work of 2 slots to show / edit on screen
	function slotsKeyboard(action:String):Array<FlxKey>
	{
		var saved:Array<FlxKey> = ClientPrefs.keyBinds.get(action);
		return [
			saved != null && saved.length > 0 ? saved[0] : FlxKey.NONE,
			saved != null && saved.length > 1 ? saved[1] : FlxKey.NONE
		];
	}

	function slotsGamepad(action:String):Array<FlxGamepadInputID>
	{
		var saved:Array<FlxGamepadInputID> = ClientPrefs.gamepadBinds.get(action);
		return [
			saved != null && saved.length > 0 ? saved[0] : FlxGamepadInputID.NONE,
			saved != null && saved.length > 1 ? saved[1] : FlxGamepadInputID.NONE
		];
	}

	function playstationCheck(alpha:Alphabet)
	{
		if(onKeyboardMode) return;

		var gamepad:FlxGamepad = FlxG.gamepads.firstActive;
		var model:FlxGamepadModel = gamepad != null ? gamepad.detectedModel : UNKNOWN;
		var letter = alpha.letters[0];
		if(model == PS4)
		{
			switch(alpha.text)
			{
				case '[', ']': //Square and Triangle respectively
					letter.image = 'alphabet_playstation';
					letter.updateHitbox();
					
					letter.offset.x += 4;
					letter.offset.y -= 5;
			}
		}
	}

	function updateBind(num:Int, text:String)
	{
		var bind:Alphabet = grpBinds.members[num];
		bind.text = text;
		playstationCheck(bind);
	}

	var binding:Bool = false;
	var waitingForBindRelease:Bool = false;
	var bindReleaseDelay:Int = 0;
	var holdingEsc:Float = 0;
	var bindingBlack:FlxSprite;
	var bindingText:Alphabet;
	var bindingText2:Alphabet;

	var timeForMoving:Float = 0.1;
	override function update(elapsed:Float)
	{
		if (waitingForBindRelease)
		{
			if (bindReleaseDelay > 0)
				bindReleaseDelay--;
			else if (FlxG.keys.firstPressed() < 0 && !FlxG.gamepads.anyPressed(ANY))
			{
				waitingForBindRelease = false;
				Controls.inputSuppressed = false;
				ClientPrefs.reloadVolumeKeys();
			}
			super.update(elapsed);
			return;
		}

		if(timeForMoving > 0) //Fix controller bug
		{
			timeForMoving = Math.max(0, timeForMoving - elapsed);
			super.update(elapsed);
			return;
		}

		if(!binding)
		{
			if (FlxG.mouse.justPressed)
			{
				for (tab in modeTabs)
					if (FlxG.mouse.overlaps(tab) && ((tab.ID == 0) != onKeyboardMode)) swapMode();
				for (tab in layoutTabs)
					if (FlxG.mouse.overlaps(tab)) changeLayout(tab.ID);
			}
			if (FlxG.keys.justPressed.ONE) changeLayout(1);
			else if (FlxG.keys.justPressed.TWO) changeLayout(2);
			else if (FlxG.keys.justPressed.THREE) changeLayout(3);
			else if (FlxG.keys.justPressed.FOUR) changeLayout(4);
			else if (FlxG.keys.justPressed.FIVE) changeLayout(5);
			else if (FlxG.keys.justPressed.SIX) changeLayout(6);
			else if (FlxG.keys.justPressed.SEVEN) changeLayout(7);
			else if (FlxG.keys.justPressed.EIGHT) changeLayout(8);
			else if (FlxG.keys.justPressed.NINE) changeLayout(9);
			if (FlxG.gamepads.anyJustPressed(LEFT_TRIGGER)) changeLayout(FlxMath.wrap(selectedLayout - 1, 1, objects.noteShit.notes.NoteLaneConfig.MAX_COUNT));
			if (FlxG.gamepads.anyJustPressed(RIGHT_TRIGGER)) changeLayout(FlxMath.wrap(selectedLayout + 1, 1, objects.noteShit.notes.NoteLaneConfig.MAX_COUNT));
			if(FlxG.keys.justPressed.ESCAPE || FlxG.gamepads.anyJustPressed(B))
			{
				close();
				return;
			}
			if(FlxG.keys.justPressed.CONTROL || FlxG.gamepads.anyJustPressed(LEFT_SHOULDER) || FlxG.gamepads.anyJustPressed(RIGHT_SHOULDER)) swapMode();

			if(FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.RIGHT || FlxG.gamepads.anyJustPressed(DPAD_LEFT) || FlxG.gamepads.anyJustPressed(DPAD_RIGHT) ||
				FlxG.gamepads.anyJustPressed(LEFT_STICK_DIGITAL_LEFT) || FlxG.gamepads.anyJustPressed(LEFT_STICK_DIGITAL_RIGHT)) updateAlt(true);

			if(FlxG.keys.justPressed.UP || FlxG.gamepads.anyJustPressed(DPAD_UP) || FlxG.gamepads.anyJustPressed(LEFT_STICK_DIGITAL_UP)) updateText(-1);
			else if(FlxG.keys.justPressed.DOWN || FlxG.gamepads.anyJustPressed(DPAD_DOWN) || FlxG.gamepads.anyJustPressed(LEFT_STICK_DIGITAL_DOWN)) updateText(1);

			if(FlxG.keys.justPressed.ENTER || FlxG.gamepads.anyJustPressed(START) || FlxG.gamepads.anyJustPressed(A))
			{
				if(options[curOptions[curSelected]][1] != defaultKey)
				{
					bindingBlack = new FlxSprite().makeGraphic(1, 1, /*FlxColor.BLACK*/ FlxColor.WHITE);
					bindingBlack.scale.set(FlxG.width, FlxG.height);
					bindingBlack.updateHitbox();
					bindingBlack.alpha = 0;
					FlxTween.tween(bindingBlack, {alpha: 0.6}, 0.35, {ease: FlxEase.linear});
					add(bindingBlack);

					bindingText = new Alphabet(FlxG.width / 2, 160, Language.getPhrase('controls_rebinding', 'Rebinding {1}', [options[curOptions[curSelected]][3]]), false);
					bindingText.alignment = CENTERED;
					add(bindingText);
					
					bindingText2 = new Alphabet(FlxG.width / 2, 340, Language.getPhrase('controls_rebinding2', 'Hold ESC to Cancel\nHold Backspace to Delete'), true);
					bindingText2.alignment = CENTERED;
					add(bindingText2);

					binding = true;
					holdingEsc = 0;
					Controls.inputSuppressed = true;
					ClientPrefs.toggleVolumeKeys(false);
					FlxG.sound.play(Paths.uiSound('scrollMenu'));
				}
				else
				{
					// Reset to Default
					ClientPrefs.resetKeys(!onKeyboardMode);
					ClientPrefs.reloadVolumeKeys();
					var lastSel:Int = curSelected;
					createTexts();
					curSelected = lastSel;
					updateText();
					FlxG.sound.play(Paths.uiSound('cancelMenu'));
				}
			}
		}
		else
		{
			var altNum:Int = curAlt ? 1 : 0;
			var curOption:Array<Dynamic> = options[curOptions[curSelected]];
			if(FlxG.keys.pressed.ESCAPE || FlxG.gamepads.anyPressed(B))
			{
				holdingEsc += elapsed;
				if(holdingEsc > 0.5)
				{
					FlxG.sound.play(Paths.uiSound('cancelMenu'));
					closeBinding();
				}
			}
			else if (FlxG.keys.pressed.BACKSPACE || FlxG.gamepads.anyPressed(BACK))
			{
				holdingEsc += elapsed;
				if(holdingEsc > 0.5)
				{
					var bindAction:String = curOption[2];
					if (onKeyboardMode)
					{
						var slotKeys:Array<FlxKey> = slotsKeyboard(bindAction);
						slotKeys[altNum] = FlxKey.NONE;
						ClientPrefs.keyBinds.set(bindAction, slotKeys);
					}
					else
					{
						var slotButtons:Array<FlxGamepadInputID> = slotsGamepad(bindAction);
						slotButtons[altNum] = FlxGamepadInputID.NONE;
						ClientPrefs.gamepadBinds.set(bindAction, slotButtons);
					}
					ClientPrefs.clearInvalidKeys(bindAction); // fuck none
					updateBind(Math.floor(curSelected * 2) + altNum, onKeyboardMode ? InputFormatter.getKeyName(NONE) : InputFormatter.getGamepadName(NONE));
					FlxG.sound.play(Paths.uiSound('cancelMenu'));
					closeBinding();
				}
			}
			else
			{
				holdingEsc = 0;
				var changed:Bool = false;
				var curKeys:Array<FlxKey> = slotsKeyboard(curOption[2]);
				var curButtons:Array<FlxGamepadInputID> = slotsGamepad(curOption[2]);

				if(onKeyboardMode)
				{
					if(FlxG.keys.justPressed.ANY || FlxG.keys.justReleased.ANY)
					{
						var keyPressed:Int = FlxG.keys.firstJustPressed();
						var keyReleased:Int = FlxG.keys.firstJustReleased();
						if (keyPressed > -1 && keyPressed != FlxKey.ESCAPE && keyPressed != FlxKey.BACKSPACE)
						{
							curKeys[altNum] = keyPressed;
							changed = true;
						}
						else if (keyReleased > -1 && (keyReleased == FlxKey.ESCAPE || keyReleased == FlxKey.BACKSPACE))
						{
							curKeys[altNum] = keyReleased;
							changed = true;
						}
					}
				}
				else if(FlxG.gamepads.anyJustPressed(ANY) || FlxG.gamepads.anyJustPressed(LEFT_TRIGGER) || FlxG.gamepads.anyJustPressed(RIGHT_TRIGGER) || FlxG.gamepads.anyJustReleased(ANY))
				{
					var keyPressed:Null<FlxGamepadInputID> = NONE;
					var keyReleased:Null<FlxGamepadInputID> = NONE;
					if(FlxG.gamepads.anyJustPressed(LEFT_TRIGGER)) keyPressed = LEFT_TRIGGER; //it wasnt working for some reason
					else if(FlxG.gamepads.anyJustPressed(RIGHT_TRIGGER)) keyPressed = RIGHT_TRIGGER; //it wasnt working for some reason
					else
					{
						for (i in 0...FlxG.gamepads.numActiveGamepads)
						{
							var gamepad:FlxGamepad = FlxG.gamepads.getByID(i);
							if(gamepad != null)
							{
								keyPressed = gamepad.firstJustPressedID();
								keyReleased = gamepad.firstJustReleasedID();

								if(keyPressed == null) keyPressed = NONE;
								if(keyReleased == null) keyReleased = NONE;
								if(keyPressed != NONE || keyReleased != NONE) break;
							}
						}
					}

					if (keyPressed != NONE && keyPressed != FlxGamepadInputID.BACK && keyPressed != FlxGamepadInputID.B)
					{
						curButtons[altNum] = keyPressed;
						changed = true;
					}
					else if (keyReleased != NONE && (keyReleased == FlxGamepadInputID.BACK || keyReleased == FlxGamepadInputID.B))
					{
						curButtons[altNum] = keyReleased;
						changed = true;
					}
				}

				if(changed)
				{
					if (onKeyboardMode)
					{
						if(curKeys[altNum] == curKeys[1 - altNum])
							curKeys[1 - altNum] = FlxKey.NONE;
					}
					else
					{
						if(curButtons[altNum] == curButtons[1 - altNum])
							curButtons[1 - altNum] = FlxGamepadInputID.NONE;
					}

					var option:String = options[curOptions[curSelected]][2];
					if (onKeyboardMode) ClientPrefs.keyBinds.set(option, curKeys);
					else ClientPrefs.gamepadBinds.set(option, curButtons);
					ClientPrefs.clearInvalidKeys(option); // fuck none
					for (n in 0...2)
					{
						var key:String = null;
						if(onKeyboardMode)
						{
							var savKey:Array<FlxKey> = slotsKeyboard(option);
							key = InputFormatter.getKeyName(savKey[n]);
						}
						else
						{
							var savKey:Array<FlxGamepadInputID> = slotsGamepad(option);
							key = InputFormatter.getGamepadName(savKey[n]);
						}
						updateBind(Math.floor(curSelected * 2) + n, key);
					}
					FlxG.sound.play(Paths.uiSound('confirmMenu'));
					closeBinding();
				}
			}
		}
		super.update(elapsed);
	}

	function closeBinding()
	{
		binding = false;
		waitingForBindRelease = true;
		bindReleaseDelay = 2;
		bindingBlack.destroy();
		remove(bindingBlack);

		bindingText.destroy();
		remove(bindingText);

		bindingText2.destroy();
		remove(bindingText2);
	}

	override function destroy():Void
	{
		if (Controls.inputSuppressed)
		{
			Controls.inputSuppressed = false;
			ClientPrefs.reloadVolumeKeys();
		}
		super.destroy();
	}

	function updateText(?change:Int = 0)
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, curOptions.length - 1);

		var num:Int = curOptionsValid[curSelected];
		var addNum:Int = 0;
		if(num < 3) addNum = 3 - num;
		else if(num > lastID - 4) addNum = (lastID - 4) - num;

		grpDisplay.forEachAlive(function(item:Alphabet) {
			item.targetY = item.ID - num - addNum;
		});

		grpOptions.forEachAlive(function(item:Alphabet)
		{
			item.targetY = item.ID - num - addNum;
			item.alpha = (item.ID - num == 0) ? 1 : 0.6;
		});
		grpBinds.forEachAlive(function(item:Alphabet)
		{
			var parent:Alphabet = grpOptions.members[item.ID];
			item.targetY = parent.targetY;
			item.alpha = parent.alpha;
		});

		updateAlt();
		FlxG.sound.play(Paths.uiSound('scrollMenu'));
	}

	function swapMode()
	{
		FlxTween.cancelTweensOf(bg);
		FlxTween.color(bg, 0.5, bg.color, onKeyboardMode ? gamepadColor : keyboardColor, {ease: FlxEase.linear});
		onKeyboardMode = !onKeyboardMode;

		curSelected = 0;
		curAlt = false;
		controllerSpr.animation.play(onKeyboardMode ? 'keyboard' : 'gamepad');
		createTexts();
		updateTabs();
	}

	function updateAlt(?doSwap:Bool = false)
	{
		if(doSwap) {
			curAlt = !curAlt;
			FlxG.sound.play(Paths.uiSound('scrollMenu'));
		}
		
		var selectedBG:AttachedSprite = grpBlacks.members[Math.floor(curSelected * 2) + (curAlt ? 1 : 0)];
		selectSpr.sprTracker = selectedBG;
		selectSpr.visible = false;
		
		if (selectSpr.sprTracker != null) {
			selectSpr.scale.set(selectedBG.width, selectedBG.height);
			selectSpr.updateHitbox();
			selectSpr.visible = true;
		}
	}
}
