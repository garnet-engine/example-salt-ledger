require "garnet-model-scene"

module Ledger
  class Landscape
    private def flight(t)
      return if t.inside || t.place == 7
      model = Garnet::Model::Builder.new
      body = model.group(M::Transform3D.new, name: "flight")
      feather = G::Material3D.new(tint: Color.hex(t.place == 2 ? 0xa29f69 : 0xdcdcc8))
      dark = G::Material3D.new(tint: Color.hex(0x454f53))
      model.place(BOULDER, feather, parent: body, transform: Mat.identity.scale(0.10_f32, 0.14_f32, 0.31_f32))
      model.place(BOULDER, dark, parent: body, transform: Mat.identity.translate(0_f32, 0.072_f32, 0.29_f32).scale(0.045_f32, 0.045_f32, 0.11_f32))
      times = Array.new(33) { |i| (i*0.25).seconds }
      angles = Array.new(times.size) { |i| i*Math::TAU/(times.size - 1) }
      orbit = angles.map { |a| V.new((3*Math.sin(a)).to_f32, (0.48*Math.cos(2*a)).to_f32, (1.25*Math.cos(a)).to_f32) }
      channels = [Garnet::Model::Channel.translation(body, times, orbit)]
      turns = angles.map { |a| M::Quaternion.axis_angle(V.new(0_f32, 1_f32, 0_f32), (Math::PI/2 + a).to_f32) }
      channels << Garnet::Model::Channel.rotation(body, times, turns)
      [-1, 1].each do |side|
        joint = model.group(M::Transform3D.new, parent: body, name: "wing#{side}")
        rings = [{0.0, 0.08, 0.21}, {0.40, 0.14, 0.15}, {0.77, 0.05, 0.015}].map_with_index do |(x, y, chord), k|
          station = (side*x).to_f32
          z = -0.08_f32*k
          [V.new(station, y.to_f32, z - chord.to_f32), V.new(station, (y + 0.035).to_f32, z), V.new(station, y.to_f32, z + chord.to_f32)]
        end
        model.place(Garnet::Model::Geometry.loft(rings, caps: true), feather, parent: joint)
        flaps = angles.map { |a| M::Quaternion.axis_angle(V.new(0_f32, 0_f32, 1_f32), (side*(0.16 + 0.42*Math.sin(7*a))).to_f32) }
        channels << Garnet::Model::Channel.rotation(joint, times, flaps)
      end
      species = model.finish
      clip = Garnet::Model::Clip.new("Wheel above the sluice", channels)
      3.times do |i|
        bird = @world.create(@set)
        size = t.place == 2 ? 0.37_f32 : 0.57_f32
        bird << S::Transform3D.new(Mat.identity.translate((-3.0 + i*4.1).to_f32, (3.85 + 0.47*i).to_f32, (-6.8 - i).to_f32).scale(size, size, size))
        player = Garnet::Model::Player.new(species)
        player.play(clip, loop: true)
        player.advance((1.3*i + t.place*0.31).seconds)
        bird << Garnet::Model::Scene::Animator.new(player)
      end
    end
  end
end
