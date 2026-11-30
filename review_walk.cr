require "./campaign"

# Review controls travel through the same collision and input gates as the field.
module Ledger::ReviewWalk
  extend self
  alias Cell = Tuple(Int32, Int32)

  def near(game : Campaign, kind, index = -1)
    x, z = game.trail.stage.point(kind, index)
    to(game, x, z)
    raise "Reached #{game.trail.near}, expected #{kind} in #{game.trail.location} at #{game.trail.x},#{game.trail.z} aiming for #{x},#{z}" unless game.trail.near == kind
  end

  def to(game : Campaign, x, z)
    t = game.trail
    150.times do
      previous = {t.x, t.z}
      game.walk((x - t.x).clamp(-0.12, 0.12), (z - t.z).clamp(-0.12, 0.12))
      break if previous == {t.x, t.z}
    end
    return if Math.hypot(t.x - x, t.z - z) < 0.40
    step = 0.20
    ox, oz = t.x, t.z
    limit = t.width_limit
    first = {0, 0}
    queue = Deque{first}
    parents = {first => first}
    best = first
    distance = Math.hypot(ox - x, oz - z)
    until queue.empty?
      cell = queue.shift
      cx, cz = ox + cell[0]*step, oz + cell[1]*step
      d = Math.hypot(cx - x, cz - z)
      if d < distance
        distance, best = d, cell
        break if distance < 0.34
      end
      [{1, 0}, {-1, 0}, {0, 1}, {0, -1}].each do |delta|
        neighbor = {cell[0] + delta[0], cell[1] + delta[1]}
        next if parents.has_key?(neighbor)
        nx, nz = ox + neighbor[0]*step, oz + neighbor[1]*step
        next unless nx.abs <= limit && t.north_limit <= nz <= 4.6
        next if t.stage.blocked?(nx, nz) || t.stage.blocked?((nx + cx)/2, (nz + cz)/2)
        parents[neighbor] = cell
        queue << neighbor
      end
    end
    raise "No walking route in #{t.location} to #{x}, #{z} (nearest #{distance.round(2)})" if distance > 0.95
    route = [] of Cell
    until best == first
      route << best
      best = parents[best]
    end
    route.reverse_each do |point|
      dx, dz = ox + point[0]*step - t.x, oz + point[1]*step - t.z
      2.times { game.walk(dx/2, dz/2) }
    end
  end
end
