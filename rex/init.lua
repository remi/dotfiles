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
    if view == nil then
      return { new = w }
    end
    local session_id = view.session_id

    local app_clients = {}
    local clients = rex.call("client.list", {})
    for _, c in ipairs(clients.clients or {}) do
      if c.info ~= nil and c.info.kind == "app" and c.connection_state == "connected" then
        app_clients[#app_clients + 1] = c.client_id
      end
    end

    for _, delay in ipairs({ 0, 0.12, 0.3 }) do
      if delay > 0 then
        local t0 = os.clock()
        while os.clock() - t0 < delay do
        end
      end
      for _, client_id in ipairs(app_clients) do
        pcall(rex.call, "client.perform", {
          client_id = client_id,
          action = "session.select",
          session_id = session_id,
          args = { session_id = session_id, window_id = w.window_id },
          timeout_ms = 2000,
        })
      end
    end

    return { new = w }
  end,
})
