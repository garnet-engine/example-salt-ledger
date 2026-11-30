require "./battle"

module Ledger
  class Party
    include JSON::Serializable
    getter heroes = [Hero.new(0)]
    getter coins = 5
    property salves = 2

    def initialize
    end

    def recruit
      id = heroes.size
      return if id >= 4
      hero = Hero.new(id)
      hero.xp = heroes.first.xp
      heroes << hero
    end

    def rest
      heroes.each { |h| h.hp = h.max_hp; h.mp = 8 }
    end

    def reward(site)
      pay, xp = {1 => {8, 4}, 2 => {6, 4}, 4 => {12, 8}, 7 => {20, 12}, 8 => {13, 6}, 9 => {14, 6}}[site]
      @coins += pay
      heroes.each { |h| h.xp += xp; h.hp = {1, h.hp}.max; h.heal(6); h.mp = {8, h.mp + 2}.min }
    end

    def cache
      @coins += 4
      @salves += 1
    end

    def buy
      return false if coins < 3
      @coins -= 3
      @salves += 1
      true
    end

    def equip(id)
      h = heroes[id]
      return false if coins < 7 || h.gear
      h.gear = true
      @coins -= 7
      true
    end

    def train(id, branch)
      h = heroes[id]
      return false unless h.xp >= 4 && h.branch == 0 && (1..2).includes?(branch)
      h.branch = branch
      true
    end

    def master(id, choice)
      h = heroes[id]
      return false unless h.points > 0 && h.branch > 0 && h.mastery.zero? && (1..2).includes?(choice)
      h.mastery = choice
      true
    end

    def certify(id)
      h = heroes[id]
      return false unless h.points >= 2 && h.mastery > 0 && !h.certified
      h.certified = true
    end

    def fit(id, liner)
      return false unless (1..2).includes?(liner)
      h = heroes[id]
      mask = 1 << (liner - 1)
      unless h.liners.bits_set?(mask)
        return false if coins < 5
        @coins -= 5
        h.liners |= mask
      end
      h.liner = liner
      true
    end

    def treat(id)
      h = heroes[id]
      return false if salves <= 0 || h.hp >= h.max_hp
      @salves -= 1
      h.heal(12)
      true
    end
  end
end
