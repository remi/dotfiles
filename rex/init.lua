rex.action({
  name = "home_tab",
  title = "New Tab in Home",
  run = function(ctx, args)
    local w, err = rex.session.new_window({
      layout = rex.layout.block({
        flavor = "com.superlogical.terminal.shell",
        options = { cwd = os.getenv("HOME") },
      }),
    })
    if err ~= nil then
      error(err, 0)
    end

    local view = rex.session.view({})
    local found
    for i, win in ipairs((view and view.windows) or {}) do
      if (win.window_id or win.id) == w.window_id then
        found = i
        break
      end
    end

    if found and ctx.origin ~= "cli" then
      rex.client.queue("client.tab.goto", { index = found })
    end

    return { new = w, found_index = found, view = view }
  end,
})
