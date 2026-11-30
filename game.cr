require "./console"
require "./score"
require "garnet-engine"
require "garnet-ui/plugin"
require "garnet-audio/plugin"
require "garnet-model-scene"
require "garnet-storage"

module Ledger
  APP = "The Salt Ledger"

  # Per-frame traveler motion, shared by the landscape, score and HUD.
  class Stride
    property? moving = false
    # Seconds of presentation time, for water, birds and battle effects.
    property clock = 0.0
    # Draw the overhead survey camera (review captures).
    property? survey = false
  end

  # Active landscape presentation resource paired with its stage.
  class LandscapeState
    property land : Landscape
    property stage : Stage

    def initialize(@land, @stage)
    end
  end

  # Pooled 2D battle impact spark entity marker.
  struct Spark < Garnet::Component
    getter index : Int32

    def initialize(@index)
    end
  end

  # The Salt Ledger pure ECS plugin. Install it after `Garnet::DefaultPlugins`
  # (or `Garnet::DefaultPlugins.headless` in tests).
  #
  # Resources: `Console` (menus, campaign, dialogue), `Stride`, `LandscapeState`,
  # `Score`, `Garnet::Storage` slots and `Garnet::Settings`.
  # State: `Mode`. Systems:
  # - `ledger.controls` (FixedUpdate): `:advance`/`:confirm`, `:back`,
  #   `:menu_up`/`:menu_down` and captured `:advance` bindings;
  # - `ledger.walk` (FixedUpdate): walks the field with `:move`;
  # - `ledger.rotors` (Update): turns authored `Rotor` parts;
  # - `model.animate` (PostUpdate): animates `Model::Scene::Animator` birds;
  # - `ledger.landscape` (PostUpdate): rebuilds the district when the stage
  #   changes, places actors and the camera, rebuilds the HUD and sparks;
  # - `ledger.score` (Audio): bells, surf and steps through `Audio::Output`.
  class Game
    include Garnet::Plugin
    alias Input = Garnet::Input

    # Adds the game's actions to *map*: `:advance` (the rebindable letter),
    # `:back`, plus the defaults it uses (`:confirm`, `:menu_up`,
    # `:menu_down`, `:move`).
    def self.bind(map : Input::ActionMap) : Nil
      map.button(:advance, [Input::Key::E.control])
      map.button(:back, [Input::Key::Tab.control, Input::Key::Escape.control, Input.button(:start), Input.button(:b)])
    end

    def build(world : Garnet::World) : Nil
      input = world.require_plugin(Input::Plugin)
      Game.bind(input.map)
      storage = world.require_plugin(Garnet::Storage) { Garnet::Storage.new(APP) }
      if saved = storage.settings.controls
        input.map.merge_json(saved.to_json) rescue nil
      end
      world.add_state(Mode::Title)
      world.require_plugin(Garnet::Scene::Plugin)
      world.require_plugin(Garnet::Model::Scene::Plugin)
      world.require_plugin(Garnet::Audio::Plugin)

      console = world.add_resource(Console.new(world))
      world.add_plugin(Garnet::UI::Plugin.new(console.root))
      world.add_resource(Stride.new)
      world.add_resource(Score.new)
      initial_stage = console.game.trail.stage
      world.add_resource(LandscapeState.new(Landscape.new(initial_stage), initial_stage))

      white = Garnet::Graphics::TextureRegion.new(Garnet::Graphics::Drawing.white)
      12.times do |index|
        world.spawn(
          Spark.new(index),
          Garnet::Graphics::Components::Sprite.new(white, 5, 5, 0, 0, Color.hex(Console::GOLD)),
          S::Transform.new,
          S::Visibility.new(false),
        )
      end

      world.schedule.add(:fixed_update, name: "ledger.controls") { |w, _| controls(w) }
      world.schedule.add(:fixed_update, order: 10, name: "ledger.walk") { |w, seconds| walk(w, seconds) }
      world.schedule.add(:update, name: "ledger.rotors") do |w, seconds|
        w.query(Rotor) do |node, spin|
          matrix = node[S::Transform3D]?.try(&.matrix) || Mat.identity
          node << S::Transform3D.new(matrix.rotate_z(seconds * spin.speed))
        end
      end
      world.schedule.add(:post_update, order: Garnet::Scene::TRANSFORM_ORDER - 50, name: "ledger.landscape") do |w, seconds|
        w.defer { present(w, seconds) }
      end
      world.schedule.add(:audio, name: "ledger.score") do |w, seconds|
        w.resource(Score).compose(
          w.resource(Garnet::Audio::Output),
          SoundState.capture(w.resource(Console), w.resource(Stride).moving?),
          seconds,
        )
      end
    end

    def close(world : Garnet::World) : Nil
      world.resource?(Console).try(&.close)
    end

    private def controls(world : Garnet::World) : Nil
      console = world.resource(Console)
      captured = [] of Input::Control?
      world.events(Input::BindingCaptured) { |event| captured << event.control if event.action == :advance }
      actions = world.resource(Input::Actions)
      advance = actions.pressed?(:advance) || actions.pressed?(:confirm)
      back = actions.pressed?(:back)
      up = actions.pressed?(:menu_up)
      down = actions.pressed?(:menu_down)
      return if captured.empty? && !(advance || back || up || down)
      world.defer do
        captured.each { |control| console.bound(control) }
        console.confirm if advance
        console.back if back
        console.cycle(-1) if up && !console.field?
        console.cycle(1) if down && !console.field?
        world.exit if console.quit_requested
      end
    end

    private def walk(world : Garnet::World, seconds : Float32) : Nil
      console = world.resource(Console)
      move = world.resource(Input::Actions).vec2(:move)
      stride = world.resource(Stride)
      moving = console.field? && move.x.abs + move.y.abs > 0.01
      unless moving
        stride.moving = false
        return
      end
      world.defer do
        trail = console.game.trail
        before = {trail.x, trail.z}
        console.game.walk(4 * seconds * move.x, 4 * seconds * move.y)
        stride.moving = before != {trail.x, trail.z}
      end
    end

    private def present(world : Garnet::World, seconds : Float32) : Nil
      console = world.resource(Console)
      stride = world.resource(Stride)
      land_state = world.resource(LandscapeState)
      console.tick(seconds)
      stride.clock += seconds
      stage = console.game.trail.stage
      unless stage.same?(land_state.stage)
        land_state.land.close
        land_state.land = Landscape.new(stage)
        land_state.stage = stage
      end
      land = land_state.land
      land.update(console.game, stride.clock, stride.moving?, console.impact, console.stamp, stride.survey?)
      console.refresh(land)
      sparks = [] of Tuple(Float32, Float32)
      console.each_spark(land) { |x, y| sparks << {x, y} }
      world.query(Spark) do |entity, spark|
        if point = sparks[spark.index]?
          entity << S::Transform.new(x: point[0], y: point[1])
          entity << S::Visibility.new(!stride.survey?)
        else
          entity << S::Visibility.new(false)
        end
      end
    end
  end
end
