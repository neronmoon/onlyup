-- Фоновый поток: рендерит музыку всех биомов, отдаёт SoundData через канал.
require("love.sound")
require("love.math")
local MG = require("client.musicgen")
local out = love.thread.getChannel("music_out")
for _, k in ipairs({ "menu", 1, 2, 3, 4 }) do
  out:push({ key = k, data = MG.render(MG.MOODS[k]) })
end
