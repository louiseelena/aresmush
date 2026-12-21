module AresMUSH
  module FS3Combat

    # ---- Config ----

    # The mount types (from the fs3combat 'mounts' config) that count as dragons.
    # Set dragon_mount_types to a list in the config, or leave it out to treat every
    # mount whose name ends in "Dragon" (Gold Dragon, Bronze Dragon...) as a dragon.
    def self.dragon_mount_types
      types = Global.read_config("fs3combat", "dragon_mount_types")
      if (!types)
        single = Global.read_config("fs3combat", "dragon_mount_type")
        types = single ? [ single ] : (FS3Combat.mounts || {}).keys.select { |k| k.to_s.strip.upcase.end_with?("DRAGON") }
      end
      [ types ].flatten.map { |t| t.to_s.strip }
    end

    # The group (or, failing that, demographic) that says what kind of dragon a
    # character has, e.g. "Gold" or "Gold Dragon".
    def self.dragon_type_field
      Global.read_config("fs3combat", "dragon_type_field") || "color"
    end

    # The npc_types entry used for dragon stats (Wounds modifier, etc.).
    def self.dragon_npc_type
      Global.read_config("fs3combat", "dragon_npc_type") || FS3Combat.default_npc_type
    end

    # The combatant type(s) that count as Thread for combat/between.
    def self.thread_combatant_types
      types = Global.read_config("fs3combat", "thread_combatant_types") || [ "Thread" ]
      types.map { |t| t.upcase }
    end

    # ---- Dragons ----

    def self.is_dragon_mount?(mount_type)
      return false if !mount_type
      FS3Combat.dragon_mount_types.any? { |t| t.upcase == mount_type.to_s.strip.upcase }
    end

    # The mount type of this character's own dragon, from their 'dragon type' demographic.
    # "Gold" and "Gold Dragon" both match a "Gold Dragon" mount.  Nil if unset or unknown.
    def self.dragon_mount_type_for(combatant)
      return nil if !combatant || combatant.is_npc?
      char = combatant.character
      field = FS3Combat.dragon_type_field
      colour = char.group(field) || char.demographic(field)
      colour = colour.to_s.strip.upcase
      return nil if colour.empty?
      FS3Combat.dragon_mount_types.find { |t| t.upcase == colour || t.upcase == "#{colour} DRAGON" }
    end

    # The dragon's name, taken from the rider's 'dragon' demographic.  Nil for NPCs
    # or characters without one.
    def self.dragon_name(combatant)
      return nil if !combatant || combatant.is_npc?
      combatant.character.demographic('dragon')
    end

    # True if the combatant is riding their own named dragon.
    def self.is_riding_dragon?(combatant)
      FS3Combat.is_dragon_mount?(combatant.mount_type) && !!FS3Combat.dragon_name(combatant)
    end

    # Works out the mount type from what was typed after combat/mount.  Returns
    # { type: mount_type } or { error: message }.
    #  - nothing, or the rider's own dragon's name -> their dragon's type, from the 'dragon type' demographic
    #  - a mount type from the config, any capitalisation (Gold Dragon, war horse) -> that type
    def self.resolve_mount_type(combatant, typed)
      dragon = FS3Combat.dragon_name(combatant)
      typed = typed.to_s.strip

      if (typed.empty? || (dragon && dragon.strip.upcase == typed.upcase))
        return { error: t('fs3combat.no_dragon_demographic', :name => combatant.name) } if !dragon

      type = FS3Combat.dragon_mount_type_for(combatant)
        if (!type)
          return { error: t('fs3combat.no_dragon_type', :name => combatant.name, :dragon => dragon,
            :field => FS3Combat.dragon_type_field, :types => FS3Combat.dragon_mount_types.join(", ")) }
        end
        return { type: type }
      end

      match = FS3Combat.dragon_mount_types.find { |k| k.upcase == typed.upcase } ||
              (FS3Combat.mounts || {}).keys.find { |k| k.upcase == typed.upcase }
      match ? { type: match } : { error: t('fs3combat.invalid_mount') }
    end

    # Name to show for whatever the combatant is riding.
    def self.mount_display_name(combatant)
      FS3Combat.dragon_name(combatant) && FS3Combat.is_dragon_mount?(combatant.mount_type) ?
        FS3Combat.dragon_name(combatant) : combatant.mount_type
    end

    # Finds (or creates) the persistent NPC record that holds the dragon's wounds.
    # It is linked to the rider, not to a combat, so wounds carry over between fights
    # and heal over time like a character's.
    def self.find_or_create_dragon(char)
      name = char.demographic('dragon')
      return nil if !name

      dragon = char.dragon_mount
      if (dragon)
        # Keep the record in step if the demographic was changed.
        dragon.update(name: name) if dragon.name != name
        return dragon
      end

      dragon = Npc.create(name: name, level: FS3Combat.dragon_npc_type)
      char.update(dragon_mount: dragon)
      dragon
    end

    # Returns the dragon NPC record if the target is riding their dragon, or nil.
    def self.mount_dragon(target)
      return nil if !FS3Combat.is_riding_dragon?(target)
      FS3Combat.find_or_create_dragon(target.character)
    end

    # Rolls damage against the dragon itself, inflicts it, and checks whether the
    # dragon is taken out (throwing the rider).  Returns the effect text.
    def self.resolve_dragon_hit(attacker, rider, dragon, attacker_net_successes)
      weapon = attacker.weapon
      lethality = FS3Combat.weapon_stat(weapon, "lethality") || 0
      hit_mod = [[(attacker_net_successes - 1) * 5, 0].max, 25].min
      random = rand(100)

      # -30 matches a hit to a non-vital location in determine_damage.
      total = random - 30 + lethality + hit_mod + dragon.wound_modifier

      table = FS3Combat.damage_table
      if (total < table["GRAZE"])
        damage = "GRAZE"
      elsif (total < table["FLESH"])
        damage = "FLESH"
      elsif (total < table["IMPAIR"])
        damage = "IMPAIR"
      else
        damage = "INCAP"
      end
        
      rider.log "Dragon damage: dragon=#{dragon.name} wpn=#{weapon} lth=#{lethality} hit=#{hit_mod} " +
        "wounds=#{dragon.wound_modifier} rand=#{random} total=#{total} dmg=#{damage}"

      is_stun = FS3Combat.weapon_is_stun?(weapon)
      FS3Combat.inflict_damage(dragon, damage, "#{weapon} - #{dragon.name}", is_stun, !rider.combat.is_real)

      effect = t('fs3combat.dragon_wounded', :dragon => dragon.name, :damage => FS3Combat.display_severity(damage))

      if (damage != "GRAZE" && FS3Combat.dragon_ko?(rider, dragon))
        rider.inflict_damage('IMPAIR', 'Fall Damage', true, false)
        rider.update(mount_type: nil)
        effect << " #{t('fs3combat.dragon_ko', :dragon => dragon.name, :name => rider.name)}"
      end

      effect
    end

    # Toughness roll for the dragon, penalised by its accumulated wounds (like a KO roll).
    def self.dragon_ko?(rider, dragon)
      toughness = FS3Combat.mount_stat(rider.mount_type, 'toughness').to_i
      damage_mod = FS3Combat.total_damage_mod(dragon)
      roll = FS3Skills.one_shot_die_roll(toughness + damage_mod + damage_mod)[:successes]
      rider.log "Dragon KO check: dragon=#{dragon.name} tough=#{toughness} damage=#{damage_mod} roll=#{roll}"
      roll <= 0
    end

    def self.heal_dragon_wounds(char)
      dragon = char.dragon_mount
      return if !dragon
      dragon.damage.select { |d| d.healing_points > 0 }.each do |d|
        FS3Combat.heal(d, 1)
      end
    end

        # ---- Dragonflame ----

       # ---- Dragonflame ----

    # Name of the weapon (in the fs3combat 'weapons' config) used for flame attacks.
    def self.dragonflame_weapon(combatant = nil)
      Global.read_config("fs3combat", "dragonflame_weapon") || "Dragonflame"
    end

     # Firestone a dragon starts each combat with (and gets back from combat/firestone).
    def self.dragonflame_max_ammo(combatant = nil)
      weapon = FS3Combat.dragonflame_weapon(combatant)
      base_ammo = (FS3Combat.weapon_stat(weapon, "ammo") ||
                   Global.read_config("fs3combat", "dragonflame_max_ammo") || 6).to_i
      return base_ammo if !combatant || combatant.is_npc?

      color = combatant.character.group('color').to_s.strip
      return base_ammo if color.empty?

      specials = Global.read_config("fs3combat", "weapon_specials") || {}
      matched_key = specials.keys.find { |k| k.to_s.upcase == color.upcase }
      special_ammo = matched_key ? specials[matched_key]["ammo"] : nil

      # If you want the special's ammo to REPLACE the base ammo, use:
      special_ammo ? special_ammo.to_i : base_ammo
      # (Or if your specials use modifiers like +2 / -2 like standard AresMUSH specials,
      #  change the line above to: base_ammo + special_ammo.to_i)
    end

    # Firestone used by a burst.  This is also the most targets a burst can have.
    def self.dragonflame_burst_ammo
      Global.read_config("fs3combat", "dragonflame_burst_ammo") || 3
    end

    def self.dragonflame_threads_only?
      setting = Global.read_config("fs3combat", "dragonflame_threads_only")
      setting.nil? ? true : setting
    end

    # Nil means the dragon hasn't flamed yet this combat, so it has a full load.
    def self.firestone_left(combatant)
      combatant.firestone.nil? ? FS3Combat.dragonflame_max_ammo(combatant) : combatant.firestone
    end

    def self.spend_firestone(combatant, amount)
      left = [ FS3Combat.firestone_left(combatant) - amount, 0 ].max
      combatant.update(firestone: left)
      return nil if left > 0
      t('fs3combat.dragonflame_firestone_empty', :name => combatant.name, :dragon => FS3Combat.mount_display_name(combatant))
    end

    # One gout of flame at one target.  Uses the dragonflame weapon's stats and skill,
    # not the rider's own weapon.
    def self.flame_target(combatant, target)
      weapon = FS3Combat.dragonflame_weapon(combatant)
      dragon = FS3Combat.mount_display_name(combatant)

      if (target.gone_between)
        return [ t('fs3combat.attack_target_between', :name => dragon, :target => target.name) ]
      end

      attack_roll = FS3Combat.roll_attack(combatant, target, 0, weapon)
      defense_roll = FS3Combat.roll_defense(target, weapon)
      net = attack_roll - defense_roll

      combatant.log "Dragonflame: #{dragon} at #{target.name} attack=#{attack_roll} defense=#{defense_roll} net=#{net}"

      if (attack_roll <= 0 || net < 0)
        return [ t('fs3combat.dragonflame_misses', :dragon => dragon, :target => target.name) ]
      end

      FS3Combat.resolve_attack(combatant, dragon, target, weapon, net)
    end


    # ---- Between ----

    def self.is_thread?(combatant)
      !!combatant.combatant_type && FS3Combat.thread_combatant_types.include?(combatant.combatant_type.upcase)
    end

    # Thread combatants whose action this turn is aimed at the given combatant.
    def self.threads_attacking(combatant)
      combatant.combat.active_combatants.select do |c|
        next false if c.id == combatant.id
        next false if c.is_ko
        next false if !FS3Combat.is_thread?(c)
        action = c.action
        next false if !action || !action.targets
        action.targets.map { |t| t.id }.include?(combatant.id)
      end
    end

    def self.destroy_thread(thread)
      thread.log "#{thread.name} destroyed by going between."
      thread.update(is_ko: true)
      thread.update(action_klass: nil)
      thread.update(action_args: nil)
      # NPCs that are KO'd are removed from combat in reset_for_new_turn.
    end
  end
end
