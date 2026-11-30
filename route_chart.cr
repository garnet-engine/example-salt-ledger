module Ledger
  class Console
    # The survey ink uses live world footprints so a rotated rack or building
    # has the same outline on paper as the obstacle the player just walked past.
    private def route_chart(c, trail)
      if trail.inside
        illustration(c, G::TextureRegion.new(@chart), 623, 139, 300, 200)
        return
      end
      node = U::Widgets.panel(U::Style.new(layout: position(623, 139, 300, 200).layout, clip: true))
      node << U::ContentPaint.new do |canvas, width, height|
        px = ->(x : Float64) { (x + 11.5)*width/23 }
        pz = ->(z : Float64) { (z + 6.5)*height/12.0 }
        canvas.fill(Garnet::Vector::Path.build { |p| p.rect(0, 0, width, height) }, Color.hex(0xc9bf9a))
        trail.stage.world.query(Footprint) do |e, box|
          mat = Garnet::Scene::Transforms.cached_3d?(e) || Garnet::Scene.compose_world_3d(e)
          footprint = Garnet::Vector::Path.build do |p|
            [{-1, -1}, {1, -1}, {1, 1}, {-1, 1}].each_with_index do |(sx, sz), i|
              x, _, z, _ = mat.transform(sx*box.width/2, 0_f32, sz*box.depth/2)
              i == 0 ? p.move_to(px.call(x.to_f64), pz.call(z.to_f64)) : p.line_to(px.call(x.to_f64), pz.call(z.to_f64))
            end
            p.close
          end
          canvas.fill(footprint, Color.hex(0x84866a))
        end
        trail.plan.roads.each_with_index do |points, index|
          lane = Garnet::Vector::Path.build do |p|
            p.move_to(px.call(points[0][0]), pz.call(points[0][1]))
            points.each_cons_pair { |a, b| p.quadratic_to(px.call(a[0]), pz.call(a[1]), px.call((a[0] + b[0])/2), pz.call((a[1] + b[1])/2)) }
            p.line_to(px.call(points.last[0]), pz.call(points.last[1]))
          end
          canvas.stroke(lane, Color.hex(0x665c47), Garnet::Vector::Stroke.new(index.zero? ? 5.0 : 3.1, cap: :round, join: :round))
          canvas.stroke(lane, Color.hex(0xefe3bb), Garnet::Vector::Stroke.new(index.zero? ? 3.0 : 1.6, cap: :round, join: :round))
        end
        x, z = trail.plan.seal
        canvas.fill(Garnet::Vector::Path.build { |p| p.rect(px.call(x) - 3.5, pz.call(z) - 3.5, 7, 7) }, Color.hex(0x294f53))
        canvas.fill(Garnet::Vector::Path.build { |p| p.circle(px.call(trail.x), pz.call(trail.z), 4.1) }, Color.hex(0xa4402b))
        nil
      end
      c << node
    end
  end
end
