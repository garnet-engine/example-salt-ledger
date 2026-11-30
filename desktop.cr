require "garnet-engine/desktop"
require "./game"
require "./review"
require "./lookahead"

world = Garnet::World.new
host_frames = ENV["SALT_HOST_FRAMES"]?.try(&.to_i)
# The finite host run keeps going when the window isn't focused.
world.add_plugins(
  Garnet::DefaultPlugins.new(
    project_dir: __DIR__,
    title: Ledger::APP,
    width: 960,
    height: 600,
    virtual_size: {960, 600},
    pause_when_unfocused: host_frames.nil?,
    capture_from_env: !ENV["SALT_CAPTURE"]? && host_frames.nil?,
  ) { |registry| Ledger::SetLibrary.register(registry) }
)
if directory = ENV["SALT_CAPTURE"]?
  # The scripted review route: every district, menu, battle and ending.
  world.add_plugin(Ledger::Review.new(directory))
elsif host_frames
  # A visible run of a short input tape that reports audio device statistics.
  world.add_plugin(Ledger::Review.smoke(host_frames))
end
world.add_plugin(Ledger::Game.new)
world.add_plugin(Ledger::LookaheadPlugin.new)
world.run
