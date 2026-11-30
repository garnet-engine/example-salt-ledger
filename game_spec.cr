require "spec"
require "file_utils"
require "garnet-engine/default_plugins"
require "./game"

private def count_views(drawing : Garnet::Graphics::Drawing) : Int32
  drawing.to_a.sum do |op|
    case op
    when Garnet::Graphics::View3DOp  then 1
    when Garnet::Graphics::PictureOp then count_views(op.content)
    else                                  0
    end
  end
end

# A headless game world: no window or audio device, one fixed step a frame.
private def ledger_world(tape : Garnet::Input::Tape, frames : Int32, storage : String)
  world = Garnet::World.new
  world.add_resource(Garnet::Scene::Screen.new(960, 600, 1))
  world.add_plugins(
    Garnet::DefaultPlugins.headless(project_dir: __DIR__) do |registry|
      Ledger::SetLibrary.register(registry)
    end
  )
  world.add_plugin(Garnet::Audio::Plugin.new(device: false))
  world.add_plugin(Garnet::Storage.new(Ledger::APP, root: storage))
  rendering = world.add_plugin(Garnet::App::Rendering.new)
  capture = world.add_plugin(Garnet::App::Capture.new(frames: frames, tape: tape))
  world.add_plugin(Ledger::Game.new)
  {world, rendering, capture}
end

describe Ledger::Game do
  it "begins a delivery, walks the quay and saves through scripted input" do
    tape = Garnet::Input::Tape.build do |script|
      script.wait(3).tap(Garnet::Input::Key::Enter).wait(3)  # Begin delivery
      2.times { script.tap(Garnet::Input::Key::E).wait(2) }   # Read Enna's two lines
      script.press(Garnet::Input::Key::D).press(Garnet::Input::Key::S).wait(10)
      script.release(Garnet::Input::Key::D).release(Garnet::Input::Key::S).wait
      script.analog(0, move_x: 0.74).wait(20).analog(0, move_x: 0).wait(2)
      script.tap(Garnet::Input::Key::Escape).wait(2)          # Ledger menu
      4.times { script.tap(Garnet::Input::Key::Down).wait }   # Save ledger
      script.tap(Garnet::Input::Key::E).wait(3)
    end
    storage = File.tempname("salt-ledger")
    world, rendering, capture = ledger_world(tape, tape.size + 2, storage)
    console = world.resource(Ledger::Console)
    start = {console.game.trail.x, console.game.trail.z}
    checked = false
    capture.on_finish do |w|
      trail = console.game.trail
      console.mode.pause?.should be_true
      console.notice.should eq("Saved to ledger slot 1.")
      trail.x.should be > start[0] + 0.5
      saved = w.resource(Garnet::Storage).saves(Ledger::Campaign, version: 1).load(Ledger::Console::SLOT)
      saved.trail.x.should eq(trail.x)
      count_views(rendering.last_frame.not_nil!.drawing).should eq(1)
      checked = true
    end
    world.driver = Garnet::HeadlessDriver.new(frames: tape.size + 10)
    world.run
    checked.should be_true
  ensure
    storage.try { |path| FileUtils.rm_rf(path) }
  end

  it "normalizes diagonal walking through the move action" do
    map = Garnet::Input::ActionMap.default
    Ledger::Game.bind(map)
    actions = Garnet::Input::Actions.new
    map.apply(actions)
    actions.button(Garnet::Input::Key::D.control, true)
    actions.button(Garnet::Input::Key::S.control, true)
    actions.tick
    move = actions.vec2(:move)
    move.length.should be_close(1, 0.0001)
    actions.reset
    actions.tick
    actions.vec2(:move).length.should eq(0)
  end
end
