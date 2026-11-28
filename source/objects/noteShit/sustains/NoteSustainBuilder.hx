package objects.noteShit.sustains;

// mots of the time is just me crying to not make the sustains invisible for some oddd reasons kaboo m 

class NoteSustainBuilder
{
	public static function append(head:Note, rawSegmentCount:Int, rawStartTime:Float,
		rawTimeAtStep:Int->Float, ?createdFrom:Dynamic, ?configure:Note->Void):Array<Note>
	{
		var created:Array<Note> = [];
		if (head == null || rawTimeAtStep == null || head.sustainLength <= 0)
			return created;

		var idkMan:Bool = rawSegmentCount <= 1;
		var segmentCount:Int = idkMan ? 2 : rawSegmentCount;
		if (segmentCount <= 0)
			return created;

		var rawEndTime:Float = rawStartTime + head.sustainLength;
		var sustainEndTime:Float = head.strumTime + head.sustainLength;
		var previous:Note = head;

		for (index in 0...segmentCount)
		{
			var rawTime:Float = idkMan
				? (index == 0 ? rawStartTime : rawEndTime)
				: rawTimeAtStep(index);
			var rawNextTime:Float = idkMan
				? (index == 0 ? rawEndTime : rawTime)
				: rawTimeAtStep(index + 1);

			var segment:Note = new Note(rawTime, head.noteData, previous, true, head.inEditor, createdFrom);
			segment.sustainLength = Math.max(0, rawNextTime - rawTime);
			if (index == segmentCount - 1)
			{
				segment.visualStrumTime = sustainEndTime;
				segment.sustainLength = Math.max(0, sustainEndTime - segment.strumTime);
			}

			segment.animSuffix = head.animSuffix;
			segment.mustPress = head.mustPress;
			segment.noteType = head.noteType;
			segment.gfNote = head.gfNote;
			segment.section = head.section;
			segment.scrollFactor.set();
			segment.parent = head;

			if (configure != null)
				configure(segment);

			head.tail.push(segment);
			created.push(segment);
			previous = segment;
		}

		return created;
	}
}
