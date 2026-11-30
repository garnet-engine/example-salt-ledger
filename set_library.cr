require "garnet-scene-data"
require "garnet-scene-data/transform3d"
require "garnet-content"

module Ledger
  def self.asset_root
    bundled = File.expand_path("../Resources/assets", File.dirname(Process.executable_path.not_nil!))
    Dir.exists?(bundled) ? bundled : File.join(__DIR__, "assets")
  end

  def self.asset(file)
    Garnet::Content::FileSource.new(File.join(asset_root, file))
  end

  alias Data = Garnet::SceneData

  # Turns a moving part about its local Z axis (`ledger.rotors`).
  @[Data::Component(id: "rotor", version: 1)]
  struct Rotor < Garnet::Component
    include Data::Authored

    @[Data::Property]
    getter speed : Float32

    def initialize(@speed)
    end
  end

  # A named mesh and paint for one piece of a set (`Assemblies`).
  @[Data::Component(id: "surface", version: 1)]
  struct Part < Garnet::Component
    include Data::Authored

    @[Data::Property]
    getter mesh : String
    @[Data::Property]
    getter material : String

    def initialize(@mesh, @material)
    end
  end

  # A town house facade the landscape builds in place.
  @[Data::Component(id: "frontage", version: 1)]
  struct Frontage < Garnet::Component
    include Data::Authored

    @[Data::Property]
    getter width : Float64
    @[Data::Property]
    getter height : Float64
    @[Data::Property]
    getter face : Int32

    def initialize(@width, @height, @face)
    end
  end

  # A walking obstacle's footprint in its local X/Z.
  @[Data::Component(id: "footprint", version: 1)]
  struct Footprint < Garnet::Component
    include Data::Authored

    @[Data::Property(min: 0.01)]
    getter width : Float32
    @[Data::Property(min: 0.01)]
    getter depth : Float32

    def initialize(@width, @depth)
    end
  end

  class SetLibrary
    @registry = Data::Registry.new
    class_getter instance : SetLibrary { SetLibrary.new }

    def self.register(registry : Data::Registry, *, register_transform : Bool = false) : Nil
      Data::Transform3D.register(registry) if register_transform
      registry.register(Frontage, Footprint, Rotor, Part)
      Ledger.asset("assemblies.json").open do |io|
        JSON.parse(io).as_a.each do |item|
          id = item.as_s
          Ledger.asset("scenes/#{id}.json").open { |stream| registry.scene_asset(id, stream.gets_to_end) }
        end
      end
    end

    def initialize
      SetLibrary.register(@registry, register_transform: true)
    end

    def build(id)
      @registry.instantiate(id, node: "dressing").root
    end
  end
end
