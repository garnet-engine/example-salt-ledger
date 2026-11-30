require "garnet-audio"
require "garnet-audio/plugin"

module Ledger
  record SoundState, x : Float64, z : Float64, place : Int32, cellar : Int32,
    quiet : Bool, fighting : Bool, moving : Bool, impact : Float64 do
    def self.capture(ui, moving : Bool)
      trail = ui.game.trail
      new(trail.x, trail.z, trail.place, trail.cellar, ui.quiet, !!ui.game.fight, moving, ui.impact)
    end
  end

  # Generated bell phrases, surf and footsteps (`ledger.score`, Audio phase).
  #
  # Plays through the `Audio::Plugin` `Output`, whose mixer thread owns the
  # device. Placed sounds use `Output#play_at`, heard from the traveler set
  # with `Output#listeners=`; placement runs on the mixer thread.
  class Score
    alias A = Garnet::Audio
    @bell : A::Sound
    @surf : A::Sound
    @foot : A::Sound
    @ambience = 0.0
    @stride = 0.0
    @beat = 0
    @elapsed = 0.0
    @last_impact = 0.0
    @quiet : Bool?
    # Two alternating phrases share the tuning of the drum's four intake bells.
    NOTES = [0, 7, 10, 5, 12, 7, 3, 5, 0, 3, 7, 14, 10, 5, 3, 0]

    def initialize
      @bell = tone
      @surf = noise(2.6, 0.032, 0.67)
      @foot = noise(0.13, 0.14, 0.21)
    end

    private def noise(duration, coefficient, volume)
      frames = (duration*A::SAMPLE_RATE).to_i
      rng = Random.new(19)
      air = 0.0
      samples = Slice(Float32).new(frames*2)
      frames.times do |i|
        air = air*(1 - coefficient) + (rng.rand - 0.5)*coefficient
        p = i/frames
        value = (air*volume*Math.sin(Math::PI*p)*Math.exp(-p*1.5)).to_f32
        samples[2*i] = samples[2*i + 1] = value
      end
      A::Sound.new(samples)
    end

    private def tone
      a = Slice(Float32).new(A::SAMPLE_RATE*2)
      A::SAMPLE_RATE.times do |i|
        t = i/A::SAMPLE_RATE
        phase = Math::TAU*220*t
        amp = Math.exp(-4.8*t)*{1.0, t*90}.min
        v = (amp*(Math.sin(phase) + 0.28*Math.sin(phase*2.01) + 0.17*Math.sin(phase*4.07))*0.18).to_f32
        a[i*2] = a[i*2 + 1] = v
      end
      A::Sound.new(a)
    end

    # Plays a sound at *position*, heard from the traveler.
    private def place(output : A::Output, sound : A::Sound, position : A::Position, gain : Float32) : Nil
      output.play_at(sound, position, gain: gain)
    end

    def compose(output : A::Output, state : SoundState, dt)
      if @quiet != state.quiet
        @quiet = state.quiet
        output.volume(:master, state.quiet ? 0 : 1)
      end
      listener = A::Position.new(state.x, 1.0, state.z)
      output.listeners = {A::Listener.new(listener, A::Position.new(1.0, 0.0, 0.0))}
      @ambience -= dt
      if @ambience <= 0
        @ambience = 2.4
        if state.place < 2 || state.cellar > 0
          place(output, @surf, A::Position.new(state.x, 0.0, 5.5), 0.96_f32)
        elsif state.place == 3
          place(output, @surf, A::Position.new(-4.0, 1.0, -4.0), 0.85_f32)
        end
      end
      @stride -= dt
      if state.moving && @stride <= 0
        @stride = 0.31
        place(output, @foot, listener, 0.73_f32)
      end
      @elapsed -= dt
      if @elapsed <= 0
        busy = state.fighting
        @elapsed = busy ? 0.42 : [0.7, 0.7, 1.4, 2.1][@beat % 4]
        pitch = 2**((NOTES[@beat % 16] + state.place % 3)/12.0)
        output.play(@bell, :music, pitch: pitch, gain: 0.45, pan: Math.sin(@beat*1.3)*0.42)
        @beat += 1
      end
      if state.impact > @last_impact
        place(output, @bell, A::Position.new(2.7, 1.4, 0.0), 0.91_f32)
      end
      @last_impact = state.impact
    end
  end
end
