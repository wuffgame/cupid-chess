local Board = require("board")
local Pieces = require("pieces")

local chessBoard
local piecesSet
local drawX, drawY = 0, 0

local startGrid = {
  {"r", "n", "b", "q", "k", "b", "n", "r"},
  {"p", "p", "p", "p", "p", "p", "p", "p"},
  {nil, nil, nil, nil, nil, nil, nil, nil},
  {nil, nil, nil, nil, nil, nil, nil, nil},
  {nil, nil, nil, nil, nil, nil, nil, nil},
  {nil, nil, nil, nil, nil, nil, nil, nil},
  {"P", "P", "P", "P", "P", "P", "P", "P"},
  {"R", "N", "B", "Q", "K", "B", "N", "R"},
}

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")

  local boardGrid = {x = 7, y = 22, w = 96, h = 96}
  chessBoard = Board.new("assets/board.png", 640, 640, boardGrid)
  local w, h = chessBoard:getDrawSize()
  drawX = math.floor((640 - w) / 2)
  drawY = math.floor((640 - h) / 2)

  piecesSet = Pieces.new("assets/WhitePieces.png", "assets/BlackPieces.png")
end

function love.draw()
  if chessBoard then
    chessBoard:draw(drawX, drawY)
  end

  if piecesSet and chessBoard then
    local gx, gy, gw, gh = chessBoard:getGridRect(drawX, drawY)
    local cellW = gw / 8
    local cellH = gh / 8

    for row = 1, 8 do
      for col = 1, 8 do
        local code = startGrid[row][col]
        if code then
          local px = gx + (col - 1) * cellW
          local py = gy + (row - 1) * cellH
          piecesSet:draw(code, px, py, cellW, cellH)
        end
      end
    end
    love.graphics.setColor(1, 0, 0, 1)
    love.graphics.rectangle("line", gx, gy, gw, gh)
    love.graphics.setColor(1, 1, 1, 1)
  end
end
