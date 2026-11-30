module Ledger
  # The storefront elevations span about four metres at 512 px. These
  # repeatable scenery pigments therefore span three metres at 384 px.
  module Paint
    extend self
    SPAN    = 3_f32
    SAMPLER = G::Sampler3D.new(wrap_u: :repeat, wrap_v: :repeat)

    def finish(name, tint = Color::WHITE)
      metal = name == "brass" || name == "iron"
      G::Material3D.new(texture: Ledger.texture("paint-#{name}.jpg"), sampler: SAMPLER, tint: tint,
        physical: G::PhysicalMaterial3D.new(metallic: metal ? 0.23_f32 : 0_f32, roughness: metal ? 0.56_f32 : 0.85_f32))
    end

    # Project each face in world units at upload time. Share vertices within
    # a projection plane but split corners where adjoining faces need seams.
    def append(mesh, transform, vertices, indices, uvs)
      positions = mesh.positions.to_a
      points = Array(V).new(mesh.vertex_count) do |i|
        offset = i*3
        x, y, z, _ = transform.transform(positions[offset], positions[offset + 1], positions[offset + 2])
        V.new(x, y, z)
      end
      slots = {} of Tuple(UInt32, Int32) => UInt32
      source = mesh.indices.to_a
      (source.size//3).times do |triangle|
        offset = triangle*3
        a, b, c = points[source[offset]], points[source[offset + 1]], points[source[offset + 2]]
        n = (b - a).cross(c - a)
        axis = if n.y.abs >= n.x.abs && n.y.abs >= n.z.abs
                 1
               elsif n.x.abs > n.z.abs
                 0
               else
                 2
               end
        3.times do |corner|
          id = source[offset + corner]
          indices << slots.put_if_absent({id, axis}) do
            next_id = (vertices.size//3).to_u32
            p = points[id]
            vertices << p.x << p.y << p.z
            u = axis.zero? ? p.z : p.x
            v = axis == 1 ? p.z : -p.y
            uvs << u/SPAN << v/SPAN
            next_id
          end
        end
      end
    end
  end
end
