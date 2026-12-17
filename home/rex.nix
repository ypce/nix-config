# A link into this repo: init.lua edits apply on Shift-Cmd-R, no rebuild.

{ config, configDir, ... }:

{
  xdg.configFile."rex/init.lua".source =
    config.lib.file.mkOutOfStoreSymlink "${configDir}/home/rex/init.lua";
}
