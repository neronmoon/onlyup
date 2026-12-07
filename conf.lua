function love.conf(t)
  t.identity = "cardgame"
  t.version = "11.4"
  t.window.title = "Глубины"
  t.window.width = 540
  t.window.height = 960
  t.window.resizable = true
  t.window.highdpi = true
  t.window.vsync = 1
  t.window.minwidth = 270
  t.window.minheight = 480
  t.modules.physics = false
  t.modules.video = false
  t.modules.joystick = false
end
