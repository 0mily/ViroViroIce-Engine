package psychlua;

import backend.WeekData;
import objects.Character;
import backend.StageData;

import openfl.display.BlendMode;
import flixel.util.FlxSave;
import Type.ValueType;

import substates.GameOverSubstate;

typedef LuaTweenOptions = {
	type:FlxTweenType,
	startDelay:Float,
	onUpdate:Null<String>,
	onStart:Null<String>,
	onComplete:Null<String>,
	loopDelay:Float,
	ease:EaseFunction
}

class LuaUtils
{
	public static final Function_Stop:String = "##PSYCHLUA_FUNCTIONSTOP";
	public static final Function_Continue:String = "##PSYCHLUA_FUNCTIONCONTINUE";
	public static final Function_StopLua:String = "##PSYCHLUA_FUNCTIONSTOPLUA";
	public static final Function_StopHScript:String = "##PSYCHLUA_FUNCTIONSTOPHSCRIPT";
	public static final Function_StopAll:String = "##PSYCHLUA_FUNCTIONSTOPALL";
	
	#if HSCRIPT_ALLOWED public static var lastCalledHScript:HScript = null; #end

	public static function currentCallbackIsSustainNote():Bool
	{
		var luaScript:FunkinLua = FunkinLua.lastCalledScript;
		if(luaScript == null || luaScript.lastCalledArgs == null || luaScript.lastCalledArgs.length < 4)
			return false;

		switch(luaScript.lastCalledFunction)
		{
			case 'goodNoteHit' | 'goodNoteHitPre' | 'opponentNoteHit' | 'opponentNoteHitPre' | 'noteMiss' | 'noteMissPre': // é preciso os misses mesmo? Só por precaução memo sla
				return luaScript.lastCalledArgs[3] == true;
			case 'characterNoteHit':
				return luaScript.lastCalledArgs.length > 4 && luaScript.lastCalledArgs[4] == true;
		}
		return false;
	}

	public static function playCharacterAnim(character:Character, anim:String, forced:Bool = false, reverse:Bool = false, startFrame:Int = 0):Bool
	{
		if(character == null || anim == null || !character.hasAnimation(anim))
			return false;

		if(anim.startsWith('sing') && currentCallbackIsSustainNote())
			return character.playSingAnimation(anim, true);

		character.playAnim(anim, forced, reverse, startFrame);
		return true;
	}
	
	public static function getLuaTween(options:Dynamic) {
		return (options != null) ? {
			type: getTweenTypeByString(options.type),
			startDelay: options.startDelay,
			onUpdate: options.onUpdate,
			onStart: options.onStart,
			onComplete: options.onComplete,
			loopDelay: options.loopDelay,
			ease: getTweenEaseByString(options.ease)
		} : null;
	}
	
	public static function getModSetting(saveTag:String, ?modName:String = null) {
		#if ADDONS_ALLOWED
		if(FlxG.save.data.modSettings == null) FlxG.save.data.modSettings = new Map<String, Dynamic>();

		var settings:Map<String, Dynamic> = FlxG.save.data.modSettings.get(modName);
		var path:String = Paths.mods('$modName/data/settings.json');
		if(FileSystem.exists(path))
		{
			if(settings == null || !settings.exists(saveTag))
			{
				if(settings == null) settings = new Map<String, Dynamic>();
				var data:String = Paths.getTextFromFile(path);
				try
				{
					//FunkinLua.luaTrace('getModSetting: Trying to find default value for "$saveTag" in Mod: "$modName"');
					var parsedJson:Dynamic = tjson.TJSON.parse(data);
					for (i in 0...parsedJson.length)
					{
						var sub:Dynamic = parsedJson[i];
						if(sub != null && sub.save != null && !settings.exists(sub.save))
						{
							if(sub.type != 'keybind' && sub.type != 'key')
							{
								if(sub.value != null)
								{
									//FunkinLua.luaTrace('getModSetting: Found unsaved value "${sub.save}" in Mod: "$modName"');
									settings.set(sub.save, sub.value);
								}
							}
							else
							{
								//FunkinLua.luaTrace('getModSetting: Found unsaved keybind "${sub.save}" in Mod: "$modName"');
								settings.set(sub.save, {keyboard: (sub.keyboard != null ? sub.keyboard : 'NONE'), gamepad: (sub.gamepad != null ? sub.gamepad : 'NONE')});
							}
						}
					}
					FlxG.save.data.modSettings.set(modName, settings);
				}
				catch(e:Dynamic)
				{
					var errorTitle = 'Mod name: ' + Mods.currentModDirectory;
					var errorMsg = 'An error occurred: $e';
					#if windows
					lime.app.Application.current.window.alert(errorMsg, errorTitle);
					#end
					trace('$errorTitle - $errorMsg');
				}
			}
		}
		else
		{
			FlxG.save.data.modSettings.remove(modName);
			#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
			Log.print('getModSetting: $path could not be found!', ERROR);
			#else
			FlxG.log.warn('getModSetting: $path could not be found!');
			#end
			return null;
		}

		if(settings.exists(saveTag)) return settings.get(saveTag);
		#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
		Log.print('getModSetting: "$saveTag" could not be found inside $modName\'s settings!', ERROR);
		#else
		FlxG.log.warn('getModSetting: "$saveTag" could not be found inside $modName\'s settings!');
		#end
		#end
		return null;
	}

	public static function getVarInArray(instance:Dynamic, variable:String, allowMaps:Bool = false):Any
	{
		var splitProps:Array<String> = variable.split('[');
		if(splitProps.length > 1)
		{
			var target:Dynamic = null;
			if(MusicBeatState.getVariables().exists(splitProps[0]))
			{
				var retVal:Dynamic = MusicBeatState.getVariables().get(splitProps[0]);
				if(retVal != null)
					target = retVal;
			}
			else
				target = Reflect.getProperty(instance, splitProps[0]);

			for (i in 1...splitProps.length)
			{
				var j:Dynamic = splitProps[i].substr(0, splitProps[i].length - 1);
				target = target[j];
			}
			return target;
		}
		
		if(allowMaps && isMap(instance))
		{
			//trace(instance);
			return instance.get(variable);
		}

		if(MusicBeatState.getVariables().exists(variable))
		{
			var retVal:Dynamic = MusicBeatState.getVariables().get(variable);
			if(retVal != null)
				return retVal;
		}
		return Reflect.getProperty(instance, variable);
	}
	
	static function isQuote(string:String, pos:Int):Bool { // it isnt that deep bro
		var char:String = string.charAt(pos);
		return (char == '\'' || char == '"');
	}
	public static function getVariable(object:Dynamic, id:String, allowMaps:Bool = false, ?state:flixel.FlxState):Dynamic {
		if ((object == state ?? FlxG.state) && (id == 'game' || id == 'this' || id == 'instance'))
			return object;
		
		if (object == null) {
			throw 'Null Object Reference';
			return null;
		}
		
		function getVariableFR(id:String):Dynamic {
			if (allowMaps && isMap(object))
				return object.get(id);

			if (desistiDessaPorra(object, id))
				return Reflect.getProperty(object, id);

			if (object.hasVar != null && object.hasVar(id))
				return object.getVar(id);

			return Reflect.getProperty(object, id);
		}
		
		if (id.indexOf('[') == -1) {
			return getVariableFR(id);
		} else { // array / map access
			if (id.indexOf('[') == 0) {
				throw 'Malformed variable "$id"';
				return null;
			}
			
			var access:Array<String> = id.split('[');
			var root:String = access.shift();
			var gotObj:Dynamic = (Std.isOfType(object, PlayState) && root == 'notes') ? cast(object, PlayState).noteLanes : getVariableFR(root);
			
			for (i => item in access) {
				if (item.indexOf(']') < item.length - 1) {
					throw 'Malformed variable "$id"';
					return null;
				}
				
				var keyID:String = item.substr(0, -1);
				
				if (Std.isOfType(gotObj, Array)) {
					gotObj = gotObj[Std.parseInt(keyID)];
				} else if (isMap(gotObj) && isQuote(keyID, 0) && isQuote(keyID, keyID.length - 1)) {
					var keyID:Dynamic = keyID.substring(1, keyID.length - 1);
					switch (Type.typeof(gotObj)) {
						case TClass(haxe.ds.IntMap): keyID = Std.parseInt(keyID);
						default:
					}
					
					gotObj = gotObj.get(keyID);
				} else {
					throw 'Array access is not allowed on ${Type.getClassName(Type.getClass(gotObj))}';
					return null;
				}
			}
			return gotObj;
		}
	}
	public static function setVariable(object:Dynamic, id:String, value:Dynamic, allowMaps:Bool = false):Dynamic {
		if (object == null) {
			throw 'Null Object Reference';
			return value;
		}

		if (id.indexOf('[') == -1) {
			if (allowMaps && isMap(object)) {
				object.set(id, value);
				return value;
			}

			if (desistiDessaPorra(object, id)) {
				Reflect.setProperty(object, id, value);
				return value;
			}

			if (object.hasVar != null && object.hasVar(id))
				return object.setVar(id, value);

			Reflect.setProperty(object, id, value);
			return value;
		} else {
			if (id.indexOf('[') == 0) {
				throw 'Malformed variable "$id"';
				return value;
			}

			var access:Array<String> = id.split('[');
			var root:String = access.shift();
			var gotObj:Dynamic = (Std.isOfType(object, PlayState) && root == 'notes') ? cast(object, PlayState).noteLanes : getVariable(object, root);

			for (i => item in access) {
				if (item.indexOf(']') < item.length - 1) {
					throw 'Malformed variable "$id"';
					return value;
				}

				var keyID:String = item.substr(0, -1);
				var isLast:Bool = (i == access.length - 1);

				if (Std.isOfType(gotObj, Array)) {
					if (isLast) {
						gotObj[Std.parseInt(keyID)] = value;
					} else {
						gotObj = gotObj[Std.parseInt(keyID)];
					}
				} else if (isMap(gotObj) && isQuote(keyID, 0) && isQuote(keyID, keyID.length - 1)) {
					var realKeyID:Dynamic = keyID.substring(1, keyID.length - 1);

					switch (Type.typeof(gotObj)) {
						case TClass(haxe.ds.IntMap):
							realKeyID = Std.parseInt(realKeyID);
						default:
					}

					if (isLast) {
						gotObj.set(realKeyID, value);
					} else {
						gotObj = gotObj.get(realKeyID);
					}
				} else {
					throw 'Array access is not allowed on ${Type.getClassName(Type.getClass(gotObj))}';
					return value;
				}
			}

			return value;
		}
	}
	
	public static function getPropertyLoop(variable:String, allowMaps:Bool = false, ?base:Dynamic):Dynamic {
		var runtimePath:Dynamic = getRuntimeCollectionPath(variable, base);
		if (runtimePath != null) {
			base = runtimePath.collection;
			variable = runtimePath.path;
		}

		if (variable.indexOf('.') != -1) {
			var obj:Dynamic = base;
			for (id in variable.split('.'))
				obj = getVariable(obj, id);
			
			return obj;
		} else {
			return getVariable(base, variable);
		}
	}
	public static function setPropertyLoop(variable:String, value:Dynamic, allowMaps:Bool = false, ?base:Dynamic):Dynamic {
		var runtimePath:Dynamic = getRuntimeCollectionPath(variable, base);
		if (runtimePath != null) {
			base = runtimePath.collection;
			variable = runtimePath.path;
		}

		if (variable.indexOf('.') != -1) {
			var split:Array<String> = variable.split('.');
			var obj:Dynamic = base;
			for (i => id in split) {
				if (i < split.length - 1) {
					obj = getVariable(obj, id);
				} else {
					setVariable(obj, id, value);
				}
			}
			
			return value;
		} else {
			return setVariable(base, variable, value);
		}
	}
	
	public static function getObjectDirectly(objectName:String, allowMaps:Bool = false, ?state:flixel.FlxState):Dynamic {
		return getPropertyLoop(objectName, allowMaps, state ?? FlxG.state);
	}

	// do the legacy thing
	static function getRuntimeCollectionPath(variable:String, base:Dynamic):Dynamic
	{
		if (!Std.isOfType(base, PlayState) || variable == null)
			return null;

		var dot:Int = variable.indexOf('.');
		if (dot < 1)
			return null;

		var root:String = variable.substring(0, dot);
		if (root.indexOf('[') != -1)
			return null;

		var game:PlayState = cast base;
		var collection:Dynamic = switch (root)
		{
			case 'notes': game.noteLaneCollection;
			case 'strumLane': game.strumLaneCollection;
			case 'strums': game.strumsCollection;
			default: null;
		};
		return collection == null ? null : {collection: collection, path: variable.substring(dot + 1)};
	}
	
	public static var fieldCache:Map<String, Array<String>> = [];
	public static function hasField(o:Dynamic, id:String):Bool {
		if (o == null)
			return false;
		if (Reflect.hasField(o, id) || Reflect.field(o, id) != null || Type.typeof(o) == TObject)
			return true;
		
		var name:String;
		var cls:Class<Dynamic>;
		
		if (o is Class) {
			cls = o;
			name = '##CLASS_${Type.getClassName(cls)}';
			
			if (!fieldCache.exists(name))
				fieldCache.set(name, Type.getClassFields(cls));
		} else {
			cls = Type.getClass(o);
			name = '##INST_${Type.getClassName(cls)}';
			
			if (!fieldCache.exists(name))
				fieldCache.set(name, Type.getInstanceFields(cls));
		}
		
		return fieldCache[name].contains(id);
	}

		static inline function desistiDessaPorra(object:Dynamic, id:String):Bool {
		return switch (id) {
			case 'camGame', 'camHUD', 'camOther':
				hasField(object, id);
			default:
				false;
		}
	}


	public static function isOfTypes(value:Any, types:Array<Dynamic>)
	{
		for (type in types)
		{
			if(Std.isOfType(value, type)) return true;
		}
		return false;
	}
	public static function isLuaSupported(value:Any):Bool {
		return (value == null || isOfTypes(value, [Bool, Int, Float, String, Array]) || Type.typeof(value) == TObject);
	}
	public static function isMap(variable:Dynamic):Bool {
		return switch (Type.typeof(variable)) {
			case TClass(haxe.ds.StringMap) | TClass(haxe.ds.ObjectMap) | TClass(haxe.ds.IntMap) | TClass(haxe.ds.EnumValueMap): true;
			default: false;
		}
	}
	
	public static function getTargetInstance():MusicBeatSubstate {
		if (PlayState.instance != null) return (PlayState.instance.isDead ? GameOverSubstate.instance : PlayState.instance);
		return MusicBeatState.getState();
	}

	public static inline function getLowestCharacterGroup():FlxSpriteGroup {
		if (PlayState.instance == null) return null;
		
		var stageData:StageFile = StageData.getStageFile(PlayState.SONG.stage);
		var group:FlxSpriteGroup = (stageData.hide_girlfriend ? PlayState.instance.boyfriendGroup : PlayState.instance.gfGroup);

		var pos:Int = PlayState.instance.members.indexOf(group);

		var newPos:Int = PlayState.instance.members.indexOf(PlayState.instance.boyfriendGroup);
		if(newPos < pos)
		{
			group = PlayState.instance.boyfriendGroup;
			pos = newPos;
		}
		
		newPos = PlayState.instance.members.indexOf(PlayState.instance.dadGroup);
		if(newPos < pos)
		{
			group = PlayState.instance.dadGroup;
			pos = newPos;
		}
		for(extraGroup in PlayState.instance.extraCharacterGroups)
		{
			newPos = PlayState.instance.members.indexOf(extraGroup);
			if(newPos >= 0 && newPos < pos)
			{
				group = extraGroup;
				pos = newPos;
			}
		}
		return group;
	}
	
	public static function addAnimByIndices(obj:String, name:String, prefix:String, indices:Any = null, framerate:Float = 24, loop:Bool = false)
	{
		var obj:FlxSprite = cast LuaUtils.getObjectDirectly(obj);
		if(obj != null && obj.animation != null)
		{
			if(indices == null)
				indices = [0];
			else if(Std.isOfType(indices, String))
			{
				var strIndices:Array<String> = cast (indices, String).trim().split(',');
				var myIndices:Array<Int> = [];
				for (i in 0...strIndices.length) {
					myIndices.push(Std.parseInt(strIndices[i]));
				}
				indices = myIndices;
			}

			if(prefix != null) obj.animation.addByIndices(name, prefix, indices, '', framerate, loop);
			else obj.animation.add(name, indices, framerate, loop);

			if(obj.animation.curAnim == null)
			{
				var dyn:Dynamic = cast obj;
				if(dyn.playAnim != null) dyn.playAnim(name, true);
				else dyn.animation.play(name, true);
			}
			return true;
		}
		return false;
	}
	
	public static function loadFrames(spr:FlxSprite, image:String, spriteType:String)
	{
		switch(spriteType.toLowerCase().replace(' ', ''))
		{
			//case "texture" | "textureatlas" | "tex":
				//spr.frames = AtlasFrameMaker.construct(image);

			//case "texture_noaa" | "textureatlas_noaa" | "tex_noaa":
				//spr.frames = AtlasFrameMaker.construct(image, null, true);

			case 'aseprite', 'ase', 'json', 'jsoni8':
				spr.frames = Paths.getAsepriteAtlas(image);

			case "packer", 'packeratlas', 'pac':
				spr.frames = Paths.getPackerAtlas(image);

			case 'sparrow', 'sparrowatlas', 'sparrowv2':
				spr.frames = Paths.getSparrowAtlas(image);

			default:
				spr.frames = Paths.getAtlas(image);
		}
	}

	public static function destroyObject(tag:String, ?state:flixel.FlxState) {
		var variables = state != null ? state.extraData : MusicBeatState.getVariables();
		var obj:FlxSprite = variables.get(tag);
		if(obj == null || obj.destroy == null)
			return;

		var target:Dynamic = state ?? LuaUtils.getTargetInstance();
		if(target != null && Reflect.isFunction(Reflect.field(target, 'remove')))
			target.remove(obj, true);
		backend.StageDataController.unregisterFromScript(obj);
		obj.destroy();
		variables.remove(tag);
	}

	public static function cancelTween(tag:String) {
		if(!tag.startsWith('tween_')) tag = 'tween_' + LuaUtils.formatVariable(tag);
		var variables = MusicBeatState.getVariables();
		var twn:FlxTween = variables.get(tag);
		if(twn != null)
		{
			twn.cancel();
			twn.destroy();
			variables.remove(tag);
		}
	}

	public static function cancelTweensOf(target:Dynamic, values:Dynamic):Void
	{
		if(target == null || values == null)
			return;

		var fields:Array<String> = [];
		for(field in Reflect.fields(values))
		{
			if(field != null && field.length > 0 && !fields.contains(field))
				fields.push(field);
		}

		if (Std.isOfType(target, objects.noteShit.notes.NoteRuntimeLane)
			|| Std.isOfType(target, objects.noteShit.notes.NoteRuntimeLane.NoteRuntimeCollection)
			|| (PlayState.instance != null && PlayState.instance.getRuntimeLaneCollection(target) != null))
			objects.noteShit.notes.NoteRuntimeLane.NoteRuntimeTween.cancelTweensOf(target, fields);
		else if(fields.length > 0)
			FlxTween.cancelTweensOf(target, fields);
		else
			FlxTween.cancelTweensOf(target);
	}

	public static function cancelTimer(tag:String) {
		if(!tag.startsWith('timer_')) tag = 'timer_' + LuaUtils.formatVariable(tag);
		var variables = MusicBeatState.getVariables();
		var tmr:FlxTimer = variables.get(tag);
		if(tmr != null)
		{
			tmr.cancel();
			tmr.destroy();
			variables.remove(tag);
		}
	}

	public static function formatVariable(tag:String)
		return tag.trim().replace(' ', '_').replace('.', '');

	public static function tweenPrepare(tag:String, object:String) {
		if (tag != null) cancelTween(tag);
		if (PlayState.instance != null)
		{
			var directCollection:Dynamic = switch (object)
			{
				case 'notes': PlayState.instance.noteLaneCollection;
				case 'strumLane': PlayState.instance.strumLaneCollection;
				case 'strums': PlayState.instance.strumsCollection;
				default: null;
			};
			if (directCollection != null)
				return directCollection;
		}
		return getObjectDirectly(object);
	}

	public static function getBuildTarget():String
		return backend.DeveloperMode.getActualBuildTarget();

	public static function getScriptBuildTarget():String
		return backend.DeveloperMode.getScriptBuildTarget();

	public static inline function isMobileBuild():Bool
		return backend.DeveloperMode.isMobileLike();
	
	public static function scriptTrace(text:String, ignoreCheck:Bool = false, deprecated:Bool = false, ?color:FlxColor, ?level:LogType) {
		if (ignoreCheck || getBool('luaDebugMode')) {
			if (deprecated && !getBool('luaDeprecatedWarnings'))
				return;
			
			if (level == null)
				level = (color == null ? NONE : CUSTOM(color));
			
			Log.print(text, level);
		}
	}

	public static function getBool(variable:String):Bool {
		#if LUA_ALLOWED
		var luaScript:FunkinLua = FunkinLua.lastCalledScript;
		
		#if HSCRIPT_ALLOWED
		if (lastCalledHScript != null) {
			if (!lastCalledHScript.isReady()) {
				lastCalledHScript = null;
				return false;
			}
			if (lastCalledHScript.parentLua != null) {
				luaScript = lastCalledHScript.parentLua;
			} else {
				return (lastCalledHScript.get(variable) == true);
			}
		}
		#end
		
		if (luaScript == null) return false;
		
		var lua:State = luaScript.lua;
		if(lua == null) return false;
		
		var result:String = null;
		Lua.getglobal(lua, variable);
		result = Convert.fromLua(lua, -1);
		Lua.pop(lua, 1);
		
		return (result == 'true');
		#elseif HSCRIPT_ALLOWED
		if(lastCalledHScript == null || !lastCalledHScript.isReady())
		{
			lastCalledHScript = null;
			return false;
		}
		return (lastCalledHScript.get(variable) == true);
		#else
		return false;
		#end
	}
	
	// savedata
	public static function saveIsInitialized(name:String):Bool {
		return (MusicBeatState.getVariables().exists('save_$name'));
	}
	public static function initSaveData(name:String, folder:String = 'psychenginemods'):Void {
		var variables = MusicBeatState.getVariables();
		if (!saveIsInitialized(name)) {
			var save:FlxSave = new FlxSave();
			// folder goes unused for flixel 5 users. @BeastlyGhost
			save.bind(name, CoolUtil.getSavePath() + '/' + folder);
			variables.set('save_$name', save);
			return;
		}
		scriptTrace('initSaveData: Save file already initialized: ' + name, WARN);
	}
	public static function flushSaveData(name:String):Void {
		var variables = MusicBeatState.getVariables();
		if (saveIsInitialized(name)) {
			variables.get('save_$name').flush();
			return;
		}
		scriptTrace('flushSaveData: Save file not initialized: ' + name, false, false, ERROR);
	}
	public static function getDataFromSave(name:String, field:String, ?defaultValue:Dynamic):Dynamic {
		var variables = MusicBeatState.getVariables();
		if (saveIsInitialized(name)) {
			var saveData = variables.get('save_$name').data;
			if (Reflect.hasField(saveData, field)) {
				return Reflect.field(saveData, field);
			} else {
				return defaultValue;
			}
		}
		scriptTrace('getDataFromSave: Save file not initialized: ' + name, false, false, ERROR);
		return defaultValue;
	}
	public static function setDataFromSave(name:String, field:String, value:Dynamic):Void {
		var variables = MusicBeatState.getVariables();
		if (saveIsInitialized(name)) {
			Reflect.setField(variables.get('save_$name').data, field, value);
			return;
		}
		scriptTrace('setDataFromSave: Save file not initialized: ' + name, false, false, ERROR);
	}
	public static function eraseSaveData(name:String):Void {
		var variables = MusicBeatState.getVariables();
		if (saveIsInitialized(name)) {
			variables.get('save_$name').erase();
			return;
		}
		scriptTrace('eraseSaveData: Save file not initialized: ' + name, false, false, ERROR);
	}
	
	// buncho string stuffs
	public static function getTweenTypeByString(?type:String = '') {
		switch(type.toLowerCase().trim())
		{
			case 'backward': return FlxTweenType.BACKWARD;
			case 'looping'|'loop': return FlxTweenType.LOOPING;
			case 'persist': return FlxTweenType.PERSIST;
			case 'pingpong': return FlxTweenType.PINGPONG;
		}
		return FlxTweenType.ONESHOT;
	}

	public static function getTweenEaseByString(?ease:String = '') {
		switch(ease.toLowerCase().trim()) {
			case 'backin': return FlxEase.backIn;
			case 'backinout': return FlxEase.backInOut;
			case 'backout': return FlxEase.backOut;
			case 'bouncein': return FlxEase.bounceIn;
			case 'bounceinout': return FlxEase.bounceInOut;
			case 'bounceout': return FlxEase.bounceOut;
			case 'circin': return FlxEase.circIn;
			case 'circinout': return FlxEase.circInOut;
			case 'circout': return FlxEase.circOut;
			case 'cubein': return FlxEase.cubeIn;
			case 'cubeinout': return FlxEase.cubeInOut;
			case 'cubeout': return FlxEase.cubeOut;
			case 'elasticin': return FlxEase.elasticIn;
			case 'elasticinout': return FlxEase.elasticInOut;
			case 'elasticout': return FlxEase.elasticOut;
			case 'expoin': return FlxEase.expoIn;
			case 'expoinout': return FlxEase.expoInOut;
			case 'expoout': return FlxEase.expoOut;
			case 'quadin': return FlxEase.quadIn;
			case 'quadinout': return FlxEase.quadInOut;
			case 'quadout': return FlxEase.quadOut;
			case 'quartin': return FlxEase.quartIn;
			case 'quartinout': return FlxEase.quartInOut;
			case 'quartout': return FlxEase.quartOut;
			case 'quintin': return FlxEase.quintIn;
			case 'quintinout': return FlxEase.quintInOut;
			case 'quintout': return FlxEase.quintOut;
			case 'sinein': return FlxEase.sineIn;
			case 'sineinout': return FlxEase.sineInOut;
			case 'sineout': return FlxEase.sineOut;
			case 'smoothstepin': return FlxEase.smoothStepIn;
			case 'smoothstepinout': return FlxEase.smoothStepInOut;
			case 'smoothstepout': return FlxEase.smoothStepOut;
			case 'smootherstepin': return FlxEase.smootherStepIn;
			case 'smootherstepinout': return FlxEase.smootherStepInOut;
			case 'smootherstepout': return FlxEase.smootherStepOut;
		}
		return FlxEase.linear;
	}

	public static function blendModeFromString(blend:String):BlendMode {
		switch(blend.toLowerCase().trim()) {
			case 'add': return ADD;
			case 'alpha': return ALPHA;
			case 'darken': return DARKEN;
			case 'difference': return DIFFERENCE;
			case 'erase': return ERASE;
			case 'hardlight': return HARDLIGHT;
			case 'invert': return INVERT;
			case 'layer': return LAYER;
			case 'lighten': return LIGHTEN;
			case 'multiply': return MULTIPLY;
			case 'overlay': return OVERLAY;
			case 'screen': return SCREEN;
			case 'shader': return SHADER;
			case 'subtract': return SUBTRACT;
		}
		return NORMAL;
	}
	
	public static function typeToString(type:Int):String {
		#if LUA_ALLOWED
		switch(type) {
			case Lua.LUA_TBOOLEAN: return "boolean";
			case Lua.LUA_TNUMBER: return "number";
			case Lua.LUA_TSTRING: return "string";
			case Lua.LUA_TTABLE: return "table";
			case Lua.LUA_TFUNCTION: return "function";
		}
		if (type <= Lua.LUA_TNIL) return "nil";
		#end
		return "unknown";
	}

	public static function cameraFromString(cam:String):FlxCamera {
		var game:PlayState = PlayState.instance;
		var camera:Dynamic;
		if (game != null) {
			switch (cam.toLowerCase()) {
				case 'camother' | 'other': return game.camOther;
				case 'cammain' | 'main': return game.camGame;
				case 'camgame' | 'game': return game.camGame;
				case 'camhud' | 'hud': return game.camHUD;
				default:
			}
			
			camera = MusicBeatState.getVariables().get(cam);
			if (camera == null || !Std.isOfType(camera, FlxCamera))
				camera = game.camGame;
		} else {
			var state:MusicBeatSubstate = MusicBeatState.getState();
			switch (cam.toLowerCase()) {
				case 'camother' | 'other':
					if (state != null && state.hasVar('camOther')) return state.getVar('camOther');
					return FlxG.camera;
				case 'camhud' | 'hud':
					if (state != null && state.hasVar('camHUD')) return state.getVar('camHUD');
					if (state != null && state.hasVar('camOther')) return state.getVar('camOther');
					return FlxG.camera;
				case 'cammain' | 'main':
					if (state != null && state.hasVar('camMain')) return state.getVar('camMain');
					if (state != null && state.hasVar('camGame')) return state.getVar('camGame');
					return FlxG.camera;
				case 'camgame' | 'game':
					if (state != null && state.hasVar('camGame')) return state.getVar('camGame');
					if (state != null && state.hasVar('camMain')) return state.getVar('camMain');
					return FlxG.camera;
				default:
			}
			
			camera = MusicBeatState.getVariables().get(cam);
			if (camera == null || !Std.isOfType(camera, FlxCamera))
				camera = (state != null && state.hasVar('camGame')) ? state.getVar('camGame') : FlxG.camera;
		}
		return camera;
	}
	
	public static function cameraString(cam:String):String {
		switch(cam.toLowerCase()) {
			case 'cammain' | 'main': return 'camMain';
			case 'camgame' | 'game': return 'camGame';
			case 'camhud' | 'hud': return 'camHUD';
			case 'camother' | 'other': return 'camOther';
		}
		var customCamera:FlxCamera = MusicBeatState.getVariables().get(cam);
		if (customCamera != null && Std.isOfType(customCamera, FlxCamera)) return cam;
		return 'camGame';
	}
}
