require "spec"
require "./review_walk"

describe "Underweir" do
  it "keeps the two lock doors connected and preserves the climb back out" do
    g = Ledger::Campaign.new
    t = g.trail
    6.times do
      Ledger::ReviewWalk.near(g, :east)
      t.cross(:east, 7).should be_true
    end
    Ledger::ReviewWalk.near(g, :hatch)
    t.near.should eq(:hatch)
    t.hatch.should be_true
    t.cellar.should eq(1)
    120.times { t.walk((5.6 - t.x).clamp(-0.1, 0.1), (-1.1 - t.z).clamp(-0.1, 0.1)) }
    t.near.should eq(:lock)
    t.lock.should be_true
    t.cellar.should eq(2)
  end
end
