-- MSI G27C4: use its supported 144 Hz mode regardless of connector numbering.
hl.monitor({
  output = "desc:Microstep MSI G27C4 0x30304248",
  mode = "1920x1080@144",
  position = "0x0",
  scale = 1,
})

-- Portable fallback for other connected displays.
hl.monitor({
  output = "",
  mode = "preferred",
  position = "auto",
  scale = 1,
})
