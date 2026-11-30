require "spec"
require "garnet-model"
require "garnet-scene"

describe "authored architecture" do
  it "maps one complete texture to each hard-edged face" do
    mesh = Garnet::Model::Geometry.box
    mesh.indices.size.should eq(36)
    mesh.normals.not_nil!.size.should eq(72)
    mesh.uvs.not_nil!.to_a.each_slice(8) { |uv| uv.uniq.sort.should eq([0_f32, 1_f32]) }
  end
end

require "garnet-scene-data/transform3d"

it "loads the editor's authored transform schema into a runtime scene" do
  registry = Garnet::SceneData::Registry.new
  Garnet::SceneData::Transform3D.register(registry)
  scene = registry.build(%({"version":1,"root":{"id":"gantry","components":[{"type":"garnet.transform3d","version":1,"values":{"x":2,"ry":90}}]}}))
  x, _, z, _ = scene.root[Garnet::Scene::Components::Transform3D].matrix.transform(0_f32, 0_f32, 1_f32)
  x.should be_close(3, 0.001)
  z.should be_close(0, 0.001)
end

it "allocates all eight headings and motion rows at the shipping crew density" do
  bytes = File.read(File.join(__DIR__, "assets/crew.png")).to_slice
  width = IO::ByteFormat::BigEndian.decode(UInt32, bytes[16, 4])
  height = IO::ByteFormat::BigEndian.decode(UInt32, bytes[20, 4])
  width.should eq(4 * 192)
  height.should eq(8 * 192)
end

require "./world"

it "authors the maintenance boat at both landings and a hatch at the mountain descent" do
  %w[site1 site4 site6].each_with_index do |site, i|
    root = Ledger::SetLibrary.instance.build(site)
    world = Garnet::World.new
    world.adopt(root)
    meshes = [] of String
    world.query(Ledger::Part) { |_, part| meshes << part.mesh }
    meshes.should contain(i == 2 ? "hatch_ring" : "skiff_hull")
  end
end
