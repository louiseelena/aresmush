module AresMUSH
    module Txt

      def self.format_txt_indicator(char, names)
        t('txt.txt_indicator',
       :start_marker => Global.read_config("txt", "txt_start_marker") || "(", :end_marker => Global.read_config("txt", "txt_end_marker") || ")",  :preface => Global.read_config("txt", "txt_preface"),  :recipients => names, :color => Txt.txt_color(char) )
      end

      def self.format_recipient_display_names(recipients, sender)
        recipient_display_names = []
        sender_dragon = sender.demographic("dragon")
        sender_name = sender_dragon.blank? ? sender.name : sender_dragon

        recipients.each do |char|
          char_dragon = char.demographic("dragon")
          display_name = char_dragon.blank? ? char.name : char_dragon
          recipient_display_names.concat [display_name]
        end

        recipient_display_names.delete(sender_name)
        recipients = recipient_display_names.join(", ")
        return t('txt.recipient_indicator', :recipients => recipients)
      end

      def self.format_sender_display_name(sender)
        sender_dragon = sender.demographic("dragon")
        return sender_dragon.blank? ? sender.name : sender_dragon
      end

      def self.format_dragon_pose(sender, message)
        return message if message.blank?
        sender_name = Txt.format_sender_display_name(sender)

        if message.start_with?(":")
          "#{sender_name} #{message[1..-1].lstrip}"
        elsif message.start_with?(";")
          "#{sender_name}#{message[1..-1]}"
        elsif message.start_with?('"') || message.start_with?("'")
          "#{sender_name} says, #{message}"
        else
          message
        end
      end

      def self.online_dragon_riders
        Character.all.to_a.select do |c|
          Login.is_online?(c) &&
            c.is_approved? &&
            !c.is_admin? &&
            !c.demographic("dragon").blank?
        end
      end

      def self.char_affiliation(char)
        affil = char.group("affiliation") if char.respond_to?(:group)
        affil = char.demographic("affiliation") if affil.blank?
        affil
      end

      def self.online_local_dragon_riders(sender)
        sender_affil = char_affiliation(sender)
        return [] if sender_affil.blank?

        online_dragon_riders.select do |c|
          char_affiliation(c)&.strip&.casecmp?(sender_affil.strip)
        end
      end

      def self.format_recipient_names(recipients)
        recipient_names = []
        recipients.each do |char|
          if !char
            return { error: t('txt.no_such_character') }
          else
            recipient_names.concat [char.name]
          end
        end
        return t('txt.recipient_indicator', :recipients => recipient_names.join(" "))
      end

      def self.find_by_dragon_or_name(search_name)
        return nil if search_name.blank?
        query = search_name.strip.downcase
        chars = Character.all.to_a

        match = chars.find { |c| c.demographic("dragon")&.downcase == query }
        return match if match

        match = chars.find { |c| c.demographic("dragon")&.downcase&.start_with?(query) }
        return match if match

        Character.named(search_name)
      end

      def self.txt_color(char)
        char.txt_color || "%xh%xy"
      end

      def self.txt_recipient(sender, recipient, recipient_names, message, scene_id = nil)
        client = Login.find_game_client(sender)
        recipient_client  = Login.find_game_client(recipient)
        Login.emit_if_logged_in recipient, message
        Page.send_afk_message(client, recipient_client, recipient)
      end

      def self.uninstall_plugin(client)
        begin 
          Character.all.each do |c|
            c.update(txt_last: nil)
            c.update(txt_last_scene: nil)
            c.update(txt_received: nil)
            c.update(txt_received_scene: nil)
            c.update(txt_color: nil)
            c.update(txt_scene: nil)
          end
           Manage.uninstall_plugin("txt")
           client.emit_success "Plugin uninstalled."
      
         rescue Exception => e
           client.emit_failure "Error uninstalling plugin: #{e} backtrace=#{e.backtrace[0,10]}"
         end
       end
    end
end
