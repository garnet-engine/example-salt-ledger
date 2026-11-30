require "spec"
require "./review_walk"
describe "waterworks" do
  it "keeps the post office sealed until the cancellation rubbing is collected" do
    g = Ledger::Campaign.new
    Ledger::ReviewWalk.near(g, :door)
    g.interact
    g.trail.inside.should be_true
    Ledger::ReviewWalk.near(g, :seal)
    g.interact
    g.frontier.should eq(0)
    g.dialogue.last[1].should contain("pigeonholes")
  end
end
