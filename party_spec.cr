require "spec"
require "./party"
describe Ledger::Party do
  it "spends first-clear pay on gear and makes training exclusive" do
    p = Ledger::Party.new
    p.equip(0).should be_false
    p.reward(1)
    before = p.heroes[0].attack
    p.equip(0).should be_true
    p.heroes[0].attack.should eq(before + 2)
    p.train(0, 1).should be_true
    p.train(0, 2).should be_false
    p.buy.should be_true
    p.coins.should eq(3)
  end
end

it "applies the equipped tool and Express seal to the actual marked strike" do
  party = Ledger::Party.new
  party.reward(1)
  party.equip(0).should be_true
  party.train(0, 1).should be_true
  battle = Ledger::Fight.new(4, party.heroes)
  battle.act(:stamp).should be_true
  before = battle.hp
  battle.act(:strike).should be_true
  (before - battle.hp).should eq(12)
  battle.marked.should be_false
end

it "spends earned points on a follow-up to the selected discipline" do
  party = Ledger::Party.new
  h = party.heroes.first
  h.xp = 8
  party.master(0, 1).should be_false
  party.train(0, 2).should be_true
  h.points.should eq(1)
  party.master(0, 2).should be_true
  h.points.should eq(0)
  party.master(0, 1).should be_false
  fight = Ledger::Fight.new(7, party.heroes)
  hp = h.max_hp
  fight.act(:rite).should be_true
  h.mp.should eq(5)
  h.hp.should eq(hp - 1)
end

it "owns interchangeable liners separately from the reinforced tool" do
  party = Ledger::Party.new
  party.reward(1)
  party.fit(0, 1).should be_true
  party.fit(0, 2).should be_true
  balance = party.coins
  party.fit(0, 1).should be_true
  party.coins.should eq(balance)
  restored = Ledger::Party.from_json(party.to_json)
  restored.heroes.first.liner.should eq(1)
  h = restored.heroes.first
  hp = h.hp
  Ledger::Fight.new(7, restored.heroes).act(:strike)
  h.hp.should eq(hp - 3)
end

it "lets the surveyor break the night watch drain with a heavy brace" do
  h = Ledger::Hero.new(3)
  b = Ledger::Fight.new(9, [h])
  b.heavy?.should be_true
  b.act(:brace)
  b.counter.should eq(5)
  h.mp.should eq(8)
end

it "opens a class capstone after its rite and two further points" do
  party = Ledger::Party.new
  h = party.heroes.first
  h.xp = 12
  party.train(0, 1)
  party.master(0, 1)
  party.certify(0).should be_false
  h.xp = 16
  party.certify(0).should be_true
  h.points.should eq(0)
  b = Ledger::Fight.new(7, party.heroes)
  h.mp = 0
  b.act(:focus).should be_true
  h.mp.should eq(3)
  b.marked.should be_true
end
