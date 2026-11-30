module Ledger::Geology
  extend self

  # Cross-sections follow the grain of one eroded shelf. The UVs follow the
  # surface around its crest and undercut, preserving the scale of each layer.
  def sea_arch
    rings = Array.new(31) do |row|
      a = row*Math::PI/30
      x = 2.24*Math.cos(a) - 0.29*Math.sin(2*a)
      y = -0.38 + 2.95*Math.sin(a)**0.72
      z = 0.33*Math.sin(2.1*a) + 0.20*Math.cos(4*a)
      Array.new(17) do |col|
        b = col*Math::TAU/17
        r = 0.60 + 0.22*Math.cos(a)**4 + 0.14*Math.sin(5.2*a + b) + 0.078*Math.cos(9*a - 2*b)
        V.new((x + r*Math.cos(a)*Math.cos(b)).to_f32, (y + 1.13*r*Math.sin(a)*Math.cos(b)).to_f32,
          (z + (0.81 + 0.20*Math.cos(3*a))*Math.sin(b)).to_f32)
      end
    end
    Garnet::Model::Geometry.loft(rings, caps: true)
  end

  # Salt eats a notch under the ledge. Slate fractures in leaning sheets;
  # banks around the forest hold rounded root boles above their soil.
  def bed(form, seed)
    rng = Random.new(seed)
    sides, levels, lean, flatten = case form
                                   when "tide"  then {11, [0.88, 0.78, 0.98, 1.00, 0.73], 0.10, 0.69}
                                   when "slate" then {7, [1.00, 0.95, 0.91, 0.68, 0.22], 0.47, 0.41}
                                   when "root"  then {12, [1.00, 0.85, 0.61, 0.54, 0.24], -0.16, 0.78}
                                   else              {9, [0.90, 1.00, 0.90, 0.68, 0.45], 0.19, 0.66}
                                   end
    edges = Array.new(sides) { rng.rand(0.79..1.04) }
    ridge = rng.rand*2*Math::PI
    rings = levels.map_with_index do |radius, j|
      y = [0.0, 0.32, 0.44, 0.70, 1.0][j]
      Array.new(sides) do |k|
        a = Math::TAU*k/sides
        r = radius*edges[k]
        V.new((r*Math.cos(a) + lean*y).to_f32, (y*(0.74 + 0.19*Math.cos(a + ridge))*flatten).to_f32,
          (r*Math.sin(a)*(form == "slate" ? 0.53 : 0.92)).to_f32)
      end
    end
    Garnet::Model::Geometry.loft(rings, caps: true)
  end

  def outcrop(seed)
    rng = Random.new(seed)
    edges = Array.new(15) { rng.rand(0.70..1.14) }
    tilt, skew = rng.rand(-0.36..0.36), rng.rand(-0.22..0.22)
    rings = [0.0, 0.08, 0.32, 0.51, 0.57, 0.82, 0.96, 1.0].map_with_index do |y, j|
      r = [0.80, 0.97, 1.00, 0.92, 0.78, 0.71, 0.42, 0.16][j]
      Array.new(15) do |i|
        a = i*Math::TAU/15
        k = r*(edges[i] + 0.08*Math.sin(a*3.0 + 2*y))
        V.new((k*Math.cos(a) + tilt*y).to_f32, (y*(1.0 + 0.12*Math.sin(2*a + 0.3))).to_f32,
          (k*Math.sin(a) + skew*y).to_f32)
      end
    end
    Garnet::Model::Geometry.loft(rings, caps: true)
  end
end
