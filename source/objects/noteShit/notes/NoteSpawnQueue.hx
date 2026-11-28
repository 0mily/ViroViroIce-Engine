package objects.noteShit.notes;

import flixel.group.FlxGroup.FlxTypedGroup;

class NoteSpawnQueue
{
	public var pending(default, null):Array<Note> = [];

	public function new(?initial:Array<Note>)
	{
		if (initial != null)
			pending = initial;
	}

	public inline function add(note:Note):Void
		pending.push(note);

	public function remove(note:Note):Bool
		return pending.remove(note);

	public inline function sort(compare:(Note, Note)->Int):Void
		pending.sort(compare);

	public inline function clear():Void
		pending.resize(0);

	public function replace(notes:Array<Note>):Void
		pending = notes != null ? notes : [];

	public function spawnReady(activeNotes:FlxTypedGroup<Note>, songPosition:Float, leadTime:Float,
		?prepare:Note->Void, ?onSpawn:Note->Void):Void
	{
		if (activeNotes == null)
			return;

		while (pending.length > 0 && pending[0].strumTime - songPosition < leadTime)
		{
			var note:Note = pending[0];
			if (prepare != null)
				prepare(note);

			activeNotes.insert(0, note);
			note.spawned = true;
			if (onSpawn != null)
				onSpawn(note);

			var index:Int = pending.indexOf(note);
			if (index >= 0)
				pending.splice(index, 1);
		}
	}
}
