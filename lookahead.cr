require "garnet-graphics-stb"

module Ledger
  # The host supplies a decoded image only for the duration of owner-thread
  # preparation. Evicted textures can always be decoded again from disk.
  class StagedDecoder < Garnet::Graphics::STBDecoder
    @image : Garnet::Graphics::Image?

    def with_image(@image : Garnet::Graphics::Image, &)
      yield
    ensure
      @image = nil
    end

    def decode(io : IO) : Garnet::Graphics::Image
      @image || super
    end
  end

  class Lookahead
    alias C = Garnet::Content
    alias G = Garnet::Graphics
    @loader : C::Loader
    @queue = Deque(String).new
    @active : Tuple(String, C::Request(G::Image))?
    @location : Tuple(Int32, Bool, Int32)?

    def initialize
      names = ["gait.png", "crew-action.png"] + Array.new(12) { |i| "ground-#{i}.jpg" } +
              Array.new(8) { |i| "ridge-#{i}.jpg" } + Array.new(8) { |i| "leaf-#{i}.png" }
      assets = names.map do |name|
        source = Ledger.texture(name).resource.source.as(C::FileSource)
        C::Asset.new(name, name, sha256: source.revision)
      end
      @loader = C::Loader.new(C::Manifest.new(assets), Ledger.asset_root, 1)
    end

    def self.neighbors(place, inside, cellar)
      return ["ground-11.jpg", "ground-6.jpg"] if cellar > 0
      return ["ground-#{place}.jpg", "ridge-#{place}.jpg"] if inside
      names = [] of String
      if room = {0 => 8, 3 => 9, 5 => 10}[place]?
        names << "ground-#{room}.jpg"
      end
      {place + 1, place - 1}.each do |other|
        next unless (0..7).includes?(other)
        names << "ground-#{other}.jpg" << "ridge-#{other}.jpg"
        if other == 2
          8.times { |id| names << "leaf-#{id}.png" }
        end
      end
      names << "ground-11.jpg" if place == 6
      names
    end

    def step(trail, renderer)
      location = {trail.place, trail.inside, trail.cellar}
      if @location != location
        names = self.class.neighbors(*location)
        names = ["gait.png", "crew-action.png"] + names unless @location
        @location = location
        if active = @active
          unless names.delete(active[0])
            active[1].close
            @active = nil
          end
        end
        @queue = Deque.new(names)
      end
      if active = @active
        id, request = active
        return if request.state.pending?
        @active = nil
        if request.state.ready?
          texture = Ledger.texture(id)
          texture.resource.decoder.as(StagedDecoder).with_image(request.value) { renderer.prepare(texture) }
        end
      end
      while id = @queue.shift?
        next if renderer.prepared?(Ledger.texture(id))
        @active = {id, decode(id)}
        break
      end
    end

    private def decode(id : String)
      @loader.request([id]) { |sources| sources[id].open { |io| G::STBDecoder.new.decode(io) } }
    end

    def close
      @loader.close
    end
  end

  # ECS plugin that decodes neighboring districts' textures off the frame and
  # pre-uploads them on the active GPU renderer before render submission.
  class LookaheadPlugin
    include Garnet::Plugin

    def build(world : Garnet::World) : Nil
      lookahead = world.resource(Lookahead) { Lookahead.new }
      world.schedule.add(:render, order: -10, name: "ledger.lookahead") do |w, _|
        {% if Garnet.has_constant?(:OpenGL) && Garnet::OpenGL.has_constant?(:Renderer) %}
          if renderer = w.resource?(Garnet::OpenGL::Renderer)
            lookahead.step(w.resource(Console).game.trail, renderer)
          end
        {% end %}
      end
    end

    def close(world : Garnet::World) : Nil
      world.resource?(Lookahead).try(&.close)
    end
  end
end
