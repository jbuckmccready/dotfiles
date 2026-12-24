-- Keep these names so Omarchy's display-scaling commands can update them.
local omarchy_gdk_scale = 1
local omarchy_monitor_scale = 1

hl.env("GDK_SCALE", tostring(omarchy_gdk_scale))
hl.monitor({
  output = "",
  mode = "preferred",
  position = "auto",
  scale = omarchy_monitor_scale,
})

-- Save hardware-specific resolution/refresh with `omarchy hyprland monitor
-- resolution --monitor DP-1 3440x1440@160`; panel settings override this fallback.
