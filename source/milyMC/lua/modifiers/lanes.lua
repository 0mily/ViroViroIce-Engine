-- =========================================================================
-- Math & Modifier Core
-- =========================================================================

local function getLaneCount()
    return math.max(1, math.floor(tonumber(totalColumns) or 4))
end

local function getStrumPivot(strumID)
    local laneCount = getLaneCount()
    local isPlayer = strumID >= laneCount
    local base = isPlayer and laneCount or 0

    local x = 0
    for i = base, base + laneCount - 1 do
        x = x + defaultStrums[i].x
    end

    local pivotX = x / laneCount
    local pivotY = defaultStrums[base].y
    return pivotX, pivotY
end

local function getScrollBlend(isPlayer, strumID)
    return clamp(getModDef('scrollMode', isPlayer, downscroll and 0 or 1, strumID), 0, 1)
end

local function getOppositeBlend(isPlayer, strumID)
    return clamp(getMod('opposite', isPlayer, strumID), 0, 1)
end

local function clamp(v, minv, maxv) -- a lacração no mundo dos modcharts
    if v < minv then return minv end
    if v > maxv then return maxv end
    return v
end

local invertColumns = {[0] = 1, [1] = 0, [2] = 3, [3] = 2}

local function getSwappedColumnX(strumID, isPlayer, col)
    local laneCount = getLaneCount()
    local base = isPlayer and laneCount or 0
    local x = defaultStrums[strumID].x

    local flipVal = clamp(getMod('flip', isPlayer, strumID), 0, 1)
    if flipVal ~= 0 then
        local target = defaultStrums[base + (laneCount - 1 - col)]
        if target then
            x = lerp(x, target.x, flipVal)
        end
    end

    local invertVal = clamp(getMod('invert', isPlayer, strumID), 0, 1)
    if invertVal ~= 0 then
        local invertColumn = laneCount == 4 and invertColumns[col] or (laneCount - 1 - col)
        local target = defaultStrums[base + invertColumn]
        if target then
            x = lerp(x, target.x, invertVal)
        end
    end

    return x
end

local function isOppSwapOn()
    return getMod('oppSwap', false, 0) ~= 0
end

local function getVisualStrumID(strumID)
    if isOppSwapOn() then
        local laneCount = getLaneCount()
        return (strumID >= laneCount) and (strumID - laneCount) or (strumID + laneCount)
    end
    return strumID
end

local function getOppSwapBlend(isPlayer, strumID)
    return clamp(getMod('oppSwap', isPlayer, strumID), 0, 1)
end

local function getEffectiveScrollBlend(isPlayer, strumID)
    local scrollBlend = getScrollBlend(isPlayer, strumID)
    local laneCount = getLaneCount()
    local col = strumID % laneCount
    local reverseBlend = getOppositeBlend(isPlayer, strumID)

    if col > 0 and col < laneCount - 1 then
        reverseBlend = clamp(reverseBlend + getMod('cross', isPlayer, strumID), 0, 1)
    end
    if col % 2 == 1 then
        reverseBlend = clamp(reverseBlend + getMod('alternate', isPlayer, strumID), 0, 1)
    end

    return lerp(scrollBlend, 1 - scrollBlend, reverseBlend)
end

local function getStrumYFromBlend(scrollBlend)
    refreshScrollAnchors()
    return lerp(DOWNSCROLL_Y, UPSCROLL_Y, clamp(scrollBlend, 0, 1))
end

local function getOtherSideStrumID(strumID)
    local laneCount = getLaneCount()
    return (strumID >= laneCount) and (strumID - laneCount) or (strumID + laneCount)
end

local laneStateCache = {}
local linePivotCache = {}

function _milyMCClearMathCache()
    laneStateCache = {}
    linePivotCache = {}
end

local function createLaneState(strumID)
    local laneCount = getLaneCount()
    local isPlayer = (strumID >= laneCount)
    local col = strumID % laneCount
    local def = defaultStrums[strumID]
    local scrollBlend = getEffectiveScrollBlend(isPlayer, strumID)
    local baseX = getSwappedColumnX(strumID, isPlayer, col)

    local state = {
        strumID = strumID,
        isPlayer = isPlayer,
        col = col,
        x = baseX + getStrumValue(strumID, 'x'),
        y = getStrumYFromBlend(scrollBlend) + getStrumValue(strumID, 'y'),
        z = getStrumValue(strumID, 'z'),
        angle = def.angle + getStrumValue(strumID, 'angle'),
        scaleX = def.scaleX * getStrumValue(strumID, 'scale'),
        scaleY = def.scaleY * getStrumValue(strumID, 'scale'),
        alpha = getStrumValue(strumID, 'alpha'),
        scrollBlend = scrollBlend
    }

    local middleVal = getMod('middle', isPlayer, strumID)
    if middleVal ~= 0 then
        local centerOffset = 412
        local sideX = centerOffset + (col * 112)
        state.x = lerp(state.x, sideX, middleVal)
    end

    local middle2Val = getMod('middle2', isPlayer, strumID)
    if middle2Val ~= 0 then
        local extremidadesX = {[0] = 90, [1] = 205, [2] = 955, [3] = 1065}
        local targetX = laneCount == 4 and extremidadesX[col] or (90 + (col * (975 / math.max(1, laneCount - 1))))
        
        state.x = lerp(state.x, targetX, middle2Val)
    end

    return state
end

local function buildLaneState(strumID)
    local cached = laneStateCache[strumID]
    if cached ~= nil then
        return cached
    end

    local state = createLaneState(strumID)
    laneStateCache[strumID] = state
    return state
end

local function blendLaneStates(fromState, toState, ratio)
    return {
        strumID = fromState.strumID,
        isPlayer = fromState.isPlayer,
        col = fromState.col,
        x = lerp(fromState.x, toState.x, ratio),
        y = lerp(fromState.y, toState.y, ratio),
        z = lerp(fromState.z or 0, toState.z or 0, ratio),
        angle = lerp(fromState.angle, toState.angle, ratio),
        scaleX = lerp(fromState.scaleX, toState.scaleX, ratio),
        scaleY = lerp(fromState.scaleY, toState.scaleY, ratio),
        alpha = lerp(fromState.alpha, toState.alpha, ratio),
        scrollBlend = lerp(fromState.scrollBlend, toState.scrollBlend, ratio)
    }
end

local function getCurrentLinePivot(strumID)
    local cached = linePivotCache[strumID]
    if cached ~= nil then
        return cached.x, cached.y
    end

    local laneCount = getLaneCount()
    local isPlayer = (strumID >= laneCount)
    local base = isPlayer and laneCount or 0
    local swapBlend = getOppSwapBlend(isPlayer, strumID)
    local sumX, sumY = 0, 0
    local otherSumX, otherSumY = 0, 0

    for i = base, base + laneCount - 1 do
        local lane = buildLaneState(i)
        sumX = sumX + lane.x
        sumY = sumY + lane.y
    end

    local pivotX = sumX / laneCount
    local pivotY = sumY / laneCount

    if swapBlend ~= 0 then
        local otherBase = isPlayer and 0 or laneCount
        for i = otherBase, otherBase + laneCount - 1 do
            local otherLane = buildLaneState(i)
            otherSumX = otherSumX + otherLane.x
            otherSumY = otherSumY + otherLane.y
        end

        pivotX = lerp(pivotX, otherSumX / laneCount, swapBlend)
        pivotY = lerp(pivotY, otherSumY / laneCount, swapBlend)
    end

    linePivotCache[strumID] = {x = pivotX, y = pivotY}
    return pivotX, pivotY
end

local function projectPseudo3D(x, y, z)
    local halfX = VP_X
    local halfY = VP_Y -- nigga

    local fov = math.pi / 2 -- e obgda pro schmoovin' q fez isso antes e eu to adaptando em lua leroleroleroooo
    local aspect = 1
    local near = 0
    local far = 2

    local depth = z / PERSPECTIVE_FL
    depth = clamp(depth, -1, 0.999)

    local shit = depth - 1
    if shit > 0 then shit = 0 end

    local ta = math.tan(fov / 2)
    if ta == 0 then ta = 0.0001 end

    local a = (near + far) / (near - far)
    local b = (2 * near * far) / (near - far)

    local zProj = (a * shit + b)

    if math.abs(zProj) < 0.0001 then
        zProj = 0.0001
    end

    local outX = halfX + (((x - halfX) * aspect / ta) / zProj)
    local outY = halfY + (((y - halfY) / ta) / zProj)

    return outX, outY, zProj
end


