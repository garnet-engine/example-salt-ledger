require "json"
require "./works"
require "./stage"

module Ledger
  record Site, name : String, landmark : String, witness : String, concern : String, ground : Int32, roof : Int32
  SITES = [
    Site.new("Foldport", "Dead Letter Office", "Mail sorter", "The tide reached pigeonhole twelve. Your mother's letter was in eleven.", 0xa69b77, 0x336572),
    Site.new("Wrack Steps", "Stranded mail cage", "Pell", "Three helmets went down this stair. Only mine came back.", 0xceb284, 0x435957),
    Site.new("Sallow Weald", "Ribbon tree", "Resin tapper", "Someone tied a blue ribbon to every tree above the new waterline.", 0x77834d, 0x507445),
    Site.new("Kilnwick", "Tally House", "Issa", "Those are my numerals on the cancellation. I thought I was buying us one firing.", 0xbd865f, 0x994e39),
    Site.new("Pleat Fields", "Wind deck", "Linen dyer", "These sails used to dry wedding linen. Now they warn us when the gates lift.", 0xb5a358, 0x88804c),
    Site.new("Plumbrest", "Weighing Room", "Orro", "I taught my deputy that a ledger must balance. I forgot to ask who pays.", 0x828395, 0x635b86),
    Site.new("Needle Rise", "Survey cairn", "Gauge tender", "Listen to the weights. Four knocks means the drum has begun to turn.", 0x797b8d, 0x585c79),
    Site.new("Drumhouse", "Brass intake", "Deputy Vine", "There is one dry street left on the plan. Let me keep it that way.", 0x776856, 0xa98550),
  ]

  class Trail
    include JSON::Serializable

    @[JSON::Field(ignore: true)]
    @stage : Stage?
    # The World the district scene lives in. Without one (headless specs and
    # tools) the stage creates a private World.
    @[JSON::Field(ignore: true)]
    property world : Garnet::World?

    def stage
      @stage ||= Stage.new(@world ||= Garnet::World.new, self)
    end

    # Releases the district scene's entities.
    def close : Nil
      @stage.try(&.close)
      @stage = nil
    end

    def initialize
    end

    getter facing = 1
    getter north = false, south = false
    getter place = 0
    getter x = -8.95
    getter z = 3.10
    getter inside = false
    getter cellar = 0

    def location
      return cellar == 1 ? "Underweir / Ballast Gallery" : "Underweir / Bell Cistern" if cellar > 0
      inside ? site.landmark : site.name
    end

    def hatch
      return false unless near == :hatch
      @inside = !inside
      @cellar = inside ? 1 : 0
      @x = inside ? -5.3 : 6.3
      @z = inside ? 2.6 : 3.7
      stage.populate(self)
      true
    end

    def lock
      return false unless near == :lock
      @cellar = cellar == 1 ? 2 : 1
      @x = cellar == 2 ? -5.2 : 5.4
      @z = cellar == 2 ? 2.6 : -1.1
      stage.populate(self)
      true
    end

    def plan
      District.all[place]
    end

    def site
      SITES[@place]
    end

    def town?
      {0, 3, 5}.includes?(@place)
    end

    def walk(dx, dz)
      unless dx.zero? && dz.zero?
        @south = dz > 0 && dz.abs > dx.abs*1.2
        @north = dz < 0 && dz.abs > dx.abs*1.2
        @facing = dx < 0 ? -1 : 1 if dx.abs > 0.001
      end
      limit = width_limit
      steps = {1, ({dx.abs, dz.abs}.max/0.12).ceil.to_i}.max
      steps.times do
        nx = (@x + dx/steps).clamp(-limit, limit)
        nz = (@z + dz/steps).clamp(north_limit, 4.6)
        @x = nx unless nx == @x || stage.blocked?(nx, z)
        @z = nz unless nz == @z || stage.blocked?(x, nz)
      end
      stage.place_traveler(self)
    end

    def width_limit
      cellar > 0 ? 6.3 : (inside ? 4.0 : 10.5)
    end

    def north_limit
      inside ? -1.6 : -3.0
    end

    def height(x, z)
      floor = ground_height(x, z)
      return floor if inside || place != 2
      dx, dz = x + 0.50, z - 0.39
      along, across = dx*0.588 - dz*0.809, dx*0.809 + dz*0.588
      return floor unless across.abs < 0.73 && along.abs < 1.46
      floor + 0.22*(1.0 - (along/1.46)**2)
    end

    def ground_height(x, z)
      return 0.0 if inside
      case place
      when 6 then 0.14*(x + 8) + 0.11*Math.sin(z*0.85)
      when 4
        lip = 5.33 + 0.68*Math.sin(x*0.38) + 0.19*Math.sin(x*0.94 + 0.4)
        0.14*Math.cos(x*0.37) - (z - lip).clamp(0.0, 2.0)*1.16
      when 1 then (4.5 - z)*0.085
      when 2 then 0.12*Math.sin(x*0.65)*Math.cos(z*0.72)
      else        0.0
      end
    end

    # Old version-one slots can predate a district's current arrangement.
    # Recover only a covered position and keep the party in the same room.
    def restore_footing
      return true unless stage.blocked?(x, z)
      80.times do |ring|
        distance = (ring + 1)*0.17
        32.times do |i|
          angle = i*Math::TAU/32
          nx, nz = x + distance*Math.cos(angle), z + distance*Math.sin(angle)
          next if nx.abs > width_limit || !(north_limit..4.6).includes?(nz) || stage.blocked?(nx, nz)
          @x, @z = nx, nz
          stage.traveler << Tracks.new
          stage.place_traveler(self)
          return true
        end
      end
      false
    end

    def fixture
      r = stage.nearest
      r.index if r && r.kind == :fixture
    end

    def cut
      return false unless near == :cut
      @place = place == 1 ? 4 : 1
      @x = 1.6
      @z = 4.1
      stage.populate(self)
      true
    end

    def near
      stage.nearest.try(&.kind) || :none
    end

    def door
      return false unless near == :door
      @inside = !inside
      @x = inside ? 0.0 : plan.seal[0]
      @z = inside ? 2.8 : plan.seal[1] + 0.55
      stage.populate(self)
      true
    end

    def cross(exit, frontier)
      return false unless near == exit
      step = exit == :east ? 1 : (exit == :west ? -1 : 0)
      return false if step == 0 || !((0..{frontier, 7}.min).includes?(place + step))
      @place += step
      gate = step > 0 ? plan.west : plan.east
      @x = gate[0] + 0.55*step
      @z = gate[1]
      stage.populate(self)
      true
    end
  end
end
