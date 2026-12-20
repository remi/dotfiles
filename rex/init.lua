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

    if ctx.origin ~= "cli" then
      local view = rex.session.view({})
      if view ~= nil then
        pcall(rex.client.queue, "session.select", {
          session_id = view.session_id,
          window_id = w.window_id,
        })
      end
    end

    return { new = w }
  end,
})
