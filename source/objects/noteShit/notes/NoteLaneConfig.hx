package objects.noteShit.notes;

import objects.noteShit.misc.StrumNote;

// ts here will treat how the lanes will work !!
class NoteLaneConfig
{
	public static inline final DEFAULT_COUNT:Int = 4;
	public static inline final MAX_COUNT:Int = 9;

	public static final NOTES_SHIT:Array<String> = ['DLEFT', 'LEFT', 'ULEFT', 'DOWN', 'BAR', 'UP', 'URIGHT', 'RIGHT', 'DRIGHT'];
	public static final LAYOUTS:Array<Array<Int>> = [
		[],
		[4],
		[1, 7],
		[1, 4, 7],
		[1, 3, 5, 7],
		[1, 3, 4, 5, 7],
		[1, 2, 3, 5, 6, 7],
		[1, 2, 3, 4, 5, 6, 7],
		[0, 1, 2, 3, 5, 6, 7, 8],
		[0, 1, 2, 3, 4, 5, 6, 7, 8]
	];
	static final DF_INPUTSS:Array<String> = ['note_left', 'note_down', 'note_up', 'note_right'];

	public var laneCount(default, null):Int;
	public var runtimeLaneCount(get, never):Int;

	public function new(?laneCount:Int)
	{
		this.laneCount = normalizeLaneCount(laneCount);
	}

	public static function normalizeLaneCount(v:Null<Int>):Int
	{
		if (v == null || v < 1)
			return DEFAULT_COUNT;
		return Std.int(Math.min(MAX_COUNT, v));
	}

	public static inline function activeLaneCount():Int
		return normalizeLaneCount(PlayState.SONG != null ? PlayState.SONG.keyCount : DEFAULT_COUNT); // !!!

	public static inline function heckStylePerLane(lane:Int, ?count:Int):Int
	{
		var laneCount:Int = normalizeLaneCount(count == null ? activeLaneCount() : count);
		var layout:Array<Int> = LAYOUTS[laneCount];
		return layout[(lane % layout.length + layout.length) % layout.length];
	}

	public static inline function colorIndex(lane:Int, ?count:Int):Int
		return heckStylePerLane(lane, count);

	public static inline function paletteIndex(lane:Int):Int // backwards thing
		return colorIndex(lane);
	public static inline function animationIndex(lane:Int, ?count:Int):Int
	{
		return switch (heckStylePerLane(lane, count))
		{
			case 0 | 1 | 2: 0; // diagonal and cardinal left
			case 3: 1; // DOWN
			case 4 | 5: 2; // BAR / UP
			case 6 | 7 | 8: 3; // diagonal and cardinal right
			default: 0;
		};
	}

	public static inline function singAnimationIndex(lane:Int, ?count:Int):Int
	{
		return switch (heckStylePerLane(lane, count))
		{
			case 0 | 3 | 8: 1; // DLEFT, DOWN, DRIGHT -> singDOWN
			case 1: 0; // LEFT -> singLEFT
			case 2 | 7: 3; // ULEFT -> singRIGHT; RIGHT -> singRIGHT
			case 4 | 5: 2; // BAR / UP -> singUP
			case 6: 0; // URIGHT -> singLEFT
			default: 0;
		};
	}

	public static inline function rotationForLane(lane:Int, ?count:Int):Float
	{
		return switch (heckStylePerLane(lane, count))
		{
			case 0 | 6: -45; // placeholder diagonal notes !!  prob adding an option to it on scripts later (maybe?)
			case 2 | 8: 45;
			default: 0;
		};
	}

	public static inline function NamyForLane(lane:Int, ?count:Int):String
		return NOTES_SHIT[heckStylePerLane(lane, count)];

	public static function inputActionForLane(lane:Int, count:Int):String
	{
		var laneCount:Int = normalizeLaneCount(count);
		if (laneCount == DEFAULT_COUNT && lane >= 0 && lane < DF_INPUTSS.length)
			return DF_INPUTSS[lane];
		return 'note_${laneCount}k_${lane + 1}';
	}

	public static function allLayoutActions():Array<String>
	{
		var result:Array<String> = [];
		for (count in 1...(MAX_COUNT + 1))
		{
			if (count == DEFAULT_COUNT)
				continue; // The og 4 controls keep their existing saved binds
			for (lane in 0...count)
				result.push(inputActionForLane(lane, count));
		}
		return result;
	}

	// aquelas amigas entrosas (não static)

	public inline function get_runtimeLaneCount():Int // what does he even do?  ---> blackjack
		return laneCount * 2;

	public inline function laneFromChartColumn(column:Int):Int
		return ((column % laneCount) + laneCount) % laneCount;

	public inline function playerFromChartColumn(column:Int):Bool
		return column >= 0 && column < laneCount;

	public inline function chartColumn(lane:Int, mustPress:Bool):Int
		return laneFromChartColumn(lane) + (mustPress ? 0 : laneCount);

	public inline function runtimeIndex(lane:Int, mustPress:Bool):Int
		return laneFromChartColumn(lane) + (mustPress ? laneCount : 0);

	public inline function isMiddleScrollRightLane(lane:Int):Bool
		return laneFromChartColumn(lane) >= Std.int(Math.ceil(laneCount / 2));

	public inline function laneSpacing():Float
		return (Note.swagWidth * Math.min(1, DEFAULT_COUNT / laneCount)) * 1.157;

	public inline function laneGroupOffset():Float
		return (Note.swagWidth * DEFAULT_COUNT - laneSpacing() * laneCount) * 0.5;

	public inline function laneVisualScale():Float
		return Math.min(1, DEFAULT_COUNT / laneCount) * 1.36; // preciso ver como isso vai ficar a cada compilação eu to ficando maluca

	public inline function laneVisualCenterOffset(spriteWidth:Float):Float
		return (spriteWidth - spriteWidth * laneVisualScale()) * 0.5;

	public function adjustNoteVisual(note:Note):Void
	{
		if (note == null)
			return;
		if (laneCount <= DEFAULT_COUNT)
		{
			note.x += laneGroupOffset();
			return;
		}

		var oldWidth:Float = note.width;
		note.scale.x *= laneVisualScale();
		note.scale.y *= laneVisualScale();
		note.updateHitbox();
		note.x += (laneSpacing() - Note.swagWidth) * note.noteData + (oldWidth - note.width) * 0.5;
		note.x += laneGroupOffset(); // nigga
	}

	public function adjustStrumVisual(strum:StrumNote):Void
	{
		if (strum == null)
			return;
		if (laneCount <= DEFAULT_COUNT)
		{
			strum.x += laneGroupOffset();
			return;
		}

		var oldWidth:Float = strum.width;
		strum.scale.x *= laneVisualScale();
		strum.scale.y *= laneVisualScale();
		strum.updateHitbox();
		strum.x += (laneSpacing() - Note.swagWidth) * strum.noteData + (oldWidth - strum.width) * 0.5;
		strum.x += laneGroupOffset(); // nigga²
	}

	public function inputActions():Array<String>
	{
		var actions:Array<String> = [];
		for (lane in 0...laneCount)
			actions.push(inputActionForLane(lane, laneCount));
		return actions;
	}
}
