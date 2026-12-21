module AresMUSH
  module Txt
      class AddTxtRequestHandler

          def handle(request)
            # Global.logger.debug  "Request: #{request.args}"
              scene_id = request.args["scene_id"]
              scene = Scene[request.args["scene_id"]]
              pose = request.args["pose"]
              enactor = request.enactor
              pose_char = request.args["pose_char"]
              char = pose_char ? Character[pose_char] : request.enactor
             if (!char)
               return { error: t('webportal.not_found') }
             end

             if !Scenes.can_pose_char?(enactor, char)
               return { error: t('dispatcher.not_allowed') }
             end

             if (!char.is_approved? && !char.is_npc?)
               return { error: t('dispatcher.not_allowed') }
             end

             if char.demographic("dragon").blank?
               return { error: "You must have a dragon set to use projection." }
             end

            Global.logger.debug "Pose char: #{pose_char}  Texting char: #{char} - #{char.name}"

              # if !enactor.txt_last_scene
              #     enactor.update(txt_last_scene: [])
              # end

              if (!scene)
                  return { error: t('webportal.not_found') }
              end

              error = Website.check_login(request)
              return error if error

              if (!Scenes.can_read_scene?(char, scene))
                  return { error: t('scenes.access_not_allowed') }
              end

              if (scene.completed)
                  return { error: t('scenes.scene_already_completed') }
              end

              if (!scene.room)
                  raise "Trying to pose to a scene that doesn't have a room."
              end

              pose = Website.format_input_for_mush(pose)
              is_all_dragons = false
              is_local_dragons = false

              if pose.start_with?("=")
                  message = pose.after("=")
                  recipients = scene.participants.select { |p| (p.is_approved? || p.is_npc?) && !p.demographic("dragon").blank? }
              elsif pose.include?("=")
                  if (!pose.rest("=").blank? && (pose.first("=").include?("http://") || pose.first("=").include?("https://") ) )
                      recipients = scene.participants.select { |p| (p.is_approved? || p.is_npc?) && !p.demographic("dragon").blank? }
                      message = pose
                  else
                      names = pose.first("=") ? pose.first("=").split(" ") : nil
                      is_all_dragons = names.length == 1 && ["all", "dragons"].include?(names[0].downcase)
                      is_local_dragons = names.length == 1 && names[0].downcase == "local"

                      if is_all_dragons
                        recipients = Txt.online_dragon_riders
                        recipients.delete(char)
                        if recipients.empty?
                          return { error: "There are no other dragonriders currently online." }
                        end
                      elsif is_local_dragons
                        sender_affil = Txt.char_affiliation(char)
                        if sender_affil.blank?
                          return { error: "You do not have an affiliation set." }
                        end
                        recipients = Txt.online_local_dragon_riders(char)
                        recipients.delete(char)
                        if recipients.empty?
                          return { error: "There are no other dragonriders from #{sender_affil} currently online." }
                        end
                      else
                        recipients = [char]
                        names.each do |name|
                          recipient_char = Txt.find_by_dragon_or_name(name)
                          if !recipient_char
                            return { error: t('txt.no_such_character') }
                          elsif (!recipient_char.is_approved? && !recipient_char.is_npc?)
                            return { error: "#{recipient_char.name} is not approved yet." }
                          elsif recipient_char.demographic("dragon").blank?
                            return { error: "#{recipient_char.name} does not have a dragon." }
                          elsif recipient_char == char && names.length == 1
                            return { error: t('txt.dont_txt_self') }
                          else
                            recipients.concat [recipient_char]
                          end
                        end
                      end
                      message = pose.rest("=")
                  end
              else
                recipients = scene.participants.select { |p| (p.is_approved? || p.is_npc?) && !p.demographic("dragon").blank? }
                message = pose
              end

              recipient_names = Txt.format_recipient_names(recipients)
              if is_all_dragons
                recipient_display_names = t('txt.recipient_indicator', :recipients => "All Dragons")
              elsif is_local_dragons
                recipient_display_names = t('txt.recipient_indicator', :recipients => "#{Txt.char_affiliation(char)} Dragons")
              else
                recipient_display_names = Txt.format_recipient_display_names(recipients, char)
              end
              sender_display_name = Txt.format_sender_display_name(char)
              message = Txt.format_dragon_pose(char, message)
              scene_room = scene.room
              use_only_nick = Global.read_config("txt", "use_only_nick")
              if use_only_nick
                scene_id_display = "#{scene_id} - #{char.name}"
              else
                scene_id_display = scene_id
              end

              recipients.each do |r|
                can_txt_scene = Scenes.can_read_scene?(r, scene)
                #If they aren't in the scene currently, add them
                if (!can_txt_scene)
                  Scenes.add_to_scene(scene, t('txt.recipient_added_to_scene',
                  :name => r.name ),
                  r, nil, true )

                  Rooms.emit_ooc_to_room scene_room,t('txt.recipient_added_to_scene',
                  :name => r.name )

                  if (!scene.participants.include?(r))
                    Scenes.add_participant(scene, r, enactor)
                  end

                  # if (!scene.watchers.include?(char))
                  #   scene.watchers.add char
                  # end
                end

                txt_received = "#{recipient_names}"
                txt_received.slice! "#{r.name}"
                r.update(txt_received: (txt_received.squish))
                r.update(txt_received_scene: scene_id)

                #Emit to online players

                if Login.is_online?(r)
                  recipient_txt = t('txt.txt_with_scene_id',
                  :txt => Txt.format_txt_indicator(char, recipient_display_names),
                  :sender => sender_display_name,
                  :message => message,
                  :scene_id => scene_id_display)

                  if (r.page_do_not_disturb)
                    nil
                  elsif r.room.scene_id != scene_id
                    client = Login.find_game_client(r)
                    client.emit recipient_txt
                  else
                    nil
                  end
                end
              end

              scene_txt = t('txt.txt_no_scene_id',
              :txt => Txt.format_txt_indicator(char, recipient_display_names),
              :sender => sender_display_name,
              :message => message )
              Scenes.add_to_scene(scene, scene_txt, char)
              Scenes.handle_word_count_achievements(char, message)

              room_txt = t('txt.txt_with_scene_id',
              :txt => Txt.format_txt_indicator(char, recipient_display_names),
              :sender => sender_display_name,
              :message => message,
              :scene_id => scene_id_display)

              Rooms.emit_ooc_to_room scene_room,room_txt

              {
              }
          end
      end
  end
end
