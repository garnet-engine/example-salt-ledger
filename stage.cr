require "garnet-scene"
require "./set_library"
require "./district"

module Ledger
  struct Reach < Garnet::Component
    getter kind : Symbol, width : Float64, depth : Float64, index : Int32, solid : Float64

    def initialize(@kind, @width, @depth, @index = -1, @solid = 0.0)
    end
  end

  record Footstep, x : Float64, z : Float64, heading : Int32, north : Bool, distance : Float64, south : Bool = false do
    def gait
      (distance/0.28).to_i % 4
    end
  end

  struct Tracks < Garnet::Component
    @steps = Deque(Footstep).new

    def follow(t)
      previous = @steps.last?
      stride = previous ? Math.hypot(t.x - previous.x, t.z - previous.z) : 0.0
      return if previous && stride < 0.09
      length = stride + (previous.try(&.distance) || 0.0)
      @steps << Footstep.new(t.x, t.z, t.facing, t.north, length, t.south)
      while @steps.size > 2 && length - @steps[1].distance > 3.2
        @steps.shift
      end
    end

    def latest
      @steps.last
    end

    def behind(meters)
      mark = @steps.last.distance - meters
      return @steps.first if mark <= @steps.first.distance
      @steps.each_cons_pair do |a, b|
        next if b.distance < mark
        u = ((mark - a.distance)/(b.distance - a.distance)).clamp(0.0, 1.0)
        return Footstep.new(a.x + (b.x - a.x)*u, a.z + (b.z - a.z)*u, b.heading, b.north, mark, b.south)
      end
      @steps.last
    end
  end

  class Stage
    alias Transform = Garnet::Scene::Components::Transform3D
    alias Position = Garnet::Math::Vec3
    getter world : Garnet::World
    getter root : Garnet::Entity
    getter landmarks : Garnet::Entity
    getter dressing : Garnet::Entity
    getter traveler : Garnet::Entity
    @walls = [] of Tuple(Garnet::Math::Mat4, Footprint)

    # Builds the district scene under a new root in *world*, the game's
    # World (specs pass a private one).
    def initialize(@world : Garnet::World, t)
      @root = world.create
      @landmarks = world.create(root)
      @dressing = world.create(root)
      @traveler = world.create(root)
      populate(t)
    end

    def populate(t)
      world.destroy(@landmarks)
      @landmarks = world.create(root)
      world.destroy(@dressing)
      design = t.cellar == 0 ? "#{t.inside ? "room" : "site"}#{t.place}" : (t.cellar == 1 ? "ballast_gallery" : "bell_cistern")
      @dressing = world.resource?(Data::Registry).try(&.instantiate(design, node: "dressing").root) || SetLibrary.instance.build(design)
      world.adopt(dressing, root)
      dressing.each do |e|
        if local = e[Transform]?
          x, _, z, _ = local.matrix.transform(0_f32, 0_f32, 0_f32)
          e << Transform.new(Garnet::Math::Mat4.identity.translate(0_f32, t.height(x, z).to_f32, 0_f32)*local.matrix)
        end
      end
      @walls.clear
      world.query(Footprint) do |e, box|
        if inv = world_transform_3d(e).inverse_affine_3d?
          @walls << {inv, box}
        end
      end
      if t.inside && t.cellar == 0
        @walls << {Garnet::Math::Mat4.identity.translate(0_f32, 0_f32, 2_f32), Footprint.new(9_f32, 0.84_f32)}
      elsif !t.inside && t.place == 2
        [{-9.8, 2.8}, {9.9, 2.1}].each do |x, z|
          @walls << {Garnet::Math::Mat4.identity.translate(-x.to_f32, 0_f32, -z.to_f32), Footprint.new(0.43_f32, 0.43_f32)}
        end
      end
      traveler << Tracks.new
      place_traveler(t)
      if t.cellar > 0
        if t.cellar == 1
          add(:hatch, -5.3, 3.2, 1.1, 1.1)
          add(:weight, -2.8, -0.8, 1.0, 1.0, solid: 0.25)
          add(:pan, 2.8, 2.8, 1.0, 1.0, solid: 0.25)
          add(:lock, 5.6, -1.1, 1.1, 1.1)
        else
          add(:lock, -5.2, 2.9, 1.2, 1.1)
          add(:bell, 2.0, -0.8, 1.1, 1.1, solid: 0.32)
        end
        return
      end
      if t.inside
        add(:door, 0, 4.1, 4.2, 0.95)
      else
        if docket = DOCKETS[t.place]?
          add(:docket, docket[0], docket[1], 1.08, 1.08, solid: 0.30)
        end
        add(:west, *t.plan.west, 0.95, 1.25)
        add(:east, *t.plan.east, 0.95, 1.25)
        add(:cache, *t.plan.cache, 1.3, 1.15, solid: 0.32)
        add(:witness, *t.plan.witness, 1.35, 1.32, solid: 0.23)
        add(:hatch, 6.3, 3.7, 1.05, 1.10) if t.place == 6
        add(:cut, 1.6, 4.1, 0.85, 0.7) if {1, 4}.includes?(t.place)
      end
      focus = t.inside ? {0.0, -1.45} : t.plan.seal
      add(t.town? && !t.inside ? :door : :seal, *focus, 1.18, 1.16)
      if t.town? == t.inside
        WORKS[t.place].each_with_index { |f, i| add(:fixture, f.x, f.z, 1.05, 1.05, i, 0.28) }
      end
    end

    private def add(kind, x, z, w, d, index = -1, solid = 0.0)
      e = world.create(landmarks)
      e << Transform.new(position: Position.new(x.to_f32, 0_f32, z.to_f32))
      e << Reach.new(kind, w.to_f64, d.to_f64, index, solid)
    end

    def node(kind, index = -1)
      landmarks.find { |e| a = e[Reach]; a.kind == kind && a.index == index }.not_nil!
    end

    def point(kind, index = -1)
      x, _, z, _ = world_transform_3d(node(kind, index)).transform(0_f32, 0_f32, 0_f32)
      {x.to_f64, z.to_f64}
    end

    def tracks
      traveler[Tracks]
    end

    def place_traveler(t)
      tracks.follow(t)
      traveler << Transform.new(position: Position.new(t.x.to_f32, t.height(t.x, t.z).to_f32, t.z.to_f32))
    end

    # Removes this stage's entities from the world.
    def close : Nil
      world.destroy(root) unless root.dead?
    end

    def blocked?(x, z)
      blocked = false
      landmarks.each do |e|
        r = e[Reach]
        next if r.solid.zero?
        px, _, pz, _ = world_transform_3d(e).transform(0_f32, 0_f32, 0_f32)
        blocked = true if (x - px)**2 + (z - pz)**2 < r.solid**2
      end
      blocked || inside_footprint?(x, z)
    end

    def inside_footprint?(x, z)
      @walls.any? do |inv, box|
        lx, _, lz, _ = inv.transform(x.to_f32, 0_f32, z.to_f32)
        lx.abs < box.width/2 && lz.abs < box.depth/2
      end
    end

    def nearest
      x, _, z, _ = world_transform_3d(traveler).transform(0_f32, 0_f32, 0_f32)
      closest = nil.as(Reach?)
      best = Float64::INFINITY
      landmarks.each do |e|
        r = e[Reach]
        px, _, pz, _ = world_transform_3d(e).transform(0_f32, 0_f32, 0_f32)
        dx, dz = (x - px).abs, (z - pz).abs
        distance = dx*dx + dz*dz
        if dx < r.width && dz < r.depth && distance < best
          closest = r
          best = distance
        end
      end
      closest
    end

    private def world_transform_3d(entity : Garnet::Entity) : Garnet::Math::Mat4
      Garnet::Scene::Transforms.cached_3d?(entity) || Garnet::Scene.compose_world_3d(entity)
    end
  end
end
