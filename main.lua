local Board = require("board")

local chessBoard
local drawX, drawY = 0, 0

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")

  chessBoard = Board.new("assets/board.png", 640, 640)
  local w, h = chessBoard:getDrawSize()
  drawX = math.floor((640 - w) / 2)
  drawY = math.floor((640 - h) / 2)
end

function love.draw()
  if chessBoard then
    chessBoard:draw(drawX, drawY)
  end
end
