{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let

  cfg = config.services.xserver.windowManager.awesome;
  awesome = cfg.package;
  getLuaPath = lib: dir: "${lib}/${dir}/lua/${awesome.lua.luaversion}";
  makeSearchPath = lib.concatMapStrings (
    path: " --search " + (getLuaPath path "share") + " --search " + (getLuaPath path "lib")
  );
  luaModuleVersionMatches =
    pkg: !(pkg ? luaModule) || pkg.luaModule.luaversion == awesome.lua.luaversion;
in

{

  ###### interface

  options = {

    services.xserver.windowManager.awesome = {

      enable = mkEnableOption "Awesome window manager";

      luaModules = mkOption {
        default = [ ];
        type = types.listOf types.package;
        description = ''
          List of Lua packages available for being used in the Awesome configuration.

          Packages must be built for the Lua version used by
          {option}`services.xserver.windowManager.awesome.package`. Use the
          matching Lua package set, such as `pkgs.awesome.lua.pkgs`, rather
          than `pkgs.luaPackages`, which may target a different Lua version.
        '';
        example = literalExpression "[ pkgs.awesome.lua.pkgs.vicious ]";
      };

      package = mkPackageOption pkgs "awesome" { };

      noArgb = mkOption {
        default = false;
        type = types.bool;
        description = "Disable client transparency support, which can be greatly detrimental to performance in some setups";
      };
    };

  };

  ###### implementation

  config = mkIf cfg.enable {

    assertions = [
      {
        assertion = lib.all luaModuleVersionMatches cfg.luaModules;
        message = ''
          The following packages in services.xserver.windowManager.awesome.luaModules were not built for Lua ${awesome.lua.luaversion}, which awesome uses:
            ${lib.concatMapStringsSep "\n    " (pkg: lib.getName pkg) (
              lib.filter (pkg: !luaModuleVersionMatches pkg) cfg.luaModules
            )}
          Use packages from the matching Lua package set, such as pkgs.awesome.lua.pkgs.
        '';
      }
    ];

    services.xserver.windowManager.session = singleton {
      name = "awesome";
      start = ''
        ${awesome}/bin/awesome ${lib.optionalString cfg.noArgb "--no-argb"} ${makeSearchPath cfg.luaModules} &
        waitPID=$!
      '';
    };

    environment.systemPackages = [ awesome ];

  };
}
