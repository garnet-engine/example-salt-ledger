require "garnet-scene-data/transform3d"
require "./geology"

module Ledger
  # Editable Garnet scene instances use transforms on wrapper nodes so each
  # placement can rotate or resize a whole assembly without editing its source.
  class Assemblies
    @materials : Hash(String, G::Material3D)
    @meshes : Hash(String, G::Mesh3D)

    def initialize
      materials = {} of String => G::Material3D
      %w[canvas garnet indigo rope].each_with_index do |name, i|
        materials[name] = G::Material3D.new(texture: Ledger.texture("stock-#{12 + i}.jpg"))
      end
      {"driftwood" => {"timber", 0xe1c497}, "walnut" => {"timber", 0xa78263},
       "teal" => {"iron", 0x85c0ba}, "limestone" => {"masonry", 0xdfd2b6},
       "brick" => {"terracotta", 0xd6af94}, "cream" => {"limewash", 0xe7d7bb},
       "jade" => {"limewash", 0x6eaa92}, "slate" => {"shelf", 0x9896ae},
       "brass" => {"brass", 0xf2dcae}, "copper" => {"brass", 0xc99369},
       "steel" => {"iron", 0xb0baca}, "iron" => {"iron", 0x829299}}.each do |key, surface|
        materials[key] = Paint.finish(surface[0], Color.hex(surface[1]))
      end
      materials["amber"] = G::Material3D.new(tint: Color.hex(0xffd785), physical: G::PhysicalMaterial3D.new(emission: Color.hex(0xf0b663)))
      materials["mountain"] = Paint.finish("shelf", Color.hex(0xc0c8c6))
      8.times do |i|
        shade = i < 2 ? 0xafc69c : 0xd8decb
        materials["leaf#{i}"] = G::Material3D.new(tint: Color.hex(shade), texture: Ledger.texture("leaf-#{i}.png"), alpha: :cutout, cutoff: 0.46_f32)
      end
      materials["crown"] = G::Material3D.new(texture: Ledger.texture("tile-1.jpg"), tint: Color.hex(0x6c8352))
      materials["crownlight"] = G::Material3D.new(texture: Ledger.texture("tile-1.jpg"), tint: Color.hex(0x98a368))
      meshes = {"box" => Garnet::Model::Geometry.box, "spray" => G::Mesh3D::PLANE}
      profiles = {
        "disc"   => [{0.0, 0.0}, {1.0, 0.0}, {1.0, 1.0}, {0.0, 1.0}],
        "band"   => [{0.90, 0.0}, {1.0, 0.0}, {1.0, 1.0}, {0.90, 1.0}],
        "hat"    => [{0.0, 0.0}, {1.0, 0.0}, {1.0, 0.15}, {0.26, 0.9}, {0.0, 1.0}],
        "bowl"   => [{0.0, 0.0}, {0.4, 0.05}, {1.0, 0.94}, {0.91, 1.0}, {0.32, 0.21}, {0.0, 0.21}],
        "barrel" => [{0.0, 0.0}, {0.82, 0.0}, {0.94, 0.16}, {1.0, 0.49}, {0.94, 0.83}, {0.82, 1.0}, {0.0, 1.0}],
        "urn"    => [{0.0, 0.0}, {0.52, 0.0}, {0.56, 0.12}, {1.0, 0.42}, {0.91, 0.73}, {0.58, 0.93}, {0.64, 1.0}, {0.50, 1.0}, {0.45, 0.85}],
        "jug"    => [{0.0, 0.0}, {0.48, 0.0}, {0.95, 0.22}, {1.0, 0.58}, {0.49, 0.72}, {0.42, 0.95}, {0.59, 1.0}, {0.41, 1.0}],
        "oven"   => [{0.0, 0.0}, {0.97, 0.0}, {1.0, 0.37}, {0.89, 0.68}, {0.61, 0.87}, {0.22, 1.0}, {0.0, 1.0}],
        "rock"   => [{0.0, 0.0}, {0.8, 0.0}, {1.0, 0.36}, {0.67, 0.84}, {0.18, 1.0}, {0.0, 1.0}],
      }
      profiles["fern"] = [{0.0, 0.0}, {0.8, 0.12}, {1.0, 0.47}, {0.3, 0.92}, {0.0, 1.0}]
      profiles["tower"] = [{0.0, 0.0}, {1.0, 0.0}, {0.96, 0.15}, {0.76, 0.94}, {0.74, 1.0}, {0.0, 1.0}]
      profiles["dome"] = (0..14).map { |i| a = i*Math::PI/28; {Math.cos(a), Math.sin(a)} }
      profiles.each { |id, p| meshes[id] = Garnet::Model::Geometry.revolve(p.map { |(r, h)| M::Vec2.new(r.to_f32, h.to_f32) }, sides: id == "rock" ? 7 : 20) }
      sections = Array.new(13) do |i|
        t = i/12.0
        width = (0.035 + 0.47*Math.sin(Math::PI*t)**0.66).to_f32
        lift = (0.25*(2*t - 1)**4).to_f32
        x = (3.20*(t - 0.5)).to_f32
        [V.new(x, lift + 0.54_f32, -width), V.new(x, lift + 0.22_f32, -0.84_f32*width),
         V.new(x, lift, -0.19_f32*width), V.new(x, lift, 0.19_f32*width),
         V.new(x, lift + 0.22_f32, 0.84_f32*width), V.new(x, lift + 0.54_f32, width)]
      end
      meshes["skiff_hull"] = Garnet::Model::Geometry.loft(sections, closed: false)
      meshes["hatch_ring"] = Garnet::Model::Geometry.revolve([{0.78, 0.0}, {1.0, 0.0}, {1.0, 0.77}, {0.95, 1.0}, {0.76, 1.0}, {0.78, 0.0}].map { |r, h| M::Vec2.new(r.to_f32, h.to_f32) }, sides: 32)
      tiers = [0.13, 0.75, 1.0, 0.79, 0.45, 0.07]
      crown = tiers.map_with_index do |width, level|
        Array.new(19) do |i|
          a = Math::TAU*i/19
          edge = width*(0.98 + 0.18*Math.sin(a*5.0 + level*0.67) + 0.09*Math.cos(a*7.0 - level))
          V.new((Math.cos(a)*edge + 0.13*level).to_f32, (level*0.23 + 0.09*Math.sin(3*a + level)).to_f32, (Math.sin(a)*edge).to_f32)
        end
      end
      meshes["wind_crown"] = Garnet::Model::Geometry.loft(crown, caps: true)
      meshes["sea_arch"] = Geology.sea_arch
      %w[tide slate root chalk].each do |form|
        3.times { |i| meshes["#{form}#{i}"] = Geology.bed(form, i + 17) }
      end
      meshes["rock"] = Geology.outcrop(41)
      path = Array.new(13) { |i| a = i*Math::PI/12; V.new(Math.sin(a).to_f32, Math.cos(a).to_f32, 0_f32) }
      meshes["handle"] = Garnet::Model::Geometry.tube(path, 0.18_f32, sides: 8)
      @meshes = meshes
      @materials = materials
    end

    def build(id)
      SetLibrary.instance.build(id)
    end

    def publish(world)
      world.query(Part) do |e, part|
        next if e[S::MeshDrawable3D]?
        e << S::MeshDrawable3D.new(@meshes[part.mesh], @materials[part.material])
      end
    end
  end
end
