package objects.noteShit.notes;

class NoteInputRules
{
	public static function findAurudo(notes:Array<Note>, lane:Int, blockedLanes:Array<Bool>):Note
	{
		if (notes == null)
			return null;

		var highestNote:Note = null;
		for (note in notes)
		{
			if (note == null || note.isSustainNote || note.noteData != lane || !canHit(note, blockedLanes))
				continue;

			if (highestNote == null || note.hitPriority > highestNote.hitPriority
				|| (note.hitPriority == highestNote.hitPriority && note.strumTime < highestNote.strumTime))
				highestNote = note;
		}

		return highestNote;
	}

	public static function canHitSustain(note:Note, blockedLanes:Array<Bool>, guitarHeroSustains:Bool):Bool
	{
		if (note == null || !note.isSustainNote || !canHit(note, blockedLanes))
			return false;

		return !guitarHeroSustains || (note.parent != null && note.parent.wasGoodHit);
	}

	static function canHit(note:Note, blockedLanes:Array<Bool>):Bool
	{
		var laneBlocked:Bool = blockedLanes != null && note.noteData >= 0 && note.noteData < blockedLanes.length
			&& blockedLanes[note.noteData];
		return !laneBlocked && note.canBeHit && note.mustPress && !note.tooLate && !note.wasGoodHit && !note.blockHit;
	}
}
