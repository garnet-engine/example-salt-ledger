module Ledger
  class Landscape
    # Continuous ridgelines recede through the scene fog. Profiles describe
    # each district's watershed; the near ridge exposes actual striated faces.
    PROFILES = [
      [2, 3, 2, 1, 1, 2, 3, 5, 4, 3, 2, 1],
      [2, 1, 1, 0, 1, 1, 2, 4, 7, 4, 2, 1],
      [3, 5, 7, 4, 3, 4, 6, 8, 6, 4, 5, 3],
      [4, 6, 5, 4, 2, 3, 7, 8, 5, 4, 3, 4],
      [2, 3, 4, 3, 2, 1, 1, 2, 3, 4, 2, 2],
      [8, 6, 5, 7, 9, 7, 5, 4, 7, 10, 8, 6],
      [8, 10, 6, 4, 7, 11, 9, 6, 9, 13, 10, 7],
      [7, 8, 7, 4, 3, 2, 4, 6, 8, 7, 5, 3],
    ]

    private def ridge(id, zbase, distant)
      profile = PROFILES[id]
      rows = [] of Array(V)
      12.times do |j|
        rows << Array.new(129) do |i|
          f = i*11.0/128
          col = f.to_i
          v = f - col
          v = v*v*(3 - 2*v)
          h = profile[col] + (profile[{11, col + 1}.min] - profile[col])*v
          across = i*0.59 - 37.5
          fold = Math.sin(across*0.93 + j*0.17) + 0.47*Math.sin(across*1.71 - j*0.55) + 0.19*Math.cos(i*1.22 + j)
          crest = Math.sin(j*Math::PI/16)
          V.new(across.to_f32, (-2 + (h + fold*0.77)*(distant ? 1.70 : 0.94)*crest).to_f32,
            (zbase - j*0.81 + fold*0.55 + Math.sin(across*0.43)).to_f32)
        end
      end
      shell = Garnet::Model::Geometry.loft(rows, closed: false)
      uv = [] of Float32
      rows.each_with_index do |row, j|
        row.each_with_index { |_, i| uv << i/128_f32 << j/11_f32 }
      end
      normals = [] of Float32
      rows.each_with_index do |row, j|
        row.each_index do |i|
          across = row[{i + 1, row.size - 1}.min] - row[{i - 1, 0}.max]
          uphill = rows[{j + 1, rows.size - 1}.min][i] - rows[{j - 1, 0}.max][i]
          n = across.cross(uphill).normalized
          normals.concat([n.x, n.y, n.z])
        end
      end
      mesh = G::Mesh3D.new(shell.positions, shell.indices, uvs: G::Stream(Float32).new(uv), normals: G::Stream(Float32).new(normals))
      hue = distant ? 0xb3c0c1 : ([2, 4].includes?(id) ? 0x909d76 : 0x99a9af)
      mat = G::Material3D.new(texture: Ledger.texture("ridge-#{id}.jpg"), tint: Color.hex(hue))
      mesh_node(mesh, Mat.identity, mat)
      unless distant || {0, 1, 7}.includes?(id)
        # Real stands of trees follow selected saddles. Leave the open field
        # opposite the mill and the mountain's upper rock faces exposed.
        cols = id == 6 ? [39, 61, 90] : [28, 42, 48, 70, 79, 87, 100]
        cols.each_with_index do |col, index|
          foot = rows[5 + (index*3) % 4][col]
          scale = (id == 6 ? 0.44 : 0.75) + (index*7 % 11)*0.047
          node = @kit.build("ridge_copse")
          @world.adopt(node, @parent)
          node << S::Transform3D.new(Mat.identity.translate(foot.x, foot.y - 0.22_f32, foot.z).rotate_y((col*0.37).to_f32).scale(scale.to_f32, scale.to_f32, scale.to_f32))
        end
      end
    end

    def atmosphere(t)
      id = t.place
      palette = [0xc5d5d2, 0xc9dedd, 0x95aca1, 0xd8b49a, 0xdfd0ac, 0xc6bdcf, 0xb2c1cb, 0x9b9687]
      @sky = Color.hex(t.inside ? 0x1c2224 : palette[id])
      key = G::Light3D.directional(V.new(-0.63_f32, 0.68_f32, 0.44_f32), Color.hex([0xffdbad, 0xffedcc, 0xffe7ad, 0xffcb9e, 0xffe9af, 0xffe2d8, 0xf5e6d6, 0xffce8e][id]), 2.05_f32)
      fill = G::Light3D.directional(V.new(0.7_f32, 0.38_f32, -0.5_f32), Color.hex(0xa6c8d6), 0.56_f32)
      if t.cellar > 0
        key = G::Light3D.directional(V.new(-0.4_f32, 0.73_f32, -0.55_f32), Color.hex(0x78c4cf), 0.75_f32)
      end
      lights = [key, fill]
      if t.inside || id == 3 || id == 7
        lights << G::Light3D.point(V.new(1.4_f32, 1.5_f32, -2.2_f32), 5_f32, Color.hex(0xffa443), 3.2_f32)
      end
      @root << S::Environment3D.new(G::Environment3D.new(Color.hex([0x718694, 0x788f9c, 0x667c73, 0x947f75, 0x8e917c, 0x838299, 0x788696, 0x777d82][id]), lights, G::Fog3D.new(@sky, t.inside ? 0.002_f32 : 0.016_f32)))
    end
  end
end
