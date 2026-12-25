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

local PST = {
  p = {
    { 0,  0,  0,  0,  0,  0,  0,  0},
    {50, 50, 50, 50, 50, 50, 50, 50},
    {10, 10, 20, 30, 30, 20, 10, 10},
    { 5,  5, 10, 25, 25, 10,  5,  5},
    { 0,  0,  0, 20, 20,  0,  0,  0},
    { 5, -5,-10,  0,  0,-10, -5,  5},
    { 5, 10, 10,-20,-20, 10, 10,  5},
    { 0,  0,  0,  0,  0,  0,  0,  0},
  },
  n = {
    {-50,-40,-30,-30,-30,-30,-40,-50},
    {-40,-20,  0,  0,  0,  0,-20,-40},
    {-30,  0, 10, 15, 15, 10,  0,-30},
    {-30,  5, 15, 20, 20, 15,  5,-30},
    {-30,  0, 15, 20, 20, 15,  0,-30},
    {-30,  5, 10, 15, 15, 10,  5,-30},
    {-40,-20,  0,  5,  5,  0,-20,-40},
    {-50,-40,-30,-30,-30,-30,-40,-50},
  },
  b = {
    {-20,-10,-10,-10,-10,-10,-10,-20},
    {-10,  0,  0,  0,  0,  0,  0,-10},
    {-10,  0,  5, 10, 10,  5,  0,-10},
    {-10,  5,  5, 10, 10,  5,  5,-10},
    {-10,  0, 10, 10, 10, 10,  0,-10},
    {-10, 10, 10, 10, 10, 10, 10,-10},
    {-10,  5,  0,  0,  0,  0,  5,-10},
    {-20,-10,-10,-10,-10,-10,-10,-20},
  },
  r = {
    {  0,  0,  0,  0,  0,  0,  0,  0},
    {  5, 10, 10, 10, 10, 10, 10,  5},
    { -5,  0,  0,  0,  0,  0,  0, -5},
    { -5,  0,  0,  0,  0,  0,  0, -5},
    { -5,  0,  0,  0,  0,  0,  0, -5},
    { -5,  0,  0,  0,  0,  0,  0, -5},
    { -5,  0,  0,  0,  0,  0,  0, -5},
    {  0,  0,  0,  5,  5,  0,  0,  0},
  },
  q = {
    {-20,-10,-10, -5, -5,-10,-10,-20},
    {-10,  0,  0,  0,  0,  0,  0,-10},
    {-10,  0,  5,  5,  5,  5,  0,-10},
    { -5,  0,  5,  5,  5,  5,  0, -5},
    {  0,  0,  5,  5,  5,  5,  0, -5},
    {-10,  5,  5,  5,  5,  5,  0,-10},
    {-10,  0,  5,  0,  0,  0,  0,-10},
    {-20,-10,-10, -5, -5,-10,-10,-20},
  },
  k = {
    {-30,-40,-40,-50,-50,-40,-40,-30},
    {-30,-40,-40,-50,-50,-40,-40,-30},
    {-30,-40,-40,-50,-50,-40,-40,-30},
    {-30,-40,-40,-50,-50,-40,-40,-30},
    {-20,-30,-30,-40,-40,-30,-30,-20},
    {-10,-20,-20,-20,-20,-20,-20,-10},
    { 20, 20,  0,  0,  0,  0, 20, 20},
    { 20, 30, 10,  0,  0, 10, 30, 20},
  },
}

local function getPstBonus(kind, r, c, isWhite)
  local tableForKind = PST[kind]
  if not tableForKind then return 0 end
  local row = isWhite and r or (9 - r)
  return (tableForKind[row] and tableForKind[row][c]) or 0
end

function Bot:evaluateBoard(grid, botIsWhite)
  local score = 0
  for r = 1, 8 do
    for c = 1, 8 do
      local p = grid[r][c]
      if p then
        local isWhite = (p == string.upper(p))
        local kind = string.lower(p)
        local val = (PIECE_VALUES[kind] or 0) + getPstBonus(kind, r, c, isWhite)
        if isWhite then
          score = score + val
        else
          score = score - val
        end
      end
    end
  end
  return botIsWhite and score or -score
end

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

local function cloneGrid(grid)
  local copy = {}
  for r = 1, 8 do
    copy[r] = {}
    for c = 1, 8 do
      copy[r][c] = grid[r][c]
    end
  end
  return copy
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
    local sim = cloneGrid(ctx.grid)
    local moving = sim[m.fromR][m.fromC]
    sim[m.toR][m.toC] = moving
    sim[m.fromR][m.fromC] = nil

    if moving == "P" and m.toR == 1 then sim[m.toR][m.toC] = "Q" end
    if moving == "p" and m.toR == 8 then sim[m.toR][m.toC] = "q" end

    local noise = (cfg.jitter > 0) and math.random(-cfg.jitter, cfg.jitter) or 0
    local score = self:evaluateBoard(sim, botIsWhite) + noise

    if score > bestScore then
      bestScore = score
      bestMove = m
    end
  end
  return bestMove
end

return Bot
