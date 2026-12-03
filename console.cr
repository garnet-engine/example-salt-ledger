require "./scenery"
require "./campaign"
require "garnet-ui"
require "garnet-text-system"
require "./route_chart"

module Ledger
  # Menus and screens. `Field` is play; the rest are menus over it.
  enum Mode
    Title
    Field
    Pause
    Party
    Skills
    Journal
    Controls
  end

  # Menu, dialogue and battle-command state, a World resource. The current
  # screen is the `Mode` world state; saves go through `Garnet::Storage`
  # slots and options through `Garnet::Settings`.
  class Console
    SLOT = "slot-1"
    getter game : Campaign
    @unplayed_title_dock = true
    getter notice = ""
    getter impact = 0.0
    getter quit_requested = false
    getter stamp = -1
    getter rebinding = false
    @chart : G::Texture = Ledger.texture("chart.jpg")
    @portraits : G::Texture = Ledger.texture("portraits.png")
    @cursor = 0
    @member = 0
    alias U = Garnet::UI
    alias L = Garnet::Layout
    alias T = Garnet::Text
    @sans : T::FontFamily
    @serif : T::FontFamily
    # The UI tree `UI::Plugin` lays out; `refresh` replaces its content.
    getter root : Garnet::Entity = U::Widgets.panel
    @content : Garnet::Entity?
    @key : UInt64?
    @button_state : Tuple(Mode, Array(String))?
    @buttons = [] of Garnet::Entity
    INK    = 0x17292e
    GOLD   = 0xddb86e
    PAPER  = 0xf1e5c9
    MOVES  = [:strike, :stamp, :brace, :salve, :rite]
    FOCUS  = ["Trace / mark", "Anchor / guard", "Kindle / burn", "Mend / heal ally"]
    SKILLS = [["+3 marked strike", "Guard on postmark"], ["Brace fully blocks", "+3 strike force"], ["+2 burn rounds", "Reduce damage by 2"], ["+4 spell force", "Heal 6 on cast"]]

    def initialize(@world : Garnet::World)
      @game = Campaign.new.attach(@world)
      @sans = family("Arial")
      @serif = family("Georgia")
    end

    def mode : Mode
      @world.state(Mode).current
    end

    def quiet : Bool
      @world.resource(Garnet::Settings).muted?
    end

    # The letter bound to `:advance` (E by default).
    def interact_key : String
      @world.resource(Garnet::Input::ActionMap).controls(:advance).find(&.kind.key?).try { |c| Garnet::Input::Key.new(c.id).to_s } || "E"
    end

    private def saves
      @world.resource(Garnet::Storage).saves(Campaign, version: 1)
    end

    # Applies a binding captured for `:advance`, keeping it to a letter
    # other than a walking key (`Input::Plugin#capture_binding`).
    def bound(control : Garnet::Input::Control?) : Nil
      @rebinding = false
      map = @world.resource(Garnet::Input::ActionMap)
      key = control.try { |c| c.kind.key? ? Garnet::Input::Key.new(c.id).to_s : nil }
      if key && /^[A-Z]$/.matches?(key) && !%w(W A S D).includes?(key)
        map.rebind(:advance, [control.not_nil!])
        @world.resource(Garnet::Settings).controls = JSON.parse(map.to_json)
        @notice = "Advance bound to #{key}."
      else
        map.rebind(:advance, [Garnet::Input::Key::E.control])
        @notice = "Choose a letter other than a walking key."
      end
    end

    # Font files for the named families where Core Text is unavailable,
    # in the Windows `Fonts` folder.
    FONT_FILES = {"Arial" => "arial.ttf", "Georgia" => "georgia.ttf"}

    # The installed *name* family: through Core Text on macOS, otherwise its
    # file in `%WINDIR%\Fonts`, or the platform's default interface font
    # where that file is missing.
    def family(name : String) : T::FontFamily
      {% if flag?(:darwin) %}
        T.system_family(name)
      {% else %}
        windows = ENV["WINDIR"]? || ENV["SystemRoot"]? || "C:\\Windows"
        path = Path.windows(windows).join("Fonts", FONT_FILES[name]).to_s
        return T.system_family unless File.file?(path)
        T::FontFamily.new([T::HarfBuzzFont.load(Garnet::Content::FileSource.new(path)).as(T::Font)])
      {% end %}
    end

    def close
      @game.close
    end

    # Replaces the campaign, releasing the previous district scene.
    def game=(campaign : Campaign) : Campaign
      @game.close unless @game.same?(campaign)
      @game = campaign
    end

    # Counts down the battle impact animation.
    def tick(seconds : Float64) : Nil
      @impact = {0.0, impact - seconds}.max
    end

    def start
      self.game = Campaign.new.attach(@world) unless @unplayed_title_dock
      @unplayed_title_dock = false
      menu(Mode::Field)
      @cursor = @member = 0
      game.say("Enna", "My mother's street is under water. The tide book says it doesn't exist.")
      game.say("Enna", "The cancelled slip must be inside the Dead Letter Office.")
    end

    def options
      case mode
      when .title? then ["Begin delivery", "Continue ledger", "Controls", "Quit game"]
      when .pause? then ["Resume", "Party and supplies", "Training", "Journal", "Save ledger", "Controls", "Return to title", "Quit game"]
      when .party? then ["Next companion", "Reinforce tool / +2 strike / 7 brass", "Use field salve / heals 12", "Buy field salve / 3 brass"] + ["Felt / -2 incoming", "Copper / +3 spell"].map_with_index { |name, i| h = game.party.heroes[@member]; "#{name} / #{h.liner == i + 1 ? "fitted" : (h.liners.bits_set?(1 << i) ? "owned" : "5 brass")}" } + ["Back"]
      when .skills?
        h = game.party.heroes[@member]
        ["Next companion"] + BRANCHES[@member].map_with_index { |s, i| "#{s} / #{SKILLS[@member][i]}" } +
          ["#{h.rite_name(1)} / offensive summon", "#{h.rite_name(2)} / shelter summon", "Certify focus / 2 points", "Back"]
      when .controls? then ["Sound / #{quiet ? "off" : "on"}", "Change advance key / #{interact_key}", "Back"]
      when .journal?  then ["Back"]
      else
        if (b = game.fight) && game.dialogue.empty?
          hero = game.party.heroes[b.turn]
          b.lost? ? ["Retry encounter"] : ["Strike", "#{["Postmark", "Pressure", "Kilnfire", "Datum"][game.party.heroes[b.turn].id]} / 2 MP", "Brace", "Field salve / #{game.party.salves}"] + (hero.mastery.zero? ? [] of String : ["#{hero.rite_name} / 3 MP"]) + ["#{FOCUS[hero.id]} / +#{hero.certified ? 3 : 1} MP"]
        else
          [] of String
        end
      end
    end

    def field?
      mode.field? && game.dialogue.empty? && !game.fight && !game.ending?
    end

    def menu(m : Mode)
      @world.state(Mode).set(m)
      @cursor = 0
      @notice = ""
    end

    def cycle(step)
      @cursor = (@cursor + step) % options.size unless options.empty?
    end

    def back
      case mode
      when .field?                    then menu(Mode::Pause) if field?
      when .pause?                    then menu(Mode::Field)
      when .controls?                 then menu(@from_title ? Mode::Title : Mode::Pause)
      when .party?, .journal?, .skills? then menu(Mode::Pause)
      end
    end

    @from_title = false

    # Activates the highlighted button through the UI router, like a click.
    def confirm
      if @button_state == {mode, options} && (b = @buttons[@cursor]?) && (!mode.field? || (game.fight && game.dialogue.empty?))
        return if @world.resource(U::Router).activate(b)
      end
      choose
    end

    def choose
      idx = @cursor
      t = game.trail
      case mode
      when .title?
        case idx
        when 0 then start
        when 1
          self.game = Campaign.restore(saves.load(SLOT), @world)
          @unplayed_title_dock = false
          menu(Mode::Field)
          @member = 0
        when 3 then @quit_requested = true
        when 2 then @from_title = true; menu(Mode::Controls)
        end
      when .pause?
        case idx
        when 0 then menu(Mode::Field)
        when 1 then menu(Mode::Party)
        when 2 then menu(Mode::Skills)
        when 3 then menu(Mode::Journal)
        when 4 then game.check_saveable; saves.save(SLOT, game); @notice = "Saved to ledger slot 1."
        when 5 then @from_title = false; menu(Mode::Controls)
        when 6 then menu(Mode::Title)
        when 7 then @quit_requested = true
        end
      when .controls?
        case idx
        when 0 then @world.resource(Garnet::Settings).muted = !quiet
        when 1
          @rebinding = true
          @world.plugin(Garnet::Input::Plugin).capture_binding(:advance, 0)
          @notice = "Press a new letter for advance."
        else        back
        end
      when .journal? then back
      when .party?, .skills?
        if idx == options.size - 1
          back
        elsif idx == 0
          @member = (@member + 1) % game.party.heroes.size
          @notice = ""
        elsif mode.skills?
          ok = idx <= 2 ? game.party.train(@member, idx) : (idx == 5 ? game.party.certify(@member) : game.party.master(@member, idx - 2))
          @notice = ok ? "Training sealed." : "Earn 1 point per 4 XP. Seal, then rite, then certify."
        elsif idx == 2
          @notice = game.party.treat(@member) ? "Restored 12 HP." : "Already healthy or no salves."
        elsif !t.town?
          @notice = "Visit a town supplier."
        else
          ok = idx == 1 ? game.party.equip(@member) : (idx == 3 ? game.party.buy : game.party.fit(@member, idx - 3))
          @notice = ok ? "Purchased." : "Check purse or equipped tool."
        end
      when .field?
        if !game.dialogue.empty?
          game.advance
        elsif game.ending?
          menu(Mode::Title)
        elsif b = game.fight
          if b.lost?
            game.retry
          else
            move = idx >= 4 && idx == options.size - 1 ? :focus : MOVES[idx]
            if (move == :stamp && game.party.heroes[b.turn].mp >= 2) || move == :strike || move == :brace || move == :focus || (move == :rite && game.party.heroes[b.turn].mp >= 3)
              @impact = 0.5
              @stamp = {:stamp, :rite, :focus}.includes?(move) ? game.party.heroes[b.turn].id : -1
            end
            @notice = if move == :stamp && game.party.heroes[b.turn].mp < 2
                        "Needs 2 MP."
                      elsif move == :rite && game.party.heroes[b.turn].mp < 3
                        "Needs 3 MP."
                      elsif move == :salve && game.party.salves == 0
                        "No salves left."
                      else
                        ""
                      end
            game.action(move)
          end
          @cursor = 0
        else
          game.interact
          @cursor = 0
        end
      end
    rescue ex : Garnet::Storage::Error | InvalidSlot
      @notice = File.exists?(saves.path(SLOT)) ? "Ledger unavailable: #{ex.message.to_s[0, 44]}" : "No saved ledger yet."
    rescue ex : JSON::ParseException | IO::Error
      @notice = "Ledger unavailable: #{ex.message.to_s[0, 44]}"
    end

    private def position(x, y, w, h)
      U::Style.new(layout: L::Style.new(absolute: true, x: x.to_f32, y: y.to_f32, width: L::Length.points(w), height: L::Length.points(h)))
    end

    private def illustration(c, region, x, y, w, h)
      node = U::Widgets.panel(position(x, y, w, h))
      node << U::ContentPaint.new { |draw, width, height| draw.draw_image(region, width, height); nil }
      c << node
    end

    private def training(c, hero)
      panel(c, 606, 102, 332, 421)
      label(c, "Training record", 626, 119, 1.16)
      label(c, "#{JOBS[hero.id]}  /  #{hero.points} unspent", 627, 156, 0.86, GOLD)
      label(c, "I   Discipline  /  1 point", 627, 196, 0.78)
      label(c, "II   Summon  /  1 point", 627, 293, 0.78)
      2.times do |i|
        x = 627 + i*150
        upper = hero.branch == i + 1 ? GOLD : 0x82928b
        lower = hero.mastery == i + 1 ? GOLD : 0x82928b
        rect(c, x, 230, 9, 9, upper)
        label(c, BRANCHES[hero.id][i], x + 15, 222, 0.90, upper)
        label(c, SKILLS[hero.id][i], x, 252, 0.70)
        rect(c, x + 4, 276, 2, 10, upper)
        rect(c, x, 327, 9, 9, lower)
        label(c, hero.rite_name(i + 1), x + 15, 319, 0.86, lower)
        label(c, i.zero? ? ["Hit + mark", "Hit + counter", "Hit + burn", "Heavy spell hit"][hero.id] : "Guard + heal crew", x, 346, 0.70)
        rect(c, x + 4, 369, 2, 11, lower)
      end
      rect(c, 631, 285, 152, 2, GOLD)
      rect(c, 631, 379, 152, 2, GOLD)
      label(c, hero.branch == 1 ? "Discipline adds 3 summon damage." : (hero.branch == 2 ? "Discipline heals caster for 4." : "Choose a discipline to open both rites."), 627, 394, 0.74)
      label(c, hero.certified ? "III   Certified focus" : "III   Certify focus  /  2 points", 627, 439, 0.87, GOLD)
      label(c, "#{FOCUS[hero.id]} and recover 3 MP", 627, 471, 0.75)
    end

    def rect(c, x, y, w, h, color)
      node = U::Widgets.panel(position(x, y, w, h))
      node << U::BoxStyle.new(fill: Color.hex(color))
      c << node
    end

    private def caption(str, serif, size, color)
      U::Label.new(str, serif ? @serif : @sans, size.to_f32, Color.hex(color))
    end

    def label(c, str, x, y, scale = 0.86, color = PAPER)
      cap = caption(str, scale >= 1.0, (19*scale).to_f32, color)
      c << U::Widgets.label(cap, position(x, y, 960 - x, scale*31))
    end

    def panel(c, x, y, w, h)
      node = U::Widgets.panel(position(x, y, w, h))
      node << U::BoxStyle.new(fill: Color.hex(INK), radius: 5_f32, left: U::Border.new(3_f32, Color.hex(GOLD)))
      c << node
    end

    def list(c, x, y)
      options.each_with_index do |s, i|
        selected = i == @cursor
        cap = caption(s, false, 16_f32, selected ? GOLD : PAPER)
        node = U::Widgets.button(cap, position(x, y + i*28, mode.field? ? 238 : 400, 26))
        node << U::BoxStyle.new(fill: Color.hex(selected ? 0x30464a : INK), radius: 3_f32)
        node << U::Semantics.new(:button, test_id: "#{mode.to_s.downcase}-#{i}")
        # The keyboard and pad drive the menu cursor through actions; keep
        # the buttons out of the UI's Tab and arrow-key focus navigation.
        node << U::Interactive.new(U::Interaction.new(false))
        node[U::Interactive].state.on(:click) { |event| event.defer { @cursor = i; choose } }
        @buttons << node
        c << node
      end
    end

    # Rebuilds the menu or HUD content when anything it shows changed
    # (`ledger.hud`, PostUpdate). `UI::Plugin` lays it out and routes input.
    def refresh(land)
      t, p = game.trail, game.party
      key = {mode, options, @cursor, @member, notice, t.place, t.inside, t.cellar, t.near, game.work.size, game.dialogue.first?, game.frontier, p.coins, p.salves, p.heroes.map { |a| {a.id, a.hp, a.mp, a.xp, a.gear, a.branch, a.mastery, a.certified, a.liner, a.liners} }, game.fight.try { |b| {b.round, b.turn, b.hp, b.log, b.counter} }}.hash
      if key != @key
        @key = key
        @buttons.clear
        @button_state = {mode, options}
        @content.try { |old| root.delete(old) }
        c = U::Widgets.panel(position(0, 0, 960, 600))
        @content = c
        if mode.field?
          panel(c, 14, 14, t.cellar > 0 ? 354 : 244, 62)
          label(c, t.location, 26, 18, 1.17)
          label(c, "VELLUM POST   /   #{t.place + 1} OF 8", 27, 50, 0.66, GOLD)
          if line = game.dialogue.first?
            px, py = land.anchor(line[0], t)
            sx, sy = px.to_i, py.to_i
            bx, by = (sx - 215).clamp(12, 510), (sy - 112).clamp(87, 435)
            panel(c, bx, by, 435, 100)
            rect(c, sx.clamp(bx + 8, bx + 425), by + 99, 3, (sy - by - 99).clamp(3, 24), GOLD)
            label(c, line[0], bx + 11, by + 4, 0.92, GOLD)
            c << U::Widgets.label(caption(line[1], false, 15, PAPER), position(bx + 11, by + 31, 413, 64))
            label(c, "#{interact_key} / A", bx + 375, by + 77, 0.65, GOLD)
          elsif game.ending?
            panel(c, 155, 190, 650, 198)
            label(c, "THE MORNING ROUND", 181, 210, 1.55, GOLD)
            label(c, "Four signatures. The tide takes a different street each day.", 181, 272, 0.78)
            label(c, "Every name stays on the drum.", 181, 307)
            label(c, "END   /   Enter to return", 181, 352, 0.77, GOLD)
          elsif b = game.fight
            panel(c, 14, 416, 932, 170)
            label(c, "#{b.name}   #{{0, b.hp}.max} HP", 30, 425, 1.06, GOLD)
            label(c, "Tell: #{b.tell}   Counter +#{b.counter}   Burn #{b.burn}", 30, 459, 0.76)
            label(c, notice.empty? ? b.log : notice, 30, 491, 0.81)
            label(c, b.ward? ? "Ward closed. Use a spell or spend a countersign." : "Brace a heavy tell to bank +5 on the next strike.", 30, 518, 0.70, GOLD)
            label(c, b.lost? ? "Party down" : "#{NAMES[p.heroes[b.turn].id]} / HP #{p.heroes[b.turn].hp} / MP #{p.heroes[b.turn].mp}", 30, 544)
            list(c, 670, 416)
          else
            if t.place.zero?
              panel(c, 14, 82, 475, 33)
              label(c, game.foldport_hint, 27, 88, 0.76, PAPER)
            end
            prompt = {:docket => DOCKETS[t.place]?.try { |d| d[2] } || "Survey docket", :hatch => (t.cellar > 0 ? "Climb to Needle Rise" : "Descend to Underweir"), :lock => "Cross the sluice lock", :weight => "Lift helmet weight", :pan => "Load balance pan", :bell => "Free shift bell", :fixture => WORKS[t.place][t.fixture || 0].label, :cut => "Maintenance skiff", :east => (t.place.zero? && game.frontier > 0 ? "East to Wrack Steps" : "East trail"), :west => "West trail", :door => (t.inside ? "Leave room" : "Enter " + t.site.landmark), :cache => "Open pay tin", :seal => t.site.landmark, :witness => t.site.witness, :none => "WASD / arrows to walk"}[t.near]
            panel(c, 14, 540, 365, 46)
            panel(c, 699, 540, 247, 46)
            label(c, t.near == :none ? prompt : "#{interact_key} / A   " + prompt, 27, 551)
            label(c, "Tab / Start   Ledger", 718, 551, 0.82, GOLD)
          end
        else
          panel(c, 38, 48, mode.title? ? 470 : 552, 499)
          label(c, "VELLUM ISLAND   /   OFFICE OF TIDES", 66, 70, 0.73, GOLD)
          title = {Mode::Title => "The Salt Ledger", Mode::Pause => "Delivery ledger", Mode::Party => "Party & supplies", Mode::Skills => "Training", Mode::Journal => "Route journal", Mode::Controls => "Controls"}[mode]
          label(c, title, 64, 108, 1.85)
          top = 211
          if mode.title?
            illustration(c, G::TextureRegion.new(@chart, 0, 85, width: 720, height: 304), 66, 171, 396, 167)
            top = 350
          elsif mode.party? || mode.skills?
            h = p.heroes[@member]
            label(c, "#{NAMES[@member]}  /  #{JOBS[@member]}  Lv #{h.level}  XP #{h.xp}", 66, 175, 0.98, GOLD)
            label(c, "HP #{h.hp}/#{h.max_hp}  MP #{h.mp}/8  ATK #{h.attack}  #{h.gear ? "Reinforced" : "Standard"}", 66, 211)
            label(c, "#{p.coins} brass   #{p.salves} salves   #{h.branch == 0 ? "Untrained" : BRANCHES[@member][h.branch - 1]}", 66, 245)
            illustration(c, G::TextureRegion.new(@portraits, @member*152, 0, width: 152, height: 154), 439, 130, 134, 136)
            training(c, h) if mode.skills?
            top = 278
          elsif mode.journal?
            label(c, "Next stop: " + game.objective, 66, 173)
            label(c, t.plan.title, 66, 207, 0.80, GOLD)
            label(c, "Pay tins recovered: #{game.caches.size}/8", 66, 228)
            if !game.ending?
              id = game.frontier
              f = WORKS[id].find { |obj| !game.work.includes?("#{id}/#{WORKS[id].index(obj)}") }
              label(c, f ? f.clue : "Visit the local witness or operate the central works.", 66, 265, 0.78)
            end
            panel(c, 610, 125, 326, 269)
            route_chart(c, t)
            label(c, t.inside ? t.location : "Red circle / party     Dark square / works", 628, 350, 0.73, GOLD)
            top = 312
          elsif mode.controls?
            ["Walk      WASD / arrows / left stick", "Advance   #{interact_key} / Enter / pad A", "Choose    Up or Down / D-pad", "Ledger    Tab / Escape / Start", "Back      Escape / pad B"].each_with_index { |s, i| label(c, s, 66, 183 + i*31) }
            top = 365
          end
          list(c, 66, top)
          label(c, notice, 66, 480, 0.75, GOLD)
          label(c, "UP / DOWN     ENTER / A", 66, 505, 0.68)
        end
        root << c
      end
    end

    def each_spark(land, &)
      return unless mode.field? && game.dialogue.empty? && impact > 0 && game.fight.try(&.last_move) == :strike
      px, py = land.project(V.new(2.7_f32, (game.trail.height(2.7, 0) + 1.1).to_f32, 0_f32))
      radius = 16 + (0.5 - impact)*85
      12.times do |i|
        yield (px + Math.cos(i*0.524)*radius).round.to_f32, (py + Math.sin(i*0.524)*radius).round.to_f32
      end
    end
  end
end
