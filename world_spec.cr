require "spec"
require "./review_walk"

describe Ledger::Trail do
  it "requires walking to a connected exit and returns inside the trail" do
    g = Ledger::Campaign.new
    trail = g.trail
    trail.near.should_not eq(:east)
    Ledger::ReviewWalk.near(g, :east)
    trail.near.should eq(:east)
    trail.cross(:east, 0).should be_false
    trail.cross(:east, 1).should be_true
    trail.place.should eq(1)
    trail.near.should eq(:west)
  end
end

describe "scene-owned interaction bounds" do
  it "moves the live encounter trigger with its scene transform" do
    t = Ledger::Trail.new
    e = t.stage.node(:east)
    e << Garnet::Scene::Components::Transform3D.new(position: Garnet::Math::Vec3.new(t.x.to_f32, 0_f32, t.z.to_f32))
    t.near.should eq(:east)
  end
end

it "uses the cargo footprints from the same nested scene during headless travel" do
  t = Ledger::Trail.new
  boxes = 0
  t.stage.world.query(Ledger::Footprint) { |_, _| boxes += 1 }
  boxes.should be > 0
  t.stage.blocked?(-7.02, 0.23).should be_true
  t.stage.blocked?(-6.4, 2.79).should be_false
end

it "turns the forest trail around a dense tree bank and leaves a walkable bend beside it" do
  t = Ledger::Trail.from_json(%({"place":2}))
  t.stage.blocked?(-4.2, -0.3).should be_true
  t.stage.blocked?(-4.2, 2.8).should be_false
end

it "places town doors beside their own civic buildings and gives the mountain a separate descent" do
  plans = [0, 3, 5].map do |i|
    stage = Ledger::Trail.from_json(%({"place":#{i}})).stage
    stage.node(:door)[Garnet::Scene::Components::Transform3D].matrix[0, 3]
  end
  plans.uniq.size.should eq(3)
end

it "keeps companions on the traveler's route around a corner" do
  t = Ledger::Trail.new
  10.times { t.walk(0.12, 0) }
  bend = {t.x, t.z}
  4.times { t.walk(0, -0.12) }
  step = t.stage.tracks.behind(0.80)
  step.z.should be_close(bend[1], 0.02)
  step.x.should be < bend[0]
end

it "leaves room to walk the center of every authored main path" do
  Ledger::District.all.each_with_index do |district, id|
    t = Ledger::Trail.from_json(%({"place":#{id}}))
    blocked = [] of String
    district.roads.first.each_cons_pair do |from, to|
      count = (Math.hypot(to[0] - from[0], to[1] - from[1])/0.21).ceil.to_i
      count.times do |i|
        f = i/count
        x, z = from[0] + (to[0] - from[0])*f, from[1] + (to[1] - from[1])*f
        length = Math.hypot(to[0] - from[0], to[1] - from[1])
        [-0.24, 0.0, 0.24].each do |margin|
          sx, sz = x + margin*(to[1] - from[1])/length, z - margin*(to[0] - from[0])/length
          blocked << "#{sx.round(2)},#{sz.round(2)}" if t.stage.inside_footprint?(sx, sz)
        end
      end
    end
    blocked.should be_empty, "#{district.title} passes through scenery at #{blocked.join(" ")}"
  end
end

it "keeps the Pleat landing dry and cuts tidal inlets between its field banks" do
  t = Ledger::Trail.from_json(%({"place":4}))
  t.ground_height(1.6, 4.1).should be > -0.30
  t.ground_height(-4.3, 5.8).should be < -0.49
  t.ground_height(4.3, 5.8).should be > -0.30
end

it "tracks gait phases by distance and stops advancing when movement is blocked" do
  t = Ledger::Trail.new
  first = t.stage.tracks.latest.distance
  4.times { t.walk(0.12, 0) }
  (t.stage.tracks.latest.distance - first).should be > 0.40
  t.walk(0, 0)
  t.stage.tracks.latest.gait.should eq((t.stage.tracks.latest.distance/0.28).to_i % 4)
end

it "blocks foot traffic at the base of a standing beacon" do
  root = Ledger::SetLibrary.instance.build("beacon")
  w = Garnet::World.new
  w.adopt(root)
  bases = 0
  w.query(Ledger::Footprint) { |_, b| bases += 1 if b.width >= 1.8 }
  bases.should be > 0
end

it "stops a long movement step at the first intervening dock barrier" do
  t = Ledger::Trail.new
  t.walk(0,-5)
  t.z.should be > -1.89
end

it "keeps the Pleat survey bench, tin, witness and wind deck mutually accessible" do
  g = Ledger::Campaign.from_json(%({"frontier":4,"trail":{"place":4,"x":-9.65,"z":2.95}}))
  Ledger::ReviewWalk.to(g,*g.trail.plan.view)
  [:docket,:cache,:witness,:seal].each { |kind| Ledger::ReviewWalk.near(g,kind) }
end
