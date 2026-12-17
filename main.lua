local Board = require("board")
local Pieces = require("pieces")

local chessBoard
local piecesSet
local drawX, drawY = 0, 0

local selected = nil
local turn = "white"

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

local function screenToCell(mx, my)
  if not chessBoard then return nil end

  local gx, gy, gw, gh = chessBoard:getGridRect(drawX, drawY)
  if mx < gx or mx >= gx + gw or my < gy or my >= gy + gh then
    return nil
  end

  local cellW = gw / 8
  local cellH = gh / 8

  local col = math.floor((mx - gx) / cellW) + 1
  local row = math.floor((my - gy) / cellH) + 1

  if row >= 1 and row <= 8 and col >= 1 and col <= 8 then
    return row, col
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

local function canKingMove(fromRow, fromCol, toRow, toCol)
  local piece = grid[fromRow][fromCol]
  local target = grid[toRow][toCol]
  if target ~= nil and not isEnemyPiece(piece, target) then
    return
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

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")

  local boardGrid = {x = 7, y = 20, w = 128, h = 96}
  chessBoard = Board.new("assets/board.png", 640, 640, boardGrid)
  local w, h = chessBoard:getDrawSize()
  drawX = math.floor((640 - w) / 2)
  drawY = math.floor((640 - h) / 2)

  piecesSet = Pieces.new("assets/WhitePieces.png", "assets/BlackPieces.png")
end

function love.mousepressed(x, y, button)
  if button ~= 1 then return end

  local row, col = screenToCell(x, y)
  if not row then
    selected = nil
    return
  end

  local clickedCode = grid[row][col]

  if selected then
    if selected.row == row and selected.col == col then
      selected = nil
      return
    end

    if isOwnPawn(clickedCode, turn) then
      selected = {row = row, col = col}
      return
    end

    if canMove(selected.row, selected.col, row, col) then
      grid[row][col] = grid[selected.row][selected.col]
      grid[selected.row][selected.col] = nil
      selected = nil
      turn = (turn == "white") and "black" or "white"
    else
      selected = nil
    end
  else
    if isOwnPawn(clickedCode, turn) then
      selected = {row = row, col = col}
    end
  end
end

function love.draw()
  if chessBoard then
    chessBoard:draw(drawX, drawY)
  end

  if piecesSet and chessBoard then
    local gx, gy, gw, gh = chessBoard:getGridRect(drawX, drawY)
    local cellW = gw / 8
    local cellH = gh / 8

    if selected then
      local sx = gx + (selected.col - 1) * cellW
      local sy = gy + (selected.row - 1) * cellH
      love.graphics.setColor(0.2, 0.85, 0.3, 0.4)
      love.graphics.rectangle("fill", sx, sy, cellW, cellH)
      love.graphics.setColor(1, 1, 1, 1)
    end

    if piecesSet then
      for row = 1, 8 do
        for col = 1, 8 do
          local code = grid[row][col]
          if code then
            local px = gx + (col - 1) * cellW
            local py = gy + (row - 1) * cellH
            piecesSet:draw(code, px, py, cellW, cellH, 1.35)
          end
        end
      end
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.print("Turn: " .. (turn == "white" and "White" or "Black"), 10, 10)
  end
end
