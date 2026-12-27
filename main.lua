local Board = require("board")
local Pieces = require("pieces")

local chessBoard
local piecesSet
local executeMove
local tryExecute
local drawX, drawY = 0, 0

local Bot = require("bot")
local blackBot = Bot.new("extreme")
local botEnabled = true

local gameState = "menu"
local playerSide = "white"
local botSide = "black"

local MENU_LEVELS = {"easy", "medium", "hard", "extreme"}
local MENU_TIMES = {1, 3, 5, 10}
local selectedLevelIdx = 2
local selectedTimeIdx = 3
local selectedColor = "white"

local selected = nil
local turn = "white"

local premove = nil

local legalMoves = {}
local highlighted = {}
local arrows = {}
local rightDragStart = nil

local clocks = {
  white = 300,
  black = 300,
}
local clockStarted = false

local captured = {
  white = {},
  black = {},
}

local PIECE_VALUES = {p = 1, n = 3, b = 3, r = 5, q = 9}

local function startNewGame()
  local level = MENU_LEVELS[selectedLevelIdx] or "medium"
  local mins = MENU_TIMES[selectedTimeIdx] or 5

  playerSide = selectedColor
  botSide = (playerSide == "white") and "black" or "white"
  botEnabled = true

  blackBot:setLevel(level)
  blackBot.timer = 0

  grid = {
    {"r", "n", "b", "q", "k", "b", "n", "r"},
    {"p", "p", "p", "p", "p", "p", "p", "p"},
    {nil, nil, nil, nil, nil, nil, nil, nil},
    {nil, nil, nil, nil, nil, nil, nil, nil},
    {nil, nil, nil, nil, nil, nil, nil, nil},
    {nil, nil, nil, nil, nil, nil, nil, nil},
    {"P", "P", "P", "P", "P", "P", "P", "P"},
    {"R", "N", "B", "Q", "K", "B", "N", "R"},
  }

  castlingRights = {
    wKing = true, wRookA = true, wRookH = true, bKing = true, bRookA = true, bRookH = true,
  }
  enPassant = nil
  selected = nil
  premove = nil
  legalMoves = {}
  highlighted = {}
  arrows = {}
  promotion = nil
  gameOver = false
  gameResult = ""

  clocks.white = mins * 60
  clocks.black = mins * 60
  clockStarted = false
  captured.white = {}
  captured.black = {}
  turn = "white"
  gameState = "playing"
end

local function getMenuLayout()
  local panelW, panelH = 440, 340
  local px = (640 - panelW) * 0.5
  local py = (640 - panelH) * 0.5
  return px, py, panelW, panelH
end

local function drawButton(x, y, w, h, label, active, disabled)
  if disabled then
    love.graphics.setColor(0.12, 0.13, 0.15, 0.75)
    love.graphics.rectangle("fill", x, y, w, h, 6, 6)
    love.graphics.setColor(0.32, 0.34, 0.38, 0.7)
    love.graphics.rectangle("line", x, y, w, h, 6, 6)
    love.graphics.setColor(0.50, 0.52, 0.56, 0.85)
    love.graphics.printf(label, x, y + (h - 14) * 0.5, w, "center")
    return
  end

  love.graphics.setColor(active and 0.30 or 0.18, active and 0.62 or 0.19, active and 0.34 or 0.23, 0.96)
  love.graphics.rectangle("fill", x, y, w, h, 6, 6)
  love.graphics.setColor(active and 0.75 or 0.45, active and 0.95 or 0.48, active and 0.75 or 0.52, 0.9)
  love.graphics.rectangle("line", x, y, w, h, 6, 6)
  love.graphics.setColor(0.96, 0.97, 0.98, 1)
  love.graphics.printf(label, x, y + (h - 14) * 0.5, w, "center")
end

local function drawMenu()
  love.graphics.setColor(0.06, 0.07, 0.09, 0.92)
  love.graphics.rectangle("fill", 0, 0, 640, 640)

  local px, py, pw, ph = getMenuLayout()
  love.graphics.setColor(0.13, 0.14, 0.17, 0.98)
  love.graphics.rectangle("fill", px, py, pw, ph, 10, 10)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.printf("NEW GAME", px, py + 18, pw, "center")

  love.graphics.print("Bot level:", px + 24, py + 58)
  local bw = (pw - 48 - 24) / 4
  for i, lvl in ipairs(MENU_LEVELS) do
    local bx = px + 24 + (i - 1) * (bw + 8)
    drawButton(bx, py + 82, bw, 36, lvl, i == selectedLevelIdx)
  end

  love.graphics.print("Time (min):", px + 24, py + 134)
  for i, mins in ipairs(MENU_TIMES) do
    local bx = px + 24 + (i - 1) * (bw + 8)
    drawButton(bx, py + 158, bw, 36, mins .. "m", i == selectedTimeIdx)
  end

  love.graphics.print("Your side:", px + 24, py + 210)
  local cw = (pw - 48 - 12) / 2
  local allowBlack = false
  drawButton(px + 24, py + 234, cw, 38, "White", selectedColor == "white", false)
  drawButton(px + 24 + cw + 12, py + 234, cw, 38, "Black (WIP)", selectedColor == "black", not allowBlack)

  drawButton(px + 24, py + 286, pw - 48, 40, "START GAME", true)
end

local function formatClock(seconds)
  seconds = math.max(0, math.ceil(seconds))
  local m = math.floor(seconds / 60)
  local s = seconds % 60
  return string.format("%d:%02d", m, s)
end

local grid = {
  {"r", "n", "b", "q", "k", "b", "n", "r"},
  {"p", "p", "p", "p", "p", "p", "p", "p"},
  {nil, nil, nil, nil, nil, nil, nil, nil},
  {nil, nil, nil, nil, nil, nil, nil, nil},
  {nil, nil, nil, nil, nil, nil, nil, nil},
  {nil, nil, nil, nil, nil, nil, nil, nil},
  {"P", "P", "P", "P", "P", "P", "P", "P"},
  {"R", "N", "B", "Q", "K", "B", "N", "R"},
}

local promotion = nil
local PROMO_CHOICES = {"q", "r", "b", "n"}

local function getPromotionRect()
  local gx, gy, gw, gh = chessBoard:getGridRect(drawX, drawY)
  local cellW = gw / 8
  local cellH = gh / 8
  local boxW = cellW * 4 + 24
  local boxH = cellH * 1.6 + 20
  local bx = gx + (gw - boxW) * 0.5
  local by = gy + (gh - boxH) * 0.5
  return bx, by, boxW, boxH, cellW, cellH
end

local castlingRights = {
  wKing = true, wRookA = true, wRookH = true, bKing = true, bRookA = true, bRookH = true,
}

local enPassant = nil

local function isSquareAttacked(row, col, byWhite)
  local pawnDir = byWhite and 1 or -1
  local pawnCode = byWhite and "P" or "p"
  for _, dc in ipairs({-1, 1}) do
    local r, c = row + pawnDir, col + dc
    if r >= 1 and r <= 8 and c >= 1 and c <= 8 and grid[r][c] == pawnCode then
      return true
    end
  end

  local knightCode = byWhite and "N" or "n"
  local jumps = {
    {-2, -1}, {-2, 1}, {-1, -2}, {-1, 2}, {1, -2}, {1, 2}, {2, -1}, {2, 1},
  }
  for _, d in ipairs(jumps) do
    local r, c = row + d[1], col + d[2]
    if r >= 1 and r <= 8 and c >= 1 and c <= 8 and grid[r][c] == knightCode then
      return true
    end
  end

  local kingCode = byWhite and "K" or "k"
  for dr = -1, 1 do
    for dc = -1, 1 do
      if dr ~= 0 or dc ~= 0 then
        local r, c = row + dr, col + dc
        if r >= 1 and r <= 8 and c >= 1 and c<= 8 and grid[r][c] == kingCode then
          return true
        end
      end
    end
  end

  local rookCode = byWhite and "R" or "r"
  local queenCode = byWhite and "Q" or "q"
  local straightDirs = {{-1, 0}, {1, 0}, {0, -1}, {0, 1}}
  for _, d in ipairs(straightDirs) do
    local r, c = row + d[1], col + d[2]
    while r >= 1 and r <= 8 and c >= 1 and c <= 8 do
      local p = grid[r][c]
      if p then
        if p == rookCode or p == queenCode then
          return true
        end
        break
      end
      r, c = r + d[1], c + d[2]
    end
  end

  local bishopCode = byWhite and "B" or "b"
  local diagDirs = {{-1, -1}, {-1, 1}, {1, -1}, {1, 1}}
  for _, d in pairs(diagDirs) do
    local r, c = row + d[1], col + d[2]
    while r >= 1 and r <= 8 and c >= 1 and c <= 8 do
      local p =grid[r][c]
      if p then
        if p == bishopCode or p == queenCode then
          return true
        end
        break
      end
      r, c = r + d[1], c + d[2]
    end
  end
  return false
end

local function isWhitePiece(code)
  return code ~= nil and code == string.upper(code)
end

local function isBlackPiece(code)
  return code ~= nil and code == string.lower(code)
end

local function isEnemyPiece(pieceA, pieceB)
  if not pieceA or not pieceB then return false end
  return isWhitePiece(pieceA) ~= isWhitePiece(pieceB)
end

local function isOwnPawn(code, currentTurn)
  if not code then return false end
  if currentTurn == "white" then
    return isWhitePiece(code)
  else
    return isBlackPiece(code)
  end
end

local function getMaterialAdvantage(forWhite)
    local wSum, bSum = 0, 0
  for r = 1, 8 do
    for c = 1, 8 do
      local code = grid[r][c]
      if code then
        local val = PIECE_VALUES[string.lower(code)] or 0
        if isWhitePiece(code) then wSum = wSum + val else bSum = bSum + val end
      end
    end
  end
  local diff = forWhite and (wSum - bSum) or (bSum - wSum)
  return diff > 0 and ("+" .. diff) or nil
end

local function isBoardFlipped()
  return playerSide == "black"
end

local function viewToGrid(row, col)
  if not isBoardFlipped() then return row, col end
  return 9 - row, 9 - col
end

local function gridToView(row, col)
  if not isBoardFlipped() then return row, col end
  return 9 - row, 9 - col
end

local function screenToCell(mx, my)
  if not chessBoard then return nil end

  local gx, gy, gw, gh = chessBoard:getGridRect(drawX, drawY)
  if mx < gx or mx >= gx + gw or my < gy or my >= gy + gh then
    return nil
  end

  local cellW = gw / 8
  local cellH = gh / 8

  local vCol = math.floor((mx - gx) / cellW) + 1
  local vRow = math.floor((my - gy) / cellH) + 1

  if vRow >= 1 and vRow <= 8 and vCol >= 1 and vCol <= 8 then
    return viewToGrid(vRow, vCol)
  end

  return nil
end

local function isPathClear(fromRow, fromCol, toRow, toCol)
  local stepRow = 0
  if toRow > fromRow then stepRow = 1 elseif toRow < fromRow then stepRow = -1 end

  local stepCol = 0
  if toCol > fromCol then stepCol = 1 elseif toCol < fromCol then stepCol = -1 end

  local r = fromRow + stepRow
  local c = fromCol + stepCol

  while r ~= toRow or c ~= toCol do
    if grid[r][c] ~= nil then
      return false
    end
    r = r + stepRow
    c = c + stepCol
  end
  return true
end

local function canPawnMove(fromRow, fromCol, toRow, toCol)
  local pawn = grid[fromRow][fromCol]
  if not pawn then return false end

  local white = isWhitePiece(pawn)
  local dir = white and -1 or 1
  local startRow = white and 7 or 2

  local dRow = toRow - fromRow
  local dCol = toCol - fromCol
  local target = grid[toRow][toCol]

  -- move 1 field
  if dCol == 0 and dRow == dir and target == nil then
    return true
  end

  -- move 2 fields
  if dCol == 0 and fromRow == startRow and dRow == dir * 2 and target == nil then
    if grid[fromRow + dir][fromCol] == nil then
      return true
    end
  end

  -- en passant
  if enPassant and toRow == enPassant.targetRow and toCol == enPassant.targetCol then
    if math.abs(dCol) == 1 and dRow == dir and target == nil then
      local victim = grid[enPassant.victimRow][enPassant.victimCol]
      if victim and isEnemyPiece(pawn, victim) then
        return true
      end
    end
  end

  -- capture
  if math.abs(dCol) == 1 and dRow == dir and target ~= nil then
    if white and isBlackPiece(target) then
      return true
    elseif (not white) and isWhitePiece(target) then
      return true
    end
  end
  return false
end

local function canKnightMove(fromRow, fromCol, toRow, toCol)
  local piece = grid[fromRow][fromCol]
  local target = grid[toRow][toCol]
  if target ~= nil and not isEnemyPiece(piece, target) then
    return false
  end

  local absR = math.abs(toRow - fromRow)
  local absC = math.abs(toCol - fromCol)

  return (absR == 2 and absC == 1) or (absR == 1 and absC == 2)
end

local function canBishopMove(fromRow, fromCol, toRow, toCol)
  local piece = grid[fromRow][fromCol]
  local target = grid[toRow][toCol]
  if target ~= nil and not isEnemyPiece(piece, target) then
    return false
  end

  local absR = math.abs(toRow - fromRow)
  local absC = math.abs(toCol - fromCol)

  if absR == 0 or absR ~= absC then
    return false
  end
  return isPathClear(fromRow, fromCol, toRow, toCol)
end

local function canRookMove(fromRow, fromCol, toRow, toCol)
  local piece = grid[fromRow][fromCol]
  local target = grid[toRow][toCol]
  if target ~= nil and not isEnemyPiece(piece, target) then
    return false
  end

  local dRow = toRow - fromRow
  local dCol = toCol - fromCol

  if (dRow == 0 and dCol == 0) or (dRow ~= 0 and dCol ~= 0) then
    return false
  end

  return isPathClear(fromRow, fromCol, toRow, toCol)
end

local function canQueenMove(fromRow, fromCol, toRow, toCol)
  local piece = grid[fromRow][fromCol]
  local target = grid[toRow][toCol]
  if target ~= nil and not isEnemyPiece(piece, target) then
    return false
  end

  local dRow = toRow - fromRow
  local dCol = toCol - fromCol
  local absR = math.abs(dRow)
  local absC = math.abs(dCol)

  local isStraight = (dRow == 0 and dCol ~= 0) or (dCol == 0 and dRow ~= 0)
  local isDiagonal = (absR > 0 and absR == absC)

  if not isStraight and not isDiagonal then
    return false
  end
  return isPathClear(fromRow, fromCol, toRow, toCol)
end

local function canCastle(fromRow, fromCol, toRow, toCol)
  local king = grid[fromRow][fromCol]
  if king ~= "K" and king ~= "k" then return false end
  if fromRow ~= toRow or fromCol ~= 5 then return false end
  if toRow ~= (king == "K" and 8 or 1) then return false end
  if toCol ~= 7 and toCol ~= 3 then return false end

  local white = (king == "K")
  local kingRight = white and castlingRights.wKing or castlingRights.bKing
  if not kingRight then return false end

  if isSquareAttacked(fromRow, fromCol, not white) then
    return false
  end

  if toCol == 7 then
    local rookRight = white and castlingRights.wRookH or castlingRights.bRookH
    local rook = grid[fromRow][8]
    if not rookRight or rook ~= (white and "R" or "r") then return false end
    if grid[fromRow][6] ~= nil or grid[fromRow][7] ~= nil then return false end
    if isSquareAttacked(fromRow, 6, not white) or isSquareAttacked(fromRow, 7, not white) then return false end
    return true
  else
    local rookRight = white and castlingRights.wRookA or castlingRights.bRookA
    local rook = grid[fromRow][1]
    if not rookRight or rook ~= (white and "R" or "r") then return false end
    if grid[fromRow][2] ~= nil or grid[fromRow][3] ~= nil or grid[fromRow][4] ~= nil then return false end
    if isSquareAttacked(fromRow, 4, not white) or isSquareAttacked(fromRow, 3, not white) then return false end
    return true
  end
end

local function canKingMove(fromRow, fromCol, toRow, toCol)
  if canCastle(fromRow, fromCol, toRow, toCol) then return true end

  local piece = grid[fromRow][fromCol]
  local target = grid[toRow][toCol]
  if target ~= nil and not isEnemyPiece(piece, target) then
    return false
  end

  local absR = math.abs(toRow - fromRow)
  local absC = math.abs(toCol - fromCol)

  return math.max(absR, absC) == 1
end

local function canMove(fromRow, fromCol, toRow, toCol)
  if fromRow == toRow and fromCol == toCol then
    return false
  end

  local piece = grid[fromRow][fromCol]
  if not piece then return false end

  local kind = string.lower(piece)
  if kind == "p" then
    return canPawnMove(fromRow, fromCol, toRow, toCol)
  elseif kind == "n" then
    return canKnightMove(fromRow, fromCol, toRow, toCol)
  elseif kind == "b" then
    return canBishopMove(fromRow, fromCol, toRow, toCol)
  elseif kind == "r" then
    return canRookMove(fromRow, fromCol, toRow, toCol)
  elseif kind == "q" then
    return canQueenMove(fromRow, fromCol, toRow, toCol)
  elseif kind == "k" then
    return canKingMove(fromRow, fromCol, toRow, toCol)
  end
  return false
end

local gameOver = false
local gameResult = ""

local function findKing(isWhite)
  local target = isWhite and "K" or "k"
  for r = 1, 8 do
    for c = 1, 8 do
      if grid[r][c] == target then
        return r, c
      end
    end
  end
  return nil, nil
end

local function isKingInCheck(isWhite)
  local kr, kc = findKing(isWhite)
  if not kr then return false end
  return isSquareAttacked(kr, kc, not isWhite)
end

local function isLegalMove(fromR, fromC, toR, toC)
  local piece = grid[fromR][fromC]
  if not piece then return false end
  if not canMove(fromR, fromC, toR, toC) then return false end

  local white = isWhitePiece(piece)
  local kind = string.lower(piece)

  local savedTarget = grid[toR][toC]
  local epVictim = nil
  local epR, epC = nil, nil

  if kind == "p" and enPassant and toR == enPassant.targetRow and toC == enPassant.targetCol and savedTarget == nil then
    epR, epC = enPassant.victimRow, enPassant.victimCol
    epVictim = grid[epR][epC]
    grid[epR][epC] = nil
  end

  grid[toR][toC] = piece
  grid[fromR][fromC] = nil

  local inCheck = isKingInCheck(white)

  grid[fromR][fromC] = piece
  grid[toR][toC] = savedTarget
  if epR then
    grid[epR][epC] = epVictim
  end
  return not inCheck
end

local function hasAnyLegalMove(isWhite)
  for r = 1, 8 do
    for c = 1, 8 do
      local p = grid[r][c]
      if p and isWhitePiece(p) == isWhite then
        for tr = 1, 8 do
          for tc = 1, 8 do
            if isLegalMove(r, c, tr, tc) then
              return true
            end
          end
        end
      end
    end
  end
  return false
end

local function checkGameState()
  local whiteToMove = (turn == "white")
  if not hasAnyLegalMove(whiteToMove) then
    gameOver = true
    if isKingInCheck(whiteToMove) then
      local winner = whiteToMove and "Black" or "White"
      gameResult = "Checkmate! " .. winner .. " wins"
    else
      gameResult = "Stalemate! Draw"
    end
  end
end

local function updateLegalMoves()
  legalMoves = {}
  if not selected then return end

  local sr, sc = selected.row, selected.col
  local moving = grid[sr][sc]
  if not moving then return end

  for r = 1, 8 do
    for c = 1, 8 do
      if isLegalMove(sr,sc, r, c) then
        local isEp = (string.lower(moving) == "p" and enPassant and r == enPassant.targetRow and c == enPassant.targetCol and grid[r][c] == nil)
        local isCapture = (grid[r][c] ~= nil) or isEp
        table.insert(legalMoves, {row = r, col = c, isCapture = isCapture})
      end
    end
  end
end

local function toggleHighlight(row, col)
  local key = row .. "," .. col
  if highlighted[key] then
    highlighted[key] = nil
  else
    highlighted[key] = true
  end
end

local function toggleArrow(fromR, fromC, toR, toC)
  for i, a in ipairs(arrows) do
    if a.fromR == fromR and a.fromC == fromC and a.toR == toR and a.toC == toC then
      table.remove(arrows, i)
      return
    end
  end
  table.insert(arrows, {fromR = fromR, fromC = fromC, toR = toR, toC = toC})
end

local function drawArrow(x1, y1, x2, y2, cellW)
  local dx = x2 - x1
  local dy = y2 - y1
  local len = math.sqrt(dx * dx + dy * dy)
  if len < 1 then return end

  local ux, uy = dx / len, dy / len
  local headLen = cellW * 0.34
  local headW = cellW * 0.24
  local lineEndX = x2 - ux * (headLen * 0.7)
  local lineEndY = y2 - uy * (headLen * 0.7)

  love.graphics.setColor(0.96, 0.65, 0.14, 0.8)
  love.graphics.setLineWidth(cellW * 0.16)
  love.graphics.line(x1, y1, lineEndX, lineEndY)

  local px, py = -uy, ux
  local p1x = x2 - ux * headLen + px * headW
  local p1y = y2 - uy * headLen + py * headW
  local p2x = x2 - ux * headLen - px * headW
  local p2y = y2 - uy * headLen - py * headW
  love.graphics.polygon("fill", x2, y2, p1x, p1y, p2x, p2y)

  love.graphics.setLineWidth(1)
  love.graphics.setColor(1, 1, 1, 1)
end

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")

  local boardGrid = {x = 7, y = 20, w = 128, h = 96}
  chessBoard = Board.new("assets/board.png", 640, 640, boardGrid)
  local w, h = chessBoard:getDrawSize()
  drawX = math.floor((640 - w) / 2)
  drawY = math.floor((640 - h) / 2)

  piecesSet = Pieces.new("assets/WhitePieces.png", "assets/BlackPieces.png")
end

local function executeMove(fromR, fromC, toR, toC, autoQueen)
  local moving = grid[fromR][fromC]
  if not moving then return false end
  local kind = string.lower(moving)

  if kind == "p" and enPassant and toR == enPassant.targetRow and toC == enPassant.targetCol and grid[toR][toC] == nil then
    local victim = grid[enPassant.victimRow][enPassant.victimCol]
    if victim then
      local victimColor = isWhitePiece(victim) and "white" or "black"
      table.insert(captured[victimColor], victim)
    end
    grid[enPassant.victimRow][enPassant.victimCol] = nil
  end

  if kind == "k" and fromC == 5 and math.abs(toC - fromC) == 2 then
    if toC == 7 then
      grid[toR][6] = grid[toR][8]
      grid[toR][8] = nil
    elseif toC == 3 then
      grid[toR][4] = grid[toR][1]
      grid[toR][1] = nil
    end
  end

  local targetPiece = grid[toR][toC]
  if targetPiece then
    local targetColor = isWhitePiece(targetPiece) and "white" or "black"
    table.insert(captured[targetColor], targetPiece)
  end

  clockStarted = true

  grid[toR][toC] = moving
  grid[fromR][fromC] = nil

  if moving == "K" then castlingRights.wKing = false
  elseif moving == "k" then castlingRights.bKing = false
  elseif moving == "R" and fromR == 8 and fromC == 1 then castlingRights.wRookA = false
  elseif moving == "R" and fromR == 8 and fromC == 8 then castlingRights.wRookH = false
  elseif moving == "r" and fromR == 1 and fromC == 1 then castlingRights.bRookA = false
  elseif moving == "r" and fromR == 1 and fromC == 8 then castlingRights.bRookH = false
  end

  if toR == 8 and toC == 1 then castlingRights.wRookA = false end
  if toR == 8 and toC == 8 then castlingRights.wRookH = false end
  if toR == 1 and toC == 1 then castlingRights.bRookA = false end
  if toR == 1 and toC == 8 then castlingRights.bRookH = false end

  if kind == "p" and math.abs(toR - fromR) == 2 then
    enPassant = {
      targetRow = (toR + fromR) / 2,
      targetCol = toC,
      victimRow = toR,
      victimCol = toC,
    }
  else
    enPassant = nil
  end

  selected = nil
  legalMoves = {}

  if (moving == "P" and toR == 1) or (moving == "p" and toR == 8) then
    if autoQueen then
      grid[toR][toC] = (moving == "P") and "Q" or "q"
      turn = (turn == "white") and "black" or "white"
      checkGameState()
    else
      promotion = {row = toR, col = toC, white = (moving == "P")}
    end
  else
    turn = (turn == "white") and "black" or "white"
    checkGameState()
  end
  return true
end

local function tryExecute()
  if not premove or gameOver or promotion then return end
  if botEnabled and turn == botSide then return end

  local p = premove
  local piece = grid[p.fromR][p.fromC]
  if not piece then
    premove = nil
    return
  end

  local pieceSide = isWhitePiece(piece) and "white" or "black"
  if botEnabled and pieceSide == botSide then
    premove = nil
    return
  end

  if isOwnPawn(piece, turn) and isLegalMove(p.fromR, p.fromC, p.toR, p.toC) then
    premove = nil
    executeMove(p.fromR, p.fromC, p.toR, p.toC, true)
  else
    premove = nil
  end
end

local function isBotPiece(code)
  if not botEnabled or not code then return false end
  local side = isWhitePiece(code) and "white" or "black"
  return side == botSide
end

function love.mousepressed(x, y, button)
  if gameState == "menu" then
    if button ~= 1 then return end
    local px, py, pw = getMenuLayout()
    local bw = (pw - 48 - 24) / 4

    for i = 1, #MENU_LEVELS do
      local bx = px + 24 + (i - 1) * (bw + 8)
      if x >= bx and x <= bx + bw and y >= py + 82 and y <= py + 118 then
        selectedLevelIdx = i
        return
      end
    end

    for i = 1, #MENU_TIMES do
      local bx = px + 24 + (i - 1) * (bw + 8)
      if x >= bx and x <= bx + bw and y >= py + 158 and y <= py + 194 then
        selectedTimeIdx = i
        return
      end
    end

    local cw = (pw - 48 - 12) / 2
    if y >= py + 234 and y <= py + 272 then
      if x >= px + 24 and x <= px + 24 + cw then
        selectedColor = "white"
        return
      end
      if x >= px + 24 + cw + 12 and x <= px + pw - 24 then
        selectedColor = "white"
        return
      end
    end

    if x >= px + 24 and x <= px + pw - 24 and y >= py + 286 and y <= py + 326 then
      startNewGame()
    end
    return
  end


  if gameOver then return end

  if button == 2 then
    premove = nil
    local row, col = screenToCell(x, y)
    if row then
      rightDragStart = {row = row, col = col}
    end
    return
  end

  if button ~= 1 then return end

  highlighted = {}
  arrows = {}

  if promotion then
    local bx, by, boxW, boxH, cellW, cellH = getPromotionRect()
    local startX = bx + 12
    local startY = by + 10
    for i, kind in ipairs(PROMO_CHOICES) do
      local rx = startX + (i - 1) * cellW
      local ry = startY
      if x >= rx and x < rx + cellW and y >= ry and y < ry + (boxH - 20) then
        local newCode = promotion.white and string.upper(kind) or kind
        grid[promotion.row][promotion.col] = newCode
        promotion = nil
        turn = (turn == "white") and "black" or "white"
        checkGameState()
        tryExecute()
        return
      end
    end
    return
  end

  local row, col = screenToCell(x, y)
  if not row then
    selected = nil
    legalMoves = {}
    return
  end

  local clickedCode = grid[row][col]
  local isBotTurn = botEnabled and (turn == botSide)
  local isCurrentTurnPiece = (not isBotTurn) and isOwnPawn(clickedCode, turn)
  local isHumanPiece = clickedCode ~= nil and (not isBotPiece(clickedCode))

  if selected then
    local selCode = grid[selected.row][selected.col]
    if not selCode or isBotPiece(selCode) then
      selected = nil
      legalMoves = {}
      return
    end

    if selected.row == row and selected.col == col then
      selected = nil
      legalMoves = {}
      premove = nil
      return
    end

    if isBotTurn then
      if isHumanPiece then
        selected = {row = row, col = col}
        legalMoves = {}
        return
      end

      premove = {fromR = selected.row, fromC = selected.col, toR = row, toC = col}
      selected = nil
      legalMoves = {}
      return
    end

    if isCurrentTurnPiece then
      selected = {row = row, col = col}
      updateLegalMoves()
      return
    end

    if isLegalMove(selected.row, selected.col, row, col) then
      executeMove(selected.row, selected.col, row, col, false)
      tryExecute()
    else
      selected = nil
      legalMoves = {}
    end
  else
    if isBotTurn then
      if isHumanPiece then
        selected = {row = row, col = col}
        legalMoves = {}
      end
    elseif isCurrentTurnPiece then
      selected = {row = row, col = col}
      updateLegalMoves()
    end
  end
end

function love.mousereleased(x, y, button)
  if button ~= 2 or not rightDragStart then return end
  local row, col = screenToCell(x, y)
  if row then
    if row == rightDragStart.row and col == rightDragStart.col then
      toggleHighlight(row, col)
    else
      toggleArrow(rightDragStart.row, rightDragStart.col, row, col)
    end
  end
  rightDragStart = nil
end

local function drawPlayerBar(x, y, w, h, side, isActive)
  local isWhite = (side == "white")
  local label = isWhite and "White" or "Black"
  local capturedList = captured[side]
  local adv = getMaterialAdvantage(isWhite)

  love.graphics.setColor(0.14, 0.15, 0.18, 0.95)
  love.graphics.rectangle("fill", x, y, w, h, 5, 5)

  if isActive and not gameOver then
    love.graphics.setColor(0.45, 0.78, 0.35, 0.95)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", x, y, w, h, 5, 5)
    love.graphics.setLineWidth(1)
  end

  love.graphics.setColor(0.92, 0.93, 0.95, 1)
  love.graphics.print(label .. (adv and (" " .. adv) or ""), x + 10, y + 8)

  if piecesSet and #capturedList > 0 then
    local iconSize = h - 8
    local step = iconSize * 0.62
    local startX = x + 95
    for i, code in ipairs(capturedList) do
      local ix = startX + (i - 1) * step
      piecesSet:draw(code, ix, y + 4, iconSize, iconSize, 1.0)
    end
  end

  local clockW = 74
  local cx = x + w - clockW - 8
  local cy = y + 5
  love.graphics.setColor(isActive and 0.95 or 0.25, isActive and 0.95 or 0.26, isActive and 0.95 or 0.30, 1)
  love.graphics.rectangle("fill", cx, cy, clockW, h - 10, 4, 4)
  love.graphics.setColor(isActive and 0.1 or 0.9, isActive and 0.1 or 0.9, isActive and 0.1 or 0.9, 1)
  love.graphics.printf(formatClock(clocks[side]), cx, cy + 4, clockW, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

function love.draw()
  if chessBoard then
    chessBoard:draw(drawX, drawY, isBoardFlipped())
  end

  if piecesSet and chessBoard then
    local gx, gy, gw, gh = chessBoard:getGridRect(drawX, drawY)
    local cellW = gw / 8
    local cellH = gh / 8

    for key in pairs(highlighted) do
      local vr, vc = gridToView(r, c)
      local hx = gx + (vc - 1) * cellW
      local hy = gy + (vr - 1) * cellH
      love.graphics.setColor(0.92, 0.28, 0.25, 0.55)
      love.graphics.rectangle("fill", hx, hy, cellW, cellH)
    end
    love.graphics.setColor(1, 1, 1, 1)

    for _, m in ipairs(legalMoves) do
      local vr, vc = gridToView(m.row, m.col)
      local cx = gx + (vc - 0.5) * cellW
      local cy = gy + (vr - 0.5) * cellH
      love.graphics.setColor(0, 0, 0, 0.28)
      if m.isCapture then
        love.graphics.setLineWidth(cellW * 0.1)
        love.graphics.circle("line", cx, cy, cellW * 0.42)
        love.graphics.setLineWidth(1)
      else
        love.graphics.circle("fill", cx, cy, cellW * 0.16)
      end
    end
    love.graphics.setColor(1, 1, 1, 1)

    if premove then
      love.graphics.setColor(0.95, 0.35, 0.45, 0.45)
      local vfr, vfc = gridToView(premove.fromR, premove.fromC)
      local vtr, vtc = gridToView(premove.toR, premove.toC)
      local fx = gx + (vfc - 1) * cellW
      local fy = gy + (vfr - 1) * cellH
      local tx = gx + (vtc - 1) * cellW
      local ty = gy + (vtr - 1) * cellH
      love.graphics.rectangle("fill", fx, fy, cellW, cellH)
      love.graphics.rectangle("fill", tx, ty, cellW, cellH)
      love.graphics.setColor(1, 1, 1, 1)
    end

    if selected then
      local vsr, vsc = gridToView(selected.row, selected.col)
      local sx = gx + (vsc - 1) * cellW
      local sy = gy + (vsr - 1) * cellH
      love.graphics.setColor(0.2, 0.85, 0.3, 0.4)
      love.graphics.rectangle("fill", sx, sy, cellW, cellH)
      love.graphics.setColor(1, 1, 1, 1)
    end

    if piecesSet then
      for row = 1, 8 do
        for col = 1, 8 do
          local code = grid[row][col]
          if code then
            local vr, vc = gridToView(row, col)
            local px = gx + (vc - 1) * cellW
            local py = gy + (vr - 1) * cellH
            piecesSet:draw(code, px, py, cellW, cellH, 1.35)
          end
        end
      end
    end
    love.graphics.setColor(1, 1, 1, 1)

    for _, a in ipairs(arrows) do
      local vr1, vc1 = gridToView(a.fromR, a.fromC)
      local vr2, vc2 = gridToView(a.toR, a.toC)
      local x1 = gx + (vc1 - 0.5) * cellW
      local y1 = gy + (vr1 - 0.5) * cellH
      local x2 = gx + (vc2 - 0.5) * cellW
      local y2 = gy + (vr2 - 0.5) * cellH
      drawArrow(x1, y1, x2, y2, cellW)
    end

    if chessBoard then
      local bw, bh = chessBoard:getDrawSize()
      local barH = 34
      local topY = math.max(4, drawY - barH - 6)
      local botY = math.min(640 - barH - 4, drawY + bh + 6)

      local topSide = isBoardFlipped() and "white" or "black"
      local botSideBar = isBoardFlipped() and "black" or "white"
      drawPlayerBar(drawX, topY, bw, barH, topSide, turn == topSide)
      drawPlayerBar(drawX, botY, bw, barH, botSideBar, turn == botSideBar)
    end

    if promotion then
      love.graphics.setColor(0, 0, 0, 0.55)
      love.graphics.rectangle("fill", 0, 0, 640, 640)

      local bx, by, boxW, boxH, cellW, cellH = getPromotionRect()
      love.graphics.setColor(0.18, 0.19, 0.22, 0.95)
      love.graphics.rectangle("fill", bx, by, boxW, boxH, 6, 6)
      love.graphics.setColor(0.9, 0.9, 0.9, 0.1)
      love.graphics.rectangle("line", bx, by, boxW, boxH, 6, 6)

      local startX = bx + 12
      local startY = by + 10
      for i, kind in ipairs(PROMO_CHOICES) do
        local code = promotion.white and string.upper(kind) or kind
        local rx = startX + (i - 1) * cellW
        piecesSet:draw(code, rx, startY, cellW, boxH - 20, 1.0)
      end
      love.graphics.setColor(1, 1, 1, 1)
    end

    if gameOver then
      love.graphics.setColor(0, 0, 0, 0.65)
      love.graphics.rectangle("fill", 0, 290, 640, 60)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.printf(gameResult, 0, 312, 640, "center")
    end
    if gameState == "menu" then
      drawMenu()
    end
  end
end

function love.keypressed(key)
  if key == "escape" or key == "r" then
    gameState = "menu"
    selected = nil
    premove = nil
    legalMoves = {}
  end
end

function love.update(dt)
  if gameState ~= "playing" or gameOver or promotion then return end

  if botEnabled and turn == botSide then
    blackBot.timer = blackBot.timer + dt
    if blackBot.timer >= blackBot:getConfig().thinkTime then
      blackBot.timer = 0
      local ctx = {
        grid = grid,
        isWhitePiece = isWhitePiece,
        isLegalMove = isLegalMove,
      }
      local botIsWhite = (botSide == "white")
      local move = blackBot:chooseMove(ctx, botIsWhite)
      if move then
        executeMove(move.fromR, move.fromC, move.toR, move.toC, true)
        tryExecute()
      end
    end
  end

  if not clockStarted then return end

  if turn == "white" then
    clocks.white = clocks.white - dt
    if clocks.white <= 0 then
      clocks.white = 0
      gameOver = true
      gameResult = "Time out!!! Black wins!!!"
    end
  else
    clocks.black = clocks.black - dt
    if clocks.black <= 0 then
      clocks.black = 0
      gameOver = true
      gameResult = "Time out!!! White wins!!!"
    end
  end
end
