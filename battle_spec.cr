require "spec"
require "./battle"
describe Ledger::Fight do
  it "earns a counter only when bracing a heavy tell and consumes it on strike" do
    crew = [Ledger::Hero.new(0)]
    b = Ledger::Fight.new(1, crew)
    b.act(:brace).should be_true
    b.counter.should eq(0)
    b.heavy?.should be_true
    b.act(:brace)
    b.counter.should eq(5)
    hp = b.hp
    b.act(:strike)
    (hp - b.hp).should eq(crew[0].attack + 5)
    b.counter.should eq(0)
  end
end

describe "the Writ Engine" do
  it "closes a brass ward on the levy turn and a countersign pierces it" do
    crew = [Ledger::Hero.new(0)]
    b = Ledger::Fight.new(7, crew)
    b.act(:brace)
    b.ward?.should be_true
    hp = b.hp
    b.act(:strike)
    (hp - b.hp).should eq(1)
    b.act(:brace)
    hp = b.hp
    b.act(:strike)
    (hp - b.hp).should eq(crew[0].attack + 5)
  end
end

it "lets a braced crew stop the Witness from repairing its shell" do
  crew = [Ledger::Hero.new(1), Ledger::Hero.new(2)]
  b = Ledger::Fight.new(8, crew)
  2.times { b.act(:strike) }
  before = b.hp
  2.times { b.act(:brace) }
  b.hp.should eq(before)
  2.times { b.act(:strike) }
  before = b.hp
  2.times { b.act(:focus) }
  b.hp.should be > before - 2
end
