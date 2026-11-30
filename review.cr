require "./game"
require "./review_walk"

module Ledger
  # The scripted review route for `SALT_CAPTURE`: it operates the normal
  # campaign through the game's actions (key taps into `Input::Devices`),
  # walks around furniture with `ReviewWalk`, activates the menus, reloads
  # the mid-game save from `Garnet::Storage` and checks the optional and main
  # endings, writing a PNG per named shot.
  #
  # The route has data-dependent loops, so it runs as a fiber that yields one
  # frame at a time (`review.route`, Update); `review.shot` (Render, after
  # `render.frame`) reads the presented frame back. `App::Capture` provides
  # fixed stepping, the hidden window and a recording of the session's input.
  class Review
    include Garnet::Plugin
    alias Key = Garnet::Input::Key
    @fiber : Fiber?
    @resume = Channel(Nil).new
    @yielded = Channel(Exception?).new
    @wait = 0
    @shot : String?
    @finished = false
    @world : Garnet::World?
    @profile : String?
    @profiled = 0

    def initialize(@directory : String)
    end

    # A short visible run that replays a scripted tape (advance three times,
    # then walk east) and reports the audio device.
    def self.smoke(frames : Int32) : Garnet::App::Capture
      tape = Garnet::Input::Tape.build do |script|
        script.wait(12).tap(Key::Enter).wait(15).tap(Key::Enter).wait(15).tap(Key::Enter).wait(19)
        script.analog(0, move_x: 0.74).wait(54).analog(0, move_x: 0).wait
      end
      started = Time.instant
      capture = Garnet::App::Capture.new(frames: frames, tape: tape, fixed: false, hidden: false)
      capture.on_finish do |world|
        trail = world.resource(Console).game.trail
        output = world.resource(Garnet::Audio::Output)
        puts "Presented #{capture.count} frames in #{(Time.instant - started).total_seconds.round(2)} s; #{trail.location} at #{trail.x.round(2)},#{trail.z.round(2)}; audio #{output.stats}"
      end
      capture
    end

    def build(world : Garnet::World) : Nil
      @world = world
      Dir.mkdir_p(@directory)
      world.require_plugin(Garnet::Storage) { Garnet::Storage.new(APP, root: @directory) }
      world.add_plugin(Garnet::App::Capture.new(record: File.join(@directory, "review-input.json"), hidden: true))
      world.schedule.add(:update, order: 100, name: "review.route") { |w, _| w.defer { step(w) } }
      world.schedule.add(:render, order: 1_100, name: "review.shot") { |w, _| shoot(w) }
    end

    private def console : Console
      @world.not_nil!.resource(Console)
    end

    private def step(world : Garnet::World) : Nil
      return if @finished
      if @wait > 0
        @wait -= 1
        return
      end
      fiber = @fiber ||= spawn(name: "review") do
        error = nil.as(Exception?)
        begin
          @resume.receive
          route
        rescue ex
          error = ex
        end
        @finished = true
        @yielded.send(error)
      end
      @resume.send(nil)
      if error = @yielded.receive
        raise error
      end
      if @finished
        puts "SALT_LEDGER_PASS ending=signed caches=8 party=4 underweir=cistern"
        world.exit
      end
    end

    # Hands control back to the world for *count* frames.
    private def frame(count = 1) : Nil
      @wait = count - 1
      @yielded.send(nil)
      @resume.receive
    end

    private def shoot(world : Garnet::World) : Nil
      if name = @shot
        @shot = nil
        start = Time.instant
        if image = world.resource?(Garnet::App::Presenter).try(&.readback)
          Garnet::App::Screenshot.write(image, File.join(@directory, name + ".png"))
          puts "#{name}: readback and PNG #{(Time.instant - start).total_milliseconds.round(1)} ms"
        end
        if world.resource(Stride).survey?
          world.resource(Stride).survey = false
          world.schedule.enable("ui.layout")
        end
      end
      if (name = @profile) && (@profiled += 1) == 24
        world.schedule.profiling = false
        @profile = nil
        spans = world.schedule.systems.compact_map { |info| (d = info.last_duration) && info.name ? {info.name.not_nil!, d.total_milliseconds} : nil }
        spans.sort_by! { |(_, ms)| -ms }
        puts "#{name} / slowest systems on the 24th profiled frame (ms): #{spans.first(8).map { |(n, ms)| "#{n} #{ms.round(2)}" }.join(", ")}"
      end
    end

    # Renders the next frame (after *frames* - 1 more) and writes it as *name*.png.
    private def shot(name : String, survey = false, frames = 1) : Nil
      if survey
        @world.not_nil!.resource(Stride).survey = true
        @world.not_nil!.schedule.disable("ui.layout")
      end
      frame(frames - 1) if frames > 1
      @shot = name
      frame
    end

    private def profile(name : String) : Nil
      @world.not_nil!.schedule.profiling = true
      @profile = name
      @profiled = 0
      frame(25)
    end

    private def tap(key : Key) : Nil
      devices = @world.not_nil!.resource(Garnet::Input::Devices)
      devices.key(key, :press)
      frame
      devices.key(key, :release)
      frame
    end

    private def confirm : Nil
      tap(Key::E)
    end

    private def back : Nil
      tap(Key::Escape)
    end

    private def cycle(step : Int32) : Nil
      step.abs.times { tap(step > 0 ? Key::Down : Key::Up) }
    end

    private def clear_lines : Nil
      until console.game.dialogue.empty?
        confirm
      end
    end

    private def walk(x, z) : Nil
      ReviewWalk.to(console.game, x, z)
      frame
    end

    private def route
      shot("title")
      cycle(2)
      confirm
      shot("controls")
      back
      title_stage = console.game.trail.stage
      confirm
      raise "First delivery rebuilt the visible dock" unless console.game.trail.stage.same?(title_stage)
      shot("opening")
      clear_lines
      8.times do |i|
        g = console.game
        raise "Route #{i}" unless g.trail.place == i
        shot("survey-#{i}", survey: true)
        shot("approach-#{i}")
        walk(*g.trail.plan.view)
        shot("#{i}-#{g.trail.site.name}")
        profile(g.trail.location) if i == 0 || i == 2
        if DOCKETS.has_key?(i)
          ReviewWalk.near(g, :docket)
          confirm
          shot("docket-#{i}")
          clear_lines
          if i == 7
            battle = g.fight.not_nil!
            100.times do |beat|
              break unless g.fight
              raise "Night watch defeated the crew" if battle.lost?
              hero = g.party.heroes[battle.turn]
              pick = if beat == 4
                       2
                     elsif hero.mastery > 0 && hero.mp >= 3
                       4
                     elsif hero.mp >= 2
                       1
                     else
                       0
                     end
              cycle(pick)
              confirm
              if beat < 5
                shot("night-watch-#{beat}")
                9.times { |frame| shot("motion-#{(beat*10 + frame + 1).to_s.rjust(2, '0')}", frames: 3) }
              end
            end
            clear_lines
          end
          raise "Unsigned docket #{i}" unless g.work.includes?("docket/#{i}")
        end
        ReviewWalk.near(g, :cache)
        confirm
        clear_lines
        raise "Unopened tin in #{g.trail.location}" unless g.caches.includes?(i)
        ReviewWalk.near(g, :witness)
        confirm
        shot("witness") if i == 2
        clear_lines
        ReviewWalk.near(g, g.trail.town? ? :door : :seal)
        if g.trail.town?
          confirm
          shot("interior") if i == 0
          ReviewWalk.near(g, :seal)
        end
        WORKS[i].each do |f|
          walk(f.x, f.z)
          confirm
          clear_lines
        end
        ReviewWalk.near(g, :seal)
        confirm
        clear_lines
        if i == 1
          raise "No encounter at #{g.trail.location}: frontier #{g.frontier}, near #{g.trail.near}, work #{g.work.to_a}, dialogue #{g.dialogue}, mode #{console.mode}" unless g.fight
          before = g.party.to_json
          100.times do
            break if g.fight.not_nil!.lost?
            cycle(2)
            confirm
          end
          raise "Expected declared defeat" unless g.fight.not_nil!.lost?
          shot("retry")
          confirm
          raise "Retry changed the party" unless g.party.to_json == before
        end
        if b = g.fight
          100.times do |round|
            break unless g.fight
            raise "Party defeated" if b.lost?
            cycle(1) if g.party.heroes[b.turn].mp >= 2
            confirm
            shot("spell-#{i}") if round == 0
          end
          clear_lines
        end
        if g.trail.inside
          walk(0, 4)
          confirm
        end
        if i == 3
          back
          cycle(1)
          confirm
          cycle(1)
          confirm
          cycle(2)
          confirm
          cycle(1)
          confirm
          shot("party")
          back
          cycle(2)
          confirm
          cycle(1)
          confirm
          cycle(2)
          confirm
          shot("skills")
          back
          cycle(3)
          confirm
          shot("journal")
          back
          cycle(4)
          confirm
          cycle(2)
          confirm
          cycle(1)
          confirm
          g = console.game
          raise "Save restore failed" unless g.party.heroes.first.gear && g.party.heroes.first.branch == 1 && g.party.heroes.first.mastery == 1 && g.party.heroes.first.liner == 1
        end
        if i == 5
          back
          cycle(2)
          confirm
          4.times do |id|
            hero = g.party.heroes[id]
            choices = id.zero? ? [5] : [1 + id % 2, 3 + id % 2, 5]
            pos = 0
            choices.each do |choice|
              cycle(choice - pos)
              confirm
              pos = choice
            end
            raise "Incomplete late training for #{NAMES[id]}" unless hero.certified
            cycle(-pos)
            confirm
          end
          back
          back
          g.save(File.join(@directory, "quartet.json"))
        end
        if i == 4
          walk(1.6, 4.1)
          shot("skiff")
          confirm
          raise "Maintenance skiff did not dock" unless g.trail.place == 1
          ReviewWalk.near(g, :witness)
          confirm
          clear_lines
          raise "Missing signed rescue receipt" unless g.rescue_receipt
          walk(1.6, 4.1)
          confirm
        elsif i == 6
          visit_underweir
        end
        if i < 7
          ReviewWalk.near(g, :east)
          confirm
        end
      end
      raise "Expected signed rotation" unless console.game.ending?
      raise "Incomplete stamp book" unless console.game.party.heroes.map(&.id) == [0, 1, 2, 3] && console.game.caches.size == 8 && console.game.rescue_receipt && console.game.work.includes?("cistern")
      shot("ending")
      confirm
      raise "Credits did not return to title" unless console.mode.title?
      confirm
      raise "New delivery kept completed progress" unless console.game.frontier.zero? && console.game.party.heroes.size == 1
    end

    private def visit_underweir
      g = console.game
      ReviewWalk.near(g, :hatch)
      confirm
      raise "Missed hatch" unless g.trail.cellar == 1
      shot("ballast-gallery")
      walk(-2.8, -0.8)
      confirm
      clear_lines
      walk(2.8, 2.8)
      confirm
      clear_lines
      walk(5.6, -1.1)
      confirm
      raise "Cistern gate remains shut" unless g.trail.cellar == 2
      walk(2.0, -0.8)
      confirm
      clear_lines
      b = g.fight.not_nil!
      60.times do |round|
        break unless g.fight
        raise "Nacre Witness defeated party" if b.lost?
        cycle(1) if g.party.heroes[b.turn].mp >= 2
        confirm
        shot("nacre-witness") if round == 0
      end
      clear_lines
      raise "Bell still captive" unless g.work.includes?("cistern")
      walk(-5.2, 2.9)
      confirm
      walk(-5.3, 3.2)
      confirm
      raise "Cistern exit failed" if g.trail.inside
    end

  end
end
