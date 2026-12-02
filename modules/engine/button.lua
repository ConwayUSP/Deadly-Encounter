----------------------------------------
-- Classe Button
----------------------------------------

require("modules.utils")

Button = {}
Button.__index = Button



function Button.new(text, x, y, width, height, action)
    local btn = setmetatable({}, Button)

    btn.x = x
    btn.y = y
    btn.width = width
    btn.height = height
    btn.action = action
    btn.text = text

    return btn
end

function Button.with_bg_img(text, x, y, width, height, img, action)
    local btn = Button.new(text, x, y, width, height, action)
    btn.bg_img = img
    return btn
end

function Button:is_clicked(x, y)
    return isPointInRect(x, y, self.x, self.y, self.width, self.height)
end

function Button:update(dt)

end

function Button:draw()
    if self.bg_img ~= nil then
        love.graphics.draw(self.bg_img, self.x, self.y, 0, self.width / self.bg_img:getWidth(),
            self.height / self.bg_img:getHeight())
    else
        love.graphics.rectangle("fill", self.x, self.y, self.width, self.height)
    end
    if self.text ~= nil then
        self.text:draw()
    end
end
