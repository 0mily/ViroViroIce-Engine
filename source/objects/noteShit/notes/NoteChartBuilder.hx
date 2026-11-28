package objects.noteShit.notes;

import backend.Conductor;
import backend.Song.SwagSection;
import flixel.math.FlxMath;

import objects.noteShit.Note;
import objects.noteShit.sustains.NoteSustainBuilder;

class NoteChartBuilder
{
	public static function buildGameplay(sections:Array<SwagSection>, laneConfig:NoteLaneConfig, queue:NoteSpawnQueue,
		noteDelay:Float, middleScroll:Bool, screenWidth:Float,
		?configureHead:Note->Int->SwagSection->Void, ?configureSustain:Note->Void, ?onNoteType:String->Void):Int
	{
		if (sections == null || laneConfig == null || queue == null)
			return 0;

		var oldNote:Note = null;
		var duplicarLos:Int = 0;
		for (sectionIndex => section in sections)
		{
			for (noteIndex => chartNote in section.sectionNotes)
			{
				var spawnTime:Float = chartNote[0];
				var chartColumn:Int = Std.int(chartNote[1]);
				var lane:Int = laneConfig.laneFromChartColumn(chartColumn);
				var holdLength:Float = chartNote[2];
				if (Math.isNaN(holdLength))
					holdLength = 0;

				var noteType:String = !Std.isOfType(chartNote[3], String)
					? Note.defaultNoteTypes[chartNote[3]] : chartNote[3];
				var mustPress:Bool = laneConfig.playerFromChartColumn(chartColumn);

				if (noteIndex > 0 && hasDuplicate(queue.pending, lane, mustPress, noteType, spawnTime, noteDelay))
				{
					duplicarLos++;
					continue;
				}

				var note:Note = new Note(spawnTime, lane, oldNote);
				note.gfNote = section.gfSection && mustPress == section.mustHitSection;
				note.animSuffix = section.altAnim && !mustPress ? '-alt' : '';
				note.sustainLength = holdLength;
				note.mustPress = mustPress;
				note.noteType = noteType;
				note.section = sectionIndex;
				if (configureHead != null)
					configureHead(note, sectionIndex, section);
				note.scrollFactor.set();
				queue.add(note);
				applyHorizontalOffset(note, laneConfig, middleScroll, screenWidth);

				var sustainStartStep:Float = Conductor.getStep(spawnTime);
				var rawSegmentCount:Int = Math.round(Conductor.getStep(spawnTime + note.sustainLength) - sustainStartStep);
				var sustainNotes:Array<Note> = NoteSustainBuilder.append(note, rawSegmentCount, spawnTime,
					function(step:Int):Float return Conductor.stepToSeconds(sustainStartStep + step), null,
					function(sustain:Note):Void
					{
						if (configureSustain != null)
							configureSustain(sustain);
						applyHorizontalOffset(sustain, laneConfig, middleScroll, screenWidth);
					});
				for (sustain in sustainNotes)
				{
					queue.add(sustain);
					oldNote = sustain;
				}

				if (onNoteType != null)
					onNoteType(note.noteType);
				oldNote = note;
			}
		}

		return duplicarLos;
	}

	public static function applyHorizontalOffset(note:Note, laneConfig:NoteLaneConfig, middleScroll:Bool, screenWidth:Float):Void
	{
		laneConfig.adjustNoteVisual(note);
		if (note.mustPress)
			note.x += screenWidth / 2;
		else if (middleScroll)
		{
			note.x += 310;
			if (laneConfig.isMiddleScrollRightLane(note.noteData))
				note.x += screenWidth / 2 + 25;
		}
	}

	static function hasDuplicate(pending:Array<Note>, lane:Int, mustPress:Bool, noteType:String, spawnTime:Float, noteDelay:Float):Bool
	{
		for (note in pending)
		{
			if (note.noteData == lane && note.mustPress == mustPress && note.noteType == noteType
				&& Math.abs(spawnTime - note.strumTime + noteDelay) <= FlxMath.EPSILON)
				return true;
		}
		return false;
	}
}
