module AresMUSH
  module Scenes
    
    def self.custom_scene_data(viewer)
      # Return nil if you don't need any custom data.
return {
        lfrp_icons: LookingForRp.web_list,
        txt_extra_installed: Manage.is_extra_installed?("txt")
      }      
      # Otherwise return a hash of data.  For example, if you want to use your custom plugin's abilities, you might do:
      # {
      #   abilities: YourCustomPlugin.abilities
      # }
    end
  end
end
