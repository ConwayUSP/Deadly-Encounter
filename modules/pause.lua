-- Renderiza um botão de pausa dentro da Arena de Batalha e Loja
-- Possui dois modos de tela: "menu" com botões de resumir, encerrar a partida ou abrir o tutorial
-- "tutorial" mostra o tutorial de referência do jogo.
-- "<Esc>" para entrar e sair do menu de pausa
-- Toca a musica do menu principal do jogo de fundo

require("modules.engine.text")
require("modules.engine.button")
require("modules.utils")
local Resolution = require("modules.resolution")

local Pause = {}

Pause.isOpen = false
Pause.view = "menu"  -- "menu" | "tutorial"
Pause.buttons = {}
Pause.texts = {}
Pause.sounds = {}

local ICON_SIZE, ICON_MARGIN = 72, 16

-- Layout do mobile tem botoes maiores
local LAYOUT = {
    desktop = { buttonWidth = 360, buttonHeight = 90, buttonGap = 24, buttonFont = 40, titleFont = 72, iconPadding = 0 },
    mobile  = { buttonWidth = 480, buttonHeight = 120, buttonGap = 36, buttonFont = 56, titleFont = 96, iconPadding = 24 },
}

function Pause.load()
    local width, height = Resolution.getUIDimensions()
    local layout = isMobile() and LAYOUT.mobile or LAYOUT.desktop
    Pause.layout = layout

    Pause.icon = Button.with_bg_img(
        nil,
        width - ICON_SIZE - ICON_MARGIN,
        ICON_MARGIN,
        ICON_SIZE,
        ICON_SIZE,
        love.graphics.newImage("assets/UI/pause.png"),
        Pause.open
    )

    -- botoes do menu de pausa
    local options = {
        { label = "Resume",   action = function() Pause.resume() end },
        { label = "Tutorial", action = function() Pause.openTutorial() end },
        { label = "Quit",     action = function() Pause.quitToMenu() end },
    }

    -- calcula posicao dos botoes, centrados na tela e com espaçamento
    local btnW, btnH, gap = layout.buttonWidth, layout.buttonHeight, layout.buttonGap
    local totalHeight = #options * btnH + (#options - 1) * gap
    local startY = (height - totalHeight) / 2 + 40 -- espaço para o titulo
    local x = (width - btnW) / 2

    Pause.buttons = {}
    for i, option in ipairs(options) do
        local y = startY + (i - 1) * (btnH + gap)
        Pause.buttons[i] = Button.with_bg_img(
            Text.new(option.label, layout.buttonFont, { 1, 1, 1, 1 }, { width / 2, y + btnH / 2 }, 0, true),
            x,
            y,
            btnW,
            btnH,
            love.graphics.newImage("assets/UI/btn.png"),
            option.action
        )
    end

    Pause.texts.title = Text.new("Paused", layout.titleFont, { 1, 1, 1, 1 }, { width / 2, startY - 80 }, 0, true)

    Pause.texts.tutorialPrompt = Text.new(
        isMobile() and "Tap to Go back" or "Press any key to go back",
        32,
        { 0, 0, 0, 1 },
        { width / 2, 64 },
        0,
        false,
        math.huge,
        nil,
        width / 2 - 64
    )
    Pause.texts.tutorialPrompt.align = "right"

    Pause.sounds.bg = love.audio.newSource("sounds/menu_bg.wav", "static")
	Pause.sounds.bg:setLooping(true)
	Pause.sounds.bg:setVolume(0.15)
end

--  Permite pausar o jogo apenas no campo de batalha ou na loja
function Pause.canPause()
    return GameCtx == CTX.BATTLE or GameCtx == CTX.SHOP
end

function Pause.open()
    Pause.isOpen = true
    Pause.view = "menu"
    Pause.sounds.paused = love.audio.pause()
    love.audio.play(Pause.sounds.bg)
end

function Pause.resume()
    love.audio.pause(Pause.sounds.bg)
    love.audio.play(Pause.sounds.paused)
    Pause.sounds.paused = nil
    Pause.isOpen = false
end

function Pause.openTutorial()
    Pause.tutorialImage = love.graphics.newImage("assets/UI/tutorial/tutorial.jpg")
    Pause.view = "tutorial"
end

-- volta ao menu do jogo, limpando recursos de audio
function Pause.quitToMenu()
    love.audio.stop()
    Pause.sounds.paused = nil
    Pause.isOpen = false
    SetGameCtx(CTX.MENU)
end

function Pause.keypressed(key)
    if Pause.isOpen then
        if Pause.view == "tutorial" then
            Pause.view = "menu"
        elseif Pause.view == "menu" and key == "escape" then
            Pause.resume()
        end
        return true
    elseif not Pause.isOpen and Pause.canPause() and key == "escape" then
        Pause.open()
    end
    return false
end

-- Área de toque do icon, com folga extra no mobile
function Pause.isIconClicked(x, y)
    local pad = Pause.layout.iconPadding
    local icon = Pause.icon
    return isPointInRect(x, y, icon.x - pad, icon.y - pad, icon.width + pad * 2, icon.height + pad * 2)
end

function Pause.mousepressed(x, y, button)
    if button ~= 1 then return false end
    -- botoes desenhados nas coordenadas de UI
    -- entrada precisa ser convertida para o mesmo sistema
    local uiX, uiY = Resolution.toUICoordinates(x, y)
    if uiX == nil then return false end

    if Pause.isOpen then
        if Pause.view == "menu" then
            -- executa um botao clicado
            for _, btn in ipairs(Pause.buttons) do
                if btn:is_clicked(uiX, uiY) then
                    btn.action()
                    break
                end
            end
        elseif Pause.view == "tutorial" then
            Pause.view = "menu"
        end
        return true
    -- abre a pausa se o icon foi clicado
    elseif not Pause.isOpen and Pause.canPause() and Pause.isIconClicked(uiX, uiY) then
        Pause.icon.action()
        return true
    end
    return false
end

function Pause.draw()
    if not Pause.isOpen and Pause.canPause() then
        Pause.drawIcon()
    elseif Pause.isOpen and Pause.view == "menu" then
        Pause.drawMenuScreen()
    elseif Pause.isOpen and Pause.view == "tutorial" then
        Pause.drawTutorialScreen()
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function Pause.drawIcon()
    Pause.icon:draw()
end

function Pause.drawTutorialScreen()
    -- desenha no sistema de UI (mesmo do canvas) e mantém a proporção da imagem, centralizada
    local uiW, uiH = Resolution.getUIDimensions()
    local imgW, imgH = Pause.tutorialImage:getDimensions()
    local scale = math.min(uiW / imgW, uiH / imgH)
    local drawX = (uiW - imgW * scale) / 2
    local drawY = (uiH - imgH * scale) / 2
    love.graphics.draw(Pause.tutorialImage, drawX, drawY, 0, scale, scale)
    Pause.texts.tutorialPrompt:draw()
end

function Pause.drawMenuScreen()
    -- cria um véu semi transparente no fundo
    local uiW, uiH = Resolution.getUIDimensions()
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", 0, 0, uiW, uiH)

    Pause.texts.title:draw()

    love.graphics.setColor(1, 1, 1, 1)
    for _, button in ipairs(Pause.buttons) do
        button:draw()
    end
end

return Pause
