module AresMUSH
  module FS3Combat
    class BetweenAction < CombatAction

      def prepare
        return t('fs3combat.between_needs_dragon') if !FS3Combat.is_dragon_mount?(self.combatant.mount_type)
        return nil
      end

      def mount_name
        FS3Combat.mount_display_name(self.combatant)
      end

      def print_action
        t('fs3combat.between_action_msg_long', :name => self.name, :dragon => self.mount_name)
      end

      def print_action_short
        t('fs3combat.between_action_msg_short')
      end

      def resolve
        messages = []

        # Anything with a higher initiative has already acted on them this turn.
        # From here on they're out of reach until the next turn.
        self.combatant.update(gone_between: true)

        threads = FS3Combat.threads_attacking(self.combatant)
        threads.each { |t| FS3Combat.destroy_thread(t) }

        if (threads.empty?)
          messages << t('fs3combat.between_action_no_threads', :name => self.name, :dragon => self.mount_name)
        else
          messages << t('fs3combat.between_action_kills_threads', :name => self.name, :dragon => self.mount_name,
            :threads => threads.map { |t| t.name }.join(", "))
        end

        messages
      end
    end
  end
end
