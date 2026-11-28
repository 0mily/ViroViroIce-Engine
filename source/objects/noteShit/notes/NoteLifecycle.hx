package objects.noteShit.notes;

import flixel.group.FlxGroup.FlxTypedGroup;
import objects.noteShit.Note;
import objects.noteShit.misc.StrumNote;

class NoteLifecycle
{
	public static function updateGameplay(notes:FlxTypedGroup<Note>, playerStrums:FlxTypedGroup<StrumNote>,
		opponentStrums:FlxTypedGroup<StrumNote>, songPosition:Float, safeZoneOffset:Float, noteKillOffset:Float,
		noteSpeed:Float, playbackRate:Float, cpuControlled:Bool, ?onAutoHit:Note->Void,
		?onMiss:Note->Void, ?onOpponentHit:Note->Void, ?onDestroy:Note->Void):Void // i need to eat fuck this     // i ate
	{
		if (notes == null)
			return;

		var index:Int = 0;
		while (index < notes.length)
		{
			var note:Note = notes.members[index++];
			if (note == null || !note.exists || !note.alive)
				continue;

			var strumGroup:FlxTypedGroup<StrumNote> = note.mustPress ? playerStrums : opponentStrums;
			var strum:StrumNote = strumGroup != null ? strumGroup.members[note.noteData] : null;
			note.followStrumNote(strum, noteSpeed / Math.max(0.001, playbackRate));

			if (note.mustPress)
			{
				if (cpuControlled && !note.blockHit && note.canBeHit && (note.isSustainNote || note.strumTime <= songPosition)
					&& onAutoHit != null)
					onAutoHit(note);
			}
			else if (note.wasGoodHit && !note.hitByOpponent && !note.ignoreNote && onOpponentHit != null)
				onOpponentHit(note);

			if (note.isSustainNote)
				note.clipToStrumNote(strum);

			if (!note.canBeHit && !note.tooLate && !note.wasGoodHit && note.strumTime < songPosition - safeZoneOffset)
			{
				if (note.mustPress && !cpuControlled && !note.ignoreNote && onMiss != null)
					onMiss(note);
				note.tooLate = true;
			}

			if ((note.tooLate || note.wasGoodHit) && songPosition - note.strumTime - note.sustainLength > noteKillOffset)
			{
				note.active = note.visible = false;
				if (onDestroy != null)
					onDestroy(note);
			}

			if (!note.exists || !note.alive)
				index--;
		}
	}

	public static function updateEditor(notes:FlxTypedGroup<Note>, playerStrums:FlxTypedGroup<StrumNote>,
		opponentStrums:FlxTypedGroup<StrumNote>, songPosition:Float, noteKillOffset:Float,
		noteSpeed:Float, playbackRate:Float, ?onMiss:Note->Void, ?onOpponentHit:Note->Void,
		?onDestroy:Note->Void):Void
	{
		if (notes == null)
			return;

		var index:Int = 0;
		while (index < notes.length)
		{
			var note:Note = notes.members[index++];
			if (note == null || !note.exists || !note.alive)
				continue;

			var strumGroup:FlxTypedGroup<StrumNote> = note.mustPress ? playerStrums : opponentStrums;
			var strum:StrumNote = strumGroup != null ? strumGroup.members[note.noteData] : null;
			note.followStrumNote(strum, noteSpeed / Math.max(0.001, playbackRate));

			if (!note.mustPress && note.wasGoodHit && !note.hitByOpponent && !note.ignoreNote && onOpponentHit != null)
				onOpponentHit(note);

			if (note.isSustainNote)
				note.clipToStrumNote(strum);

			if (songPosition - note.strumTime - note.sustainLength > noteKillOffset)
			{
				if (note.mustPress && !note.ignoreNote && (note.tooLate || !note.wasGoodHit) && onMiss != null)
					onMiss(note);
				note.active = note.visible = false;
				if (onDestroy != null)
					onDestroy(note);
			}

			if (!note.exists || !note.alive)
				index--;
		}
	}
}
