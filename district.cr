module Ledger
  # Travel directions use the map's east/west connections. Positive depth is
  # towards the camera. Roads include the through route followed by its spurs.
  struct District
    include JSON::Serializable
    alias Point = Tuple(Float64, Float64)
    getter title : String
    getter west : Point, east : Point, cache : Point, witness : Point, seal : Point, view : Point
    getter roads : Array(Array(Point))

    def self.all
      @@plans ||= Ledger.asset("routes.json").open { |io| Array(District).from_json(io) }
    end

    @@plans : Array(District)?
  end
end
