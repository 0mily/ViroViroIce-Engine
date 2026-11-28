package objects.noteShit.sustains;

import flixel.FlxStrip; // ah!!!
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxFrame.FlxFrameAngle;

class SustainMesh extends FlxStrip
{
	static inline final POINT_EPSILON:Float = 0.01;
	static inline final CLIP_EPSILON:Float = 0.0001;
	static inline final MAX_MITER:Float = 2;

	static inline final CURVE_SUBDIVISIONS:Int = 8;

	var sourceFrame:FlxFrame;
	var pointX:Array<Float> = [];
	var pointY:Array<Float> = [];
	var pointWidth:Array<Float> = [];
	var pointDistance:Array<Float> = [];
	var smoothX:Array<Float> = [];
	var smoothY:Array<Float> = [];
	var smoothWidth:Array<Float> = [];

	public function new()
	{
		super();
		scrollFactor.set();
		moves = false;
		x = y = 0;
	}

	public function rebuild(parent:Note, body:Array<Note>, end:Note, clipTargetX:Float, clipTargetY:Float):Bool
	{
		if (parent == null || (body.length < 1 && end == null))
			return false;

		visible = true;

		body.sort(sortByStrumTime);
		var source:Note = body.length > 0 ? body[0] : end;
		var frame:FlxFrame = source?.getSustainBodyFrame();
		if (source == null || frame == null || frame.parent == null)
			return false;

		setSource(source, frame);
		clearGeometry();

		if (body.length > 0)
		{
			var hasVisibleBody:Bool = false;
			var hadClippedBody:Bool = false;
			var fallbackClipX:Float = Math.NaN;
			var fallbackClipY:Float = Math.NaN;
			var bridgeWidth:Float = bodyWidth(end != null ? end : body[body.length - 1], frame);
			var visibleEndX:Float = 0;
			var visibleEndY:Float = 0;
			var visibleEndWidth:Float = 0;
			for (index in 0...body.length)
			{
				var note:Note = body[index];
				var startX:Float = anchorX(note);
				var startY:Float = anchorY(note);
				var length:Float = segmentLength(note);
				var radians:Float = note.angle * Math.PI / 180;
				var directionX:Float = -Math.sin(radians);
				var directionY:Float = Math.cos(radians);

				var clipped:Float = 0;
				var rawClipped:Float = 0;
				var passThroughCrop:Bool = note.shouldPassThroughSustainCrop();
				var hasClip:Bool = !passThroughCrop && (note.clipRect != null || note.wasGoodHit);
				if (!passThroughCrop && note.clipRect != null && note.frameHeight > 0)
				{
					rawClipped = Math.max(rawClipped, Math.max(0, note.clipRect.y / note.frameHeight));
				}
				if (!passThroughCrop && note.wasGoodHit)
					rawClipped = Math.max(rawClipped, Math.max(-note.distance, 0) / Math.max(length, POINT_EPSILON));

				if (!passThroughCrop && note.wasGoodHit && !Math.isNaN(clipTargetX) && !Math.isNaN(clipTargetY) && length > POINT_EPSILON)
				{
					var targetDeltaX:Float = clipTargetX - startX;
					var targetDeltaY:Float = clipTargetY - startY;
					var targetProjection:Float = targetDeltaX * directionX + targetDeltaY * directionY;
					if (targetProjection > POINT_EPSILON && targetProjection < length - POINT_EPSILON)
					{
						rawClipped = Math.max(rawClipped, targetProjection / length);
						hasClip = true;
					}
				}

				if (hasClip)
				{
					clipped = FlxMath.bound(rawClipped, 0, 1);
					hadClippedBody = true;
					fallbackClipX = startX + directionX * length * rawClipped;
					fallbackClipY = startY + directionY * length * rawClipped;
					bridgeWidth = bodyWidth(note, frame);
					if (clipped >= 1 - CLIP_EPSILON)
						continue;
				}

				startX += directionX * length * clipped;
				startY += directionY * length * clipped;
				if (!hasVisibleBody && clipped > 0 && !Math.isNaN(clipTargetX) && !Math.isNaN(clipTargetY))
				{
					startX = clipTargetX;
					startY = clipTargetY;
				}
				var width:Float = bodyWidth(note, frame);

				addPoint(startX, startY, width);
				hasVisibleBody = true;
				visibleEndX = anchorX(note) + directionX * length;
				visibleEndY = anchorY(note) + directionY * length;
				visibleEndWidth = width;
			}

			if (hasVisibleBody)
			{
				if (end != null)
				{
					visibleEndX = sustainEndStartX(end);
					visibleEndY = sustainEndStartY(end);
				}
				else
				{
					var lastBody:Note = body[body.length - 1];
					var lastSegmentEnd:Float = lastBody.strumTime + lastBody.sustainLength;
					var chartEnd:Float = parent.strumTime + parent.sustainLength;
					if (chartEnd < lastSegmentEnd && lastBody.sustainLength > 0)
					{
						var ratio:Float = FlxMath.bound((chartEnd - lastBody.strumTime) / lastBody.sustainLength, 0, 1);
						var lastLength:Float = segmentLength(lastBody) * ratio;
						var radians:Float = lastBody.angle * Math.PI / 180;
						visibleEndX = anchorX(lastBody) - Math.sin(radians) * lastLength;
						visibleEndY = anchorY(lastBody) + Math.cos(radians) * lastLength;
					}
				}
				addPoint(visibleEndX, visibleEndY, visibleEndWidth);
			}
			else if (hadClippedBody && end != null) {
				var visualEnd:Float = end.visualStrumTime != null ? end.visualStrumTime : end.strumTime;
				if (Conductor.songPosition < visualEnd)
				{
					var bridgeX:Float = !Math.isNaN(clipTargetX) ? clipTargetX : fallbackClipX;
					var bridgeY:Float = !Math.isNaN(clipTargetY) ? clipTargetY : fallbackClipY;
					if (!Math.isNaN(bridgeX) && !Math.isNaN(bridgeY))
						addPoint(bridgeX, bridgeY, bridgeWidth);
				}
			}
		} else {
			var startX:Float = anchorX(parent);
			var startY:Float = anchorY(parent);
			var endX:Float = sustainEndStartX(end);
			var endY:Float = sustainEndStartY(end);
			var ratio:Float = 0;
			var visualEnd:Float = end.visualStrumTime != null ? end.visualStrumTime : parent.strumTime + parent.sustainLength;
			if (parent.wasGoodHit && visualEnd > parent.strumTime)
				ratio = FlxMath.bound((Conductor.songPosition - parent.strumTime) / (visualEnd - parent.strumTime), 0, 1);
			startX = FlxMath.lerp(startX, endX, ratio);
			startY = FlxMath.lerp(startY, endY, ratio);
			addPoint(startX, startY, bodyWidth(end, frame));
		}

		if (end != null)
			addPoint(sustainEndStartX(end), sustainEndStartY(end), bodyWidth(end, frame));

		if (pointX.length < 2)
			return false;

		smoothCurve();
		buildTriangles(source);
		return indices.length >= 6;
	}

	public function rebuildEnd(end:Note):Bool
	{
		visible = true;
		if (end == null)
			return false;

		var frame:FlxFrame = end.getSustainEndFrame();
		if (frame == null || frame.parent == null)
			return false;

		setSource(end, frame);
		clearGeometry();

		var length:Float = sustainEndLength(end);
		if (length <= POINT_EPSILON)
		{
			visible = false;
			return true;
		}

		var startX:Float = sustainEndStartX(end);
		var startY:Float = sustainEndStartY(end);
		var finishX:Float = anchorX(end);
		var finishY:Float = anchorY(end);
		var clipped:Float = 0;
		if (end.clipRect != null && end.frameHeight > 0)
			clipped = Math.max(clipped, Math.max(0, end.clipRect.y / end.frameHeight));
		if (end.distance <= 0)
			clipped = Math.max(clipped, (Math.max(-end.distance, 0) + length) / Math.max(length, POINT_EPSILON));
		clipped = FlxMath.bound(clipped, 0, 1);

		if (clipped >= 1 - CLIP_EPSILON)
		{
			visible = false;
			return true;
		}

		visible = true;
		var directionX:Float = finishX - startX;
		var directionY:Float = finishY - startY;
		addPoint(startX + directionX * clipped, startY + directionY * clipped, bodyWidth(end, frame));
		addPoint(finishX, finishY, bodyWidth(end, frame));
		buildTriangles(end, length);
		return indices.length >= 6;
	}

	function setSource(source:Note, frame:FlxFrame):Void
	{
		if (sourceFrame != frame || graphic != frame.parent)
		{
			loadGraphic(frame.parent);
			sourceFrame = frame;
		}
		repeat = false;

		antialiasing = source.antialiasing;
		blend = source.blend;
		shader = source.shader;
		alpha = source.alpha;
		visible = source.visible;
		var transform = source.colorTransform;
		setColorTransform(transform.redMultiplier, transform.greenMultiplier, transform.blueMultiplier, transform.alphaMultiplier,
			transform.redOffset, transform.greenOffset, transform.blueOffset, transform.alphaOffset);
	}

	function clearGeometry():Void
	{
		pointX.resize(0);
		pointY.resize(0);
		pointWidth.resize(0);
		pointDistance.resize(0);
		vertices.length = 0;
		indices.length = 0;
		uvtData.length = 0;
		colors.length = 0;
	}

	function addPoint(x:Float, y:Float, width:Float):Void
	{
		var last:Int = pointX.length - 1;
		if (last >= 0)
		{
			var dx:Float = x - pointX[last];
			var dy:Float = y - pointY[last];
			if (dx * dx + dy * dy <= POINT_EPSILON * POINT_EPSILON)
			{
				pointX[last] = x;
				pointY[last] = y;
				pointWidth[last] = width;
				return;
			}
		}

		pointX.push(x);
		pointY.push(y);
		pointWidth.push(Math.max(0.001, width));
	}

	function smoothCurve():Void
	{
		var count:Int = pointX.length;
		if (count < 3 || !containsBend(count))
			return;

		smoothX.resize(0);
		smoothY.resize(0);
		smoothWidth.resize(0);

		for (index in 0...(count - 1))
		{
			var first:Int = index > 0 ? index - 1 : index;
			var second:Int = index;
			var third:Int = index + 1;
			var fourth:Int = index + 2 < count ? index + 2 : index + 1;
			var subdivisions:Int = hasBend(first, second, third) || hasBend(second, third, fourth)
				? CURVE_SUBDIVISIONS : 1;

			for (step in 0...(subdivisions + 1))
			{
				if (index > 0 && step == 0)
					continue;

				var ratio:Float = step / subdivisions;
				var ratioSquared:Float = ratio * ratio;
				var ratioCubed:Float = ratioSquared * ratio;
				smoothX.push(catmullRom(pointX[first], pointX[second], pointX[third], pointX[fourth], ratio, ratioSquared, ratioCubed));
				smoothY.push(catmullRom(pointY[first], pointY[second], pointY[third], pointY[fourth], ratio, ratioSquared, ratioCubed));
				smoothWidth.push(FlxMath.lerp(pointWidth[second], pointWidth[third], ratio));
			}
		}

		var oldX:Array<Float> = pointX;
		var oldY:Array<Float> = pointY;
		var oldWidth:Array<Float> = pointWidth;
		pointX = smoothX;
		pointY = smoothY;
		pointWidth = smoothWidth;
		smoothX = oldX;
		smoothY = oldY;
		smoothWidth = oldWidth;
	}

	function containsBend(count:Int):Bool
	{
		for (index in 1...(count - 1))
			if (hasBend(index - 1, index, index + 1))
				return true;
		return false;
	}

	function hasBend(first:Int, second:Int, third:Int):Bool
	{
		if (first == second || second == third)
			return false;

		var firstX:Float = pointX[second] - pointX[first];
		var firstY:Float = pointY[second] - pointY[first];
		var secondX:Float = pointX[third] - pointX[second];
		var secondY:Float = pointY[third] - pointY[second];
		var firstLength:Float = Math.sqrt(firstX * firstX + firstY * firstY);
		var secondLength:Float = Math.sqrt(secondX * secondX + secondY * secondY);
		if (firstLength <= POINT_EPSILON || secondLength <= POINT_EPSILON)
			return false;

		var inverseLength:Float = 1 / (firstLength * secondLength);
		var cross:Float = Math.abs(firstX * secondY - firstY * secondX) * inverseLength;
		var dot:Float = (firstX * secondX + firstY * secondY) * inverseLength;
		return cross > 0.001 || dot < 0.999999;
	}

	static inline function catmullRom(first:Float, second:Float, third:Float, fourth:Float,
			ratio:Float, ratioSquared:Float, ratioCubed:Float):Float
	{
		return 0.5 * ((2 * second) + (-first + third) * ratio
			+ (2 * first - 5 * second + 4 * third - fourth) * ratioSquared
			+ (-first + 3 * second - 3 * third + fourth) * ratioCubed);
	}

	function buildTriangles(source:Note, tileLengthOverride:Float = 0):Void
	{
		var count:Int = pointX.length;
		var totalDistance:Float = 0;
		pointDistance.resize(0);
		pointDistance.push(0);
		for (index in 1...count)
		{
			var dx:Float = pointX[index] - pointX[index - 1];
			var dy:Float = pointY[index] - pointY[index - 1];
			totalDistance += Math.sqrt(dx * dx + dy * dy);
			pointDistance.push(totalDistance);
		}

		if (totalDistance <= POINT_EPSILON)
			return;

		var mirrorTexture:Bool = source.flipX != (source.scale.x < 0);
		var halfTexelU:Float = source.antialiasing ? 0.5 / sourceFrame.parent.width : 0;
		var halfTexelV:Float = source.antialiasing ? 0.5 / sourceFrame.parent.height : 0;
		var atlasLeft:Float = sourceFrame.uv.left + halfTexelU;
		var atlasTop:Float = sourceFrame.uv.top + halfTexelV;
		var atlasRight:Float = sourceFrame.uv.right - halfTexelU;
		var atlasBottom:Float = sourceFrame.uv.bottom - halfTexelV;
		var tileLength:Float = tileLengthOverride > POINT_EPSILON ? tileLengthOverride : textureTileLength(source);
		if (tileLength <= POINT_EPSILON)
			tileLength = totalDistance;

		for (index in 0...(count - 1))
		{
			var segmentDistance:Float = pointDistance[index + 1] - pointDistance[index];
			if (segmentDistance <= POINT_EPSILON)
				continue;

			var directionX:Float = (pointX[index + 1] - pointX[index]) / segmentDistance;
			var directionY:Float = (pointY[index + 1] - pointY[index]) / segmentDistance;
			var segmentNormalX:Float = -directionY;
			var segmentNormalY:Float = directionX;
			var cursor:Float = pointDistance[index];
			var segmentEnd:Float = pointDistance[index + 1];
			while (cursor < segmentEnd - POINT_EPSILON)
			{
				var tileIndex:Int = Std.int(Math.floor(cursor / tileLength));
				var tileStart:Float = tileIndex * tileLength;
				var nextCursor:Float = Math.min(segmentEnd, tileStart + tileLength);
				if (nextCursor <= cursor + POINT_EPSILON)
				{
					nextCursor = Math.min(segmentEnd, cursor + POINT_EPSILON);
					if (nextCursor <= cursor)
						break;
				}

				var firstRatio:Float = (cursor - pointDistance[index]) / segmentDistance;
				var secondRatio:Float = (nextCursor - pointDistance[index]) / segmentDistance;
				var firstX:Float = FlxMath.lerp(pointX[index], pointX[index + 1], firstRatio);
				var firstY:Float = FlxMath.lerp(pointY[index], pointY[index + 1], firstRatio);
				var secondX:Float = FlxMath.lerp(pointX[index], pointX[index + 1], secondRatio);
				var secondY:Float = FlxMath.lerp(pointY[index], pointY[index + 1], secondRatio);
				var firstWidth:Float = FlxMath.lerp(pointWidth[index], pointWidth[index + 1], firstRatio);
				var secondWidth:Float = FlxMath.lerp(pointWidth[index], pointWidth[index + 1], secondRatio);
				var firstMiter:Float = 1;
				var secondMiter:Float = 1;
				var firstNormalX:Float = segmentNormalX;
				var firstNormalY:Float = segmentNormalY;
				var secondNormalX:Float = segmentNormalX;
				var secondNormalY:Float = segmentNormalY;

				if (firstRatio <= POINT_EPSILON)
				{
					firstMiter = miterAt(index, segmentNormalX, segmentNormalY, _miterNormal);
					firstNormalX = _miterNormal.x;
					firstNormalY = _miterNormal.y;
				}
				if (secondRatio >= 1 - POINT_EPSILON)
				{
					secondMiter = miterAt(index + 1, segmentNormalX, segmentNormalY, _miterNormal);
					secondNormalX = _miterNormal.x;
					secondNormalY = _miterNormal.y;
				}

				var firstU:Float = FlxMath.bound((cursor - tileStart) / tileLength, 0, 1);
				var secondU:Float = FlxMath.bound((nextCursor - tileStart) / tileLength, 0, 1);
				appendTiledSegment(firstX, firstY, firstWidth, firstNormalX, firstNormalY, firstMiter,
					secondX, secondY, secondWidth, secondNormalX, secondNormalY, secondMiter,
					firstU, secondU, mirrorTexture, atlasLeft, atlasTop, atlasRight, atlasBottom);
				cursor = nextCursor;
			}
		}
	}

	function appendTiledSegment(firstX:Float, firstY:Float, firstWidth:Float, firstNormalX:Float, firstNormalY:Float,
		firstMiter:Float, secondX:Float, secondY:Float, secondWidth:Float, secondNormalX:Float, secondNormalY:Float,
		secondMiter:Float, firstU:Float, secondU:Float, mirrorTexture:Bool, atlasLeft:Float, atlasTop:Float,
		atlasRight:Float, atlasBottom:Float):Void
	{
		var vertex:Int = Std.int(vertices.length / 2);
		var firstHalfWidth:Float = firstWidth * 0.5 * firstMiter;
		var secondHalfWidth:Float = secondWidth * 0.5 * secondMiter;
		vertices.push(firstX + firstNormalX * firstHalfWidth);
		vertices.push(firstY + firstNormalY * firstHalfWidth);
		vertices.push(firstX - firstNormalX * firstHalfWidth);
		vertices.push(firstY - firstNormalY * firstHalfWidth);
		vertices.push(secondX + secondNormalX * secondHalfWidth);
		vertices.push(secondY + secondNormalY * secondHalfWidth);
		vertices.push(secondX - secondNormalX * secondHalfWidth);
		vertices.push(secondY - secondNormalY * secondHalfWidth);
		indices.push(vertex);
		indices.push(vertex + 1);
		indices.push(vertex + 2);
		indices.push(vertex + 1);
		indices.push(vertex + 3);
		indices.push(vertex + 2);
		pushTiledUV(firstU, secondU, mirrorTexture, atlasLeft, atlasTop, atlasRight, atlasBottom);
	}

	function pushTiledUV(firstU:Float, secondU:Float, mirrorTexture:Bool, atlasLeft:Float, atlasTop:Float,
		atlasRight:Float, atlasBottom:Float):Void
	{
		if (sourceFrame.angle == FlxFrameAngle.ANGLE_90)
		{
			var firstAlong:Float = FlxMath.lerp(atlasLeft, atlasRight, firstU);
			var secondAlong:Float = FlxMath.lerp(atlasLeft, atlasRight, secondU);
			uvtData.push(firstAlong);
			uvtData.push(mirrorTexture ? atlasTop : atlasBottom);
			uvtData.push(firstAlong);
			uvtData.push(mirrorTexture ? atlasBottom : atlasTop);
			uvtData.push(secondAlong);
			uvtData.push(mirrorTexture ? atlasTop : atlasBottom);
			uvtData.push(secondAlong);
			uvtData.push(mirrorTexture ? atlasBottom : atlasTop);
		}
		else if (sourceFrame.angle == FlxFrameAngle.ANGLE_NEG_90)
		{
			var firstAlong:Float = FlxMath.lerp(atlasRight, atlasLeft, firstU);
			var secondAlong:Float = FlxMath.lerp(atlasRight, atlasLeft, secondU);
			uvtData.push(firstAlong);
			uvtData.push(mirrorTexture ? atlasBottom : atlasTop);
			uvtData.push(firstAlong);
			uvtData.push(mirrorTexture ? atlasTop : atlasBottom);
			uvtData.push(secondAlong);
			uvtData.push(mirrorTexture ? atlasBottom : atlasTop);
			uvtData.push(secondAlong);
			uvtData.push(mirrorTexture ? atlasTop : atlasBottom);
		}
		else
		{
			var firstAlong:Float = FlxMath.lerp(atlasTop, atlasBottom, firstU);
			var secondAlong:Float = FlxMath.lerp(atlasTop, atlasBottom, secondU);
			uvtData.push(mirrorTexture ? atlasRight : atlasLeft);
			uvtData.push(firstAlong);
			uvtData.push(mirrorTexture ? atlasLeft : atlasRight);
			uvtData.push(firstAlong);
			uvtData.push(mirrorTexture ? atlasRight : atlasLeft);
			uvtData.push(secondAlong);
			uvtData.push(mirrorTexture ? atlasLeft : atlasRight);
			uvtData.push(secondAlong);
		}
	}

	static var _previousDirection:FlxPoint = FlxPoint.get();
	static var _nextDirection:FlxPoint = FlxPoint.get();
	static var _miterNormal:FlxPoint = FlxPoint.get();

	static function normalize(x:Float, y:Float, output:FlxPoint):Void
	{
		var length:Float = Math.sqrt(x * x + y * y);
		if (length <= POINT_EPSILON)
			output.set(0, 1);
		else
			output.set(x / length, y / length);
	}

	function miterAt(index:Int, fallbackX:Float, fallbackY:Float, output:FlxPoint):Float
	{
		if (index <= 0 || index >= pointX.length - 1)
		{
			output.set(fallbackX, fallbackY);
			return 1;
		}

		var previousX:Float = pointX[index] - pointX[index - 1];
		var previousY:Float = pointY[index] - pointY[index - 1];
		var nextX:Float = pointX[index + 1] - pointX[index];
		var nextY:Float = pointY[index + 1] - pointY[index];
		normalize(previousX, previousY, _previousDirection);
		normalize(nextX, nextY, _nextDirection);

		var tangentX:Float = _previousDirection.x + _nextDirection.x;
		var tangentY:Float = _previousDirection.y + _nextDirection.y;
		var tangentLength:Float = Math.sqrt(tangentX * tangentX + tangentY * tangentY);
		if (tangentLength <= POINT_EPSILON)
		{
			output.set(fallbackX, fallbackY);
			return 1;
		}

		tangentX /= tangentLength;
		tangentY /= tangentLength;
		var normalX:Float = -tangentY;
		var normalY:Float = tangentX;
		var nextNormalX:Float = -_nextDirection.y;
		var nextNormalY:Float = _nextDirection.x;
		var denominator:Float = Math.abs(normalX * nextNormalX + normalY * nextNormalY);
		output.set(normalX, normalY);
		return Math.min(MAX_MITER, 1 / Math.max(0.5, denominator));
	}

	static inline function anchorX(note:Note):Float
	{
		if (note.offset != null && note.origin != null)
			return note.x - note.offset.x + note.origin.x;
		if (!Math.isNaN(note.sustainMeshStartX))
			return note.sustainMeshStartX;
		return note.x + note.width * 0.5;
	}

	static inline function anchorY(note:Note):Float
	{
		if (note.offset != null && note.origin != null)
			return note.y - note.offset.y + note.origin.y;
		if (!Math.isNaN(note.sustainMeshStartY))
			return note.sustainMeshStartY;
		return note.y + note.height * 0.5;
	}

	static inline function segmentLength(note:Note):Float
		return Math.max(0, note.milyMCSustainDrawLength > 0 ? note.milyMCSustainDrawLength : Math.abs(note.scale.y * note.frameHeight));

	static inline function textureTileLength(note:Note):Float
	{
		var configuredLength:Float = note.milyMCSustainTileLength;
		var naturalLength:Float = Math.abs(note.scale.y * note.frameHeight);
		return Math.max(1, configuredLength > POINT_EPSILON ? configuredLength : naturalLength);
	}

	static inline function sustainEndLength(note:Note):Float
		return note.sustainEndDisplayLength();

	static inline function sustainEndStartX(note:Note):Float
	{
		var radians:Float = note.angle * Math.PI / 180;
		return anchorX(note) + Math.sin(radians) * sustainEndLength(note);
	}

	static inline function sustainEndStartY(note:Note):Float
	{
		var radians:Float = note.angle * Math.PI / 180;
		return anchorY(note) - Math.cos(radians) * sustainEndLength(note);
	}

	static inline function bodyWidth(note:Note, frame:FlxFrame):Float
	{
		var packedWidth:Float = frame.angle == FlxFrameAngle.ANGLE_0 ? frame.frame.width : frame.frame.height;
		return packedWidth * Math.abs(note.scale.x);
	}

	static function sortByStrumTime(first:Note, second:Note):Int
		return first.strumTime < second.strumTime ? -1 : (first.strumTime > second.strumTime ? 1 : 0);
}

// Jesus christ
