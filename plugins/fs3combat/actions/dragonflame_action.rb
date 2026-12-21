module AresMUSH
  module FS3Combat
    # combat/dragonflame <target>              - one flame (1 firestone) at one target
    # combat/dragonflame <t1> <t2> <t3>/burst  - a burst (dragonflame_burst_ammo firestone),
    #                                            spread across up to that many targets
    class DragonflameAction < CombatAction

      attr_accessor :is_burst

      def prepare
        if (self.action_args =~ /\//)
          names = self.action_args.before("/")
          specials = self.action_args.after("/").split(",")
        else
          names = self.action_args
          specials = []
        end

        self.is_burst = false
        specials.each do |s|
          if (InputFormatter.titlecase_arg(s) == "Burst")
            self.is_burst = true
          else
            return t('fs3combat.dragonflame_invalid_special')
          end
        end

        return t('fs3combat.dragonflame_needs_dragon') if !FS3Combat.is_dragon_mount?(self.combatant.mount_type)
        return t('fs3combat.dragonflame_no_weapon_config') if !FS3Combat.weapon(FS3Combat.dragonflame_weapon(self.combatant))


        error = self.parse_targets(names)
        return error if error

        return t('fs3combat.dragonflame_burst_for_multiple') if (self.targets.count > 1 && !self.is_burst)
        return t('fs3combat.dragonflame_too_many_targets', :max => FS3Combat.dragonflame_burst_ammo) if (self.targets.count > FS3Combat.dragonflame_burst_ammo)

        if (FS3Combat.dragonflame_threads_only?)
          self.targets.each do |target|
            return t('fs3combat.dragonflame_threads_only', :name => target.name) if !FS3Combat.is_thread?(target)
          end
        end

        return t('fs3combat.dragonflame_out_of_firestone') if FS3Combat.firestone_left(self.combatant) < self.firestone_cost

        return nil
      end

      def firestone_cost
        self.is_burst ? FS3Combat.dragonflame_burst_ammo : 1
              end

      def mount_name
        FS3Combat.mount_display_name(self.combatant)
      end

      def print_action
        key = self.is_burst ? 'fs3combat.dragonflame_burst_msg_long' : 'fs3combat.dragonflame_action_msg_long'
        t(key, :name => self.name, :dragon => self.mount_name, :targets => print_target_names)
      end

      def print_action_short
        key = self.is_burst ? 'fs3combat.dragonflame_burst_msg_short' : 'fs3combat.dragonflame_action_msg_short'
        t(key, :targets => print_target_names)
      end

      def resolve
        messages = []

        if (self.is_burst)
          messages << t('fs3combat.dragonflame_burst', :name => self.name, :dragon => self.mount_name, :targets => print_target_names)
        end

        # A burst is spread round-robin, so a burst at one target hits it several times
        # and a burst at three targets flames each of them once.
        self.firestone_cost.times do |i|
          target = self.targets[i % self.targets.count]
          messages.concat FS3Combat.flame_target(self.combatant, target)
        end

        out_message = FS3Combat.spend_firestone(self.combatant, self.firestone_cost)
        messages << out_message if out_message

        messages
      end
    end
  end
end
