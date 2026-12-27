local Board = {}
Board.__index = Board

function Board.new(imagePath, maxWidth, maxHeight, grid)
  local self = {
    maxWidth = maxWidth or 640,
    maxHeight = maxHeight or 640,
    image = nil,
    width = 110,
    height = 141,
    scale = 1,
    grid = grid
  }
  setmetatable(self, Board)

  if imagePath and love.filesystem.getInfo(imagePath) then
    self.image = love.graphics.newImage(imagePath)
    self.width = self.image:getWidth()
    self.height = self.image:getHeight()

    local scaleX = self.maxWidth / self.width
    local scaleY = self.maxHeight / self.height
    self.scale = math.min(scaleX, scaleY)
  end

  return self
end

function Board:getDrawSize()
  return self.width * self.scale, self.height * self.scale
end

function Board:draw(x, y)
  x = x or 0
  y = y or 0

  if self.image then
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.image, x, y, 0, self.scale, self.scale)
  else
    local sx = self.maxWidth / self.width
    local sy = self.maxHeight / self.height
    local s = math.min(sx, sy)
    love.graphics.setColor(0.45, 0.58, 0.36)
    love.graphics.rectangle("fill", x, y, self.width * s, self.height * s)
    love.graphics.setColor(1, 1, 1, 1)
  end
end

function Board:getGridRect(drawX, drawY, flipped)
  local g = self.grid
  if not g then
    local w, h = self:getDrawSize()
    return drawX, drawY, w, h
  end

  if flipped then
    local invX = self.width - (g.x + g.w)
    local invY = self.height - (g.y + g.h)
    return
      drawX + invX * self.scale,
      drawY + invY * self.scale,
      g.w * self.scale,
      g.h * self.scale
  end

  return
    drawX + g.x * self.scale,
    drawY + g.y * self.scale,
    g.w * self.scale,
    g.h * self.scale
end

return Board
