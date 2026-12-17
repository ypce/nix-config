rex.bind("shift+cmd+r", "client.config.reload")
rex.bind("shift+cmd+z", "pane.zoom")

-- Colemak: Cmd+hnei moves between panes.
for key, dir in pairs{ h = "left", n = "down", e = "up", i = "right" } do
  rex.bind("cmd+" .. key, "pane.focus." .. dir)
  rex.bind("shift+cmd+" .. key, "pane.move." .. dir)
end

rex.bind("cmd+l", "client.tab.next")
rex.bind("cmd+u", "client.tab.previous")
rex.bind("shift+cmd+l", "client.tab.move", { direction = "forward" })
rex.bind("shift+cmd+u", "client.tab.move", { direction = "backward" })

rex.bind("cmd+b", "session.switch")   -- Rex's default is cmd+k
rex.bind("alt+cmd+n", "session.new")  -- cmd+n focuses the pane below
rex.bind("alt+cmd+e", "pane.balance")
