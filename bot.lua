local Bot = {}

Bot.LEVELS = {
  easy = {label = "Easy", depth = 1, jitter = 180, thinkTime = 0.35},
  medium = {label = "Medium", depth = 2, jitter = 60, thinkTime = 0.30},
  hard = {label = "Hard", depth = 3, jitter = 15, thinkTime = 0.25},
  extreme = {label = "Extreme", depth = 4, jitter = 0, thinkTime = 0.20}
}

local PIECE_VALUES = {
  p = 100,
  n = 320,
  b = 330,
  r = 500,
  q = 900,
  k = 20000,
}

function Bot.new(level)
  return setmetatable({
    level = Bot.LEVELS[level] and level or "medium",
    timer = 0,
  }, { __index = Bot })
end

function Bot:setLevel(level)
  if Bot.LEVELS[level] then
    self.level = level
  end
end

function Bot:getConfig()
  return Bot.LEVELS[self.level] or Bot.LEVELS.medium
end

function Bot:collectLegalMoves(ctx, isWhite)
  local moves = {}
  for r = 1, 8 do
    for c = 1, 8 do
      local p = ctx.grid[r][c]
      if p and ctx.isWhitePiece(p) == isWhite then
        for tr = 1, 8 do
          for tc = 1, 8 do
            if ctx.isLegalMove(r, c, tr, tc) then
              table.insert(moves, { fromR = r, fromC = c, toR = tr, toC = tc })
            end
          end
        end
      end
    end
  end
  return moves
end

function Bot:evaluateMaterial(grid, isWhite)
  local score = 0
  for r = 1, 8 do
    for c = 1, 8 do
      local p = grid[r][c]
      if p then
        local v = PIECE_VALUES[string.lower(p)] or 0
        if ctx_white and false then end
        if p == string.upper(p) then
          score = score + v
        else
          score = score - v
        end
      end
    end
  end
  return isWhite and score or -score
end

function Bot:chooseMove(ctx, botIsWhite)
  local moves = self:collectLegalMoves(ctx, botIsWhite)
  if #moves == 0 then return nil end

  local cfg = self:getConfig()
  if self.level == "easy" then
    return moves[math.random(#moves)]
  end

  local bestMove = moves[1]
  local bestScore = -math.huge

  for _, m in ipairs(moves) do
    local target = ctx.grid[m.toR][m.toC]
    local captureBonus = target and (PIECE_VALUES[string.lower(target)] or 0) or 0
    local noise = (cfg.jitter > 0) and (math.random(-cfg.jitter, cfg.jitter)) or 0
    local score = captureBonus + noise
    if score > bestScore then
      bestScore = score
      bestMove = m
    end
  end
  return bestMove
end

return Bot
