module Ledger
  class Landscape
    # Local waterworks share the island's brass pipe fittings and gauge enamel.
    private def fixture(f, id, i, y)
      x, z = 0.0, 0.0
      case f.label
      when "Sorting rack", "Kiln register"
        piece(BLOCK, x, y, z, 1.25, 1.45, 0.60, WOOD)
        4.times do |row|
          3.times { |col| piece(BLOCK, x - 0.39 + col*0.39, y + 0.14 + row*0.31, z + 0.31, 0.33, 0.20, 0.04, 0x362e29); piece(BLOCK, x - 0.39 + col*0.39, y + 0.14 + row*0.31, z + 0.34, 0.24, 0.055, 0.04, CREAM) }
        end
      when "Capstan", "Line cleat", "Salt hammer", "Intake one"
        piece(COLUMN, x, y, z, 0.53, 0.16, 0.53, STONE)
        piece(COLUMN, x, y + 0.16, z, 0.21, 0.68, 0.21, BRASS)
        3.times { |j| piece(BLOCK, x, y + 0.76, z, 1.49, 0.095, 0.12, WOOD, 0, j*1.047) }
      when "Low vane", "High vane", "Blue ribbon"
        piece(COLUMN, x, y, z, 0.085, 1.95, 0.085, WOOD)
        5.times { |j| piece(BLOCK, x + 0.13 + j*0.18, y + 1.39 + Math.sin(j)*0.07, z + j*0.052, 0.2, 0.39 - j*0.041, 0.036, id == 2 ? 0x477fa0 : CREAM) }
      when "Firebox", "Sap bowl"
        piece(CANOPY, x, y, z, 0.53, 0.69, 0.53, STONE)
        piece(COLUMN, x, y + 0.52, z, 0.40, 0.12, 0.40, BRASS)
        piece(COLUMN, x, y + 0.64, z, 0.32, 0.02, 0.32, 0xad5427)
      else
        piece(COLUMN, x, y, z, 0.31, 1.0, 0.31, STONE)
        piece(BLOCK, x, y + 1, z, 1.5, 0.09, 0.13, BRASS)
        [-1, 1].each { |s| piece(COLUMN, x + s*0.65, y + 0.59, z, 0.045, 0.4, 0.045, BRASS); piece(CANOPY, x + s*0.65, y + 0.45, z, 0.28, 0.15, 0.28, BRASS) }
      end
    end

    private def fittings(t, r)
      if t.inside == t.town?
        WORKS[t.place].each_with_index do |f, i|
          @parent = stage.node(:fixture, i)
          fixture(f, t.place, i, t.height(f.x, f.z))
        end
        @parent = @set
      end
      if t.inside
        # Crossbeams frame the open camera wall.
        [-5, 5].each do |x|
          piece(BLOCK, x, 0, -0.3, 0.24, 3.6, 4.8, WOOD)
          piece(BLOCK, x, 0, -0.3, 0.20, 0.26, 5.2, CREAM)
        end
        7.times { |j| piece(BLOCK, j*1.37 - 4.1, 2.9, -2.64, 1.3, 0.08, 0.48, WOOD) }
        if t.place == 0
          (-3..3).each { |i| piece(BLOCK, i*0.94, 1.65, -2.65, 0.84, 0.66, 0.15, WOOD); piece(BLOCK, i*0.94, 1.8, -2.54, 0.56, 0.18, 0.1, CREAM) }
        end
        return
      end
      case t.place
      when 0
        # Counterweighted dock crane, gantry, hanging freight.
        x, z = 3.0, -2.2
        piece(BLOCK, x, 0, z, 0.24, 4.8, 0.33, WOOD)
        piece(BLOCK, x + 0.86, 3.7, z, 2.3, 0.23, 0.32, WOOD, 0.32)
        piece(COLUMN, x + 1.83, 1.75, z, 0.037, 2.3, 0.037, WOOD)
        piece(BLOCK, x + 1.83, 1.16, z, 0.86, 0.65, 0.84, WOOD)
        14.times { |i| piece(BLOCK, -9 + i*1.38, 0.03, 4.98, 1.32, 0.16, 1.62, WOOD) }
        9.times { |i| piece(COLUMN, -9 + i*2.2, -0.45, 5.65, 0.13, 1.20, 0.13, WOOD) }
      when 3
        [-7, 2.6, 6.7].each_with_index do |x, i|
          piece(COLUMN, x, 0, -3, 0.43, 3.4 + i*0.61, 0.43, 0xa86448)
          5.times { |j| piece(COLUMN, x, 0.3 + j*0.68, -3, 0.47, 0.1, 0.47, CREAM) }
        end
        8.times { |i| piece(CANOPY, 2.3 + i % 4*0.4, 0, -1.8 - i//4*0.4, 0.19, 0.36, 0.19, 0xae6a47) }
      when 5
        # Sighting gantry and pendulum above the weighing room.
        group(t.plan.seal[0], 0, 0) do
          [-1.15, 1.15].each { |x| piece(BLOCK, x, 3.4, -3.3, 0.14, 2.33, 0.19, WOOD, -x*0.1) }
          piece(BLOCK, 0, 5.57, -3.3, 2.8, 0.18, 0.2, BRASS)
          piece(COLUMN, 0, 4.16, -3.35, 0.039, 1.47, 0.039, BRASS)
          piece(SPIRE, 0, 3.79, -3.35, 0.29, 0.52, 0.29, BRASS)
        end
      when 6
        13.times { |i| piece(SPIRE, -7 + i*0.29, 0, -2.65, 0.17, 0.5 + r.rand*1.1, 0.17, 0xbac7c5, 0.31) }
      when 7
        20.times do |i|
          angle = i*Math::TAU/20
          piece(BLOCK, Math.cos(angle)*2.34, 1.41, -4 + Math.sin(angle)*2.34, 0.30, 1.8, 0.16, CREAM, 0, -angle)
          piece(BLOCK, Math.cos(angle)*2.36, 1.68, -4 + Math.sin(angle)*2.36, 0.24, 0.12, 0.24, WOOD)
        end
      end
    end
  end
end
