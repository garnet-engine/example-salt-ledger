require "./world"
require "./party"
require "garnet-storage"

module Ledger
  class InvalidSlot < Exception
  end

  class Campaign
    include JSON::Serializable
    getter work = Set(String).new
    getter rescue_receipt = false
    getter version = 1
    getter frontier = 0
    getter party = Party.new
    getter trail = Trail.new
    getter caches = Set(Int32).new
    @[JSON::Field(ignore: true)]
    getter fight : Fight?
    @[JSON::Field(ignore: true)]
    @retry : String?
    @[JSON::Field(ignore: true)]
    getter dialogue = [] of Tuple(String, String)

    def initialize
    end

    def ending?
      frontier == 8
    end

    def say(name, text)
      dialogue << {name, text}
    end

    def advance
      dialogue.shift?
    end

    def dismiss
      dialogue.clear
    end

    def walk(dx, dz)
      return if fight || !dialogue.empty? || ending?
      trail.walk(dx, dz)
      if !trail.inside && dx > 0 && trail.x >= 10.42 && trail.near == :east
        trail.cross(:east, frontier)
      end
    end

    def objective
      return "Carry the morning post." if ending?
      site = SITES[frontier]
      "#{site.name} / #{site.landmark}"
    end

    def foldport_hint
      if frontier > 0
        trail.inside ? "Leave through the south door." : "Wrack Steps is open. Follow the road east."
      elsif !trail.inside
        "Enter the Dead Letter Office under the red awning."
      elsif work.includes?("0/0")
        "Take the slip to the sorter at the middle counter."
      else
        "Read pigeonhole eleven at the left sorting rack."
      end
    end

    def interact
      return advance unless dialogue.empty?
      return if fight || ending?
      site = trail.site
      case trail.near
      when :west, :east
        say("Route plate", trail.place.zero? ? foldport_hint : objective) unless trail.cross(trail.near, frontier)
      when :hatch
        trail.hatch
      when :weight
        work << "weight"
        say("Pell", "A lead helmet weight. Put this on the dry balance pan and the gate should rise.")
      when :pan
        if work.includes?("weight")
          work << "ballast"
          say("Issa", "The balance reads one drowned shift. Someone put a price on the divers.")
        else
          say("Issa", "The pan needs ballast. Look for lead by the western pipe.")
        end
      when :lock
        if work.includes?("ballast")
          trail.lock
        else
          say("Orro", "The gate floats shut. Find a weight and load the pan.")
        end
      when :bell
        if work.includes?("cistern")
          say("Pell", "The bell is quiet. My people were here, and now the island knows it.")
        else
          @retry = party.to_json
          @fight = Fight.new(8, party.heroes)
          say("Pell", "Old lives cling to that shell. The shift bell is caught inside it.")
        end
      when :docket
        docket = DOCKETS[trail.place]
        key = "docket/#{trail.place}"
        if work.includes?(key)
          say(docket[2], "Signed and paid.")
        elsif trail.place == 7
          @retry = party.to_json
          @fight = Fight.new(9, party.heroes)
          say(docket[3], docket[4])
        else
          work << key
          party.cache
          say(docket[3], docket[4])
          say(docket[2], "Survey fee: four brass and a field salve.")
        end
      when :cut
        frontier >= 5 ? trail.cut : say("Maintenance skiff", "Both sails must be turning before the coast passage opens.")
      when :fixture
        i = trail.fixture.not_nil!
        f = WORKS[trail.place][i]
        if i > 0 && !work.includes?("#{trail.place}/#{i - 1}")
          say("Enna", WORKS[trail.place][i - 1].clue)
        else
          work << "#{trail.place}/#{i}"
          say(f.label, f.discovery)
        end
      when :door
        trail.door
      when :cache
        if caches.add?(trail.place)
          party.cache
          if trail.place == 2
            work << "divers"
            say("Pell", "Three divers signed this receipt after the flood. I want to read it at Wrack Steps.")
          end
          say("Pay tin", "Four brass and a field salve, wrapped in oilcloth.")
        else
          say("Enna", "Empty. I signed the receipt myself.")
        end
      when :witness
        if trail.place == 1 && work.includes?("divers") && !rescue_receipt
          @rescue_receipt = true
          party.cache
          say("Pell", "The three names from the forest pay tin! My crew signed out alive. Take my salvage share.")
        end
        say(site.witness, site.concern)
        say("Enna", ["Which pigeonhole has the cancellation?", "I'll carry their names with me.", "Someone marked this before the flood.", "Show me where you signed.", "Then let the whole island see the sails.", "You can still sign for your share.", "I hear the fourth.", "No street gets to disappear."][trail.place])
      when :seal
        if trail.place != frontier
          party.rest if trail.town?
          say(site.witness, trail.town? ? "Sleep on the dry landing. Your party is rested." : "The route east is open.")
        elsif idx = WORKS[frontier].each_index.find { |i| !work.includes?("#{frontier}/#{i}") }
          say(site.witness, WORKS[frontier][idx].clue)
        elsif {1, 2, 4, 7}.includes?(frontier)
          @retry = party.to_json
          @fight = Fight.new(frontier, party.heroes)
          say(site.witness, site.concern)
        else
          party.recruit if frontier == 3 || frontier == 5
          party.rest
          say(site.witness, site.concern)
          say("Enna", {0 => "No one cancels a street. I'll take this back to the sender.", 3 => "Bring your stamp, Issa. We need your real signature.", 5 => "Orro, bring the counterseal. We'll climb together.", 6 => "All four of us heard it. Open the drumhouse."}[frontier])
          @frontier += 1
        end
      end
    end

    def retry
      return unless fight.try(&.lost?)
      @party = Party.from_json(@retry.not_nil!)
      @fight = Fight.new(fight.not_nil!.site, party.heroes)
    end

    def action(move)
      return unless b = fight
      return if move == :salve && party.salves <= 0
      return unless b.act(move)
      party.salves -= 1 if move == :salve
      return unless b.hp <= 0
      party.reward(b.site)
      say("Receipt", "#{b.name} cleared. The field purse now holds #{party.coins} brass. Each companion received experience.")
      if b.site == 9
        work << "docket/7"
        party.rest
        say("Orro", "Day shift has the hand. The watch paid our whole crew in brass and fresh ink.")
        @fight = nil
        @retry = nil
        return
      end
      if b.site == 8
        work << "cistern"
        say("Pell", "Hear it? Three strokes for the crew. At last they can sign off.")
        @fight = nil
        @retry = nil
        return
      end
      if frontier == 1
        party.recruit
        say("Pell", "A helmet bell. They made it to the forest. I'm coming with you.")
      elsif frontier == 7
        say("Orro", "Four hands. Four shifts. Turn the wheel.")
        say("Enna", "At dawn I took the post by boat. Every door still had a number.")
      else
        say("Enna", frontier == 2 ? "Kiln ash on the ribbon. Follow it to the tally house." : "The wind deck is turning. The northern pass is clear.")
      end
      @frontier += 1
      @fight = nil
      @retry = nil
    end

    # Places the campaign's district scene in *world*.
    def attach(world : Garnet::World) : self
      trail.world = world
      self
    end

    # Releases the district scene.
    def close : Nil
      trail.close
    end

    # Raises unless the campaign may be saved now.
    def check_saveable : Nil
      raise "Finish the encounter before saving." if fight
    end

    # Writes the campaign to *path* atomically (tools and specs; the game
    # saves through `Garnet::Storage` slots).
    def save(path)
      check_saveable
      Garnet::Storage.write_atomic(path, to_json)
    end

    def self.load(path, world : Garnet::World? = nil)
      restore(from_json(File.read(path)), world)
    end

    # Validates a decoded campaign and places its district in *world*.
    def self.restore(g : Campaign, world : Garnet::World? = nil) : Campaign
      g.trail.world = world
      valid = g.version == 1 && (0..8).includes?(g.frontier) && (0..7).includes?(g.trail.place) && g.trail.place <= g.frontier
      t = g.trail
      valid &&= case t.cellar
                when 0    then !t.inside || t.town?
                when 1, 2 then t.place == 6 && t.inside
                else           false
                end
      valid &&= t.x.abs <= t.width_limit && (t.north_limit..4.6).includes?(t.z)
      ids = g.party.heroes.map(&.id)
      valid &&= (1..4).includes?(ids.size) && ids == (0...ids.size).to_a && g.party.heroes.all? { |h| h.xp >= 0 && (0..h.max_hp).includes?(h.hp) && (0..8).includes?(h.mp) && (0..2).includes?(h.branch) && (0..2).includes?(h.mastery) && (h.mastery == 0 || h.branch > 0) && h.points >= 0 && (!h.certified || h.mastery > 0) && (0..3).includes?(h.liners) && (0..2).includes?(h.liner) && (h.liner == 0 || h.liners.bits_set?(1 << (h.liner - 1))) }
      valid &&= g.party.coins >= 0 && g.party.salves >= 0 && g.trail.x.finite? && g.trail.z.finite?
      raise InvalidSlot.new("Incompatible or damaged ledger") unless valid && t.restore_footing
      g
    end
  end
end
