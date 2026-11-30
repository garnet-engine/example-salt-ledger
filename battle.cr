require "json"

module Ledger
  NAMES    = ["Enna", "Pell", "Issa", "Orro"]
  JOBS     = ["Courier", "Salvager", "Kiln clerk", "Surveyor"]
  BRANCHES = [["Express", "Bonded"], ["Ballast", "Grapnel"], ["Banked", "Glaze"], ["Plumb", "Level"]]

  class Hero
    include JSON::Serializable
    getter id : Int32
    property hp : Int32, mp = 8, xp = 0, gear = false, branch = 0

    property certified = false
    property mastery = 0, liner = 0, liners = 0

    def points
      {4, xp//4}.min - (certified ? 2 : 0) - (branch.zero? ? 0 : 1) - (mastery.zero? ? 0 : 1)
    end

    RITES = [["Return post", "Safe passage"], ["Sounding line", "Lifeline"], ["Flash kiln", "Anneal"], ["Fault line", "Equalize"]]

    def rite_name(choice = mastery)
      RITES[id][choice == 2 ? 1 : 0]
    end

    def initialize(@id)
      @hp = 0
      @hp = max_hp
    end

    def level
      1 + xp//8
    end

    def max_hp
      [24, 32, 22, 25][id] + (level - 1)*3
    end

    def attack
      [4, 5, 3, 4][id] + level - 1 + (gear ? 2 : 0) + (id == 1 && branch == 2 ? 3 : 0)
    end

    def heal(n)
      @hp = {hp + n, max_hp}.min
    end
  end

  class Fight
    getter hp : Int32, round = 0, counter = 0, turn = 0, burn = 0, marked = false
    getter log = "Read the tell before you commit."
    getter name : String, site : Int32
    @guard = Set(Int32).new

    def initialize(@site : Int32, @crew : Array(Hero))
      @name, @hp = {1 => {"Clamp Widow", 18}, 2 => {"Resin Tick", 22}, 4 => {"Harrow Kite", 46}, 7 => {"Writ Engine", 82}, 8 => {"Nacre Witness", 58}, 9 => {"Night Dial", 84}}[@site]
    end

    def heavy?
      return round.even? if @site == 9
      @site == 4 ? round % 3 == 2 : (@site == 7 ? round % 3 != 0 : round.odd?)
    end

    def ward?
      @site == 7 && heavy?
    end

    def tell
      move = case @site
             when 1 then heavy? ? "Shell clamp" : "Pincer"
             when 2 then heavy? ? "Amber drop" : "Resin prick"
             when 9 then heavy? ? "Midnight / ink drain" : "Minute hand"
             when 8 then heavy? ? "Siphon / heals per unguarded ally" : "Glass ribbon"
             when 4 then heavy? ? "Stooping dive" : "Wing rake"
             else        heavy? ? "Armored levy" : "Seal press"
             end
      heavy? ? "#{move} / HEAVY, all allies" : "#{move} / #{NAMES[@crew[target].id]}"
    end

    def target
      living = @crew.each_index.select { |i| @crew[i].hp > 0 }.to_a
      living.empty? ? 0 : living[round % living.size]
    end

    def lost?
      @crew.all? { |a| a.hp <= 0 }
    end

    getter last_actor = -1, last_move = :none
    getter hit_targets = Set(Int32).new

    def act(move : Symbol)
      return false if lost? || hp <= 0
      a = @crew[turn]
      return false if move == :rite && (a.mastery.zero? || a.mp < 3)
      return false if move == :stamp && a.mp < 2
      @last_actor, @last_move = turn, move
      @hit_targets.clear
      case move
      when :strike
        damage = a.attack + counter + (marked ? (a.id == 0 && a.branch == 1 ? 6 : 3) : 0)
        damage = 1 if ward? && counter == 0
        @hp -= damage
        @log = "#{NAMES[a.id]} strikes for #{damage}."
        @counter = 0
        @marked = false
      when :stamp
        return false if a.mp < 2
        a.mp -= 2
        @hp -= (a.liner == 2 ? 3 : 0) + [5, 7, 8, 9][a.id] + a.level + (a.id == 3 && a.branch == 1 ? 4 : 0)
        @marked = true if a.id == 0
        @guard << turn if a.id == 1 || (a.id == 0 && a.branch == 2)
        @burn = a.branch == 1 ? 4 : 2 if a.id == 2
        a.heal(6) if a.id == 3 && a.branch == 2
        @log = "#{NAMES[a.id]} casts #{["Postmark", "Pressure", "Kilnfire", "Datum"][a.id]}."
      when :focus
        a.mp = {8, a.mp + (a.certified ? 3 : 1)}.min
        case a.id
        when 0
          @marked = true
        when 1
          @guard << turn
        when 2
          @burn = {burn, a.certified ? 4 : 2}.max
        when 3
          @crew.select { |h| h.hp > 0 }.min_by(&.hp).heal(a.certified ? 9 : 4)
        end
        @log = "#{NAMES[a.id]} draws ink from the field seal."
      when :rite
        a.mp -= 3
        if a.mastery == 1
          @hp -= [9, 11, 8, 14][a.id] + a.level + (a.liner == 2 ? 3 : 0)
          @marked = true if a.id == 0
          @counter = 5 if a.id == 1
          @burn = 5 if a.id == 2
        else
          @crew.each_with_index do |ally, i|
            next if ally.hp <= 0
            @guard << i
            ally.heal([2, 4, 5, 3][a.id])
            ally.mp = {8, ally.mp + 1}.min if a.id == 3
          end
        end
        if a.branch == 1
          @hp -= 3
        else
          a.heal(4)
        end
        @log = "#{NAMES[a.id]} casts #{a.rite_name}."
      when :brace
        @guard << turn
        @log = "#{NAMES[a.id]} braces."
      when :salve
        a.heal(12)
        @log = "#{NAMES[a.id]} applies a salve."
      else
        return false
      end
      @turn += 1
      while turn < @crew.size && @crew[turn].hp <= 0
        @turn += 1
      end
      if turn >= @crew.size && hp > 0
        @hp -= 2 if burn > 0
        @burn = {burn - 1, 0}.max
        if hp > 0
          victim = target
          @crew.each_with_index do |h, i|
            next if h.hp <= 0 || (!heavy? && i != victim)
            damage = heavy? ? 7 + @site//3 : 3 + @site//3
            if @guard.includes?(i)
              damage = h.id == 1 && h.branch == 1 ? 0 : 1
              @counter = 5 if heavy?
            end
            h.mp = {0, h.mp - 1}.max if (@site == 2 || (@site == 9 && heavy?)) && !@guard.includes?(i)
            unless @guard.includes?(i)
              @hit_targets << i
              @hp = {58, @hp + 2}.min if @site == 8 && heavy?
            end
            damage -= 2 if h.liner == 1
            h.hp = {0, h.hp - {0, damage - (h.id == 2 && h.branch == 2 ? 2 : 0)}.max}.max
          end
        end
        @guard.clear
        @round += 1
        @turn = @crew.index { |h| h.hp > 0 } || 0
      end
      true
    end
  end
end
