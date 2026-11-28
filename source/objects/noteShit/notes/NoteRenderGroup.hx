package objects.noteShit.notes;

import haxe.ds.ObjectMap;
import flixel.math.FlxRect;
import states.PlayState;
import objects.noteShit.Note;
import objects.noteShit.sustains.SustainMesh;
import objects.noteShit.misc.StrumNote;

/**
 * I CANT CHANGE MEMBERS SO I MADE THIS AS A RENDER THING OF THE SUSTAINS
 * SO THEY WILL NOT BE DRAWN IN FRONT OF THE DAMN NOTES
  */
@:access(flixel.FlxCamera)
class NoteRenderGroup extends FlxTypedGroup<Note>
{
	var sustainMeshes:ObjectMap<Note, SustainMesh> = new ObjectMap();

	override public function draw():Void
	{
		var oldDefaultCameras:Array<FlxCamera> = FlxCamera._defaultCameras;
		FlxCamera._defaultCameras = getCameras();

		var chains:ObjectMap<Note, Array<Note>> = new ObjectMap();
		var activeHeads:ObjectMap<Note, Bool> = new ObjectMap();
		var activeChains:ObjectMap<Note, Bool> = new ObjectMap();
		for (note in members)
		{
			if (!canDraw(note))
				continue;
			if (!note.isSustainNote)
				activeHeads.set(note, true);
			else if (note.parent != null)
			{
				activeChains.set(note.parent, true);
				if (!chains.exists(note.parent))
					chains.set(note.parent, []);
				chains.get(note.parent).push(note);
			}
		}

		var drawn:ObjectMap<Note, Bool> = new ObjectMap();
		var drawnChains:ObjectMap<Note, Bool> = new ObjectMap();
		for (note in members)
		{
			if (!canDraw(note) || drawn.exists(note))
				continue;

			if (note.isSustainNote)
			{
				if (note.parent != null && activeHeads.exists(note.parent))
					continue;
				drawChain(note.parent, chains.get(note.parent), drawn, drawnChains);
				continue;
			}

			var chain:Array<Note> = chains.get(note);
			if (chain != null)
				drawChain(note, chain, drawn, drawnChains);
			drawNote(note, drawn);
		}

		cleanupMeshes(activeChains);

		FlxCamera._defaultCameras = oldDefaultCameras;
	}

	function drawChain(parent:Note, chain:Array<Note>, drawn:ObjectMap<Note, Bool>, drawnChains:ObjectMap<Note, Bool>):Void
	{
		if (parent == null || chain == null || drawnChains.exists(parent))
			return;
		drawnChains.set(parent, true);

		var body:Array<Note> = [];
		var end:Note = null;
		for (note in chain)
		{
			drawn.set(note, true);
			if (note.isSustainEnd)
			{
				if (end == null || note.strumTime > end.strumTime)
					end = note;
			}
			else
				body.push(note);
		}
		body.sort(sortByStrumTime);

		var finalBody:Note = end != null && body.length > 0 ? body[body.length - 1] : null;
		var renderedBody:Array<Note> = body.copy();
		if (finalBody != null && body.length > 1)
			renderedBody.pop();

		var clipTargetX:Float = Math.NaN;
		var clipTargetY:Float = Math.NaN;
		var game:PlayState = PlayState.instance;
		if (game != null && game.notes == this && parent.noteData >= 0)
		{
			var strumGroup:FlxTypedGroup<StrumNote> = parent.mustPress ? game.playerStrums : game.opponentStrums;
			var strum:StrumNote = strumGroup != null && parent.noteData < strumGroup.members.length
				? strumGroup.members[parent.noteData] : null;
			if (strum != null)
			{
				clipTargetX = strum.x + strum.width * 0.5;
				clipTargetY = strum.y + strum.height * 0.5;
			}
		}
		if (finalBody != null && Math.isNaN(clipTargetX))
		{
			clipTargetX = finalBody.sustainCropTargetX;
			clipTargetY = finalBody.sustainCropTargetY;
		}

		var useStrip:Bool = false;
		for (note in renderedBody)
		{
			if (note.milyMCSustainStrip)
			{
				useStrip = true;
				break;
			}
		}

		var meshBuilt:Bool = false;
		if (useStrip)
		{
			var mesh:SustainMesh = sustainMeshes.get(parent);
			if (mesh == null)
			{
				mesh = new SustainMesh();
				sustainMeshes.set(parent, mesh);
			}

			meshBuilt = mesh.rebuild(parent, renderedBody, null, clipTargetX, clipTargetY);

			if (!meshBuilt || !mesh.visible)
			{
				for (note in renderedBody)
				{
					drawn.remove(note);
					drawNote(note, drawn);
				}
			}
			else
				mesh.draw();
		}

		if (!useStrip)
		{
			for (note in renderedBody)
			{
				drawn.remove(note);
				drawNote(note, drawn);
			}
		}
		if (end != null)
		{
			drawn.remove(end);
			if (finalBody != null)
				drawHoldEndAt(end, finalBody, drawn, body.length == 1, clipTargetX, clipTargetY);
			else
				drawNote(end, drawn);
			drawn.set(end, true);
		}
	}

	function cleanupMeshes(activeChains:ObjectMap<Note, Bool>):Void
	{
		var expired:Array<Note> = [];
		for (parent in sustainMeshes.keys())
			if (!activeChains.exists(parent))
				expired.push(parent);

		for (parent in expired)
		{
			sustainMeshes.get(parent)?.destroy();
			sustainMeshes.remove(parent);
		}
	}

	override public function destroy():Void
	{
		for (mesh in sustainMeshes)
			mesh?.destroy();
		sustainMeshes = null;
		super.destroy();
	}

	static inline function canDraw(note:Note):Bool
		return note != null && note.exists && note.visible;

	static inline function drawNote(note:Note, drawn:ObjectMap<Note, Bool>):Void
	{
		if (drawn.exists(note))
			return;
		if (!note.isSustainNote && note.tail.length > 0)
			note.storeSustainMeshStart();
		note.draw();
		drawn.set(note, true);
	}

	static function drawHoldEndAt(end:Note, body:Note, drawn:ObjectMap<Note, Bool>, placeAtBodyEnd:Bool = false,
		clipTargetX:Float = 0, clipTargetY:Float = 0):Void
	{
		if (end == null || body == null)
			return;

		final savedX:Float = end.x;
		final savedY:Float = end.y;
		final savedAngle:Float = end.angle;
		final savedScaleX:Float = end.scale.x;
		final savedFlipX:Bool = end.flipX;
		final savedFlipY:Bool = end.flipY;
		final savedClip:FlxRect = end.clipRect;

		final bodyAnchorX:Float = body.x - body.offset.x + body.origin.x;
		final bodyAnchorY:Float = body.y - body.offset.y + body.origin.y;
		var holdEndX:Float = bodyAnchorX;
		var holdEndY:Float = bodyAnchorY;
		if (placeAtBodyEnd)
		{
			final radians:Float = body.angle * Math.PI / 180;
			final bodyLength:Float = body.milyMCSustainDrawLength > 0
				? body.milyMCSustainDrawLength
				: Math.abs(body.scale.y * body.frameHeight);
			holdEndX -= Math.sin(radians) * bodyLength;
			holdEndY += Math.cos(radians) * bodyLength;
		}
		end.x = holdEndX + end.offset.x - end.origin.x;
		end.y = holdEndY + end.offset.y - end.origin.y;
		end.angle = body.angle;
		end.scale.x = body.scale.x;
		end.flipX = body.flipX;
		end.flipY = body.flipY;
		end.clipRect = null;
		if (!end.shouldPassThroughSustainCrop()
			&& (body.wasGoodHit || end.wasGoodHit)
			&& !Math.isNaN(clipTargetX) && !Math.isNaN(clipTargetY)
			&& end.frameWidth > 0 && end.frameHeight > 0 && Math.abs(end.scale.y) > 0.0001)
		{
			final radians:Float = end.angle * Math.PI / 180;
			final directionX:Float = -Math.sin(radians);
			final directionY:Float = Math.cos(radians);
			final endAnchorX:Float = end.x - end.offset.x + end.origin.x;
			final endAnchorY:Float = end.y - end.offset.y + end.origin.y;
			final targetDeltaX:Float = clipTargetX - endAnchorX;
			final targetDeltaY:Float = clipTargetY - endAnchorY;
			final targetProjection:Float = targetDeltaX * directionX + targetDeltaY * directionY;
			final localCropY:Float = targetProjection / Math.abs(end.scale.y);
			if (localCropY > 0)
			{
				final cropY:Float = Math.min(end.frameHeight, localCropY);
				end.clipRect = new FlxRect(0, cropY, end.frameWidth, Math.max(0, end.frameHeight - cropY));
			}
		}

		drawNote(end, drawn);

		end.x = savedX;
		end.y = savedY;
		end.angle = savedAngle;
		end.scale.x = savedScaleX;
		end.flipX = savedFlipX;
		end.flipY = savedFlipY;
		end.clipRect = savedClip;
	}

	static function sortByStrumTime(first:Note, second:Note):Int
		return first.strumTime < second.strumTime ? -1 : (first.strumTime > second.strumTime ? 1 : 0);
}
