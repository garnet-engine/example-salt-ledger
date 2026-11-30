module Ledger
  record Fixture, label : String, x : Float64, z : Float64, clue : String, discovery : String
  # Survey benches are reachable from small spurs off the delivery road.
  DOCKETS = {
    0 => {6.75, 4.03, "Forwarding box", "Enna", "The quay still receives letters for condemned homes. I'll pen the forwarding marks myself."},
    2 => {-1.8, 3.8, "Tarred sounding book", "Pell", "Three fathoms here before the brook changed course. That explains the old mooring eye."},
    4 => {5.8, 3.9, "Glazed spill gauge", "Issa", "Water lifted the blue glaze to this notch. The next stripe up is soot, not flood."},
    7 => {-3.0, 3.6, "Night watch dial", "Orro", "My fork wakes the night dial. Brace for the first toll. Its hand drinks ink from anyone left exposed."},
  }
  WORKS = [
    [Fixture.new("Sorting rack", -2.8, 0.1, "Read the pigeonholes on the left.", "Slot eleven holds two slips glued back to back. Steam has loosened the top one.")],
    [Fixture.new("Capstan", -6.40, 2.7, "Test the capstan where the wrackline turns inland.", "The rope slips on every third tooth. A shell has wedged the ratchet."),
     Fixture.new("Line cleat", 2.14, -0.68, "Follow the rope uphill to its cleat, below the cage.", "The cage rises. Something huge is still holding its floor.")],
    [Fixture.new("Blue ribbon", -4.12, 1.92, "Follow the root bank to the blue cloth on its sunny bend.", "The ribbon is stitched with the old kiln mark. Its loose end points downhill."),
     Fixture.new("Sap bowl", 2.50, -1.08, "Take an impression in the tapper's bowl.", "Soft resin lifts the stamped serial. A live tick shakes free.")],
    [Fixture.new("Kiln register", 2.9, -0.5, "Open the red register to the right of the clerk.", "Issa paid the night crew double. A second book lists the streets they struck out.")],
    [Fixture.new("Low vane", -5.35, 2.40, "Release the low vane on the near bank.", "The lower sail turns east. The high sail is still tethered."),
     Fixture.new("High vane", 3.43, -1.01, "Cut the knot on the eastern vane.", "Linen cracks like thunder. The kite folds its wings and drops.")],
    [Fixture.new("Witness scales", -2.9, 0.2, "Weigh the counterseal on the left pan.", "It balances with four ordinary brass pieces. Orro puts his pension seal beside them.")],
    [Fixture.new("West gauge", -6.93, 2.79, "Read the gauge below the western ledge.", "The needle sticks at three. There should be four knocks."),
     Fixture.new("Salt hammer", 1.47, -1.22, "Use the hammer beneath the pale seam.", "One tap frees the last weight. The fourth knock rolls through the ridge.")],
    [Fixture.new("Intake one", -5.35, 1.63, "Pell can reach the near intake.", "Pell seats his helmet ring in the inlet. The drum loses a quarter turn."),
     Fixture.new("Firebox", 3.74, 2.19, "Issa can cool the eastern firebox.", "Issa smothers the fire. Orro slips the counterseal into the slowing drum.")],
  ]
end
