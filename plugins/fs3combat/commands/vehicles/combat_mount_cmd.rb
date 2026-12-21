module AresMUSH
  module FS3Combat
    class CombatMountCmd
      include CommandHandler
      include NotAllowedWhileTurnInProgress
      
      attr_accessor :name, :mount
      
      def parse_args
        if (cmd.args =~ /=/)
          args = cmd.parse_args(ArgParser.arg1_equals_arg2)
          self.name = titlecase_arg(args.arg1)
          self.mount = titlecase_arg(args.arg2)
        else
          self.name = enactor.name
          self.mount = titlecase_arg(cmd.args)
        end
      end

      def required_args
       # The mount can be left off: a dragonrider with no mount named gets their own dragon.
        [ self.name ]
      end
      
      def check_mounts_allowed
        return t('fs3combat.mounts_disabled') if !FS3Combat.mounts_allowed?
        return nil
      end
      
      # The mount is checked in handle rather than in a check_ method, because whether a
      # dragon's name is valid depends on who is mounting.
       def handle
         FS3Combat.with_a_combatant(name, client, enactor) do |combat, combatant|     
           if (combatant.is_in_vehicle?)
             return
           end
      
      def handle
        FS3Combat.with_a_combatant(name, client, enactor) do |combat, combatant|     
          if (combatant.is_in_vehicle?)
            client.emit_failure t('fs3combat.cant_be_in_both_vehicle_and_mount', :name => combatant.name)
            return
          end

          mount_type = FS3Combat.resolve_mount_type(combatant, self.mount)
          if (!mount_type)
            client.emit_failure t('fs3combat.invalid_mount')
            return
          end

          is_dragon = FS3Combat.is_dragon_mount?(mount_type)

          if (is_dragon && !FS3Combat.mount(mount_type))
            client.emit_failure t('fs3combat.dragon_mount_not_configured', :mount => mount_type)
            return
          end

          if (is_dragon && !combatant.is_npc? && !FS3Combat.dragon_name(combatant))
            client.emit_failure t('fs3combat.no_dragon_demographic', :name => combatant.name)
            return
          end
             
          combatant.update(mount_type: mount_type)
          dragon = is_dragon ? FS3Combat.dragon_name(combatant) : nil
          if (dragon)
            FS3Combat.emit_to_combat combat, t('fs3combat.mounted_dragon', :name => combatant.name, :dragon => dragon)
          else
            FS3Combat.emit_to_combat combat, t('fs3combat.mounted', :name => combatant.name, :mount => mount_type)
        end
        end
      end
    end
  end
end
