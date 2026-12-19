{
   description = "NixOS Askepios";

   inputs = {
      nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
      helium.url = "github:oxcl/nix-flake-helium-browser";
      luciole.url = "github:noctalia-dev/luciole";

      # SDDM THEME
      qylock = {
        url = "github:Darkkal44/qylock";
      };

      #ArtCraft apps
      nix-craftapps = {
         url = "github:olafkfreund/nix-craftapps";
         inputs.nixpkgs.follows = "nixpkgs";
      };

      #Anadir Home manager como input
      home-manager = {
         url = "github:nix-community/home-manager/release-26.11";
	     inputs.nixpkgs.follows = "nixpkgs";
      };

      noctalia = {
         url = "github:noctalia-dev/noctalia/cachix";
      };
   };

   outputs = { self, nixpkgs, home-manager, helium, nix-craftapps, qylock, ...}@inputs: {
      nixosConfigurations."nixos" = nixpkgs.lib.nixosSystem {
         system = "x86_64-linux";
	 specialArgs = { inherit inputs; }; # Pasa los inputs a los modulos
	 modules = [

        # Luciole
        inputs.luciole.nixosModules.default

        # SDDM Theme
        qylock.nixosModules.default

        #Noctalia Greeter
        #inputs.noctalia-greeter.nixosModules.default

        # Craft Apps
        nix-craftapps.nixosModules.default

        # Helium Browser
        helium.nixosModules.default {
           programs.helium.enable = true;
        }
	    ./configuration.nix 
            ./hardware-configuration.nix

	    #anadir el modulo nixOS de home manager
	    home-manager.nixosModules.home-manager
	    {
               home-manager.useGlobalPkgs = true;
	       home-manager.useUserPackages = true;
	       home-manager.users.askepios = import ./home.nix; #Mi config de usuario
	       home-manager.extraSpecialArgs = { inherit inputs; }; #Para usar inputs en home.nix
	       home-manager.backupFileExtension = "backup";
	    }
	 ];
      };
   };
}
