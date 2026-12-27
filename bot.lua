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

local function applySimMove(grid, move)
  local copy = cloneGrid(grid)
  local moving = copy[move.fromR][move.fromC]
  copy[move.toR][move.toC] = moving
  copy[move.fromR][move.fromC] = nil

  if moving == "P" and move.toR == 1 then copy[move.toR][move.toC] = "Q" end
  if moving == "p" and move.toR == 8 then copy[move.toR][move.toC] = "q" end

  return copy
end

local function orderMoves(grid, moves)
  table.sort(moves, function(a, b)
    local ta = grid[a.toR][a.toC]
    local tb = grid[b.toR][b.toC]
    local va = ta and (PIECE_VALUES[string.lower(ta)] or 0) or 0
    local vb = tb and (PIECE_VALUES[string.lower(tb)] or 0) or 0
  end)
end

local function minimax(bot, ctx, grid, depth, alpha, beta, maximizing, botIsWhite)
  if depth == 0 then
    return bot:evaluateBoard(grid, botIsWhite)
  end

  local turnIsWhite = maximizing and botIsWhite or (not botIsWhite)

  local simCtx = {
    grid = grid,
    isWhitePiece = ctx.isWhitePiece,
    isLegalMove = function(fr, fc, tr, tc)
      local p = grid[fr][fc]
      if not p or ctx.isWhitePiece(p) ~= turnIsWhite then return false end
      local target = grid[tr][tc]
      if target and ctx.isWhitePiece(target) == turnIsWhite then return false end
      return ctx.isLegalMove(fr, fc, tr, tc)
    end,
  }

  local moves = bot:collectLegalMoves(simCtx, turnIsWhite)
  if #moves == 0 then
    return maximizing and -999999 or 999999
  end

  orderMoves(grid, moves)

  if maximizing then
    local best = -math.huge
    for _, m in ipairs(moves) do
      local nextGrid = applySimMove(grid, m)
      local val = minimax(bot, ctx, nextGrid, depth - 1, alpha, beta, false, botIsWhite)
      if val > best then best = val end
      if best > alpha then alpha = best end
      if beta <= alpha then break end
    end
    return best
  else
    local best = math.huge
    for _, m in ipairs(moves) do
      local nextGrid = applySimMove(grid, m)
      local val = minimax(bot, ctx, nextGrid, depth - 1, alpha, beta, true, botIsWhite)
      if val < best then best = val end
      if best < beta then beta = best end
      if beta <= alpha then break end
    end
    return best
  end
end

function Bot:chooseMove(ctx, botIsWhite)
  local moves = self:collectLegalMoves(ctx, botIsWhite)
  if #moves == 0 then return nil end

  local cfg = self:getConfig()
  if self.level == "easy" then
    return moves[math.random(#moves)]
  end

  orderMoves(ctx.grid, moves)

  local bestMove = moves[1]
  local bestScore = -math.huge
  local alpha = -math.huge
  local beta = math.huge

  for _, m in ipairs(moves) do
    local nextGrid = applySimMove(ctx.grid, m)
    local score = minimax(self, ctx, nextGrid, cfg.depth - 1, alpha, beta, false, botIsWhite)

    if cfg.jitter > 0 then
      score = score + math.random(-cfg.jitter, cfg.jitter)
    end

    if score > bestScore then
      bestScore = score
      bestMove = m
    end
    if bestScore > alpha then
      alpha = bestScore
    end
  end
  return bestMove
end

return Bot
