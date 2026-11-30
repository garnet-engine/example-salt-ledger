module Ledger
  class Landscape
    # District furniture stays fixed until Stage replaces its dressing root.
    # Keep the authored entities for collision and interactions. Give the
    # scene extractor a small collection of immutable world-space meshes.
    @furniture = {} of Tuple(Int32, Bool, Int32) => Array(Tuple(G::Mesh3D, G::Material3D))

    private def pack_furniture(t)
      groups = Hash(Tuple(G::Material3D, Int32, Int32), Array(Garnet::Entity)).new { |h, k| h[k] = [] of Garnet::Entity }
      location = {t.place, t.inside, t.cellar}
      cached = @furniture[location]?
      collection = [] of Tuple(G::Mesh3D, G::Material3D)
      @world.query(S::MeshDrawable3D) do |e, draw|
        next if draw.material.alpha.blend? || draw.material.program || draw.mesh.vertex_count > 850
        fixed = !!e[Part]?
        parent = e.as(Garnet::Entity?)
        moving = false
        while p = parent
          fixed ||= p.same?(@set) || !!p[Frontage]?
          moving ||= !!p[Rotor]? || p.same?(@tin)
          parent = p.parent
        end
        next if moving || !fixed
        m = world_transform_3d(e)
        groups[{draw.material, (m[0, 3]/7).floor.to_i, (m[2, 3]/9).floor.to_i}] << e
      end
      groups.each do |key, entities|
        mapped = key[0].sampler == Paint::SAMPLER
        next if entities.size < 3 && !mapped
        if cached
          entities.each { |e| e.delete(S::MeshDrawable3D) }
          next
        end
        vertices = [] of Float32
        indices = [] of UInt32
        uvs = [] of Float32
        entities.each do |e|
          mesh = e[S::MeshDrawable3D].mesh
          m = world_transform_3d(e)
          if mapped
            Paint.append(mesh, m, vertices, indices, uvs)
            e.delete(S::MeshDrawable3D)
            next
          end
          offset = (vertices.size//3).to_u32
          mesh.positions.to_a.each_slice(3) do |v|
            x, y, z, _ = m.transform(v[0], v[1], v[2])
            vertices << x << y << z
          end
          mesh.indices.each { |i| indices << offset + i }
          if uv = mesh.uvs
            uv.each { |value| uvs << value }
          else
            mesh.vertex_count.times { uvs << 0_f32 << 0_f32 }
          end
          e.delete(S::MeshDrawable3D)
        end
        combined = G::Mesh3D.new(G::Stream(Float32).new(vertices), G::Stream(UInt32).new(indices), uvs: G::Stream(Float32).new(uvs))
        collection << {combined, key[0]}
      end
      meshes = cached || (@furniture[location] = collection)
      meshes.each { |mesh, mat| mesh_node(mesh, Mat.identity, mat) }
    end
  end
end
