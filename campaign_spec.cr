require "spec"
require "./review_walk"

def walk(g, x, z)
  Ledger::ReviewWalk.to(g, x, z)
end

describe Ledger::Campaign do
  it "delivers the disputed order through every town, reloads and signs the rotation" do
    g = Ledger::Campaign.new
    path = File.tempname("salt-slot")
    begin
      8.times do |id|
        g.trail.place.should eq(id)
        Ledger::ReviewWalk.near(g, :cache)
        g.interact
        g.caches.includes?(id).should be_true
        g.dismiss
        Ledger::ReviewWalk.near(g, g.trail.town? ? :door : :seal)
        if g.trail.town?
          g.interact
          g.trail.inside.should be_true
          Ledger::ReviewWalk.near(g, :seal)
        end
        Ledger::WORKS[id].each do |f|
          walk(g, f.x, f.z)
          g.interact
          g.dismiss
        end
        Ledger::ReviewWalk.near(g, :seal)
        g.interact
        g.dismiss
        if b = g.fight
          100.times do
            break unless g.fight
            a = g.party.heroes[b.turn]
            move = a.mp >= 2 ? :stamp : :strike
            g.action(move)
          end
          g.fight.should be_nil
          g.dismiss
        end
        g.frontier.should eq(id + 1)
        if g.trail.inside
          walk(g, 0, 4)
          g.interact
        end
        if id == 3
          g.party.equip(0).should be_true
          g.party.train(1, 2).should be_true
          g.party.buy.should be_true
          g.save(path)
          g = Ledger::Campaign.load(path)
          g.party.heroes[1].branch.should eq(2)
        end
        if id < 7
          Ledger::ReviewWalk.near(g, :east)
          g.interact
        end
      end
      g.party.heroes.map(&.id).should eq([0, 1, 2, 3])
      g.ending?.should be_true
    ensure
      File.delete?(path)
    end
  end
end

describe "field recovery" do
  it "restores the complete pre-fight party on defeat" do
    g = Ledger::Campaign.new
    Ledger::ReviewWalk.near(g, :door)
    g.interact
    f = Ledger::WORKS[0].first
    walk(g, f.x, f.z)
    g.interact
    g.dismiss
    Ledger::ReviewWalk.near(g, :seal)
    g.interact
    g.dismiss
    walk(g, 0, 4)
    g.interact
    Ledger::ReviewWalk.near(g, :east)
    g.interact
    Ledger::WORKS[1].each do |entry|
      walk(g, entry.x, entry.z)
      g.interact
      g.dismiss
    end
    before = g.party.to_json
    Ledger::ReviewWalk.near(g, :seal)
    g.interact
    g.dismiss
    200.times { g.action(:brace) }
    g.fight.not_nil!.lost?.should be_true
    g.retry
    g.fight.not_nil!.round.should eq(0)
    g.party.to_json.should eq(before)
  end
end

it "rejects an incompatible slot without touching the active party" do
  g = Ledger::Campaign.new
  path = File.tempname("foreign-ledger")
  begin
    File.write(path, g.to_json.sub(%("version":1), %("version":444)))
    expect_raises(Ledger::InvalidSlot) { Ledger::Campaign.load(path) }
    g.party.heroes.size.should eq(1)
  ensure
    File.delete?(path)
  end
end

it "rejects a saved cellar that has no entrance in the current district" do
  g = Ledger::Campaign.new
  payload = JSON.parse(g.to_json)
  payload["trail"].as_h["inside"] = JSON::Any.new(true)
  payload["trail"].as_h["cellar"] = JSON::Any.new(2_i64)
  path = File.tempname("wrong-district")
  begin
    File.write(path, payload.to_json)
    expect_raises(Ledger::InvalidSlot) { Ledger::Campaign.load(path) }
  ensure
    File.delete?(path)
  end
end

it "returns a traveler to open ground when scenery has changed since the save" do
  payload = JSON.parse(Ledger::Campaign.new.to_json)
  payload["trail"].as_h["x"] = JSON::Any.new(-7.02)
  payload["trail"].as_h["z"] = JSON::Any.new(0.23)
  path = File.tempname("old-layout")
  begin
    File.write(path, payload.to_json)
    loaded = Ledger::Campaign.load(path)
    t = loaded.trail
    t.stage.inside_footprint?(t.x, t.z).should be_false
    loaded.frontier.should eq(0)
    Math.hypot(t.x + 7.02, t.z - 0.23).should be < 2.0
  ensure
    File.delete?(path)
  end
end

it "issues each off-road docket reward once through the field interaction" do
  g = Ledger::Campaign.new
  balance = g.party.coins
  Ledger::ReviewWalk.near(g, :docket)
  2.times { g.interact; g.dismiss }
  g.party.coins.should eq(balance + 4)
  g.work.should contain("docket/0")
end

it "loads a version-one trained and reinforced courier with no new fields" do
  g = Ledger::Campaign.new
  g.party.reward(1)
  g.party.train(0, 2)
  g.party.equip(0)
  slot = JSON.parse(g.to_json)
  hero = slot["party"]["heroes"][0].as_h
  %w[mastery certified liner liners].each { |field| hero.delete(field) }
  path = File.tempname("legacy-courier")
  begin
    File.write(path, slot.to_json)
    restored = Ledger::Campaign.load(path).party.heroes.first
    {restored.branch, restored.gear, restored.mastery, restored.points, restored.liner}.should eq({2, true, 0, 0, 0})
  ensure
    File.delete?(path)
  end
end

it "walks out through an open east gate without needing a second interaction" do
  g = Ledger::Campaign.from_json(%({"frontier":1,"trail":{"place":0,"x":10.3,"z":1.25}}))
  g.walk(0.14,0)
  g.trail.place.should eq(1)
end
