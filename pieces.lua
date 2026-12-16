local Pieces = {}
Pieces.__index = Pieces

local ORDER = {"p", "n", "r", "b", "k", "q"}

local function loadSheet(path)
  if not path or not love.filesystem.getInfo(path) then
    return nil
  end

  local image = love.graphics.newImage(path)
  local imgW, imgH = image:getDimensions()
  local cellW = imgW / #ORDER
  local quads = {}

  for i, code in ipairs(ORDER) do
    local x = (i - 1) * cellW
    quads[code] = love.graphics.newQuad(x, 0, cellW, imgH, imgW, imgH)
  end

  return {
    image = image,
    quads = quads,
    cellW = cellW,
    cellH = imgH
  }
end

function Pieces.new(whitePath, blackPath)
  local self = {
    white = loadSheet(whitePath),
    black = loadSheet(blackPath)
  }
  setmetatable(self, Pieces)
  return self
end

function Pieces:draw(code, x, y, targetW, targetH, heightMult)
  if not code then return end

  local isWhite = (code == string.upper(code))
  local kind = string.lower(code)
  local sheet = isWhite and self.white or self.black

  if not sheet or not sheet.quads[kind] then return end

  heightMult = heightMult or 1.35
  local maxW = targetW
  local maxH = targetH * heightMult

  local scale = math.min(maxW / sheet.cellW, maxH / sheet.cellH)
  local drawW = sheet.cellW * scale
  local drawH = sheet.cellH * scale

  local ox = x + (targetW - drawW) * 0.5
  local oy = (y + targetH) - drawH

  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(sheet.image, sheet.quads[kind], ox, oy, 0, scale, scale)
end

return Pieces
