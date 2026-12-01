require "./world"
require "./landmarks"
require "./hinterland"
require "./waterfront"
require "./static_scenery"
require "./paint"
require "./birds"
require "./assemblies"
require "garnet-scene"
require "garnet-model"
require "./lookahead"
require "./shaders/*"

module Ledger
  alias G = Garnet::Graphics
  alias S = Garnet::Scene::Components
  alias M = Garnet::Math
  alias V = M::Vec3
  alias Mat = M::Mat4
  alias Color = Garnet::Color

  TEXTURES = {} of String => G::Texture

  def self.texture(file : String) : G::Texture
    TEXTURES[file] ||= G::Texture.load(asset(file), StagedDecoder.new)
  end

  class Landscape
    @world : Garnet::World
    getter stage : Stage
    @parent : Garnet::Entity
    @sea : Garnet::Entity
    @sky : Color = Color::BLACK
    FRAME        = G::RenderTarget.new(1536, 960)
    SKY_SHADER   = G::Fragment3D.new(Shaders::Sky::SKY_FRAGMENT, Shaders::Sky::SkyParameters)
    BROOK_SHADER = G::Fragment3D.new(Shaders::Brook::BROOK_FRAGMENT, Shaders::Brook::BrookParameters)
    @stream : Garnet::Entity?
    @stream_mesh : G::Mesh3D?
    WATER_SHADER = G::Fragment3D.new(Shaders::Coast::COAST_FRAGMENT, Shaders::Coast::CoastParameters)
    @root : Garnet::Entity
    @camera : Garnet::Entity
    @feet : Array(Garnet::Entity)
    @actor : Array(Garnet::Entity)
    @party_root : Garnet::Entity
    @in_formation = false
    @dial : Garnet::Entity
    @dial_hand : Garnet::Entity
    @familiars = Ledger.texture("familiars.png")
    @burst : Garnet::Entity
    @stamps = Ledger.texture("stamps.png")
    @set : Garnet::Entity

    @foes : G::Texture = Ledger.texture("enemies.png")
    @kit = Assemblies.new
    @walls = Array(Garnet::Graphics::Material3D).new(13) { |i| Garnet::Graphics::Material3D.new(texture: Ledger.texture("wall-#{i}.jpg")) }
    @leaf = Array(Garnet::Graphics::Material3D).new(4) { |i| Garnet::Graphics::Material3D.new(texture: Ledger.texture("leaf-#{i}.png"), alpha: :cutout, cutoff: 0.48_f32) }
    @resident : G::Texture = Ledger.texture("residents.png")
    @ground = Array(G::Texture).new(12) { |i| Ledger.texture("ground-#{i}.jpg") }
    @walk = Ledger.texture("gait.png")
    @actions = Ledger.texture("crew-action.png")
    @atlas : G::Texture = Ledger.texture("crew.png")

    @location : Garnet::Entity?

    def project(point)
      @world.plugin?(Garnet::Scene::Plugin).try(&.scene.world_to_screen_3d(@camera, point)) || {480_f32, 285_f32}
    end

    private def world_transform_3d(entity : Garnet::Entity) : Mat
      Garnet::Scene::Transforms.cached_3d?(entity) || Garnet::Scene.compose_world_3d(entity)
    end

    @material = {} of Int32 => G::Material3D
    STONE = 0x58605d
    WOOD  = 0x684936
    BRASS = 0xc39c51
    CREAM = 0xe3cf9b

    private def self.lathe(points, sides)
      Garnet::Model::Geometry.revolve(points.map { |r, h| M::Vec2.new(r.to_f32, h.to_f32) }, sides: sides)
    end

    COLUMN   = lathe([{0, 0}, {1, 0}, {1, 1}, {0, 1}], 16)
    BOULDER  = lathe([{0, 0}, {0.84, 0}, {1, 0.28}, {0.65, 0.84}, {0.24, 1}, {0, 1}], 7)
    CANOPY   = lathe([{0, 0}, {0.68, 0.08}, {1, 0.38}, {0.75, 0.72}, {0.29, 1}, {0, 1}], 9)
    SPIRE    = lathe([{0, 0}, {1, 0}, {0.76, 0.48}, {0, 1}], 6)
    OUTCROPS = Array.new(6) { |i| Geology.outcrop(110 + i) }
    BLOCK    = Garnet::Model::Geometry.box

    def initialize(@stage)
      @world = stage.world
      @root = stage.root
      @sea = @world.create(@root)
      @parent = @root
      @camera = @world.create(@root)
      shadow = @world.create(@root)
      shadow << S::Camera3D.orthographic(32_f32)
      shadow << S::Transform3D.new(Mat.look_at(V.new(-16_f32, 19_f32, 11_f32), V.new).inverse_affine_3d?.not_nil!)
      @root << S::ShadowView3D.new(shadow, G::RenderTarget.new(1024, 1024), bias: 0.0025_f32, strength: 0.78_f32, filtered: true)
      @set = @world.create(@root)

      shade = G::Material3D.new(texture: Ledger.texture("shade.png"), alpha: :blend, unlit: true, casts_shadow: false)
      @feet = Array.new(6) do
        e = @world.create(@root)
        e << S::MeshDrawable3D.new(G::Mesh3D::PLANE, shade)
        e
      end
      @dial = @world.create(@root)
      @parent = @dial
      @dial_hand = watch_face
      @parent = @root
      @burst = @world.create(@root)
      @burst << S::Billboard3D.new
      @party_root = @world.create(stage.traveler)
      @actor = Array.new(6) { |i| e = @world.create(i < 4 ? @party_root : @root); e << S::Billboard3D.new(upright: true); e }
      # Scene::Plugin renders the district through @camera at FRAME's resolution.
      @root << S::Scene3DRoot.new
      @camera << S::Camera3D.perspective(0.74_f32)
      @camera << S::ScreenCamera3D.new(root: @root, target: FRAME, clear_color: @sky)
    end

    private def piece(mesh, x, y, z, w, h, d, c, tilt = 0, turn = 0)
      mat = @material[c] ||= begin
        paint = case c
                when WOOD, 0x382d26, 0x362e29, 0x483828                                   then "timber"
                when 0x483e33, 0x59503b, 0x4f4432                                         then "bark"
                when 0x336572, 0x635b86                                                   then "shingles"
                when STONE, 0xc7b99c, 0x66657a                                            then "masonry"
                when 0x435957, 0x585c79, 0x485857, 0x575366, 0xbac7c5                     then "shelf"
                when BRASS, 0x988051, 0xe79c45, 0xc88842                                  then "brass"
                when 0x994e39, 0xa06536, 0xa56349, 0xad6246, 0xb36346, 0x733e36, 0xb9754c then "terracotta"
                when 0x304345, 0x334c53, 0x36494d, 0x55546d                               then "iron"
                else                                                                           "limewash"
                end
        # Pigment supplies the hue. The swatch supplies variation at the
        # same spatial frequency on a roof, a wall return and a gate post.
        tint = case c
               when 0x983f32, 0x38656c, 0xe8c995 then Color.hex(c)
               when CREAM                        then Color.hex(c).lerp(Color::WHITE, 0.65_f32)
               else                                   Color.hex(c).lerp(Color::WHITE, 0.24_f32)
               end
        Paint.finish(paint, tint)
      end
      transform = Mat.identity.translate(x.to_f32, y.to_f32, z.to_f32).rotate_z(tilt.to_f32).rotate_y(turn.to_f32).scale(w.to_f32, h.to_f32, d.to_f32)
      transform = transform.translate(0_f32, 0.5_f32, 0_f32) if mesh == BLOCK
      mesh_node(mesh, transform, mat)
    end

    private def mesh_node(mesh, transform, material)
      node = @world.create(@parent)
      node << S::Transform3D.new(transform)
      node << S::MeshDrawable3D.new(mesh, material)
      node
    end

    private def group(x, y, z, angle = 0, &)
      previous = @parent
      @parent = @world.create(previous)
      @parent << S::Transform3D.new(Mat.identity.translate(x.to_f32, y.to_f32, z.to_f32).rotate_y(angle.to_f32))
      begin
        yield
      ensure
        @parent = previous
      end
    end

    private def house(x, z, id, roof, w, h, face)
      piece(BLOCK, x, 0, z, w, h, 2.5, CREAM)
      # Damp masonry, a projecting belt course and eaves wrap the facade onto
      # both gable returns. Each timber bay casts its own contact shadow.
      piece(BLOCK, x, -0.02, z, w + 0.07, 0.38, 2.56, STONE)
      [0.38, h*0.52, h - 0.15].each { |y| piece(BLOCK, x, y, z, w + 0.09, 0.08, 2.61, WOOD) }
      [-1, 1].each do |endwall|
        [-1.17, 0, 1.17].each { |bay| piece(BLOCK, endwall*w*0.501, 0.35, bay, 0.095, h - 0.35, 0.105, WOOD) }
      end
      mesh_node(G::Mesh3D::PLANE, Mat.identity.translate((x - w/2).to_f32, h.to_f32, (z + 1.26).to_f32).scale(w.to_f32, h.to_f32, 1_f32), @walls[face])
      [-1, 1].each { |sign| piece(BLOCK, x + sign*w*0.49, 0, z + 1.28, 0.095, h, 0.11, WOOD) }
      piece(BLOCK, x, 0, z + 1.48, 1.21, 0.09, 0.44, STONE)
      civic_finish(id, w, h, face)
      frontage = case id
                 when 3 then "potterfront"
                 when 5 then "surveyfront"
                 else        face == 0 ? "mailfront" : "loftfront"
                 end
      group(0, 0, 1.30) { @world.adopt(@kit.build(frontage), @parent) }
      [-1, 1].each do |side|
        group(side*(w*0.50 + 0.02), 0, 0, side*Math::PI/2) { @world.adopt(@kit.build("sidelights"), @parent) }
      end
      group(w*0.26, h + 0.31, -0.42) { @world.adopt(@kit.build("chimneypot"), @parent) } unless id == 3
      case id
      when 3
        piece(CANOPY, x, h - 0.2, z, w*0.61, 1.6, 1.69, roof)
        piece(COLUMN, x + 0.6, h + 0.7, z, 0.31, 1.6, 0.31, roof)
        piece(COLUMN, x + 0.6, h + 2.15, z, 0.38, 0.17, 0.38, CREAM)
      when 5
        piece(BLOCK, x, h, z, w + 0.45, 0.24, 2.9, roof)
        piece(COLUMN, x, h + 0.24, z, 0.8, 1.5, 0.8, CREAM)
        piece(SPIRE, x, h + 1.74, z, 1.15, 1.28, 1.15, roof)
      else
        rise = w*0.34
        gable = Garnet::Model::Geometry.loft([-1.25_f32, 1.25_f32].map { |depth| [V.new((-w/2).to_f32, 0_f32, depth), V.new((w/2).to_f32, 0_f32, depth), V.new(0_f32, rise.to_f32, depth)] }, caps: true)
        piece(gable, x, h, z, 1, 1, 1, CREAM)
        piece(BLOCK, x, h + 0.06, z + 1.27, w*0.96, 0.10, 0.09, WOOD)
        [-1, 0, 1].each { |bay| piece(BLOCK, x + w*bay*0.21, h + 0.09, z + 1.27, 0.08, rise*(bay.zero? ? 0.91 : 0.52), 0.09, WOOD) }
        [-1, 1].each do |s|
          piece(BLOCK, x + s*w*0.26, h + rise*0.46, z, w*0.67, 0.12, 2.83, roof, -s*0.60)
        end
      end
    end

    private def tree(x, z, s, r)
      group(x, 0, z, r.rand*Math::TAU) do
        piece(COLUMN, 0, 0, 0, 0.18*s, 2.85*s, 0.20*s, WOOD, 0.08)
        6.times do |i|
          a = i*Math::TAU/6
          bx, bz = Math.cos(a)*s, Math.sin(a)*s
          by = (2 + r.rand*1.0)*s
          branch = Garnet::Model::Geometry.tube([V.new(0_f32, s.to_f32, 0_f32), V.new((bx*0.44).to_f32, (by*0.75).to_f32, (bz*0.44).to_f32), V.new(bx.to_f32, by.to_f32, bz.to_f32)], (0.08*s).to_f32, sides: 7)
          piece(branch, 0, 0, 0, 1, 1, 1, WOOD)
          3.times { |j| leaves(bx, by - 0.43*s + j*s*0.20, bz, 2.18*s, 1.77*s, a + j*1.04, i % 2) }
        end
      end
    end

    private def leaves(x, y, z, w, h, angle, kind)
      trans = Mat.identity.translate(x.to_f32, y.to_f32, z.to_f32).rotate_y(angle.to_f32).translate((-w/2).to_f32, h.to_f32, 0_f32).scale(w.to_f32, h.to_f32, 1_f32)
      mesh_node(G::Mesh3D::PLANE, trans, @leaf[kind])
    end

    private def build(t)
      @stream = nil
      @stream_mesh = nil
      @world.destroy(@set)
      @set = @world.create(@root)
      @parent = @set
      id = t.place
      r = Random.new(313 + id)
      atmosphere(t)

      if t.cellar > 0
        piece(BLOCK, 0, -0.4, -5.7, 19, 5.6, 1.3, STONE)
        [-7, 7].each { |x| piece(BLOCK, x, -0.6, -1.0, 0.65, 4.7, 10.6, STONE) }
      elsif t.inside
        piece(BLOCK, 0, 0, -3, 13, 4, 0.35, CREAM)
        (-6..6).each { |i| piece(BLOCK, i, 0, -2.8, 0.10, 4, 0.2, WOOD) }
        5.times { |i| piece(BLOCK, i*1.8 - 3.6, 0, -2, 1.7, 1.0, 0.8, WOOD); piece(BLOCK, i*1.8 - 3.6, 1, -2, 1.8, 0.10, 0.95, BRASS) }
        12.times { |i| piece(BLOCK, r.rand(-4.0..4.0), 1.11, -2, 0.32, 0.13, 0.36, CREAM, r.rand*0.1) }
      else
        sky_parameters = Shaders::Sky::SkyParameters.new
        sky_parameters.sky = StaticArray[@sky.red, @sky.green, @sky.blue]
        sky = G::Material3D.new(program: SKY_SHADER, casts_shadow: false, parameters: G::ShaderParameters.new(sky_parameters))
        mesh_node(G::Mesh3D::PLANE, Mat.identity.translate(-95_f32, 59_f32, -54_f32).scale(190_f32, 67_f32, 1_f32), sky)
        ridge(id, -22, true)
        ridge(id, -12, false)
        yard_profile(id)
        if docket = DOCKETS[id]?
          x, z = docket[0], docket[1]
          group(x, t.height(x, z), z) do
            piece(COLUMN, 0, 0, 0, 0.27, 0.84, 0.27, WOOD)
            piece(BLOCK, 0, 0.84, 0, 0.8, 0.10, 0.61, BRASS)
            piece(BLOCK, 0, 0.95, 0, 0.56, 0.07, 0.43, CREAM)
            piece(COLUMN, -0.25, 0.95, 0.12, 0.08, 0.21, 0.08, 0x36494d)
          end
        end
        38.times do
          x, z = r.rand(-10.0..10.0), r.rand(-5.0..5.0)
          piece(BOULDER, x, 0, z, 0.035 + r.rand*0.11, 0.017 + r.rand*0.044, 0.09, STONE)
        end
        if t.town?
          facades = [] of Tuple(Garnet::Entity, Frontage)
          @world.query(Frontage) { |house_node, style| facades << {house_node, style} }
          facades.each do |house_node, style|
            @parent = house_node
            house(0.0, 0.0, id, t.site.roof, style.width, style.height, style.face)
          end
          @parent = @set
        elsif id == 2
          banks = Array.new(33) do |i|
            x = -4.33 + i*0.25
            z = 0.69 + 0.44*x + 0.16*Math.sin(1.2*x)
            [-1, 1].map do |side|
              edge = z + side*(0.31 + 0.08*Math.sin(i*0.76))
              V.new(x.to_f32, (t.ground_height(x, edge) + 0.065).to_f32, edge.to_f32)
            end
          end
          stream = Garnet::Model::Geometry.loft(banks, closed: false)
          @stream_mesh = stream
          @stream = mesh_node(stream, Mat.identity, G::Material3D.new(program: BROOK_SHADER, alpha: :blend, casts_shadow: false))
          18.times { |i| tree(r.rand(-19.0..19.0), -3.7 - r.rand*10, 0.9 + r.rand*0.80, r) }
          tree(-9.8, 2.8, 1.28, r)
          tree(9.9, 2.1, 1.52, r)
        elsif id == 4
          8.times do |row|
            z = -3.1 - row*0.61
            21.times { |j| x = j*0.92 - 9.0; leaves(x, t.height(x, z) + row*0.05, z, 1.11, 1.28 + r.rand*0.43, r.rand*0.6, 2) }
          end
          [-5, 0, 5].each { |x| piece(COLUMN, x, 0, -2.8, 0.13, 3.5, 0.13, WOOD); piece(BLOCK, x + 0.75, 2.6, -2.8, 1.55, 0.65, 0.05, CREAM, 0.10) }
        elsif id == 7
          mesh_node(COLUMN, Mat.identity.translate(0_f32, 0_f32, -4.7_f32).scale(2.3_f32, 4.5_f32, 2.3_f32), @walls[12])
          10.times { |i| piece(COLUMN, 0, 0.1 + i*0.46, -4.7, 2.38, 0.10, 2.38, WOOD) }
          [-6, -4, 4, 6].each { |x| piece(COLUMN, x, 0, -4, 0.65, 3.7, 0.65, STONE); piece(COLUMN, x, 3.35, -4, 0.82, 0.29, 0.82, BRASS) }
        else
          17.times do |i|
            x = r.rand(-15.0..15.0)
            next if x.abs < 4.8
            z = -5.45 - r.rand*6.5
            rock = OUTCROPS[i % OUTCROPS.size]
            piece(rock, x, t.height(x, z) - 0.35, z, 1.05 + r.rand*1.5, 0.72 + r.rand*(id == 1 ? 1.9 : 4.1), 1.1 + r.rand, (id == 6 ? 0x575366 : 0x485857), r.rand*0.22, r.rand*2.0)
          end
        end
        @parent = stage.node(:cache)
        rise = t.height(*t.plan.cache)
        piece(BLOCK, 0, rise, 0, 0.93, 0.43, 0.59, WOOD)
        [-0.33, 0.33].each { |x| piece(BLOCK, x, rise, 0, 0.07, 0.45, 0.61, BRASS) }
        @tin = lid = @world.create(@parent)
        @parent = lid
        piece(BLOCK, 0, 0, 0.28, 0.97, 0.12, 0.63, WOOD)
        piece(BLOCK, 0, 0.025, 0.60, 0.17, 0.12, 0.055, BRASS)
        @parent = @set
        [t.plan.west, t.plan.east].each do |x, z|
          y = t.height(x, z)
          piece(COLUMN, x, y, z - 0.75, 0.09, 1.24, 0.09, WOOD)
          piece(BLOCK, x, y + 0.85, z - 0.75, 0.85, 0.34, 0.13, CREAM)
        end
      end
      flight(t)
      fittings(t, r) if t.cellar == 0
      @kit.publish(@world)
      @parent = @set
      pack_furniture(t)
      ground_mesh(t)
      @parent = @set
    end

    private def ground_mesh(t)
      positions = [] of Float32
      uv = [] of Float32
      indices = [] of UInt32
      cols = t.inside ? 13 : 85
      rows = t.inside ? 10 : 42
      rows.times do |row|
        cols.times do |col|
          x = col - (cols - 1)/2
          z = row - (t.inside ? 4.0 : 31.0)
          y = t.ground_height(x.clamp(-11.0, 11.0), z.clamp(-6.0, t.place == 4 ? 8.0 : 5.0))
          unless t.inside
            # The beach falls to the east, towns sit on coastal shelves and the
            # mountain continues into a high valley behind the pass.
            if {0, 1}.includes?(t.place)
              shore = 5.1 + Math.sin(x*0.41)*0.4
              y -= {0.0, z - shore}.max*(t.place == 1 ? 0.47 : 1.05)
              y -= {0.0, -z - (t.place == 1 ? 4.9 : 12.0) - Math.sin(x*0.37)*1.3}.max*0.6
            elsif z < -5
              # Let the foreground rise into a wooded shoulder and fall away
              # again, exposing the farther watershed on the opposite slope.
              shoulder = ((-z - 5)/12).clamp(0.0, 1.0)
              y += Math.sin(shoulder*Math::PI)*(0.91 + 0.48*Math.cos(x*0.41))
            end
          end
          positions.concat([x.to_f32, y.to_f32, z.to_f32])
          uv.concat([((x + 14)/28).to_f32, ((z + 9)/17).to_f32])
          if row < rows - 1 && col < cols - 1
            a = (row*cols + col).to_u32
            n = cols.to_u32
            indices.concat([a, a + n, a + 1, a + 1, a + n, a + n + 1])
          end
        end
      end
      mesh = G::Mesh3D.new(G::Stream(Float32).new(positions), G::Stream(UInt32).new(indices), uvs: G::Stream(Float32).new(uv))
      mat = G::Material3D.new(texture: @ground[t.cellar > 0 ? 11 : (t.inside ? {0 => 8, 3 => 9, 5 => 10}[t.place] : t.place)], sampler: G::Sampler3D.new(wrap_u: :mirror, wrap_v: :mirror), physical: G::PhysicalMaterial3D.new(roughness: 0.92_f32))
      mesh_node(mesh, Mat.identity, mat)
    end

    def anchor(speaker, t)
      index = speaker == t.site.witness ? 4 : (NAMES.index(speaker) || 0)
      node = @actor[index]
      if f = WORKS[t.place].index { |item| item.label == speaker }
        node = stage.node(:fixture, f) if t.inside == t.town?
      elsif speaker == "Pay tin" && !t.inside
        node = stage.node(:cache)
      end
      x, y, z, _ = world_transform_3d(node).transform(0_f32, 1.83_f32, 0_f32)
      project(V.new(x, y, z))
    end

    # Brings the district scene up to date with the campaign
    # (`ledger.landscape`, PostUpdate). The World's schedule animates the
    # rotors and birds; this places actors, camera and effects.
    def update(game, time, moving, impact, stamp, survey = false)
      t = game.trail
      party = game.party.heroes.size
      battle = !!game.fight
      key = stage.dressing
      if key != @location
        build(t)
        @location = key
      end
      if !t.inside && (lid = @tin)
        lid << S::Transform3D.new(Mat.identity.translate(0_f32, (t.height(*t.plan.cache) + 0.43).to_f32, -0.3_f32).rotate_x(game.caches.includes?(t.place) ? -1.54_f32 : 0_f32))
      end
      focus = V.new((battle ? 0.0 : t.x*0.76).to_f32, (t.height(t.x, t.z) + 1.18).to_f32, (t.z*0.44 - 0.6).to_f32)
      focus = V.new(focus.x, focus.y + (t.inside ? 0.12_f32 : 0.37_f32), focus.z)
      if t.inside
        focus = V.new((t.x*0.76).to_f32, 1.02_f32, (0.45 + t.z*0.50).to_f32)
      end
      view = Mat.look_at(focus + (t.inside && !battle ? V.new(1.0_f32, 4.1_f32, 9.2_f32) : V.new(2.15_f32, 4.5_f32, 11.8_f32)), focus)
      if battle
        focus = V.new(-0.29_f32, (t.height(0, 0) + 1.05).to_f32, 1.6_f32)
        view = Mat.look_at(focus + V.new(1.35_f32, 3.1_f32, 9.2_f32), focus)
      end
      view = Mat.look_at(V.new(0_f32, 19.5_f32, 7.4_f32), V.new(0_f32, 0_f32, -0.95_f32)) if survey
      @camera << S::Transform3D.new(view.inverse_affine_3d?.not_nil!)
      @camera << S::Camera3D.perspective(0.74_f32)
      night = game.fight.try(&.site) == 9
      @dial << S::Visibility.new(night)
      if night
        @dial << S::Transform3D.new(Mat.identity.translate(2.7_f32, (t.height(2.7, 0) + 1.7 + Math.sin(time*2)*0.12).to_f32, 0_f32).rotate_z((Math.sin(time*3)*0.07).to_f32))
        @dial_hand << S::Transform3D.new(Mat.identity.translate(0_f32, 0_f32, 0.38_f32).rotate_z((-time*2).to_f32))
      end
      if battle != @in_formation
        @world.reparent(@party_root, battle ? @root : stage.traveler)
        @in_formation = battle
      end
      @actor.each_with_index do |e, i|
        if i == 5
          index = t.cellar > 0 ? 4 : ({1 => 0, 2 => 1, 4 => 2, 7 => 3}[t.place]? || 0)
          size = battle ? [3.0_f32, 2.7_f32, 3.3_f32, 3.9_f32, 3.71_f32][index] : 0.001_f32
          tex = G::TextureRegion.new(@foes, index*320, 0, width: 320, height: 320)
          e << S::Visibility.new(battle && !night)
          e << G::Components::Sprite.new(tex, width: size*(1 + (game.fight.try(&.heavy?) ? 0.07*Math.sin(time*5 + index) : 0)).to_f32, height: size*(1 - impact*0.22).to_f32, anchor_x: 0.5_f32, anchor_y: 1_f32)
          e << S::Transform3D.new(position: V.new(2.7_f32, (t.height(2.7, 0.0) + (index == 2 ? 0.36 + Math.sin(time*3)*0.21 : 0.0)).to_f32, 0_f32))
          next
        end
        npc = i == 4
        visible = npc ? (!battle && t.cellar == 0) : i < party
        idx = npc ? t.place : i
        stride = i == 0 ? stage.tracks.latest : stage.tracks.behind(i*0.84)
        heading, north = t.facing, t.north
        x, z = if npc
                 t.inside ? {0.0, -1.6} : t.plan.witness
               elsif battle
                 {-4 + i*1.25, 0.34 + (i % 2)*0.54}
               elsif i.zero?
                 {t.x, t.z}
               else
                 step = stage.tracks.behind(i*0.84)
                 heading, north = step.heading, step.north
                 {step.x, step.z}
               end
        size = visible ? 1.82_f32 : 0.001_f32
        pose = north && !battle ? 3 : (moving ? 1 + (time*7.0 + i*0.3).to_i % 2 : 0)
        pose += 4 if heading < 0 && !battle
        stretch = 1.0
        reach = 1.0
        action_row = -1
        if (fight = game.fight) && impact > 0 && !npc
          beat = Math.sin(Math::PI*(1 - impact*2))
          if i == fight.last_actor
            case fight.last_move
            when :strike
              action_row = 0
              x += 0.92*beat
              reach += 0.12*beat
            when :stamp, :rite, :focus
              action_row = 1
              stretch += 0.08*beat
            when :brace
              action_row = 2
              stretch -= 0.04*beat
              reach += 0.12*beat
            end
          end
          if fight.hit_targets.includes?(i) && impact < 0.23
            action_row = 3
            x -= 0.19*beat
            stretch -= 0.08*beat
          end
        end
        region = npc ? G::TextureRegion.new(@resident, idx*160, 0, width: 160, height: 160) : G::TextureRegion.new(@atlas, idx*192, pose*192, width: 192, height: 192)
        if moving && !battle && !npc
          row = if stride.north || stride.south
                  (stride.north ? 8 : 10) + (stride.gait//2)
                else
                  stride.gait + (heading < 0 ? 4 : 0)
                end
          region = G::TextureRegion.new(@walk, idx*192, row*192, width: 192, height: 192)
        end
        region = G::TextureRegion.new(@actions, idx*192, action_row*192, width: 192, height: 192) if action_row >= 0
        e << S::Visibility.new(visible)
        e << G::Components::Sprite.new(region, width: size*reach.to_f32, height: size*stretch.to_f32, anchor_x: 0.5_f32, anchor_y: 1_f32)
        position = V.new(x.to_f32, t.height(x, z).to_f32, z.to_f32)
        position -= V.new(t.x.to_f32, t.height(t.x, t.z).to_f32, t.z.to_f32) unless npc || battle
        e << S::Transform3D.new(position: position)
      end
      @actor.each_with_index do |e, i|
        shadow = @feet[i]
        shadow << S::Visibility.new(e[S::Visibility].visible?)
        pos = world_transform_3d(e)
        x, _, z, _ = pos.transform(0_f32, 0_f32, 0_f32)
        size = i == 5 ? 1.57_f32 : 0.91_f32
        shadow << S::Transform3D.new(Mat.identity.translate(x - size/2, (t.height(x, z) + 0.04).to_f32, z - 0.22_f32).rotate_x((-Math::PI/2).to_f32).scale(size, 0.57_f32, 1_f32))
      end
      if (brook = @stream) && (bed = @stream_mesh)
        brook_parameters = Shaders::Brook::BrookParameters.new
        brook_parameters.time = time.to_f32
        brook << S::MeshDrawable3D.new(bed, G::Material3D.new(program: BROOK_SHADER, alpha: :blend, casts_shadow: false, parameters: G::ShaderParameters.new(brook_parameters)))
      end
      @burst << S::Visibility.new(battle && impact > 0 && stamp >= 0)
      if battle && impact > 0 && stamp >= 0
        phase = (1 - impact*2).clamp(0.0, 1.0)
        scale = (1.48 + 2.2*Math.sin(phase*Math::PI*0.72)).to_f32
        fight = game.fight.not_nil!
        summon = fight.last_move == :rite
        ally = fight.last_move == :focus || (summon && game.party.heroes[fight.last_actor].mastery == 2)
        sprite = G::TextureRegion.new(summon ? @familiars : @stamps, stamp*256, 0, width: 256, height: 256)
        @burst << G::Components::Sprite.new(sprite, width: scale, height: scale, anchor_x: 0.5_f32, anchor_y: 0.5_f32,
          tint: Color.new(1_f32, 1_f32, 1_f32, ((1 - phase)**0.60).to_f32))
        x = ally ? -4 + fight.last_actor*1.25 : (summon ? -2.6 + phase*5.32 : 2.72)
        @burst << S::Transform3D.new(position: V.new(x.to_f32, (t.height(2.7, 0) + 1.30 + 0.33*phase).to_f32, 0.48_f32))
      end
      @sea << S::Visibility.new(!t.inside && ({0, 1, 4}.includes?(t.place)))
      water_level = t.place == 4 ? Mat.identity.translate(0_f32, -0.49_f32, 9.5_f32).scale(80_f32, 0.05_f32, 12_f32) : Mat.identity.translate(0_f32, -0.96_f32, 0_f32).scale(120_f32, 0.05_f32, 120_f32)
      @sea << S::Transform3D.new(water_level)
      coast = Shaders::Coast::CoastParameters.new
      coast.time = time.to_f32
      coast.place = t.place.to_f32
      @sea << S::MeshDrawable3D.new(BLOCK, G::Material3D.new(program: WATER_SHADER, casts_shadow: false, parameters: G::ShaderParameters.new(coast)))
      @camera << S::ScreenCamera3D.new(root: @root, target: FRAME, clear_color: @sky)
    end

    # Stops drawing this district's view.
    def close : Nil
      @camera << S::ScreenCamera3D.new(root: @root, active: false) unless @camera.dead?
    end
  end
end
