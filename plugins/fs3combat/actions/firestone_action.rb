module AresMUSH
  module FS3Combat
    # combat/firestone - the dragon chews firestone, refilling its dragonflame.
    class FirestoneAction < CombatAction

      def prepare
        return t('fs3combat.dragonflame_needs_dragon') if !FS3Combat.is_dragon_mount?(self.combatant.mount_type)
        return nil
      end

      def mount_name
        FS3Combat.mount_display_name(self.combatant)
      end

      def print_action
        t('fs3combat.firestone_action_msg_long', :name => self.name, :dragon => self.mount_name)
      end

      def print_action_short
        t('fs3combat.firestone_action_msg_short')
      end

      def resolve
        self.combatant.update(firestone: FS3Combat.dragonflame_max_ammo(self.combatant))
        [ t('fs3combat.firestone_resolution_msg', :name => self.name, :dragon => self.mount_name) ]
      end
    end
  end
end
