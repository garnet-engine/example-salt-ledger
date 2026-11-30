module Ledger
  class Landscape
    BELL = lathe([{0, 0}, {0.99, 0}, {1, 0.12}, {0.73, 0.29}, {0.54, 0.83}, {0.29, 1}, {0, 1}], 24)
    URN  = lathe([{0, 0}, {0.52, 0}, {0.86, 0.19}, {1, 0.58}, {0.51, 0.87}, {0.58, 1}, {0.40, 1}, {0.38, 0.86}], 18)

    # Cross-sections through an oriented solid, used for spars, rigging and
    # limbs. The endpoints stay on their pins when the span is inclined.
    private def spar(a, b, radius, finish, tip = radius)
      start = V.new(a[0].to_f32, a[1].to_f32, a[2].to_f32)
      stop = V.new(b[0].to_f32, b[1].to_f32, b[2].to_f32)
      axis = (stop - start).normalized
      seed = axis.y.abs > 0.94 ? V.new(1_f32, 0_f32, 0_f32) : V.new(0_f32, 1_f32, 0_f32)
      u = axis.cross(seed).normalized
      v = axis.cross(u)
      rings = [{start, radius}, {stop, tip}].map do |p, r|
        Array.new(8) { |i| p + u*(r*Math.cos(i*Math::PI/4)).to_f32 + v*(r*Math.sin(i*Math::PI/4)).to_f32 }
      end
      piece(Garnet::Model::Geometry.loft(rings, closed: true), 0, 0, 0, 1, 1, 1, finish)
    end

    private def watch_face
      # A gimballed tide clock with a live hand and counterweight.
      2.times do |i|
        mesh_node(COLUMN, Mat.identity.translate(0_f32, 0_f32, (i*0.18).to_f32).rotate_x(1.571_f32).scale((1.38 - i*0.13).to_f32, 0.17_f32, (1.38 - i*0.13).to_f32), G::Material3D.new(tint: Color.hex(i.zero? ? BRASS : 0x24444a)))
      end
      # Cut the illustrated enamel plate to a real round mesh. The hand,
      # bezel and counterweight remain separate solids above its surface.
      positions = [0_f32, 0_f32, 0.36_f32]
      uv = [0.5_f32, 0.5_f32]
      indices = [] of UInt32
      48.times do |i|
        a = i*Math::TAU/48
        x, y = Math.cos(a).to_f32, Math.sin(a).to_f32
        positions.concat([1.23_f32*x, 1.23_f32*y, 0.36_f32])
        uv.concat([0.5_f32 + x*0.5_f32, 0.5_f32 - y*0.5_f32])
        indices.concat([0_u32, (1 + i).to_u32, (1 + (i + 1) % 48).to_u32])
      end
      plate = G::Mesh3D.new(G::Stream(Float32).new(positions), G::Stream(UInt32).new(indices), uvs: G::Stream(Float32).new(uv))
      mesh_node(plate, Mat.identity, G::Material3D.new(texture: Ledger.texture("dial-face.jpg")))
      axle = @parent
      @parent = hand = @world.create(axle)
      piece(BLOCK, 0, -0.24, 0.05, 0.095, 1.25, 0.12, 0xe79c45)
      piece(CANOPY, 0, -0.36, 0.08, 0.17, 0.26, 0.12, BRASS)
      @parent = axle
      [-1, 1].each do |sign|
        spar({sign*0.8, -0.8, 0}, {sign*1.36, -1.25, 0.1}, 0.10, BRASS)
        piece(BELL, sign*1.36, -1.53, 0.1, 0.28, 0.32, 0.28, BRASS)
      end
      hand
    end

    private def slipway
      # A lugger lies beyond the crane. The bowed sail picks up the warm key
      # light across its belly, with a darker reef along its trailing edge.
      group(0.8, -0.65, -11.5, -0.28) do
        piece(CANOPY, 0, 0, 0, 2.85, 0.86, 0.73, 0x334c53)
        spar({-0.44, 0.5, 0}, {-0.44, 4.85, 0}, 0.095, WOOD)
        spar({-1.2, 3.0, 0}, {1.8, 4.5, 0}, 0.064, WOOD)
        sail = Array.new(9) do |j|
          u = j/8.0
          Array.new(7) do |k|
            v = k/6.0
            V.new((-1.15 + u*2.92 + 0.26*(1 - v)).to_f32, (1.12 + 0.22*u + v*(1.86 + 1.28*u)).to_f32, (0.46*Math.sin(u*Math::PI)*Math.sin(v*Math::PI)).to_f32)
          end
        end
        piece(Garnet::Model::Geometry.loft(sail, closed: false), 0, 0, 0, 1, 1, 1, 0xb9754c)
      end
    end

    private def office_eaves(w, h, face)
      # Three strips stitched down a sloping awning; its forward edge hangs
      # clear of the door. Each strip has its own short pointed valance.
      7.times do |i|
        left = -w*0.44 + i*w*0.126
        right = left + w*0.126
        rings = [left, right].map { |x| [V.new(x.to_f32, (h*0.68).to_f32, 1.27_f32), V.new(x.to_f32, (h*0.58).to_f32, 1.79_f32), V.new(x.to_f32, (h*0.58 - 0.14).to_f32, 1.80_f32)] }
        color = i.even? ? (face == 0 ? 0x983f32 : 0x38656c) : 0xe8c995
        piece(Garnet::Model::Geometry.loft(rings, closed: false), 0, 0, 0, 1, 1, 1, color)
      end
      [-1, 1].each { |side| spar({side*w*0.42, h*0.42, 1.28}, {side*w*0.42, h*0.58, 1.79}, 0.046, WOOD) }
    end

    private def civic_finish(id, w, h, face)
      case id
      when 0
        office_eaves(w, h, face)
      when 3
        [-1, 1].each do |side|
          piece(BLOCK, side*w*0.43, 0.15, 1.33, 0.31, h - 0.22, 0.27, 0xa56349)
          4.times { |j| piece(BLOCK, side*w*0.43, 0.58 + j*h*0.21, 1.33, 0.38, 0.10, 0.32, 0xdbc48b) }
        end
        5.times { |i| piece(URN, (i - 2)*w*0.16, h - 0.32, 1.33, 0.16, 0.27, 0.13, i.odd? ? 0x3c7a77 : 0xb36346) }
      when 5
        3.times do |i|
          x = (i - 1)*w*0.30
          piece(BLOCK, x, 0.18, 1.46, 0.27, 0.16, 0.4, STONE)
          piece(COLUMN, x, 0.34, 1.46, 0.10, h*0.66, 0.10, 0xc7b99c)
          piece(BLOCK, x, h*0.66 + 0.33, 1.46, 0.34, 0.16, 0.37, 0x66657a)
        end
        piece(BLOCK, 0, h*0.66 + 0.48, 1.46, w*0.72, 0.13, 0.48, 0x55546d)
      end
    end

    private def yard_profile(id)
      case id
      when 0
        slipway
        group(-2, 0, -6.8) do
          [-1, 1].each do |s|
            spar({s*1.4, 0, 0.6}, {0, 5.6, 0}, 0.22, WOOD)
          end
          spar({0, 2.4, 0}, {4.2, 5.2, 0.2}, 0.17, WOOD)
          spar({0, 5.6, 0}, {4.2, 5.2, 0.2}, 0.045, 0x382d26)
          spar({4.2, 5.2, 0.2}, {4.2, 2.4, 0.2}, 0.04, 0x382d26)
          piece(BLOCK, 4.2, 1.45, 0.2, 1.28, 0.96, 0.88, WOOD)
          [-0.46, 0.46].each { |d| piece(BLOCK, 4.2 + d, 1.44, 0.2, 0.10, 0.99, 0.92, BRASS) }
        end
      when 2
        [-6.4, 2.5].each_with_index do |x, i|
          group(x, 0, -5.6 - i*0.7, i*0.41) do
            spar({0, 0, 0}, {0.52, 2.7, 0}, 0.64, 0x483e33, 0.39)
            spar({0.52, 2.7, 0}, {2.1, 4.6, 0.16}, 0.42, 0x483e33, 0.22)
            spar({2.1, 4.6, 0.16}, {3.7, 4.42, 0.35}, 0.23, 0x59503b, 0.035)
            spar({0.52, 2.7, 0}, {-0.9, 4.7, 0}, 0.36, 0x483e33, 0.11)
            3.times { |j| piece(CANOPY, 0.48 + j*0.24, 1.4 + j*0.61, 0.34, 0.40 - j*0.06, 0.22, 0.27, 0xc88842) }
            [-1, 1].each do |side|
              3.times do |k|
                dx = side*(0.64 + k*0.49)
                spar({0.16, 0.82, 0}, {dx, 0.10, 0.69 - k*0.45}, 0.18, 0x4f4432, 0.055)
              end
            end
            5.times do |k|
              dx = k.even? ? 1.7 + k*0.28 : -0.55 - k*0.19
              leaves(dx, 4.30 + Math.sin(k)*0.36, 0.2, 2.2, 1.34, k*0.85, k % 2)
            end
            piece(URN, 0.85, 0, 0.55, 0.49, 1.1, 0.49, 0xa06536)
          end
        end
      when 7
        group(-4.4, 0, -5.8, 0.12) do
          [-4, 4].each { |x| piece(BLOCK, x, 0, 0, 0.58, 5.4, 0.88, 0x304345) }
          piece(BLOCK, 0, 5.25, 0, 8.9, 0.40, 0.92, WOOD)
          5.times do |i|
            x = (i - 2)*1.48
            h = 1.85 - i*0.23
            piece(COLUMN, x, 4.78, 0, 0.08, 0.55, 0.08, BRASS)
            piece(BELL, x, 4.8 - h, 0, 0.67, h, 0.67, 0x988051)
            piece(COLUMN, x, 4.58 - h, 0, 0.13, 0.32, 0.13, 0x483828)
          end
        end
      when 1, 6
        # Tidal basalt shears seaward. The summit exposes much thinner,
        # upright slate beds behind its retaining wall.
        12.times do |i|
          x = i*1.8 - 10
          h = 1.0 + (1 + Math.cos(i*0.68))*(id == 1 ? 1.15 : 2.05)
          piece(SPIRE, x, -0.5, -7.6 - Math.sin(i), id == 1 ? 1.5 : 0.58, h, 1.25, id == 1 ? 0x485857 : 0x575366, id == 1 ? -0.42 : 0.29)
        end
      when 3
        [-6.4, 1.8].each_with_index do |x, i|
          piece(URN, x, -0.1, -6.4, 1.52, 3.1 + i, 1.52, 0xad6246)
          piece(COLUMN, x, 2.7 + i, -6.4, 0.46, 1.45, 0.46, 0x733e36)
          piece(COLUMN, x, 4.1 + i, -6.4, 0.54, 0.20, 0.54, CREAM)
        end
      when 4, 5
        # A timber flume over the drainage beds and an arcaded survey walk.
        span = id == 4 ? 2.65 : 2.18
        6.times do |i|
          x = -8 + i*span
          finish = id == 4 ? WOOD : STONE
          piece(BLOCK, x, -0.2, -7, 0.38, 2.55, 0.59, finish)
          piece(BLOCK, x + span/2, 2.3, -7, span, 0.38, 0.84, finish)
          spar({x, 1.2, -7}, {x + span*0.43, 2.35, -7}, 0.13, finish)
          spar({x, 1.2, -7}, {x - span*0.43, 2.35, -7}, 0.13, finish)
        end
      end
    end
  end
end
