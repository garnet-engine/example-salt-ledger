require "spec"
require "./campaign"
require "./score"

private record SoundScene, game : Ledger::Campaign, quiet = false, impact = 0.0

it "plays the opening quay and the water's edge through the audio Output" do
  world = Garnet::World.new
  world.add_plugin(Garnet::Audio::Plugin.new(device: false))
  output = world.resource(Garnet::Audio::Output)
  score = Ledger::Score.new
  game = Ledger::Campaign.new
  [3.10, 4.6].each do |depth|
    game.walk(0, depth - game.trail.z)
    score.compose(output, Ledger::SoundState.capture(SoundScene.new(game), true), 2.6)
    voices = 0
    output.send { |mixer| voices = mixer.voice_count }
    world.frame(1_f32 / 60)
    voices.should be > 1
    output.sample_clock.should be > 0
  end
ensure
  world.try &.close
end

it "publishes an immutable listener pose to the audio producer" do
  game = Ledger::Campaign.new
  scene = SoundScene.new(game, quiet: true, impact: 0.4)
  state = Ledger::SoundState.capture(scene, true)
  before = game.trail.x
  game.walk(0.4, 0)
  game.trail.x.should_not eq(before)
  state.x.should eq(before)
  state.quiet.should be_true
  state.impact.should eq(0.4)
  state.moving.should be_true
end
